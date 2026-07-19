extends Control

@onready var pause_menu: MarginContainer = %PauseMenu
@onready var end_menu: MarginContainer = %EndMenu
@onready var player_character: PlayerCharacter = $".."
@onready var time: Label = $Time
@onready var current_time: Label = %CurrentTime
@onready var final_time: Label = %FinalTime
@onready var current_collectibles: Label = %CurrentCollectibles
@onready var collected: Label = %collected
@onready var endcollected: Label = %Endcollected
@onready var totalcollectibles: Label = %Totalcollectibles
@onready var sensitivity_slider: HSlider = %SensitivitySlider
@onready var sensitivty_value: Label = %SensitivtyValue



var elapsed_time := 0.0:
	set(value):
		elapsed_time = value
		var formatted_time := Globals.time_to_str(elapsed_time)
		time.text = formatted_time
		current_time.text = formatted_time
		final_time.text = formatted_time


func _ready() -> void:
	sensitivity_slider.value = Globals.mouse_sensitivity
	sensitivty_value.text = str(sensitivity_slider.value)
	pause_menu.visible = false
	end_menu.visible = false
	Globals.collected.connect(_collected)
	Globals.completed.connect(_completed)
	totalcollectibles.text = str(Globals.total_collectible_count)

func _physics_process(delta: float) -> void:
	elapsed_time += delta

func open_menu() -> void:
	#print(Globals.level_completed)
	if Globals.level_completed == false:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		pause_menu.visible = true
		set_physics_process(false)
		player_character.set_physics_process(false)
	else:
		totalcollectibles.text = str(Globals.total_collectible_count)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		player_character.pause_state =true
		end_menu.visible = true
		set_physics_process(false)
		player_character.set_physics_process(false)
		
func close_menu() -> void:
	if Globals.level_completed == false:
		pause_menu.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		player_character.pause_state = false
		set_physics_process(true)
		player_character.set_physics_process(true)
	else:
		end_menu.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		player_character.pause_state = false
		set_physics_process(true)
		player_character.set_physics_process(true)

func _on_restart_pause_pressed() -> void:
	#get_tree().reload_current_scene()
	player_character.reset()
	Globals.collected_collectibles = 0
	_collected()
	elapsed_time = 0.0
	close_menu()


func _on_quit_pause_pressed() -> void:
	get_tree().quit()


func _on_restart_end_pressed() -> void:
	#get_tree().reload_current_scene()
	player_character.reset()
	Globals.collected_collectibles = 0
	elapsed_time = 0.0
	_collected()
	close_menu()
	Globals.level_completed = false
	


func _on_quit_end_pressed() -> void:
	get_tree().quit()

func _collected() -> void:
	current_collectibles.text = str(Globals.collected_collectibles)
	collected.text = str(Globals.collected_collectibles)
	endcollected.text = str(Globals.collected_collectibles)

func _completed() -> void:
	open_menu()


func _on_h_slider_value_changed(value: float) -> void:
	sensitivty_value.text = str(value)
	Globals.mouse_sensitivity = value
