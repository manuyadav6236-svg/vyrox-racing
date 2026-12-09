class_name TrackCatalog
extends RefCounted
## Central registry for all racing circuits.

const TRACK_PATHS: Array[String] = [
	"res://resources/tracks/neon_apex.tres",
	"res://resources/tracks/cyber_canyon.tres",
]

static func get_all_tracks() -> Array[TrackData]:
	var list: Array[TrackData] = []
	for path in TRACK_PATHS:
		var res := load(path) as TrackData
		if res != null:
			list.append(res)
	return list

static func get_track_by_id(track_id: String) -> TrackData:
	for t in get_all_tracks():
		if t.id == track_id:
			return t
	var fallback := get_all_tracks()
	return fallback[0] if not fallback.is_empty() else TrackData.new()
