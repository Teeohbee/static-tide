class_name WardHour
extends RefCounted
# The colour of the ward at an hour and an amount of rain. Colours are display (sRGB) values. Rows run night, dawn,
# midday, dusk.

const ZENITH := [Color("10182c"), Color("8f8a78"), Color("a59a80"), Color("46304a")]
const HORIZON := [Color("46293a"), Color("e2b888"), Color("dcc79c"), Color("d07a3a")]
const SUNLIGHT := [Color(0.04, 0.05, 0.06), Color(0.40, 0.27, 0.11), Color(0.27, 0.20, 0.09), Color(0.44, 0.21, 0.05)]
const LIGHT_UP := [Color(0.40, 0.39, 0.40), Color(0.80, 0.70, 0.60), Color(0.95, 0.88, 0.76), Color(0.60, 0.50, 0.46)]
const LIGHT_DOWN := [Color(0.27, 0.26, 0.28), Color(0.56, 0.48, 0.43), Color(0.70, 0.63, 0.54), Color(0.37, 0.32, 0.33)]
const DEEP := [Color("0a1720"), Color("25332f"), Color("2a3b36"), Color("1f211c")]
const SHALLOW := [Color("24404a"), Color("8f8a6c"), Color("7d8468"), Color("8a5a38")]
const FOG := [Color("2f2432"), Color("d0aa80"), Color("cbb58c"), Color("a05a48")]
const FOG_DENSITY := [0.0036, 0.0066, 0.0044, 0.0050]

# [hour, row]
const STOPS := [[3.8, 0], [6.25, 1], [9.5, 2], [16.0, 2], [19.25, 3], [21.6, 0]]

# [hour, amount]
const LAMPS := [[0.0, 0.93], [2.0, 0.62], [4.4, 0.24], [6.25, 0.36], [7.6, 0.12], [9.0, 0.025], [17.4, 0.025], [18.4, 0.08],
	[19.25, 0.36], [20.2, 0.7], [21.0, 0.95], [24.0, 0.93]]
const CITY := [[0.0, 1.0], [6.9, 1.0], [7.25, 0.0], [18.55, 0.0], [18.65, 1.0], [24.0, 1.0]]
const ADVERTS := [[0.0, 1.0], [6.9, 1.0], [7.4, 0.18], [18.5, 0.18], [18.65, 1.0], [24.0, 1.0]]
const DAY := [[5.4, 0.0], [6.25, 0.22], [8.5, 1.0], [16.5, 1.0], [19.25, 0.1], [20.0, 0.0]]
const NIGHT := [[4.8, 1.0], [6.25, 0.35], [7.5, 0.0], [17.2, 0.0], [19.25, 0.55], [20.8, 1.0]]
const SUN := [[0.0, 1.0], [3.7, 1.0], [4.7, 0.0], [5.6, 0.75], [7.5, 1.0], [17.5, 1.0], [19.4, 0.85], [20.4, 0.0], [21.4, 1.0], [24.0, 1.0]]
const SUNRISE := 4.7
const SUNSET := 20.4
const DUSK := 19.25
const MOON := Vector3(0.38, 0.6, 0.52)

var zenith: Color
var horizon: Color
var sunlight: Color
var light_up: Color
var light_down: Color
var deep: Color
var shallow: Color
var fog: Color
var fog_density := 0.0
var lamps := 0.0  # Which of the ward's lamps are on: each has its own moment
var city := 0.0
var adverts := 0.0
var rain := 0.0
var night := 0.0
var day := 0.0
var towards_sun := Vector3.UP

static func at(hour: float, rain_amount: float, sky := WeatherLook.OVERCAST) -> WardHour:
	var h := fposmod(hour, 24.0)
	var state := WardHour.new()
	state._mix_colours(h, rain_amount)
	state._wear(sky, h)
	state.rain = rain_amount
	state.night = curve(NIGHT, h)
	state.lamps = minf(1.0, curve(LAMPS, h) + 0.24 * rain_amount * (1.0 - state.night))
	state.city = curve(CITY, h)
	state.adverts = curve(ADVERTS, h)
	state.day = curve(DAY, h) * (1.0 - 0.25 * rain_amount)
	state.towards_sun = sun_direction(h)
	return state

# A room with its lamps lit, whatever it's doing outside
static func indoors() -> WardHour:
	var state := at(12.0, 0.0)
	state.zenith = Color(0.10, 0.06, 0.08)
	state.horizon = Color(0.16, 0.09, 0.09)
	state.sunlight = Color(0.16, 0.11, 0.05)
	state.light_up = Color(0.80, 0.62, 0.50)
	state.light_down = Color(0.60, 0.44, 0.40)
	state.fog_density = 0.0
	state.lamps = 1.0
	state.city = 0.0
	state.day = 0.35
	state.night = 0.4
	state.towards_sun = Vector3(0.25, 0.75, 0.6).normalized()
	return state

# A lightning strike, amount 0 to 1
func flash(amount: float) -> void:
	for colour: StringName in [&"light_up", &"light_down", &"zenith", &"horizon", &"shallow"]:
		set(colour, (get(colour) as Color).lerp(Color(0.92, 0.96, 1.0), 0.75 * amount))

static func curve(points: Array, x: float) -> float:
	if x <= points[0][0]:
		return points[0][1]
	for i in range(1, points.size()):
		if x <= points[i][0]:
			return remap(x, points[i - 1][0], points[i][0], points[i - 1][1], points[i][1])
	return points[-1][1]

static func sun_direction(h: float) -> Vector3:
	if h <= SUNRISE or h >= SUNSET:
		return MOON.normalized()
	var s := (h - SUNRISE) / (SUNSET - SUNRISE) * PI
	return Vector3(0.95 * cos(s) + 0.4 * sin(s), 0.05 + 0.86 * sin(s), -0.22 + 0.8 * sin(s)).normalized()

func _mix_colours(h: float, r: float) -> void:
	var i := STOPS.size() - 1
	for k in STOPS.size():
		if h >= STOPS[k][0]:
			i = k
	var from: float = STOPS[i][0]
	var to: float = STOPS[(i + 1) % STOPS.size()][0]
	var x := h
	if to < from:
		to += 24.0
		if x < from:
			x += 24.0
	var f := smoothstep(from, to, x)
	var p: int = STOPS[i][1]
	var q: int = STOPS[(i + 1) % STOPS.size()][1]
	var mixed := func(rows: Array) -> Color: return (rows[p] as Color).lerp(rows[q], f)
	zenith = mixed.call(ZENITH)
	horizon = mixed.call(HORIZON)
	light_up = mixed.call(LIGHT_UP)
	light_down = mixed.call(LIGHT_DOWN)
	fog = mixed.call(FOG)
	var middle := zenith.lerp(horizon, 0.45)
	var level := _mean(middle)
	var grey := Color(level * 1.04, level * 0.99, level * 0.90).lerp(middle, 0.42) * 0.8
	zenith = zenith.lerp(grey, 0.72 * r) * (1.0 - 0.12 * r)
	horizon = horizon.lerp(grey, 0.52 * r)
	var up := _mean(light_up)
	light_up = light_up.lerp(Color(up * 1.03, up, up * 0.94), 0.45 * r)
	fog = fog.lerp(grey, 0.5 * r)
	sunlight = mixed.call(SUNLIGHT) * (curve(SUN, h) * (1.0 - 0.86 * r))
	deep = mixed.call(DEEP) * (1.0 - 0.15 * r)
	shallow = (mixed.call(SHALLOW) as Color).lerp(grey, 0.35 * r)
	fog_density = lerpf(FOG_DENSITY[p], FOG_DENSITY[q], f) + 0.0022 * r

# What the day's weather (WeatherLook.sky) does to the hour's colours
func _wear(sky: Dictionary, h: float) -> void:
	var by_day: float = sky.day_amount * curve(DAY, h)
	zenith = zenith.lerp(sky.day_zenith, by_day)
	horizon = horizon.lerp(sky.day_horizon, by_day)
	var glow: float = sky.dusk_amount * smoothstep(sky.dusk_hours, 0.0, absf(h - DUSK))
	zenith = zenith.lerp(sky.dusk_zenith, glow)
	horizon = horizon.lerp(sky.dusk_horizon, glow)
	fog = fog.lerp(sky.dusk_horizon, 0.5 * glow)
	shallow = shallow.lerp(sky.dusk_horizon, 0.4 * glow)
	sunlight = (sunlight * float(sky.sun)).lerp(sky.dusk_sun, glow)
	zenith = zenith.lerp(horizon, sky.haze)
	for colour: StringName in [&"zenith", &"horizon", &"light_up", &"light_down", &"shallow", &"fog"]:
		set(colour, (get(colour) as Color) * (sky.cast as Color))

static func _mean(c: Color) -> float:
	return (c.r + c.g + c.b) / 3.0
