class_name MapCatalog
extends Resource
## Every playable map, in the order the map-select screen shows them. Edit map_catalog.tres.

@export var maps: Array[MapInfo] = []


func find(map_id: StringName) -> MapInfo:
	for map: MapInfo in maps:
		if map.id == map_id:
			return map
	return null
