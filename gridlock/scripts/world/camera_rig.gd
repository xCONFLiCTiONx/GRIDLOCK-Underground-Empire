class_name CameraRig
extends Node3D

## Smooth damped isometric/three-quarter orbital camera for Android touch & desktop testing.
## Supports 1-finger pan, 2-finger pinch zoom & twist rotate, tap raycast picking, and recenter.

signal pad_tapped(pad_id: String)

@export var min_zoom: float = 16.0
@export var max_zoom: float = 44.0
@export var default_zoom: float = 29.0
@export var default_yaw_deg: float = 38.0
@export var default_pitch_deg: float = -34.0
@export var pan_limit: float = 19.0
@export var damping: float = 8.5

var camera: Camera3D
var _target_pos: Vector3 = Vector3(0.0, 1.4, 0.0)
var _target_yaw: float = 0.0
var _target_pitch: float = 0.0
var _target_zoom: float = 29.0

var _current_yaw: float = 0.0
var _current_pitch: float = 0.0
var _current_zoom: float = 29.0

# Multi-touch tracking
var _touches: Dictionary = {}
var _touch_start_pos: Vector2 = Vector2.ZERO
var _touch_moved: bool = false
var _prev_pinch_dist: float = 0.0
var _prev_pinch_angle: float = 0.0
var _rmb_dragging: bool = false


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 42.0
	camera.near = 0.5
	camera.far = 260.0
	add_child(camera)

	recenter(true)


func recenter(instant: bool = false) -> void:
	_target_pos = Vector3(0.0, 1.4, 0.0)
	_target_yaw = deg_to_rad(default_yaw_deg)
	_target_pitch = deg_to_rad(default_pitch_deg)
	_target_zoom = default_zoom
	if instant:
		global_position = _target_pos
		_current_yaw = _target_yaw
		_current_pitch = _target_pitch
		_current_zoom = _target_zoom
		_apply_transform()


func _process(delta: float) -> void:
	var t := clampf(delta * damping, 0.0, 1.0)
	global_position = global_position.lerp(_target_pos, t)
	_current_yaw = lerp_angle(_current_yaw, _target_yaw, t)
	_current_pitch = lerpf(_current_pitch, _target_pitch, t)
	_current_zoom = lerpf(_current_zoom, _target_zoom, t)
	_apply_transform()


func _apply_transform() -> void:
	rotation = Vector3(_current_pitch, _current_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, _current_zoom)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_touch_start_pos = st.position
				_touch_moved = false
			elif _touches.size() == 2:
				_touch_moved = true
				_init_two_finger()
		else:
			if _touches.size() == 1 and not _touch_moved:
				if st.position.distance_to(_touch_start_pos) < 18.0:
					_pick_at_screen_pos(st.position)
			_touches.erase(st.index)
			if _touches.size() == 2:
				_init_two_finger()

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			if sd.position.distance_to(_touch_start_pos) > 10.0:
				_touch_moved = true
			_pan_by_screen_delta(sd.relative)
		elif _touches.size() == 2:
			_touch_moved = true
			_handle_two_finger()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_target_zoom = clampf(_target_zoom - 2.4, min_zoom, max_zoom)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_target_zoom = clampf(_target_zoom + 2.4, min_zoom, max_zoom)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_dragging = mb.pressed

	elif event is InputEventMouseMotion and _rmb_dragging:
		var mm := event as InputEventMouseMotion
		_target_yaw -= mm.relative.x * 0.0055
		_target_pitch = clampf(_target_pitch - mm.relative.y * 0.0035, deg_to_rad(-62.0), deg_to_rad(-20.0))


func _init_two_finger() -> void:
	var pts := _touches.values()
	if pts.size() < 2:
		return
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	_prev_pinch_dist = maxf(1.0, p0.distance_to(p1))
	_prev_pinch_angle = (p1 - p0).angle()


func _handle_two_finger() -> void:
	var pts := _touches.values()
	if pts.size() < 2:
		return
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	var dist := maxf(1.0, p0.distance_to(p1))
	var ratio := _prev_pinch_dist / dist
	_target_zoom = clampf(_target_zoom * ratio, min_zoom, max_zoom)
	_prev_pinch_dist = dist

	var angle := (p1 - p0).angle()
	var d_angle := wrapf(angle - _prev_pinch_angle, -PI, PI)
	_target_yaw -= d_angle * 0.85
	_prev_pinch_angle = angle


func _pan_by_screen_delta(rel: Vector2) -> void:
	var pan_speed := 0.0014 * _current_zoom
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := global_transform.basis.x
	right.y = 0.0
	right = right.normalized()

	_target_pos -= right * rel.x * pan_speed
	_target_pos += forward * rel.y * pan_speed
	_target_pos.x = clampf(_target_pos.x, -pan_limit, pan_limit)
	_target_pos.z = clampf(_target_pos.z, -pan_limit, pan_limit)


func _pick_at_screen_pos(screen_pos: Vector2) -> void:
	var from := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 200.0)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := space_state.intersect_ray(query)
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col is Node and col.has_meta("pad_id"):
			var pid: String = str(col.get_meta("pad_id"))
			pad_tapped.emit(pid)
			return
	# Tapped empty cavern space: deselect
	pad_tapped.emit("")
