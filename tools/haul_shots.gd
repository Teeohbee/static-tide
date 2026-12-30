extends Node
# Stills and films of a night out hauling, in any weather. Run it through tools/render.sh, which checks what it saves:
#   tools/render.sh haul_shots --out=<folder>                     a night played by a simulated pad, a still at each turn of it
#   tools/render.sh haul_shots --out=<folder> --spots             the same views every time (SPOTS, LOOKS and HOURS)
#   tools/render.sh haul_shots --out=<folder> --film              a slow sail from the buoy to Washline: film.mp4 and sheet.jpg
#   tools/render.sh haul_shots --out=<folder> --film=night        the played night, filmed: out, hauling and home
# Any of them: [--weather=clear]; [--seed=11] says what lies out there
#   The played night: [--takes=<count>] [--skill=average], or any other of SteerPlayer.Skill; [--late=0.4] looks up from the helm only that often, in seconds
#   --spots[=buoy,washline] [--looks=north,west] [--hours=dusk,night,dawn], or [--spots=<x>:<y>] for anywhere else
#   --spots=under looks over ordinary sunken roofs and roads (UNDER). A look can also be <heading> or <heading>:<lamp>, in radians
#   A look ending in _struck, as west_struck, has lightning in it
#   --film: [--from=<metres along ROUTE>] [--metres=<how far>]
# Headless it only prints how it went, so --headless on a played night is a quick check that she gets home.

const SETTLES := {HaulNight.Stage.SAILING: 2.4, HaulNight.Stage.HAULING: 1.6, HaulNight.Stage.UP: 1.3}
const GIVES_UP := 900.0

const ROUTE: Array[Vector2] = [Vector2(-10, 20), Vector2(-30, 27.5), Vector2(-117.5, 72), Vector2(-165, 88), Vector2(-203, 111), Vector2(-250, 100), Vector2(-300, 84), Vector2(-390, 82), Vector2(-436, 87), Vector2(-447, 106), Vector2(-458, 128), Vector2(-520, 168)]
const SPEED := 6.0  # Metres a second along it
const TURNS_OVER := 14.0  # Metres of the route her heading is taken over
const SPOTS := {
	"buoy": Vector2(-14, 20),
	"100m": Vector2(-92, 54),
	"300m": Vector2(-294, 76),
	"500m": Vector2(-484, 144),
	"washline": Vector2(-520, 168),
	"street": Vector2(-267, 96.5),
	"temple": Vector2(-440, -28),
	"machine": Vector2(-117, 72),
	"bus": Vector2(-190, 262),
	"roofs": Vector2(-378, 93),
	"near_home": Vector2(57, 45),
	"main_road": Vector2(-60, 112),
	"back_streets": Vector2(-470, 232),
	"shallows": Vector2(-500, 142),
	"in_the_street": Vector2(-199, 111.7),
}
const UNDER := {"near_home": "1.2", "main_road": "1.35", "back_streets": "0.9,0.9:0.7", "shallows": "1.3", "in_the_street": "1.35"}
const USUAL := {"buoy": "north,west", "300m": "north,west", "washline": "north,west", "100m": "buoy,buoy_dark", "500m": "buoy,buoy_dark"}
const ALSO_SEES_THE_BUOY := "300m"
const LOOKS := {"north": 0.0, "west": PI / 2.0, "south": PI, "east": -PI / 2.0}
const LIGHTS := {"temple": NightLandmarks.TEMPLE, "machine": NightLandmarks.MACHINE, "bus": NightLandmarks.BUS, "roofs": NightLandmarks.ROOFS, "washline": NightMap.LANTERN}
const HOURS := {"dusk": NightOut.DUSK, "night": NightOut.NIGHT, "dawn": NightOut.DAWN}
const STANDS_FOR := 45  # Frames before a still
const LIT := 0.4  # Seconds into the buoy's flash
const DARK := 2.0
const STRUCK_AT := 0.2  # Radians right of the middle of the picture

var folder := "user://haul_shots"
var weather := "drizzle"
var pad: HaulPad
var _out: NightOut
var _seed := 11
var _seconds := 0.0
var _seen := {}
var _film := ""
var _frame := 0
var _worst := [0, 0]
var _hour := -1.0  # Held here, when a still or the film says so
var _headless := DisplayServer.get_name() == "headless"

func _ready() -> void:
	GameState.save_file_path = "user://haul_shots_save.json"
	GameState.reset()
	var takes := HaulNight.HOLD
	var skill := SteerPlayer.Skill.AVERAGE
	var late := 0.0
	var spots := ""
	var looks := ""
	var hours := "dusk,night,dawn"
	var from := 0.0
	var metres := INF
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out":
				folder = value
			"--weather":
				weather = value
			"--takes":
				takes = int(value)
			"--late":
				late = float(value)
			"--skill":
				skill = SteerPlayer.Skill[value.to_upper()]
			"--seed":
				_seed = int(value)
			"--spots":
				spots = value if "=" in arg else "usual"
			"--looks":
				looks = value
			"--hours":
				hours = value
			"--film":
				_film = value if "=" in arg else "sail"
			"--from":
				from = float(value)
			"--metres":
				metres = float(value)
	DirAccess.make_dir_recursive_absolute(folder)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not weather in Calendar.WEATHERS:
		push_error("There's no weather called " + weather)
		Shots.finish(get_tree(), 1)
		return
	if GameState.weather() != weather:
		GameState.day = Shots.first_day_of(weather)
	_out = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(_out)
	_out.focus_pause.allowed = func() -> bool: return false  # The window opens without the focus
	_cast_off()
	pad = HaulPad.new(skill, _out.rng)
	pad.late = late
	pad.takes = takes
	if _film != "":
		DirAccess.make_dir_recursive_absolute(folder.path_join("frames"))
	RenderingServer.render_loop_enabled = false  # Only what's saved is drawn
	if spots != "":
		_run_the_spots.call_deferred(spots, looks, hours)
	elif _film == "sail":
		_sail_the_route.call_deferred(from, metres)
	else:
		_play_the_night.call_deferred()

# What the weather does at sea is NightOut.cast_off()'s to say
func _cast_off() -> void:
	_out.rng.seed = _seed
	_out.sea.gusts.rng.seed = _seed
	_out.cast_off(weather)
	Ambience.thunder = ThunderClock.new(_seed)

func _process(_delta: float) -> void:
	if _hour >= 0.0:
		_out.hour = _hour

# --- A night played ---

func _play_the_night() -> void:
	while _out.fx.is_busy():
		await get_tree().process_frame
	while _out.night.stage != HaulNight.Stage.HOME:
		await get_tree().process_frame
		_play(get_process_delta_time())
		if _film != "":
			_save_a_frame()
		if _seconds > GIVES_UP:
			push_error("The night never ended: seed %d, at %s" % [_seed, _out.barge.at()])
			Shots.finish(get_tree(), 1)
			return
	print("%6.1f s  home with %d aboard, %d CR to sell" % [_seconds, _out.night.results.size(), GameState.haul_value()])
	_finish()

func _play(delta: float) -> void:
	_seconds += delta
	pad.play(_out, delta)
	var stage := _out.night.stage
	if stage == HaulNight.Stage.HOME:
		return
	var moment := _moment()
	if not _seen.has(moment):
		_seen[moment] = _seconds
		print("%6.1f s  %s  at %s, hour %.1f" % [_seconds, moment, _out.barge.at().round(), _out.hour])
	if _seen[moment] < INF and _seconds - float(_seen[moment]) > float(SETTLES[stage]):
		_seen[moment] = INF
		if not _headless and _film == "":
			Shots.take(get_viewport(), folder.path_join(moment + ".png"))

func _moment() -> String:
	var night := _out.night
	var aboard := night.results.size()
	match night.stage:
		HaulNight.Stage.HAULING:
			_out.wants_full = aboard == 1
			var haul := night.current.haul
			return "%d-2-hauling-%s" % [aboard, "%02d" % floori(haul.lift / 12.0) if haul.hooked else "hook"]
		HaulNight.Stage.UP:
			return "%d-3-up" % aboard
	if night.is_homeward:
		return "%d-1-homeward-%d" % [aboard, floori(night.daybreak() * 5.0)]
	return "%d-1-sailing-%d" % [aboard, floori(_out.barge.position.length() / 60.0)]

# --- The same views every time ---

func _run_the_spots(spots: String, looks: String, hours: String) -> void:
	await _open_up()
	for spot: String in USUAL if spots == "usual" else UNDER if spots == "under" else spots.split(","):
		for look: String in (looks if looks != "" else _usual_looks(spot)).split(","):
			for hour in hours.split(","):
				await _stand(spot, look, hour)
	_finish()

static func _usual_looks(spot: String) -> String:
	return UNDER.get(spot, USUAL.get(spot, "north,west" if ":" in spot else "north,west,light")) + (",buoy,buoy_dark" if spot == ALSO_SEES_THE_BUOY else "")

func _stand(spot: String, look: String, hour: String) -> void:
	var at: Vector2 = Vector2(float(spot.get_slice(":", 0)), float(spot.get_slice(":", 1))) if ":" in spot else SPOTS[spot]
	_cast_off()
	_out.hud.hint("")
	_hour = HOURS[hour]
	_put(at, _heading_for(at, spot, look))
	_out.lamp = float(look.get_slice(":", 1)) if ":" in look else 0.0
	_out.look.clock_running = false
	_out.look.time = NightOut.FLASH.x * 4.0 + (DARK if look == "buoy_dark" else LIT)
	_out.sea.time = 0.0
	_out.rig.snap(CameraRig.Shot.SAIL)
	_out._sail_view = _out.rig.camera.global_transform
	for frame in STANDS_FOR:
		await get_tree().process_frame
		if frame == 2 and not _headless:
			Shots.draw()  # What was just built comes out the wrong colour the first time it's drawn
	if look.ends_with("_struck"):
		_out.look.strike(1.0)
		_out.look.struck_at = STRUCK_AT - _out.rig.camera.global_rotation.y
		await get_tree().process_frame
	if not _headless:
		Shots.take(get_viewport(), folder.path_join("%s-%s-%s-%s.png" % [weather, spot.replace(":", "_"), look.replace(":", "_"), hour]))

static func _heading_for(at: Vector2, spot: String, look: String) -> float:
	look = look.trim_suffix("_struck")
	if LOOKS.has(look):
		return LOOKS[look]
	if look.get_slice(":", 0).is_valid_float():
		return float(look.get_slice(":", 0))
	var to: Vector2 = NightMap.BUOY if look.begins_with("buoy") else LIGHTS.get(spot, DrownedStreet.MIDDLE)
	return atan2(at.x - to.x, at.y - to.y)

func _put(at: Vector2, heading: float) -> void:
	_out.barge.position = Vector3(at.x, 0, at.y)
	_out.barge.heading = heading
	_out.barge.rotation.y = heading

func _open_up() -> void:
	while _out.fx.is_busy():
		await get_tree().process_frame
	_out.hud.visible = false

# --- The film ---

static func route() -> Curve2D:
	var curve := Curve2D.new()
	for i in ROUTE.size():
		var bend := (ROUTE[mini(i + 1, ROUTE.size() - 1)] - ROUTE[maxi(i - 1, 0)]) * 0.12
		curve.add_point(ROUTE[i], -bend, bend)
	return curve

# She's put where the film wants her each frame, so wind and swell can't change the views
func _sail_the_route(from: float, metres: float) -> void:
	await _open_up()
	var curve := route()
	var until := minf(from + metres, curve.get_baked_length() - TURNS_OVER)
	_cast_off()
	var done := from
	while done < until:
		var at := curve.sample_baked(done)
		var ahead := curve.sample_baked(done + TURNS_OVER)
		_put(at, atan2(at.x - ahead.x, at.y - ahead.y))
		_out.barge.velocity = _out.barge.forward() * SPEED
		if done == from:
			_out.night.sail_to(at)
			_out.hour = lerpf(NightOut.DUSK, NightOut.NIGHT, _out.night.darkness())
			_out.rig.snap(CameraRig.Shot.SAIL)
			_out._sail_view = _out.rig.camera.global_transform
		await get_tree().process_frame
		_save_a_frame()
		done += SPEED * get_process_delta_time()
	print("Sailed %d to %d m of the route" % [from, until])
	_finish()

func _save_a_frame() -> void:
	if _headless:
		return
	Shots.draw(get_process_delta_time())
	_worst = [maxi(_worst[0], Shots.triangles()), maxi(_worst[1], Shots.draws())]
	get_viewport().get_texture().get_image().save_jpg(folder.path_join("frames/%05d.jpg" % _frame), 0.95)
	_frame += 1

func _finish() -> void:
	if _frame > 0:
		print("FILM %d frames, at worst triangles=%d draws=%d" % [_frame, _worst[0], _worst[1]])
	Shots.finish(get_tree())
