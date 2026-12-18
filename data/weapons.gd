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
const FOV := [48.0, 18.0, 56.0, 75.0]
const RAISE_TIME := [0.16, 0.28, 0.14, 0.0]
const HIP_CONE := [2.20, 6.0, 1.75, 0.0]
const ADS_CONE := [0.10, 0.016, 0.23, 0.0]
const MOVING_CONE := [1.6, 3.7, 1.1, 0.0]
const KICK := [0.60, 1.96, 0.96, 0.0]
const KICK_HOLD := 4
const SETTLE_TICKS := 6
const REACH := 1.85
const SLASH_CONTACT := 8
const SLOT_KEYS := ["primary", "sidearm", "blade"]
