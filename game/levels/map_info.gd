class_name MapInfo
extends Resource
## One playable map as shown on the map-select screen.

@export var id: StringName
@export var title: String
@export_multiline var tagline: String
@export_file("*.tscn") var scene: String
@export var preview: Texture2D
