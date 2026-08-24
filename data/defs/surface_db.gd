class_name SurfaceDB
extends RefCounted

const SURFACES := {
	"road": {"name": "Standard Road", "grip": 1.0, "accel": 1.0, "top_speed": 1.0, "steer": 1.0, "drift": 1.0, "relief": "", "particle": "", "wheel_sound": "roll_road", "ai_factor": 1.0},
	"hi_grip": {"name": "High-Grip Tarmac", "grip": 1.25, "accel": 1.05, "top_speed": 1.02, "steer": 1.1, "drift": 0.85, "relief": "", "particle": "", "wheel_sound": "roll_grip", "ai_factor": 1.02},
	"dirt": {"name": "Dirt Lane", "grip": 0.82, "accel": 0.9, "top_speed": 0.88, "steer": 0.95, "drift": 1.1, "relief": "sand", "particle": "dust", "wheel_sound": "roll_dirt", "ai_factor": 0.9},
	"sand": {"name": "Sand", "grip": 0.72, "accel": 0.78, "top_speed": 0.76, "steer": 0.9, "drift": 1.15, "relief": "sand", "particle": "dust", "wheel_sound": "roll_sand", "ai_factor": 0.85},
	"mud": {"name": "Mud", "grip": 0.68, "accel": 0.72, "top_speed": 0.72, "steer": 0.85, "drift": 1.2, "relief": "", "particle": "mud", "wheel_sound": "roll_mud", "ai_factor": 0.82},
	"ice": {"name": "Ice", "grip": 0.42, "accel": 0.85, "top_speed": 0.92, "steer": 0.55, "drift": 1.6, "relief": "ice", "particle": "snow", "wheel_sound": "roll_ice", "ai_factor": 0.75},
	"snow": {"name": "Snow", "grip": 0.62, "accel": 0.8, "top_speed": 0.82, "steer": 0.8, "drift": 1.3, "relief": "ice", "particle": "snow", "wheel_sound": "roll_snow", "ai_factor": 0.85},
	"metal": {"name": "Metal Deck", "grip": 0.95, "accel": 1.0, "top_speed": 1.03, "steer": 1.05, "drift": 1.05, "relief": "metal", "particle": "", "wheel_sound": "roll_metal", "ai_factor": 1.0},
	"shallow_water": {"name": "Shallow Water", "grip": 0.85, "accel": 0.88, "top_speed": 0.86, "steer": 0.95, "drift": 1.1, "relief": "", "particle": "splash", "wheel_sound": "roll_water", "ai_factor": 0.9, "skim_ok": true},
	"boost_surface": {"name": "Boost Strip", "grip": 1.0, "accel": 1.2, "top_speed": 1.08, "steer": 1.0, "drift": 1.0, "relief": "", "particle": "boost_lines", "wheel_sound": "roll_road", "ai_factor": 1.05, "auto_boost": 1.2},
	"magnetic_wall": {"name": "Magnetic Wall", "grip": 1.1, "accel": 0.95, "top_speed": 0.96, "steer": 1.0, "drift": 1.0, "relief": "metal", "particle": "sparks_blue", "wheel_sound": "roll_metal", "ai_factor": 0.95, "wall_drive": true},
	"rail": {"name": "Grind Rail", "grip": 1.0, "accel": 1.0, "top_speed": 1.04, "steer": 0.4, "drift": 0.0, "relief": "", "particle": "sparks", "wheel_sound": "rail_grind", "ai_factor": 1.0, "is_rail": true},
	"hazard": {"name": "Hazard Zone", "grip": 0.9, "accel": 0.6, "top_speed": 0.7, "steer": 0.9, "drift": 1.0, "relief": "", "particle": "danger", "wheel_sound": "roll_road", "ai_factor": 0.6, "damages": true},
	"oob": {"name": "Out of Bounds", "grip": 0.5, "accel": 0.5, "top_speed": 0.5, "steer": 0.7, "drift": 1.0, "relief": "", "particle": "", "wheel_sound": "roll_road", "ai_factor": 0.5, "triggers_recovery": true}
}

const WEATHER := {
	"clear": {"name": "Clear", "grip_mult": 1.0, "fog": 0.0005, "sky_day": [0.47, 0.71, 0.93], "sky_night": [0.03, 0.05, 0.11], "ambient": "amb_birds", "particles": ""},
	"cloudy": {"name": "Cloudy", "grip_mult": 0.99, "fog": 0.001, "sky_day": [0.62, 0.66, 0.72], "sky_night": [0.06, 0.07, 0.1], "ambient": "amb_wind", "particles": ""},
	"rain": {"name": "Rain", "grip_mult": 0.88, "fog": 0.002, "sky_day": [0.42, 0.48, 0.56], "sky_night": [0.04, 0.05, 0.09], "ambient": "amb_rain", "particles": "rain"},
	"snow": {"name": "Snowfall", "grip_mult": 0.85, "fog": 0.0025, "sky_day": [0.78, 0.82, 0.88], "sky_night": [0.1, 0.12, 0.18], "ambient": "amb_wind", "particles": "snow"},
	"sand_gust": {"name": "Sand Gust", "grip_mult": 0.94, "fog": 0.003, "sky_day": [0.85, 0.72, 0.5], "sky_night": [0.14, 0.1, 0.08], "ambient": "amb_wind", "particles": "sand"},
	"storm": {"name": "Storm", "grip_mult": 0.84, "fog": 0.0025, "sky_day": [0.3, 0.33, 0.4], "sky_night": [0.03, 0.035, 0.06], "ambient": "amb_storm", "particles": "rain"},
	"polar_night": {"name": "Polar Night", "grip_mult": 0.97, "fog": 0.0015, "sky_day": [0.05, 0.07, 0.13], "sky_night": [0.02, 0.03, 0.08], "ambient": "amb_wind", "particles": "snow_light"},
	"orbital_exterior": {"name": "Orbital Exterior", "grip_mult": 1.0, "fog": 0.0, "sky_day": [0.01, 0.01, 0.03], "sky_night": [0.005, 0.005, 0.02], "ambient": "amb_space", "particles": ""}
}

const TIMES := {
	"dawn": {"sun_angle": 12.0, "energy": 0.8, "color": [1.0, 0.75, 0.6]},
	"day": {"sun_angle": 55.0, "energy": 1.15, "color": [1.0, 0.97, 0.92]},
	"sunset": {"sun_angle": 165.0, "energy": 0.75, "color": [1.0, 0.6, 0.45]},
	"night": {"sun_angle": -30.0, "energy": 0.28, "color": [0.65, 0.72, 1.0]}
}

static func get_surface(id: String) -> Dictionary:
	return SURFACES.get(id, SURFACES["road"])

static func get_weather(id: String) -> Dictionary:
	return WEATHER.get(id, WEATHER["clear"])
