extends CharacterBody3D
class_name PlayerCharacter

@onready var pause_state: bool = false

@onready var max_stamina: float = 100
@onready var stamina_recovery_time: float = 3

@onready var head: Node3D = %Head
@onready var camera_3d: Camera3D = %Camera3D
@onready var speed_label: Label = $HUD/Speed
@onready var stamina_bar: ProgressBar = $HUD/StaminaBar
@onready var hud: Control = $HUD
@onready var leftwall: RayCast3D = $leftwall
@onready var rightwall: RayCast3D = $rightwall


#Player state
enum PlayerStates {
	RUNNING,
	CROUCHING,
	JUMPING,
	WALL_RUNNING,
}
var player_state: PlayerStates:
	set = _on_state_change

#Gravity variables
const GRAVITY = 20
var grav_vec := Vector3.ZERO

#Running/walking variables
const RUN_SPEED := 15.0
const EARLY_ACCELERATION := 20
const LATE_ACCELERATION := 5
const DASH_VELOCITY := 1.4

#crouching/sliding variables
const CROUCH_SPEED := 3.0
const CROUCH_DECELERATION := 10
const SLIDE_SPEED := 100.0
const CROUCH_HEIGHT := Vector3(.4, .4, .4)
const STANDARD_HEIGHT := Vector3(1, 1, 1)

#jumping variables
const JUMP_VELOCITY := 7
var can_jump := true

#wall run variables
var wall := Vector3.ZERO
const WALL_RUN_GRAVITY_MULT := 2
@onready var wall_detection: ShapeCast3D = $walldetection


#Footstep audio variables
@onready var sfx_audio: AudioStreamPlayer3D = %SFX
@onready var collect_audio: AudioStreamPlayer3D = $CollectAudio
@onready var footsteps: Array = [
	preload("uid://bugofnsti1pwl"),
	preload("uid://bytri3skyoi7w"),
	preload("uid://bjbjo8yj1fg64"),
]
const COIN_COLLECT_SOUND = preload("uid://binsjtmyyoy8p")
@onready var footstep_can_play := true
@onready var footstep_landed: bool

#Headbob variables
const HEAD_BOB_FREQ := 2.0
const HEAD_BOB_AMP := 0.05
var t_bob := 0.0

#FOV change variables
const BASE_FOV := 75.0
const FOV_CHANGE := 1.5
const MAX_FOV := 90


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	pause_state = false
	Globals.collected.connect(_collected)


func _input(event: InputEvent) -> void:
	match player_state:
		PlayerStates.RUNNING:
			if (event.is_action_pressed("jump") and stamina_bar.value >= max_stamina / 2
					and is_on_floor()):
				player_state = PlayerStates.JUMPING
				can_jump = false
			if event.is_action_pressed("crouch"):
				player_state = PlayerStates.CROUCHING
		PlayerStates.JUMPING:
			pass
		PlayerStates.CROUCHING:
			if event.is_action_pressed("jump") and stamina_bar.value >= max_stamina / 2:
				player_state = PlayerStates.JUMPING
				can_jump = false
				scale = STANDARD_HEIGHT
			if event.is_action_released("crouch"):
				scale = STANDARD_HEIGHT
				player_state = PlayerStates.RUNNING
				can_jump = true
		PlayerStates.WALL_RUNNING:
			if event.is_action_pressed("jump") and stamina_bar.value >= max_stamina / 2:
				player_state = PlayerStates.JUMPING
	
	if (
		event.is_action_pressed("sprint") and player_state != PlayerStates.CROUCHING
		and stamina_bar.value >= max_stamina / 2
	):
		velocity.x = velocity.x * DASH_VELOCITY
		velocity.z = velocity.z * DASH_VELOCITY
		stamina_bar.value = stamina_bar.value - (max_stamina / 2)


func _physics_process(delta: float) -> void:
	speed_label.text = str(snapped(_get_speed(), 1))
	
	#Stamina bar
	stamina_bar.value += ((max_stamina / stamina_recovery_time) * delta)
	
	var gravity_scaler := 1.0
	var accel_mult := EARLY_ACCELERATION
	var movement_speed := 0.0
	
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	match player_state:
		PlayerStates.RUNNING:
			# Standard Movement Acceleration. if under base speed accelerate more
			if head.rotation.z != 0.0:
				head.rotation.z = lerp(head.rotation.z, 0.0, delta)
			if input_dir.length() != 0:
				accel_mult = (EARLY_ACCELERATION if _get_speed() < RUN_SPEED / 3
					else LATE_ACCELERATION)
				movement_speed = RUN_SPEED
		PlayerStates.JUMPING:
			if head.rotation.z != 0.0:
				head.rotation.z = lerp(head.rotation.z, 0.0, delta)
			if input_dir.length() != 0:
				accel_mult = (EARLY_ACCELERATION if _get_speed() < RUN_SPEED / 3
					else LATE_ACCELERATION)
				movement_speed = RUN_SPEED
		
		PlayerStates.CROUCHING:
			if head.rotation.z != 0.0:
				head.rotation.z = lerp(head.rotation.z, 0.0, delta)
			if get_floor_angle() > 0 and get_real_velocity().y < 0:
				movement_speed = SLIDE_SPEED
				accel_mult = LATE_ACCELERATION
			else:
				movement_speed = CROUCH_SPEED
				accel_mult = EARLY_ACCELERATION
		
		PlayerStates.WALL_RUNNING:
			if leftwall.is_colliding():
				head.rotation.z = lerp(head.rotation.z, -.2, delta)
			if rightwall.is_colliding():
				head.rotation.z = lerp(head.rotation.z, .2, delta)
			gravity_scaler = WALL_RUN_GRAVITY_MULT
			movement_speed = RUN_SPEED
			accel_mult = LATE_ACCELERATION
			direction = (transform.basis * Vector3(0, 0, input_dir.y)).normalized()
	
	#Camera bob
	t_bob += delta * _get_speed_xz() * float(is_on_floor())
	camera_3d.transform.origin = _headbob(t_bob)
	
	#fov change based on speed
	var velo: float = velocity.x + velocity.z
	if abs(velo) >= movement_speed * 75:
		camera_3d.fov = clamp(camera_3d.fov + FOV_CHANGE, BASE_FOV, MAX_FOV)
	else:
		camera_3d.fov = lerp(camera_3d.fov, BASE_FOV, delta * 2)
	
	# Apply movement
	var velocity_xz := Vector2(velocity.x, velocity.z)
	var new_speed_xz := move_toward(_get_speed_xz(), movement_speed, accel_mult * delta)
	velocity_xz = velocity_xz.move_toward(
			Vector2(direction.x, direction.z) * new_speed_xz,
			25 * delta,
	)
	velocity.x = velocity_xz.x
	velocity.z = velocity_xz.y
	velocity.y -= (GRAVITY / gravity_scaler) * delta
	
	move_and_slide()
	player_state = _get_transition()


func _on_state_change(new_state: PlayerStates) -> void:
	if new_state == player_state:
		return
	
	var _old_state := player_state
	player_state = new_state
	
	match player_state:
		PlayerStates.RUNNING:
			pass
		
		PlayerStates.JUMPING:
			if _old_state == PlayerStates.WALL_RUNNING:
				if wall_detection.get_collision_count() > 0:
					var collision_normal := wall_detection.get_collision_normal(0)
					velocity += collision_normal * (JUMP_VELOCITY * 1.8)
			else:
				velocity.y = velocity.y + JUMP_VELOCITY
			
			stamina_bar.value = stamina_bar.value - (max_stamina / 2)
		
		PlayerStates.CROUCHING:
			scale = CROUCH_HEIGHT
		
		PlayerStates.WALL_RUNNING:
			velocity.y = (abs(velocity.z) / 2)

################################################################################################


func _get_transition() -> PlayerStates:
	match player_state:
		PlayerStates.RUNNING:
			if _get_speed_xz() >= 3 and ! is_on_floor() and wall_detection.is_colliding():
				player_state = PlayerStates.WALL_RUNNING
		
		PlayerStates.JUMPING:
			if is_on_floor():
				if Input.is_action_pressed("crouch"):
					return PlayerStates.CROUCHING
				can_jump = true
				return PlayerStates.RUNNING
			if _get_speed_xz() >= 3 and wall_detection.is_colliding():
				can_jump = false
				return PlayerStates.WALL_RUNNING
		
		PlayerStates.CROUCHING:
			pass
		
		PlayerStates.WALL_RUNNING:
			if _get_speed_xz() < 3 or ! wall_detection.is_colliding():
				can_jump = true
				return PlayerStates.RUNNING
	
	return player_state

##################################################################################################


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and pause_state == false:
		rotate_y(deg_to_rad(-event.relative.x * Globals.mouse_sensitivity))
		head.rotate_x(deg_to_rad(-event.relative.y * Globals.mouse_sensitivity))
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-90), deg_to_rad(90))
	
	if event.is_action_pressed("ui_cancel") and Globals.level_completed == false:
		match pause_state:
			false:
				pause_state = true
				hud.open_menu()
			true:
				hud.close_menu()
				pause_state = false


#################################################################################################
func _headbob(time: float) -> Vector3:
	var pos := Vector3.ZERO
	if player_state == PlayerStates.RUNNING:
		pos.y = sin(time * HEAD_BOB_FREQ) * HEAD_BOB_AMP
		pos.x = cos(time * HEAD_BOB_FREQ / 2) * HEAD_BOB_AMP
	
	#Footstep sound - might have redundancy with section for jump
	var footstep_threshold := -HEAD_BOB_AMP + 0.002
	if pos.y > footstep_threshold:
		footstep_can_play = true
	elif pos.y < footstep_threshold and footstep_can_play:
		footstep_can_play = false
		sfx_audio.stream = footsteps.pick_random()
		sfx_audio.play()
	
	if not footstep_landed and is_on_floor():
		sfx_audio.stream = footsteps.pick_random()
		sfx_audio.play()
	elif footstep_landed and not is_on_floor():
		sfx_audio.stream = footsteps.pick_random()
		sfx_audio.play()
	footstep_landed = is_on_floor()
	
	return pos


func _get_velocity_xz() -> Vector2:
	return Vector2(velocity.x, velocity.z)


func _get_speed_xz() -> float:
	return _get_velocity_xz().length()


func _get_speed() -> float:
	return velocity.length()


func reset() -> void:
	global_position = Globals.respawn_point
	Globals.collected_collectibles = 0
	player_state = PlayerStates.RUNNING
	velocity = Vector3.ZERO
	get_tree().reload_current_scene()


func _collected() -> void:
	collect_audio.play()
