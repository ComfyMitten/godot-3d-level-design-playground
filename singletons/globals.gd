extends Node
@warning_ignore_start("unused_signal")

signal collected
signal completed

var respawn_point: Vector3
var level_completed := false
var total_collectible_count := 0
var required_collectibles := 0
var collected_collectibles := 0
var mouse_sensitivity := .2


## Return a formatted string that shows minutes, seconds, milliseconds
func time_to_str(time: float) -> String:
	var time_dict := Time.get_time_dict_from_unix_time(int(time))
	var time_string := "%02d:%02d:%03d" % [
		time_dict["minute"],
		time_dict["second"],
		fmod(time, 1.0) * 1000,
	]
	return time_string
