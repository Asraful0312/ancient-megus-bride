extends StaticBody3D
## The gramophone in the living room. Press E to choose the music.

var menu
var sound
var record: Node3D


func _process(dt: float) -> void:
	if record and sound and sound.is_playing():
		record.rotate_y(-dt * 3.4)


func interact() -> void:
	menu.open()


func hint() -> String:
	return "Change the music"
