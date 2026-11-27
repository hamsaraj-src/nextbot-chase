class_name LevelMusic
extends Node
## Starts this level's music track through the Audio autoload (crossfading from the menu music).

@export var music: AudioStream


func _ready() -> void:
	Audio.play_music(music)
