## Help > Check for Updates, and once a day at startup while Editor Settings > General > Check for Updates is on:
## asks GitHub for the latest DCoTE Mod Studio release and says when a newer one is out, with a button to its page.
## On Windows, the release page provides setup for both new installs and updates.
extends Node

const API := "https://api.github.com/repos/coreydwillis/DCoTE-mods/releases/latest"
const PAGE := "https://github.com/coreydwillis/DCoTE-mods/releases/latest"
const DAY := 86400.0

var _http: HTTPRequest
var _manual := false


func _ready() -> void:
	add_to_group("update_check")
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	# not in test runs (--screenshot), and at most once a day
	if Global.get_flag("check_updates", true) and Global.cmd_arg("screenshot") == "" and Global.cmd_arg("update-check") == "":
		if Time.get_unix_time_from_system() - float(Global.get_kept("updates", "last", 0.0)) > DAY:
			check.call_deferred(false)
	elif Global.cmd_arg("update-check") != "":   # --update-check=1: check now (testing)
		check.call_deferred(false)


## manual: from the Help menu, so "up to date" and failures are said too.
func check(manual: bool) -> void:
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_manual = _manual or manual
		return
	_manual = manual
	if _http.request(API, PackedStringArray(["User-Agent: DCoTE-Mod-Studio", "Accept: application/vnd.github+json"])) != OK and manual:
		Global.log_error("Could not check for updates: no connection to GitHub.")


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if _manual:
			Global.log_error("Could not check for updates (GitHub answered %d)." % code if code > 0 else "Could not check for updates: no connection to GitHub.")
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or String(data.get("tag_name", "")) == "":
		if _manual:
			Global.log_error("Could not check for updates: GitHub did not return a release version.")
		return
	Global.set_kept("updates", "last", Time.get_unix_time_from_system())
	var latest := String(data.get("tag_name", "")).trim_prefix("v")
	var mine := String(ProjectSettings.get_setting("application/config/version"))
	var app := "DCoTE World Explorer" if Global.world_explorer else "DCoTE Mod Studio"
	# opened in the browser when asked: only the project's own pages on GitHub, whatever the answer says
	var url := String(data.get("html_url", PAGE))
	if not url.begins_with("https://github.com/coreydwillis/DCoTE-mods/"):
		url = PAGE
	if is_newer(latest, mine) and has_file(data.get("assets", [])):
		Global.log_message("%s %s is out (you have %s): %s" % [app, latest, mine, url], Global.LogKind.SUCCESS)
		# say it once per version unless asked
		if _manual or String(Global.get_kept("updates", "told", "")) != latest:
			Global.set_kept("updates", "told", latest)
			var message := "%s %s is out. You have %s.\n\n" % [app, latest, mine]
			message += install_instructions(data.get("assets", []))
			Global.confirm.call(message, "Open the Release Page", func() -> void: OS.shell_open(url))
	elif _manual:
		Global.alert("You have the latest %s (%s)." % [app, mine], "Up to Date")
	if Global.cmd_arg("update-check") != "":
		print("update check: latest %s, mine %s, newer %s" % [latest, mine, is_newer(latest, mine)])


## Whether a release has this app for this system. A release can be without some of them.
static func has_file(assets: Variant) -> bool:
	if OS.has_feature("windows"):
		return true
	var app := "DCoTE_World_Explorer_" if Global.world_explorer else "DCoTE_Mod_Studio_"
	var system := "_macOS." if OS.has_feature("macos") else "_SteamOS_Bazzite." if Global.in_flatpak() else "_Linux."
	if assets is Array:
		for asset in assets:
			if asset is Dictionary and String(asset.get("name", "")).begins_with(app) and String(asset.get("name", "")).contains(system):
				return true
	return false


## Older releases and non-Windows builds can still offer other packages.
static func install_instructions(assets: Variant) -> String:
	if Global.world_explorer and OS.get_name() == "Windows":
		if assets is Array:
			for asset in assets:
				if asset is Dictionary and String(asset.get("name", "")).begins_with("DCoTE_World_Explorer_") and String(asset["name"]).contains("_Windows"):
					return "Download and extract the World Explorer portable ZIP from the release page."
		return "See the release page for World Explorer availability."
	if OS.get_name() == "Windows" and assets is Array:
		for asset in assets:
			if asset is Dictionary and String(asset.get("name", "")).ends_with("_Windows_Setup.exe"):
				return "Close Studio, download " + String(asset["name"]) + " from the release page, and choose Update. If you use a portable copy, select its folder in setup."
	return "Open the release page for installation instructions. Your projects and settings are kept separately."


## Whether version a ("0.4.3") is later than b, part by part.
static func is_newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false
