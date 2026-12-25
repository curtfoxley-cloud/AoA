class_name Region
extends RefCounted
## What sets one part of Europe apart from another: its light, its ground and its buildings.
## Trees, plants and house walls are sheets named after the region. See TREES, PLANTS and HOUSES in tools/art/build.py.
## Every region keeps to the one engraved style. Only the colors, the light and the plants change.
##
## sky, fog       color of the far paper, and where the haze starts and ends (metres)
## sun            color, strength, and direction (pitch, yaw). A low sun throws long shadows.
## shade          color and depth of the shadows figures throw
## tint, color, dark   the finishing pass: tint of the light, how much color is left, how far the darks sink
## wash           ground colors: pasture, meadow, wheat, plough, stubble, woods, village yard, bare mud
## mud            how much of the grass is worn away
## crops          kinds of farm plot, drawn by lot. The numbers are the kinds in tools/bake_ground.gd.
## wheat, hedges  whether wheat stands tall, and how many field edges in five have a hedge
## water          color of rivers
## sheets         the region whose trees, plants and houses it shares, if it has none of its own
## church         "onion" for the domes of the Danube lands, "tower" for an Italian bell tower

const ALL := {
	# High summer on the Danube plain.
	"danube": {
		"sky": "e6dfca", "fog": Vector2(420, 1500), "sun": "fff4dc", "power": 0.15, "ambient": 0.62, "from": Vector2(-0.80, -1.0), "shade": Color(0.24, 0.18, 0.15, 0.42),
		"tint": Vector3(0.84, 0.80, 0.72), "color": 0.74, "dark": 1.34,
		"wash": [Vector3(0.735, 0.720, 0.500), Vector3(0.785, 0.745, 0.500), Vector3(0.860, 0.710, 0.430), Vector3(0.690, 0.560, 0.430), Vector3(0.835, 0.735, 0.510), Vector3(0.590, 0.600, 0.400), Vector3(0.640, 0.545, 0.425), Vector3(0.52, 0.43, 0.32)],
		"mud": 1.0, "crops": [0, 1, 2, 0, 4, 1, 0, 3, 0, 1], "wheat": true, "hedges": 2, "church": "onion", "water": Vector3(0.52, 0.60, 0.54),
	},
	# The Venetian plain in May: low warm light, green corn, dry pale roads.
	"veneto": {
		"sky": "ecd9b0", "fog": Vector2(480, 1700), "sun": "ffd99a", "power": 0.26, "ambient": 0.60, "from": Vector2(-0.52, 0.95), "shade": Color(0.27, 0.17, 0.12, 0.46),
		"tint": Vector3(0.86, 0.78, 0.64), "color": 0.72, "dark": 1.34,
		"wash": [Vector3(0.715, 0.720, 0.430), Vector3(0.690, 0.720, 0.400), Vector3(0.700, 0.720, 0.390), Vector3(0.790, 0.620, 0.440), Vector3(0.860, 0.760, 0.510), Vector3(0.560, 0.590, 0.350), Vector3(0.760, 0.650, 0.480), Vector3(0.66, 0.53, 0.37)],
		"mud": 0.6, "crops": [2, 1, 2, 0, 3, 1, 0, 3, 2, 4], "wheat": true, "hedges": 1, "church": "tower", "water": Vector3(0.50, 0.63, 0.58),
	},
	# Bavaria in a cold April: flat grey light, haze, last year's grass and deep mud.
	"bavaria": {
		"sky": "c9cac3", "fog": Vector2(330, 1300), "sun": "e4ebf0", "power": 0.05, "ambient": 0.66, "from": Vector2(-1.05, -0.6), "shade": Color(0.17, 0.17, 0.19, 0.27),
		"tint": Vector3(0.77, 0.79, 0.79), "color": 0.60, "dark": 1.28,
		"wash": [Vector3(0.740, 0.690, 0.510), Vector3(0.700, 0.670, 0.480), Vector3(0.620, 0.680, 0.470), Vector3(0.560, 0.450, 0.360), Vector3(0.770, 0.700, 0.530), Vector3(0.510, 0.520, 0.410), Vector3(0.560, 0.490, 0.410), Vector3(0.42, 0.35, 0.28)],
		"mud": 1.05, "crops": [3, 0, 3, 1, 4, 0, 2, 3, 0, 2], "wheat": false, "hedges": 1, "church": "onion", "water": Vector3(0.44, 0.50, 0.50),
	},
	# The Low Countries: a wide wet sky, silver light, green meadows, ditches and brick.
	"flanders": {
		"sky": "cfd2cb", "fog": Vector2(380, 1450), "sun": "f3efdc", "power": 0.11, "ambient": 0.64, "from": Vector2(-0.70, 0.7), "shade": Color(0.19, 0.18, 0.18, 0.36),
		"tint": Vector3(0.78, 0.77, 0.71), "color": 0.60, "dark": 1.38,
		"wash": [Vector3(0.660, 0.710, 0.470), Vector3(0.700, 0.740, 0.490), Vector3(0.770, 0.730, 0.470), Vector3(0.570, 0.480, 0.380), Vector3(0.780, 0.730, 0.530), Vector3(0.500, 0.550, 0.380), Vector3(0.610, 0.550, 0.450), Vector3(0.44, 0.38, 0.29)],
		"mud": 0.95, "crops": [0, 1, 0, 2, 0, 1, 3, 0, 1, 0], "wheat": true, "hedges": 3, "church": "tower", "water": Vector3(0.48, 0.55, 0.54),
	},
	# The Mark Brandenburg: sand, heath and pine under a thin clear light.
	"brandenburg": {
		"sky": "d9d6c4", "fog": Vector2(430, 1550), "sun": "f7ecd0", "power": 0.15, "ambient": 0.61, "from": Vector2(-0.62, -0.8), "shade": Color(0.21, 0.19, 0.19, 0.40),
		"tint": Vector3(0.82, 0.79, 0.71), "color": 0.60, "dark": 1.36,
		"wash": [Vector3(0.735, 0.700, 0.510), Vector3(0.700, 0.700, 0.490), Vector3(0.820, 0.725, 0.490), Vector3(0.740, 0.640, 0.500), Vector3(0.830, 0.760, 0.580), Vector3(0.600, 0.580, 0.430), Vector3(0.720, 0.640, 0.510), Vector3(0.66, 0.57, 0.43)],
		"mud": 0.9, "crops": [0, 4, 3, 0, 2, 0, 3, 4, 0, 1], "wheat": true, "hedges": 0, "church": "tower", "water": Vector3(0.46, 0.53, 0.53),
	},
	# Bohemia: rolling wheat, orchards along the roads, ochre plaster and heavy summer light.
	"bohemia": {
		"sky": "e3d8b8", "fog": Vector2(430, 1500), "sun": "ffeabc", "power": 0.20, "ambient": 0.60, "from": Vector2(-0.70, -0.9), "shade": Color(0.24, 0.18, 0.14, 0.44),
		"tint": Vector3(0.84, 0.78, 0.67), "color": 0.70, "dark": 1.36,
		"wash": [Vector3(0.690, 0.700, 0.450), Vector3(0.730, 0.730, 0.460), Vector3(0.855, 0.700, 0.430), Vector3(0.640, 0.490, 0.380), Vector3(0.830, 0.720, 0.490), Vector3(0.540, 0.570, 0.370), Vector3(0.670, 0.560, 0.430), Vector3(0.50, 0.40, 0.30)],
		"mud": 0.95, "crops": [2, 0, 2, 1, 2, 4, 0, 3, 2, 1], "wheat": true, "hedges": 2, "church": "onion", "water": Vector3(0.48, 0.55, 0.48),
	},
	# Saxony in the fall: a low gold sun, haze over stubble and turned earth. Rossbach was fought in November.
	"saxony": {
		"sheets": "bohemia",
		"sky": "dfcfae", "fog": Vector2(340, 1350), "sun": "ffdca2", "power": 0.22, "ambient": 0.59, "from": Vector2(-0.46, 0.8), "shade": Color(0.25, 0.18, 0.15, 0.42),
		"tint": Vector3(0.83, 0.75, 0.64), "color": 0.60, "dark": 1.36,
		"wash": [Vector3(0.730, 0.680, 0.460), Vector3(0.710, 0.690, 0.450), Vector3(0.800, 0.700, 0.470), Vector3(0.580, 0.460, 0.370), Vector3(0.840, 0.730, 0.510), Vector3(0.600, 0.540, 0.360), Vector3(0.620, 0.530, 0.420), Vector3(0.47, 0.38, 0.29)],
		"mud": 1.1, "crops": [4, 3, 4, 0, 4, 3, 1, 4, 0, 3], "wheat": false, "hedges": 1, "church": "tower", "water": Vector3(0.46, 0.50, 0.46),
	},
	# Silesia toward winter: flat fields, a cold white sky and hard ground, as at Leuthen in December.
	"silesia": {
		"sheets": "bohemia",
		"sky": "cdd0cd", "fog": Vector2(380, 1450), "sun": "eef0ec", "power": 0.10, "ambient": 0.65, "from": Vector2(-0.55, -0.5), "shade": Color(0.18, 0.18, 0.20, 0.34),
		"tint": Vector3(0.79, 0.79, 0.77), "color": 0.52, "dark": 1.34,
		"wash": [Vector3(0.740, 0.720, 0.560), Vector3(0.710, 0.710, 0.540), Vector3(0.700, 0.710, 0.540), Vector3(0.590, 0.510, 0.430), Vector3(0.800, 0.750, 0.610), Vector3(0.560, 0.550, 0.440), Vector3(0.620, 0.570, 0.490), Vector3(0.49, 0.43, 0.36)],
		"mud": 0.95, "crops": [4, 0, 3, 1, 4, 0, 3, 2, 0, 4], "wheat": false, "hedges": 1, "church": "tower", "water": Vector3(0.50, 0.56, 0.58),
	},
}

static var name := "danube"
static var now: Dictionary = ALL.danube


static func enter(which: String) -> void:
	name = which
	now = ALL[which]


## A sheet drawn for this region, such as "trees".
static func art(sheet: String) -> String:
	return Style.art("%s_%s" % [sheet, now.get("sheets", name)])


## Where a shadow falls: direction on the ground, times its length per metre of height.
static func shadow_fall() -> Vector2:
	return Vector2(-sin(now.from.y), -cos(now.from.y)) / tan(-now.from.x)
