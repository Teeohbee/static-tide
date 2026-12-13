class_name WordBank
extends RefCounted
# The words the player has landed, for the deduce boards (plan Q1). One bank shared by every job, so a lore
# record's words turn up as decoys on later boards. The rules only, with no nodes: the bank itself is a plain
# Array of entries, {"word": "MIRA", "kind": "name", "source": "job1_ticket"}, kept in GameState.word_bank and
# saved with it, and DeduceBoard reads the same entries.
#
# How words get in:
#   clean haul   every underlined word in the record
#   messy haul   only the words that aren't redacted; the rest go in when a later haul at that site lands them
#   snapped line nothing
#
# A word's kind (name, place, status, thing) is the same wherever it turns up, so it lives once in
# data/word_kinds.json rather than on each record.

const KINDS_PATH := "res://data/word_kinds.json"


## word -> kind, from a kinds file. {} (with an error) if the file is missing or broken.
static func load_kinds(path: String = KINDS_PATH) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("WordBank: %s is missing or broken" % path)
		return {}
	var word_kinds: Dictionary = parsed
	word_kinds.erase("_note")
	return word_kinds


## Banks the words a haul landed that aren't banked yet, and returns them in record order.
static func add_landing(entries: Array, landing: Dictionary, word_kinds: Dictionary) -> Array[String]:
	var added: Array[String] = []
	if landing.get("lost", false):
		return added
	for word: String in landing.get("words", []):
		if has_word(entries, word):
			continue
		if not word_kinds.has(word):
			push_warning("WordBank: %s (from %s) has no kind, so it can't go on a board" % [word, landing.record_id])
			continue
		entries.append({"word": word, "kind": word_kinds[word], "source": landing.record_id})
		added.append(word)
	return added


static func has_word(entries: Array, word: String) -> bool:
	return entries.any(func(entry: Dictionary) -> bool: return entry.word == word)
