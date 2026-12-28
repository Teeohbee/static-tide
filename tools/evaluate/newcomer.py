#!/usr/bin/env python3
"""Somebody who has never seen the game plays it from stills alone, then says what they made of it.

    newcomer.py <folder HeldGame writes to> <file to write> [--hidden] [--model sonnet]

The player is Claude with no tools, in an empty folder, so the stills and the pad are all it has. It uses your Claude allowance.
"""
import argparse
import base64
import json
import os
import re
import subprocess
import tempfile
import time

GAME_GONE = 180  # Seconds without a new still

PLAYER = """You are trying out a video game nobody has told you anything about. You see one still of the screen at a time, and the game holds while you think. Play it as you would at home: find out what it wants of you, and get on with it.

You have an ordinary gamepad: A, B, X, Y, LB (or L1), RB (or R1), LT (or L2), RT (or R2), Menu, View, d-pad up/down/left/right, left stick up/down/left/right, right stick up/down/left/right, left stick in, right stick in.

Answer each still with only this JSON:
{"thought": "one or two sentences: what you see, and what you're trying to do", "presses": [{"hold": ["left stick up"], "seconds": 1.5}, {"hold": ["A"], "seconds": 0.1}]}

Up to 5 steps, played one after another, each up to 6 seconds. Things in the same "hold" are held together. An empty "hold" waits. Your presses are cut short if something new comes up on the screen."""

QUESTIONS = """That's the end of the session. From what you saw, and guessing nothing you didn't, answer with only this JSON:
{"about": "what is this game about?", "trying": "what were you trying to do?", "next": "what would you do next?"}"""

JUDGE = """You mark what somebody said about a game after trying it. The truth: you live on a rooftop above a flooded city. At night you take a tug out, look for patches of still water, and winch up salvage and things people lost. In the morning, back home, you sell the salvage to Hex, give lost things back to the neighbours who lost them, buy work on the tug, and head out again.

"about" is right if they say it's about hauling things up from a flooded place by boat and bringing them home to sell or give back. "next" is right if it's a definite thing that can be done in the game and would move them along. Be strict: vague, or true of any game, is wrong.

Answer with only this JSON: {"about": true, "next": true, "why": "one sentence"}"""


class CutShort(Exception):
    pass


class Claude:
    """One conversation, with no tools and nothing of this machine's setup."""

    def __init__(self, system, model):
        self.cost = 0.0
        self.folder = tempfile.TemporaryDirectory()
        self.process = subprocess.Popen(
            ["claude", "-p", "--safe-mode", "--tools", "", "--strict-mcp-config", "--no-session-persistence", "--model", model,
             "--system-prompt", system, "--input-format", "stream-json", "--output-format", "stream-json", "--verbose"],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, cwd=self.folder.name)

    def ask(self, text, still=None):
        content = [{"type": "text", "text": text}]
        if still:
            with open(still, "rb") as picture:
                data = base64.b64encode(picture.read()).decode()
            content.insert(0, {"type": "image", "source": {"type": "base64", "media_type": "image/png", "data": data}})
        try:
            self.process.stdin.write(json.dumps({"type": "user", "message": {"role": "user", "content": content}}) + "\n")
            self.process.stdin.flush()
        except BrokenPipeError:
            raise CutShort("Claude stopped") from None
        for line in self.process.stdout:
            said = json.loads(line)
            if said.get("type") == "system" and said.get("subtype") == "init" and said.get("tools"):
                raise CutShort("it was given tools: %s" % said["tools"])
            if said.get("type") == "result":
                self.cost = said.get("total_cost_usd", self.cost)
                if said.get("is_error"):
                    raise CutShort(str(said.get("result", said.get("subtype"))))
                return said["result"]
        raise CutShort("Claude stopped")

    def close(self):
        self.process.stdin.close()
        self.process.wait()
        self.folder.cleanup()


def json_in(text):
    found = re.search(r"\{.*\}", text, re.DOTALL)
    try:
        return json.loads(found.group(0)) if found else {}
    except json.JSONDecodeError:
        return {}


def wait_for(path):
    began = time.time()
    left = os.path.join(os.path.dirname(path), "left.json")
    while not os.path.exists(path):
        if os.path.exists(left) or time.time() - began > GAME_GONE:
            return None
        time.sleep(0.05)
    with open(path) as file:
        return json.load(file)


def answer_game(folder, turn, what):
    path = os.path.join(folder, "press-%d.json" % turn)
    with open(path + ".part", "w") as file:
        json.dump(what, file)
    os.rename(path + ".part", path)


def play(folder, player, diary):
    turn, misread, last = 1, "", {"reached": {}, "had_lost": False}
    while True:
        now = wait_for(os.path.join(folder, "turn-%d.json" % turn))
        if now is None:
            return last, "quit the game" if os.path.exists(os.path.join(folder, "left.json")) else "the game crashed"
        last = now
        if now["over"]:
            return last, "went round" if "out_again" in now["reached"] else "ran out of turns"
        try:
            said = player.ask(" ".join([misread] + now["told"] + ["Still %d." % turn]).strip(), os.path.join(folder, "still-%d.png" % turn))
        except CutShort:
            answer_game(folder, turn, {"stop": True})
            raise
        move = json_in(said)
        misread = "" if "presses" in move else "Your last answer wasn't the JSON asked for, so nothing was pressed."
        diary.append("**%d.** %s%s\n\n`%s`" % (turn, " ".join("_%s_ " % told for told in now["told"]), move.get("thought", said), json.dumps(move.get("presses"))))
        answer_game(folder, turn, {"presses": move.get("presses")})
        turn += 1


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("folder")
    parser.add_argument("out")
    parser.add_argument("--hidden", action="store_true")
    parser.add_argument("--model", default="sonnet")
    args = parser.parse_args()
    player, diary = Claude(PLAYER, args.model), []
    judge = Claude(JUDGE, args.model)
    told = {"hidden": args.hidden, "model": args.model, "cut_short": "", "answers": {}, "judged": {}}
    try:
        last, told["ended"] = play(args.folder, player, diary)
        told.update({key: last.get(key) for key in ["turn", "reached", "had_lost", "night", "seconds"]})
        told["answers"] = json_in(player.ask(QUESTIONS))
        told["judged"] = json_in(judge.ask(json.dumps(told["answers"])))
    except CutShort as why:
        told["cut_short"] = str(why)
    told["cost"] = round(player.cost + judge.cost, 2)
    player.close()
    judge.close()
    with open(args.out, "w") as file:
        json.dump(told, file, indent="\t")
    with open(os.path.splitext(args.out)[0] + ".md", "w") as file:
        file.write("\n\n".join(diary + ["```json\n%s\n```" % json.dumps(told, indent=2)]) + "\n")
    print("%s: %s, %s, $%.2f at list price" % (os.path.basename(args.out), told.get("ended", "cut short: " + told["cut_short"]), told.get("reached"), told["cost"]))


main()
