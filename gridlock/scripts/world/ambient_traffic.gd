class_name AmbientTraffic
extends Node3D

## Spawns and animates sleek illuminated transport pods gliding along Sector 01 transit loops.

var _pods: Array[Dictionary] = []
var _pod_scene: PackedScene


func _ready() -> void:
	_pod_scene = load("res://assets/models/transport_pod.glb") as PackedScene
	if _pod_scene == null:
		return

	# Inner orbital ring loop (elevated transit lane around Central Command)
	for i in range(4):
		_spawn_ring_pod(12.6, 1.15, float(i) * TAU * 0.25, 0.22, 1.0)

	# Outer high-altitude cavern freight loop
	for i in range(4):
		_spawn_ring_pod(21.5, 4.6, float(i) * TAU * 0.25 + 0.4, -0.14, 1.25)

	# Radial bridge shuttles (N-S and E-W)
	_spawn_shuttle_pod(Vector3(1.1, 0.62, -17.5), Vector3(1.1, 0.62, 17.5), 0.16, 0.0)
	_spawn_shuttle_pod(Vector3(-1.1, 0.62, 17.5), Vector3(-1.1, 0.62, -17.5), 0.16, 0.5)
	_spawn_shuttle_pod(Vector3(-17.5, 0.62, 1.1), Vector3(17.5, 0.62, 1.1), 0.15, 0.25)
	_spawn_shuttle_pod(Vector3(17.5, 0.62, -1.1), Vector3(-17.5, 0.62, -1.1), 0.15, 0.75)


func _spawn_ring_pod(radius: float, y_pos: float, phase: float, ang_speed: float, scale_factor: float) -> void:
	var inst := _pod_scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * scale_factor
	add_child(inst)
	_pods.append({
		"node": inst,
		"mode": "ring",
		"radius": radius,
		"y": y_pos,
		"angle": phase,
		"speed": ang_speed,
	})


func _spawn_shuttle_pod(a: Vector3, b: Vector3, speed: float, phase: float) -> void:
	var inst := _pod_scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * 0.92
	add_child(inst)
	_pods.append({
		"node": inst,
		"mode": "line",
		"a": a,
		"b": b,
		"t": phase,
		"speed": speed,
	})


func _process(delta: float) -> void:
	var sim_mult := 1.0 if GameState.sim.sim_speed > 0 else 0.15
	var dt := delta * sim_mult
	for p in _pods:
		var node: Node3D = p["node"]
		if p["mode"] == "ring":
			p["angle"] = float(p["angle"]) + float(p["speed"]) * dt
			var a: float = p["angle"]
			var r: float = p["radius"]
			var pos := Vector3(cos(a) * r, float(p["y"]) + sin(a * 3.0) * 0.12, sin(a) * r)
			var next_a := a + (0.05 if float(p["speed"]) >= 0.0 else -0.05)
			var next_pos := Vector3(cos(next_a) * r, float(p["y"]), sin(next_a) * r)
			node.position = pos
			node.look_at(next_pos, Vector3.UP)
		else:
			p["t"] = fmod(float(p["t"]) + float(p["speed"]) * dt, 1.0)
			var t: float = p["t"]
			var a_v: Vector3 = p["a"]
			var b_v: Vector3 = p["b"]
			var pos := a_v.lerp(b_v, t)
			node.position = pos
			node.look_at(b_v, Vector3.UP)
