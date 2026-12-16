class_name Tuning
extends RefCounted

# Distances are metres. All game time is integer ticks at 60 Hz.
const HZ := 60
const TDM := 0
const DEMOLITION := 1
const MODES := ["團隊死鬥", "爆破模式"]
const ROUND_TICKS := 105 * HZ
const ACTIVE_TICKS := 35 * HZ
const ACTIVATE := 3 * HZ
const DISARM := 5 * HZ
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
const WALK_SPEED := 3.0
const LOW_SPEED := 2.0
const JUMP := 5.9
const GRAVITY := 18.0
const FOV := 75.0
const ADS_FOV := 48.0
const ADS_IN := 0.16
const ADS_OUT := 0.13
const PITCH_LIMIT := 1.52
const HP := 100
const CAPACITY := 20
const PULSE_VALUE := 25
const INTERVAL := ceili(0.18 * HZ)
const CHARGE := ceili(1.5 * HZ)
const READY_TICKS := 3 * HZ
const GAME_TICKS := 8 * 60 * HZ
const SCORE_LIMIT := 50
const RESPAWN := 3 * HZ
const PROTECTION := ceili(1.5 * HZ)
const MAP_LIMIT := 160.0
const WORLD := 1
const BODY := 2

# Physical movement, vision cone and turn rate are shared by every level.
# Millisecond ranges are rounded up once by BotBrain.
const THINK_EVERY := 6
const MEDIUM := 1
const LEVELS := ["簡單", "中等", "困難", "專家"]
const RESPONSE_MS := [Vector2i(550, 750), Vector2i(350, 500), Vector2i(230, 320), Vector2i(150, 210)]
const MEMORY_TICKS := [HZ, 2 * HZ, 3 * HZ, 4 * HZ]
const ERROR_DEGREES := [6.0, 4.0, 2.5, 1.5]
const VIEW_COS := cos(deg_to_rad(59.0))
const TURN_PER_TICK := deg_to_rad(270.0) / HZ
const HEARING := 23.0
const REPATH_TICKS := 2 * HZ

const NAMES := [
	["白鷺", "流雲", "青石", "海岬", "曙光"],
	["赤砂", "琥珀", "夕照", "風鈴", "山棗"]
]
