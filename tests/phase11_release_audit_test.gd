extends SceneTree
## Headless automated Release Gate & Compliance Audit (Phase 11).

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _run_tests() -> void:
	# 1. Verify export_presets.cfg security & Play Store configuration
	var f := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	_assert(f != null, "export_presets.cfg exists")
	if f != null:
		var cfg_text := f.get_as_text()
		f.close()
		_assert(cfg_text.find("gradle_build/target_sdk=\"36\"") != -1, "Android target_sdk is 36")
		_assert(cfg_text.find("architectures/arm64-v8a=true") != -1, "Android arm64-v8a enabled")
		_assert(cfg_text.find("permissions/internet=false") != -1, "Android INTERNET permission disabled")
		_assert(cfg_text.find("permissions/access_network_state=false") != -1, "Android ACCESS_NETWORK_STATE disabled")
		_assert(cfg_text.find("exclude_filter=\"docs/*,tests/*\"") != -1, "Export excludes docs/* and tests/*")

	# 2. Verify docs/ASSET_LICENSES.csv header & entries
	var lic_f := FileAccess.open("res://docs/ASSET_LICENSES.csv", FileAccess.READ)
	_assert(lic_f != null, "docs/ASSET_LICENSES.csv exists")
	if lic_f != null:
		var header := lic_f.get_line()
		_assert(header.find("asset_id") != -1 and header.find("commercial_use_allowed") != -1, "ASSET_LICENSES.csv has required columns")
		var rows := 0
		while not lic_f.eof_reached():
			var line := lic_f.get_line().strip_edges()
			if not line.is_empty():
				rows += 1
		lic_f.close()
		_assert(rows >= 3, "ASSET_LICENSES.csv tracks >= 3 assets")

	# 3. Verify all required Play Store & release docs exist
	var required_docs: Array[String] = [
		"docs/GAME_DESIGN.md",
		"docs/BUILD_AND_EXPORT.md",
		"docs/TEST_PLAN.md",
		"docs/IMPLEMENTATION_STATUS.md",
		"docs/PRIVACY_DATA_MAP.md",
		"docs/PRIVACY_POLICY.md",
		"docs/PLAY_STORE_LISTING.md",
		"docs/RELEASE_CHECKLIST.md",
		"docs/AUDIO_VO_GUIDE.md",
		"docs/CHANGELOG.md",
		"docs/PERFORMANCE_REPORT.md",
		"docs/SECURITY_AND_COMPLIANCE_AUDIT.md",
	]
	for d in required_docs:
		_assert(FileAccess.file_exists("res://" + d), "Required doc exists: %s" % d)

	# 4. Basic static scan of scripts/ for forbidden secrets or unsafe patterns
	var forbidden: Array[String] = ["AIzaSy", "BEGIN PRIVATE KEY", "ghp_", "Expression.new()"]
	var hits := _scan_dir("res://scripts", forbidden)
	_assert(hits.is_empty(), "No hardcoded secrets or unsafe eval patterns in scripts/ (%s)" % ", ".join(hits))

	if _failures.is_empty():
		print("ALL PHASE 11 RELEASE AUDIT TESTS PASSED.")
		quit(0)
	else:
		printerr("PHASE 11 RELEASE AUDIT FAILED (%d failures)." % _failures.size())
		quit(1)


func _scan_dir(path: String, needles: Array[String]) -> Array[String]:
	var found: Array[String] = []
	var da := DirAccess.open(path)
	if da == null:
		return found
	da.list_dir_begin()
	var name := da.get_next()
	while not name.is_empty():
		if name.begins_with("."):
			name = da.get_next()
			continue
		var full := path + "/" + name
		if da.current_is_dir():
			found.append_array(_scan_dir(full, needles))
		elif name.ends_with(".gd"):
			var sf := FileAccess.open(full, FileAccess.READ)
			if sf != null:
				var txt := sf.get_as_text()
				sf.close()
				for n in needles:
					if txt.find(n) != -1:
						found.append("%s:%s" % [full, n])
		name = da.get_next()
	da.list_dir_end()
	return found
