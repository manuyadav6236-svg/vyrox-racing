class_name OnlineServiceInterface
extends RefCounted
## Clean architectural boundary for future online features:
## matchmaking, friends invitation, leaderboards, and cloud progression.
## Offline prototype keeps all methods explicitly disabled without fake data.

signal connection_status_changed(is_online: bool, reason: String)

func is_online_available() -> bool:
	return false

func get_status_message() -> String:
	return "Offline Mode — Online Multiplayer & Leaderboards scheduled for a future release."

func request_matchmaking(_track_id: String, _vehicle_id: String) -> Dictionary:
	return {
		"ok": false,
		"error": "NOT_IMPLEMENTED_OFFLINE_BUILD",
		"message": get_status_message(),
	}

func invite_friend(_friend_id: String) -> Dictionary:
	return {
		"ok": false,
		"error": "NOT_IMPLEMENTED_OFFLINE_BUILD",
		"message": get_status_message(),
	}

func fetch_leaderboard(_track_id: String, _limit: int = 20) -> Array[Dictionary]:
	return []
