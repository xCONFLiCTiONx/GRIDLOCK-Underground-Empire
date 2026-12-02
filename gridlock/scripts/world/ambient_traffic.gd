class_name AmbientTraffic
extends Node3D

## GRIDLOCK 2.0 — Animated industrial freight shuttles cruising megacity transit lanes.

var _pods: Array[Dictionary] = []
var _pod_scene: PackedScene


func _ready() -> void:
	_pod_scene = load("res://assets/models/transport_shuttle.glb") as PackedScene
	if _pod_scene == null:
		return

	for i in range(5):
		_spawn_ring_pod(13.2, 1.45, float(i) * TAU / 5.0, 0.24, 1.0)
	for i in range(5):
		_spawn_ring_pod(22.5, 5.2, float(i) * TAU / 5.0 + 0.35, -0.15, 1.3)

	_spawn_shuttle_pod(Vector3(1.2, 0.72, -18.5), Vector3(1.2, 0.72, 18.5), 0.16, 0.0)
	_spawn_shuttle_pod(Vector3(-1.2, 0.72, 18.5), Vector3(-1.2, 0.72, -18.5), 0.16, 0.5)
	_spawn_shuttle_pod(Vector3(-18.5, 0.72, 1.2), Vector3(18.5, 0.72, 1.2), 0.15, 0.25)
	_spawn_shuttle_pod(Vector3(18.5, 0.72, -1.2), Vector3(-18.5, 0.72, -1.2), 0.15, 0.75)


func _spawn_ring_pod(radius: float, y_pos: float, phase: float, ang_speed: float, scale_factor: float) -> void:
	var inst := _pod_scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * scale_factor
	add_child(inst)
	_pods.append({"node": inst, "mode": "ring", "radius": radius, "y": y_pos, "angle": phase, "speed": ang_speed})


func _spawn_shuttle_pod(a: Vector3, b: Vector3, speed: float, phase: float) -> void:
	var inst := _pod_scene.instantiate() as Node3D
	inst.scale = Vector3.ONE * 0.95
	add_child(inst)
	_pods.append({"node": inst, "mode": "line", "a": a, "b": b, "t": phase, "speed": speed})


func _process(delta: float) -> void:
	var sim_mult := 1.0 if GameState.sim.sim_speed > 0 else 0.15
	var dt := delta * sim_mult
	for p in _pods:
		var node: Node3D = p["node"]
		if p["mode"] == "ring":
			p["angle"] = float(p["angle"]) + float(p["speed"]) * dt
			var a: float = p["angle"]
			var r: float = p["radius"]
			var pos := Vector3(cos(a) * r, float(p["y"]) + sin(a * 3.0) * 0.15, sin(a) * r)
			var next_a := a + (0.05 if float(p["speed"]) >= 0.0 else -0.05)
			node.position = pos
			node.look_at(Vector3(cos(next_a) * r, float(p["y"]), sin(next_a) * r), Vector3.UP)
		else:
			p["t"] = fmod(float(p["t"]) + float(p["speed"]) * dt, 1.0)
			var pos := (p["a"] as Vector3).lerp(p["b"] as Vector3, float(p["t"]))
			node.position = pos
			node.look_at(p["b"] as Vector3, Vector3.UP)
