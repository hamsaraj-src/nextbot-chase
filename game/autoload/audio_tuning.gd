class_name AudioTuning
extends Resource
## Music crossfade and menu sound values for the Audio autoload. Edit audio_tuning.tres.

## Seconds to fade between two music tracks (and to fade out on stop).
@export var crossfade_time: float = 1.5
## Music player level before bus volume, dB.
@export var music_volume_db: float = -4.0
@export var ui_click: AudioStream
@export var ui_click_volume_db: float = -6.0
@export var ui_hover: AudioStream
@export var ui_hover_volume_db: float = -16.0
