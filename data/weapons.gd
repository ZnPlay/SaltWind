class_name Weapons
extends RefCounted

# Original game values. Columns follow the Kind enum. Durations use 60 Hz ticks.
enum Kind { RIFLE, SNIPER, PISTOL, KNIFE }
enum Slot { PRIMARY, SIDEARM, BLADE }

const NAMES := ["步槍", "狙擊槍", "手槍", "小刀"]
const CODES := ["AR-30", "SR-5", "P-12", "K-1"]
const CAPACITY := [30, 5, 12, 0]
const RESERVE := [90, 15, 48, 0]
const DAMAGE := [25, 100, 34, 55]
const HEAD_DAMAGE := [100, 200, 68, 55]
const INTERVAL := [8, 78, 14, 32]
const RELOAD := [114, 150, 87, 0]
const DRAW := [20, 24, 14, 11]
# Rectilinear projection. Magnification is the ratio of half-angle tangents.
const SCOPE_ENTER := 0.85
const SCOPE_ZOOM := 10.0
const SCOPE_FOV := rad_to_deg(2.0 * atan(tan(deg_to_rad(Tuning.FOV) * 0.5) / SCOPE_ZOOM))
const FOV := [48.0, SCOPE_FOV, 56.0, Tuning.FOV]
const MOVE_SCALE := [1.0, 0.85, 1.08, 1.15]
# The hand returns before the next shot, leaving enough time to raise the optic.
const BOLT_LIFT := 14
const BOLT_CLOSE := 34
const BOLT_END := 57
const RAISE_TIME := [0.16, 0.28, 0.14, 0.0]
const HIP_CONE := [1.65, 4.8, 1.30, 0.0]
const ADS_CONE := [0.10, 0.016, 0.23, 0.0]
const MOVING_CONE := [1.6, 3.7, 1.1, 0.0]
# Shared by the firing angle and the first- and third-person kick animations.
const RISE_SCALE := [1.875, 1.8, 1.6875, 0.0]
const LATERAL_SCALE := 1.0
const KICK := [0.69, 2.25, 0.96, 0.0]
const KICK_HOLD := 4
const SETTLE_TICKS := 6
const REACH := 1.85
const SLASH_CONTACT := 8
const SLOT_KEYS := ["primary", "sidearm", "blade"]
