class_name Leaderboard
extends RefCounted

const SECTION := "leaderboard"
const SIZE := 5
const MAX_SCORE := 1000000000
const SUBMIT := """
(function (score) {
	try {
		if (window.PlayHub && window.PlayHub.submitScore) window.PlayHub.submitScore(score);
		else if (window.parent !== window) window.parent.postMessage({ type: "playhub:score", version: 1, score: score }, "*");
	} catch (error) {}
})(%d);
"""

static func get_mode_name(mode: GameManager.Mode) -> String:
	return "endless" if mode == GameManager.Mode.ENDLESS else "story"

static func get_entries(mode: GameManager.Mode) -> Array:
	return SaveData.get_value(SECTION, get_mode_name(mode), []).duplicate()

static func find_rank(mode: GameManager.Mode, score: int) -> int:
	if score <= 0:
		return -1
	var entries := get_entries(mode)
	var rank := 0
	while rank < entries.size() and entries[rank].score >= score:
		rank += 1
	return rank if rank < SIZE else -1

static func add(mode: GameManager.Mode, player: String, score: int, online := false) -> int:
	var rank := find_rank(mode, score)
	if rank < 0:
		return rank
	var entries := get_entries(mode)
	entries.insert(rank, {"name": player, "score": score, "online": online})
	SaveData.set_value(SECTION, get_mode_name(mode), entries.slice(0, SIZE))
	if not online:
		SaveData.set_value(SECTION, "player", player)
	return rank

static func forget_online_names() -> void:
	for mode in GameManager.Mode.values():
		var entries := get_entries(mode)
		for entry: Dictionary in entries:
			if entry.get("online", false):
				entry.name = get_last_player()
				entry.online = false
		SaveData.set_value(SECTION, get_mode_name(mode), entries)

static func get_last_player() -> String:
	return SaveData.get_value(SECTION, "player", "CAT")

static func submit_online(score: int) -> void:
	if OS.has_feature("web") and score > 0:
		JavaScriptBridge.eval(SUBMIT % mini(score, MAX_SCORE), true)
