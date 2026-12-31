class_name PlayLoop
extends RefCounted

const REQUEST := """
if (window.PlayHub && window.PlayHub.getPlayer)
	window.PlayHub.getPlayer({ ask: %s }).then(function (result) { window.cuePlayer = result; });
"""
const NAME := "(window.cuePlayer && window.cuePlayer.name) || ''"
const GUEST := "(window.cuePlayer && !window.cuePlayer.signed_in && !/NOT_IN_PLAYHUB|NO_REPLY/.test(window.cuePlayer.error || '')) ? 'yes' : ''"
const DENIED := "(window.cuePlayer && window.cuePlayer.share === 'DENIED') ? 'yes' : ''"
const LOGIN := "if (window.PlayHub && window.PlayHub.login) window.PlayHub.login();"
const NAME_LENGTH := 12

static func request_player(ask: bool) -> void:
	_run(REQUEST % str(ask).to_lower())

static func get_player_name() -> String:
	var found: Variant = _run(NAME)
	return str(found).strip_edges().left(NAME_LENGTH) if found else ""

static func is_guest() -> bool:
	return str(_run(GUEST)) == "yes"

static func is_name_denied() -> bool:
	return str(_run(DENIED)) == "yes"

static func login() -> void:
	_run(LOGIN)

static func _run(code: String) -> Variant:
	return JavaScriptBridge.eval(code, true) if OS.has_feature("web") else null
