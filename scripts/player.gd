extends CharacterBody3D
## First-person explorer. WASD + mouse, Shift run, Space jump, E interact, V fly mode.

const WALK := 2.4
const RUN := 5.0
const FLY := 7.0
const JUMP := 3.4
const GRAVITY := 9.8

var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var sens := 0.0022
var fly := false
var frozen := false
var focus: Node = null
var _bob := 0.0
var _shape: CollisionShape3D
var _step_i := 0
var _airborne := false
var _fall_speed := 0.0
## Called with (position, running) on each footfall and (position, -1) when landing.
var on_step: Callable


func _ready() -> void:
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.22
	cap.height = 1.6
	_shape.shape = cap
	_shape.position.y = 0.8
	add_child(_shape)
	cam = Camera3D.new()
	cam.position.y = 1.52
	cam.fov = 70.0
	cam.near = 0.04
	cam.far = 2400.0
	add_child(cam)
	cam.current = true
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	safe_margin = 0.02


func set_pose(pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	global_position = pos
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	rotation.y = yaw
	cam.rotation.x = pitch
	velocity = Vector3.ZERO


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := e as InputEventMouseMotion
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - mm.relative.y * sens, -1.52, 1.52)
		rotation.y = yaw
		cam.rotation.x = pitch
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e.is_action_pressed("interact"):
		if focus and focus.has_method("interact"):
			focus.interact()
	elif e.is_action_pressed("toggle_fly"):
		fly = not fly
		_shape.disabled = fly
		velocity = Vector3.ZERO


func _physics_process(dt: float) -> void:
	if frozen:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var running := Input.is_action_pressed("run")
	if fly:
		var basis := cam.global_transform.basis
		var dir := basis * Vector3(input.x, 0, input.y)
		if Input.is_action_pressed("jump"):
			dir.y += 1.0
		if Input.is_action_pressed("crouch"):
			dir.y -= 1.0
		velocity = dir.normalized() * FLY * (2.5 if running else 1.0) if dir.length() > 0.01 else Vector3.ZERO
		global_position += velocity * dt
	else:
		var dir2 := (transform.basis * Vector3(input.x, 0, input.y))
		dir2.y = 0
		dir2 = dir2.normalized()
		var sp := RUN if running else WALK
		if not is_on_floor():
			velocity.y -= GRAVITY * dt
		elif Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
		var accel := 12.0 if is_on_floor() else 3.0
		velocity.x = lerpf(velocity.x, dir2.x * sp, clampf(accel * dt, 0, 1))
		velocity.z = lerpf(velocity.z, dir2.z * sp, clampf(accel * dt, 0, 1))
		if is_on_floor() and dir2.length() > 0.1:
			_step_up(Vector3(velocity.x, 0, velocity.z) * dt, dir2)
		move_and_slide()
		# gentle head bob
		var hs := Vector2(velocity.x, velocity.z).length()
		if is_on_floor() and hs > 0.3:
			_bob += dt * hs * 2.6
		if on_step.is_valid():
			var idx := int(_bob / PI)
			if idx != _step_i:
				_step_i = idx
				if is_on_floor() and hs > 0.5:
					on_step.call(global_position, running)
			if is_on_floor():
				if _airborne and _fall_speed > 2.0:
					on_step.call(global_position, -1)
				_airborne = false
			else:
				_airborne = true
				_fall_speed = -velocity.y
		cam.position.y = lerpf(cam.position.y, 1.52 + sin(_bob) * 0.025 * clampf(hs / RUN, 0, 1), 0.3)
		if global_position.y < -5.0:
			global_position = Vector3(0.5, 1.0, 16.0)
			velocity = Vector3.ZERO
	_update_focus()


const STEP_H := 0.33


## Climb door steps / thresholds / kerbs up to STEP_H high instead of getting stuck on them.
func _step_up(motion: Vector3, dir: Vector3) -> void:
	var probe := dir.normalized() * maxf(motion.length(), 0.08)
	var xf := global_transform
	if not test_move(xf, probe):
		return
	var up := Vector3(0, STEP_H, 0)
	if test_move(xf, up):
		return
	var raised := xf.translated(up)
	if test_move(raised, probe):
		return
	var moved := raised.translated(probe)
	var col := KinematicCollision3D.new()
	if test_move(moved, Vector3(0, -STEP_H - 0.05, 0), col):
		if col.get_normal().y > 0.7:
			var landing := moved.origin + col.get_travel()
			if landing.y - global_position.y > 0.02:
				global_position = landing


func _update_focus() -> void:
	focus = null
	var space := get_world_3d().direct_space_state
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 2.4
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var n: Node = hit.collider
	while n and not n.has_method("interact"):
		n = n.get_parent()
	focus = n
