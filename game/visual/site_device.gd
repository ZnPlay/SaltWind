class_name SiteDevice
extends RefCounted

# Fictional sealed capsule on a field cradle. Keep the silhouette and
# high-contrast marking legible on Low. All fittings share one surface.
const STEEL := Color("404a4a")
const SEAL := Color("1c2323")
const PAINT := Color("a1a28a")
const BRASS := Color("e6ad39")
const INK := Color("1b1a16")
const HUB := Vector3(0, 0.217, 0)


static func casing(quality: int) -> ArrayMesh:
	var shell := MeshBatch.new()
	var sides: int = [12, 20, 32][quality]
	var axis := Basis(Vector3.BACK, -PI * 0.5)
	# The tapered nose and the silhouette of the tail read from either side.
	shell.column(HUB, 0.492, 0.149, 0.149, PAINT, sides, axis)
	shell.column(HUB + Vector3.LEFT * 0.29, 0.09, 0.124, 0.149, STEEL, sides, axis)
	shell.column(HUB + Vector3.LEFT * 0.365, 0.062, 0.067, 0.124, STEEL, sides, axis)
	shell.column(HUB + Vector3.LEFT * 0.406, 0.023, 0.026, 0.068, SEAL, sides, axis)
	shell.column(HUB + Vector3.RIGHT * 0.314, 0.14, 0.149, 0.083, STEEL, sides, axis)
	shell.column(HUB + Vector3.RIGHT * 0.39, 0.042, 0.088, 0.088, SEAL, sides, axis)
	for i in 4:
		var fin := Basis(Vector3.RIGHT, PI * (0.25 + i * 0.5))
		shell.box(HUB + fin.y * 0.14 + Vector3.RIGHT * 0.352, Vector3(0.115, 0.128, 0.014), PAINT, fin)
		shell.box(HUB + fin.y * 0.194 + Vector3.RIGHT * 0.352, Vector3(0.119, 0.021, 0.016), BRASS, fin)
	for signum: int in [-1, 1]:
		var strap := HUB + Vector3.RIGHT * signum * 0.198
		shell.column(strap, 0.055, 0.159, 0.159, SEAL, sides, axis)
		shell.column(strap, 0.027, 0.161, 0.161, BRASS, sides, axis)
		shell.box(Vector3(strap.x, 0.064, 0), Vector3(0.084, 0.098, 0.31), STEEL)
		shell.box(Vector3(0, 0.026, signum * 0.139), Vector3(0.584, 0.052, 0.059), SEAL)
		if quality > Preferences.Quality.LOW:
			shell.box(Vector3(0, 0.064, signum * 0.163), Vector3(0.394, 0.021, 0.018), PAINT)
			for i in 8:
				var ring := Basis(Vector3.RIGHT, TAU * i / 8.0)
				shell.box(strap + ring.y * 0.16, Vector3(0.035, 0.015, 0.021), STEEL, ring)
			for end: int in [-1, 1]:
				var clip := Vector3(strap.x, 0.103, 0.15 * end)
				shell.box(clip, Vector3(0.066, 0.089, 0.036), SEAL)
				shell.box(clip + Vector3.UP * 0.016, Vector3(0.045, 0.034, 0.042), PAINT)
	shell.box(HUB + Vector3(0.125, 0.146, 0), Vector3(0.069, 0.036, 0.178), SEAL)
	for angle: float in [-PI * 0.5, 0, PI * 0.5]:
		var facing := Basis(Vector3.RIGHT, angle)
		var center := HUB + facing.y * 0.154 + Vector3.LEFT * 0.03
		shell.box(center - facing.y * 0.017, Vector3(0.198, 0.038, 0.194), STEEL, facing)
		shell.face(center + facing.y * 0.004, facing.x * 0.094, -facing.z * 0.091, BRASS)
		_mark(shell, center + facing.y * 0.006, facing, 3 + 2 * quality)
		if quality == Preferences.Quality.HIGH:
			for i in 4:
				var pin := Vector3(-0.084 if i < 2 else 0.084, 0.006, -0.08 if i % 2 else 0.08)
				shell.column(center + facing * pin, 0.005, 0.004, 0.004, INK, 6, facing)
			for i in 7:
				var stripe := Vector3(-0.146, 0.149, (i - 3) * 0.012)
				shell.box(HUB + facing * stripe, Vector3(0.018, 0.005, 0.004), SEAL, facing)
	return shell.mesh()


static func _mark(shell: MeshBatch, p: Vector3, frame: Basis, segments: int) -> void:
	shell.column(p, 0.003, 0.013, 0.013, INK, 12, frame)
	for blade in 3:
		for i in segments:
			var angle := (2.0 * blade + float(i) / segments) * PI / 3.0
			var a := frame * Vector3.RIGHT.rotated(Vector3.UP, angle)
			var b := frame * Vector3.RIGHT.rotated(Vector3.UP, angle + PI / (3.0 * segments))
			shell.quad(p + a * 0.021, p + a * 0.077, p + b * 0.077, p + b * 0.021, INK)


static func lights(lamp: StandardMaterial3D) -> ArrayMesh:
	var bars := MeshBatch.new()
	for i in 5:
		bars.box(HUB + Vector3(0.125, 0.168, (i - 2) * 0.031), Vector3(0.043, 0.009, 0.019), Color.WHITE)
	for side: int in [-1, 1]:
		bars.box(HUB + Vector3(0.125, 0.0, side * 0.15), Vector3(0.031, 0.056, 0.012), Color.WHITE)
	return bars.mesh(lamp)
