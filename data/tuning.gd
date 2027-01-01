class_name Tuning
extends RefCounted

# Distances are metres. All game time is integer ticks at 60 Hz.
const HZ := 60
const TDM := 0
const DEMOLITION := 1
const HOSTAGE := 2
const MODES := ["團隊死鬥", "爆破模式", "人質救援"]
const SECURE := 2 * HZ
const RESCUE_RADIUS := 1.65
const HOSTAGE_CLEARANCE := 40.0
const HOSTAGE_SECONDS := 5 * 60
const HOSTAGE_TICKS := HOSTAGE_SECONDS * HZ
const EXTRACTION_RADIUS := 4.0
const CARRY_SCALE := 0.5
const ROUND_SECONDS := 3 * 60
const ACTIVE_SECONDS := 60
const ROUND_TICKS := ROUND_SECONDS * HZ
const ACTIVE_TICKS := ACTIVE_SECONDS * HZ
const ACTIVATE := 3 * HZ
const DISARM := 5 * HZ
const PLANT_RADIUS := 6.0
const DISARM_RADIUS := 1.6
const ROUND_BREAK := 4 * HZ
const ROUND_LIMIT := 5
const CT := 0
const T := 1
const TEAM_NAMES := ["反恐方", "恐怖方"]
const TEAM_CODES := ["CT", "T"]
const RADIUS := 0.4
const STAND := 1.8
const CROUCH := 1.18
const EYE := 1.6
const LOW_EYE := 1.0
const SPEED := 5.5
const SPRINT_SPEED := 7.35
const WALK_SPEED := 3.0
const BOT_ACCELERATION := 48.0
const BOT_BRAKING := 72.0
const LOW_SPEED := 2.0
const JUMP := 5.9
const GRAVITY := 18.0
const FOV := 75.0
const ADS_OUT := 0.13
const PITCH_LIMIT := 1.52
const HP := 100
const READY_TICKS := 3 * HZ
const GAME_TICKS := 8 * 60 * HZ
const SCORE_LIMIT := 50
const RESPAWN := 3 * HZ
const PROTECTION := ceili(1.5 * HZ)
const MAP_LIMIT := 160.0
const WORLD := 1
const BODY := 2
const HIT := 4
const HOSTAGE_HIT := 8

# Physical movement, vision cone and turn rate are shared by every level.
# Millisecond ranges are rounded up once by BotBrain.
const THINK_EVERY := 6
const MEDIUM := 1
const HARD := 2
const EXPERT := 3
const AUTHORITY := 4
const LEVELS := ["簡單", "中等", "困難", "專家", "權威"]
const RESPONSE_MS := [Vector2i(550, 750), Vector2i(350, 500), Vector2i(230, 320),
	Vector2i(150, 210), Vector2i(90, 130)]
const MEMORY_TICKS := [HZ, 2 * HZ, 3 * HZ, 4 * HZ, 5 * HZ]
const ERROR_DEGREES := [3.42, 1.95, 1.46, 0.96, 0.32]
const RECOIL_CONTROL := [0.40, 0.73, 0.86, 0.94, 1.00]
const HEAD_CHANCE := [0.0, 0.0, 0.16, 0.32, 0.70]
const LEAD := [0.0, 0.0, 0.68, 0.90, 1.0]
const BURST_REST := [0, 0, 9, 6, 4]
# A skill fraction of the audible radius. No level can hear beyond it.
const SOUND_RANGE := [0.52, 0.68, 0.80, 0.90, 1.0]
const SOUND_GRID := [3.0, 2.0, 1.5, 0.85, 0.35]
const REPORT_TICKS := [0, 0, 42, 30, 18]
const VIEW_COS := cos(deg_to_rad(59.0))
const TURN_PER_TICK := deg_to_rad(270.0) / HZ
const HEARING := 23.0
const REPATH_TICKS := 2 * HZ

const NAMES := [
	["白鷺", "流雲", "青石", "海岬", "曙光"],
	["赤砂", "琥珀", "夕照", "風鈴", "山棗"]
]
