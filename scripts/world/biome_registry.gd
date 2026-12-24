class_name BiomeRegistry
extends RefCounted
## Defines all 8 seamless open-world environments (biomes) on a 2D chunk grid.

const CHUNK_SIZE: float = 60.0 # 60m x 60m chunks; active 3x3 ring keeps mobile RAM < 450 MB

const BIOMES: Dictionary = {
	"downtown": {
		"display_name": "Downtown Commercial Core",
		"ground_color": Color(0.24, 0.25, 0.27),
		"accent_color": Color(0.22, 0.56, 0.78),
		"sky_top": Color(0.25, 0.52, 0.85),
		"sky_horizon": Color(0.70, 0.82, 0.94),
		"building_height_range": Vector2(12.0, 34.0),
		"spawn_pos": Vector3(0.0, 1.5, 10.0),
		"district_traffic": 1.35
	},
	"neon_strip": {
		"display_name": "Neon Nightlife Strip",
		"ground_color": Color(0.14, 0.14, 0.19),
		"accent_color": Color(0.95, 0.24, 0.62),
		"sky_top": Color(0.08, 0.06, 0.18),
		"sky_horizon": Color(0.28, 0.12, 0.36),
		"building_height_range": Vector2(10.0, 24.0),
		"spawn_pos": Vector3(180.0, 1.5, 10.0),
		"district_traffic": 1.45
	},
	"coastal": {
		"display_name": "Coastal Beachfront & Boardwalk",
		"ground_color": Color(0.84, 0.76, 0.56),
		"accent_color": Color(0.12, 0.68, 0.78),
		"sky_top": Color(0.18, 0.58, 0.92),
		"sky_horizon": Color(0.76, 0.90, 0.96),
		"building_height_range": Vector2(5.0, 14.0),
		"spawn_pos": Vector3(-180.0, 1.5, 10.0),
		"district_traffic": 1.20
	},
	"industrial_port": {
		"display_name": "Industrial Port, Docks & Rail Yard",
		"ground_color": Color(0.32, 0.31, 0.30),
		"accent_color": Color(0.82, 0.44, 0.18),
		"sky_top": Color(0.36, 0.44, 0.52),
		"sky_horizon": Color(0.68, 0.70, 0.72),
		"building_height_range": Vector2(8.0, 18.0),
		"spawn_pos": Vector3(-180.0, 1.5, 180.0),
		"district_traffic": 0.95
	},
	"desert_highway": {
		"display_name": "Desert Highway & Badlands",
		"ground_color": Color(0.76, 0.52, 0.34),
		"accent_color": Color(0.88, 0.62, 0.22),
		"sky_top": Color(0.30, 0.56, 0.86),
		"sky_horizon": Color(0.94, 0.80, 0.60),
		"building_height_range": Vector2(4.0, 9.0),
		"spawn_pos": Vector3(180.0, 1.5, 180.0),
		"district_traffic": 0.85
	},
	"pine_mountains": {
		"display_name": "Pine Forest & Alpine Mountains",
		"ground_color": Color(0.24, 0.36, 0.22),
		"accent_color": Color(0.16, 0.42, 0.24),
		"sky_top": Color(0.22, 0.46, 0.74),
		"sky_horizon": Color(0.76, 0.86, 0.90),
		"building_height_range": Vector2(6.0, 14.0),
		"spawn_pos": Vector3(0.0, 1.5, -180.0),
		"district_traffic": 0.75
	},
	"old_town": {
		"display_name": "Old Town Brick Quarter",
		"ground_color": Color(0.45, 0.40, 0.36),
		"accent_color": Color(0.68, 0.30, 0.22),
		"sky_top": Color(0.30, 0.50, 0.78),
		"sky_horizon": Color(0.86, 0.78, 0.68),
		"building_height_range": Vector2(8.0, 16.0),
		"spawn_pos": Vector3(180.0, 1.5, -180.0),
		"district_traffic": 1.15
	},
	"underground": {
		"display_name": "Subterranean Vaults & Sewers",
		"ground_color": Color(0.16, 0.18, 0.17),
		"accent_color": Color(0.28, 0.76, 0.48),
		"sky_top": Color(0.04, 0.06, 0.06),
		"sky_horizon": Color(0.10, 0.14, 0.13),
		"building_height_range": Vector2(6.0, 10.0),
		"spawn_pos": Vector3(-180.0, 1.5, -180.0),
		"district_traffic": 0.70
	}
}

static func get_biome_for_chunk(cx: int, cz: int) -> String:
	# Deterministic spatial layout putting all 8 biomes seamlessly around Downtown (0,0)
	if cz <= -2:
		if cx <= -2:
			return "underground"
		if cx >= 2:
			return "old_town"
		return "pine_mountains"
	if cz >= 2:
		if cx <= -1:
			return "industrial_port"
		return "desert_highway"
	if cx <= -2:
		return "coastal"
	if cx >= 2:
		return "neon_strip"
	return "downtown"
