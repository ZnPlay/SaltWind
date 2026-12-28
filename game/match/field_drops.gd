class_name FieldDrops
extends RefCounted

# These are snapshots of an eliminated life, never references to a bot's
# inventory. A respawn cannot refill a pile. Only the local player scavenges.
const SWAP_TICKS := 3 * Tuning.HZ
const AMMO_TICKS := 5 * Tuning.HZ
const REACH := 2.05
const KEEP_TICKS := 60 * Tuning.HZ
const LIMIT := 24

class Drop:
	var point: Vector3
	var expires: int
	var primary: Weapons.Kind
	var loaded: int
	var spare: int
	var pistol_rounds: int
	var model: MeshInstance3D
	var orientation: Basis

	func show_gun() -> void:
		if not model:
			return
		model.mesh = load("res://assets/kit/carried_%d.res" % primary)
		var box := model.mesh.get_aabb()
		var center := box.get_center()
		center.x = box.position.x - 0.008
		model.global_transform = Transform3D(orientation, point - orientation * center)

var piles: Array[Drop] = []
var target: Drop
var progress := 0
var duration := 0
var kind := Weapons.Kind.RIFLE
var available := 0
var receipt := ""
var receipt_ticks := 0
var _released := true


func leave(actor: SaltActor, now: int, render: bool) -> void:
	var from := actor.global_position + Vector3.UP * 0.35
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.5, Tuning.WORLD)
	var floor_hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.68:
		return
	var gear := actor.weapon
	var drop := Drop.new()
	drop.point = floor_hit.position
	drop.primary = gear.primary
	drop.loaded = gear.magazines[gear.primary]
	drop.spare = gear.reserves[gear.primary]
	drop.pistol_rounds = gear.magazines[Weapons.Kind.PISTOL] + gear.reserves[Weapons.Kind.PISTOL]
	drop.expires = now + KEEP_TICKS
	if piles.size() >= LIMIT:
		_discard(1 if piles[0] == target and progress > 0 else 0)
	piles.append(drop)
	if render:
		drop.model = MeshInstance3D.new()
		drop.model.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		drop.model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drop.model.visibility_range_end = 28.0
		drop.model.visibility_range_end_margin = 2.0
		drop.model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		actor.get_parent().add_child(drop.model)
		drop.orientation = Basis(Quaternion(Vector3.UP, floor_hit.normal)) \
			* Basis(Vector3.UP, actor.yaw + 0.58) * Basis(Vector3.BACK, PI * 0.5)
		drop.show_gun()


func _discard(index: int) -> void:
	var drop := piles[index]
	if target == drop:
		cancel()
	if drop.model:
		drop.model.queue_free()
	piles.remove_at(index)


func cancel() -> void:
	progress = 0
	target = null
	receipt_ticks = 0


func clear() -> void:
	cancel()
	_released = true
	while not piles.is_empty():
		_discard(piles.size() - 1)


func _visible(actor: SaltActor, drop: Drop) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(actor.eye(), drop.point + Vector3.UP * 0.08, Tuning.WORLD)
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _nearest(actor: SaltActor) -> Drop:
	var result: Drop
	var best := INF
	var forward := Vector3(-sin(actor.yaw), 0.0, -cos(actor.yaw))
	for drop in piles:
		var offset := drop.point - actor.global_position
		var distance := offset.length_squared()
		if distance > REACH * REACH or absf(offset.y) > 1.0:
			continue
		var in_front := forward.dot(offset)
		if in_front < -0.52:
			continue
		# Look toward either weapon to disambiguate overlapping piles.
		var score := distance - in_front * 1.35
		if score < best and _visible(actor, drop):
			result = drop
			best = score
	return result


# World time advances even if the player is spectating. A held key must
# not transfer the interrupted pickup to another weapon under the player.
func expire(now: int) -> void:
	for i in range(piles.size() - 1, -1, -1):
		if now >= piles[i].expires:
			if target == piles[i] and progress > 0:
				_released = false
			_discard(i)


# Advance after simultaneous damage so a lethal hit on the final tick cancels.
func advance(actor: SaltActor, cmd: ActorCommand, now: int) -> bool:
	receipt_ticks = maxi(0, receipt_ticks - 1)
	if not cmd.loot:
		_released = true
	var gear := actor.weapon
	if actor.hp <= 0 or not actor.is_on_floor() or gear.busy() or cmd.slot >= 0 or cmd.fire or cmd.trigger \
			or cmd.interact or cmd.jump or cmd.reload_weapon or cmd.focus or actor.sprinting:
		target = null
		progress = 0
		return false
	if progress > 0:
		# Do not move progress to a new death or through a newly occluding wall.
		var offset := target.point - actor.global_position
		if offset.length_squared() > REACH * REACH or absf(offset.y) > 1.0 or not _visible(actor, target):
			cancel()
			return false
	else:
		target = _nearest(actor)
	if not target:
		return false
	kind = Weapons.Kind.PISTOL if gear.kind == Weapons.Kind.PISTOL else target.primary
	var swap := kind != Weapons.Kind.PISTOL and kind != gear.primary
	duration = SWAP_TICKS if swap else AMMO_TICKS
	var total := target.pistol_rounds if kind == Weapons.Kind.PISTOL else target.loaded + target.spare
	available = mini(total, Weapons.RESERVE[kind] - gear.reserves[kind])
	if not cmd.loot or not _released or not cmd.move.is_zero_approx() or (not swap and available <= 0):
		progress = 0
		return false
	receipt_ticks = 0
	progress += 1
	if progress < duration:
		return false
	if swap:
		var old := gear.primary
		var loaded := gear.magazines[old]
		var spare := gear.reserves[old]
		gear.equip_drop(kind, target.loaded, target.spare)
		target.primary = old
		target.loaded = loaded
		target.spare = spare
		target.expires = now + KEEP_TICKS
		target.show_gun()
		receipt = "已換上 %s    %d / %d" % [Weapons.CODES[kind], gear.ammo, gear.reserve]
	else:
		gear.reserves[kind] += available
		if kind == Weapons.Kind.PISTOL:
			target.pistol_rounds -= available
		else:
			var spare := mini(available, target.spare)
			target.spare -= spare
			target.loaded -= available - spare
		receipt = "%s  備彈  +%d" % [Weapons.CODES[kind], available]
	_released = false
	progress = 0
	target = null
	receipt_ticks = Tuning.HZ + 12
	return true
