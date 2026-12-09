class_name CareerCatalog
extends RefCounted
## Defines the Career Championship event ladder and unlock progression.

static func get_events() -> Array[Dictionary]:
	return [
		{
			"id": "career_01_rookie",
			"tier": 1,
			"title": "ROOKIE QUALIFIER",
			"subtitle": "Neon Apex Circuit — Finish Top 3",
			"track_id": "neon_apex",
			"laps": 3,
			"required_rank": 3,
			"bonus_credits": 2000,
			"unlock_after": "",
		},
		{
			"id": "career_02_neon_clash",
			"tier": 2,
			"title": "NEON STREET CLASH",
			"subtitle": "Neon Apex Circuit — Win 1st Place",
			"track_id": "neon_apex",
			"laps": 3,
			"required_rank": 1,
			"bonus_credits": 3500,
			"unlock_after": "career_01_rookie",
		},
		{
			"id": "career_03_canyon_run",
			"tier": 3,
			"title": "SUNSET CANYON RUN",
			"subtitle": "Cyber Canyon Speedway — Finish Top 2",
			"track_id": "cyber_canyon",
			"laps": 3,
			"required_rank": 2,
			"bonus_credits": 5000,
			"unlock_after": "career_02_neon_clash",
		},
		{
			"id": "career_04_apex_grand",
			"tier": 4,
			"title": "APEX GRAND CHAMPIONSHIP",
			"subtitle": "Cyber Canyon Speedway — Win 1st Place",
			"track_id": "cyber_canyon",
			"laps": 3,
			"required_rank": 1,
			"bonus_credits": 10000,
			"unlock_after": "career_03_canyon_run",
		},
	]
