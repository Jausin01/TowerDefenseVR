extends GutTest
## Garante que os quatro idiomas continuem completos quando um texto novo entra.

const CSV := "res://translations/texts.csv"
const CODE_DIRS: Array[String] = ["res://app", "res://modes"]

var _rows: Dictionary[String, PackedStringArray] = {}
var _header: PackedStringArray


func before_all() -> void:
	var file := FileAccess.open(CSV, FileAccess.READ)
	_header = file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row[0] != "":
			assert_false(_rows.has(row[0]), "chave repetida: %s" % row[0])
			_rows[row[0]] = row


func after_each() -> void:
	TranslationServer.set_locale("pt_BR")


func test_system_language_is_matched() -> void:
	assert_eq(Language.best_for("pt_PT"), "pt_BR")
	assert_eq(Language.best_for("es_MX"), "es")
	assert_eq(Language.best_for("fr"), "fr")
	assert_eq(Language.best_for("en_GB"), "en")
	assert_eq(Language.best_for("ja_JP"), "en", "sem tradução, usa inglês")


func test_columns_match_the_offered_languages() -> void:
	assert_eq(Array(_header).slice(1), Language.LOCALES.keys())


func test_every_text_exists_in_every_language_with_the_same_placeholders() -> void:
	var placeholder := RegEx.create_from_string("%[ds%]")
	for key in _rows:
		var row := _rows[key]
		assert_eq(row.size(), _header.size(), key)
		var expected := placeholder.search_all(row[1]).map(func(m: RegExMatch) -> String: return m.get_string())
		for i in range(1, row.size()):
			assert_ne(row[i].strip_edges(), "", "%s em %s" % [key, _header[i]])
			var found := placeholder.search_all(row[i]).map(func(m: RegExMatch) -> String: return m.get_string())
			assert_eq(found, expected, "%s em %s" % [key, _header[i]])


func test_every_name_in_the_data_is_a_known_key() -> void:
	var names := []
	for mission in Campaign.MISSIONS:
		names.append_array([mission.title, mission.story])
		if mission.map != null:
			names.append(mission.map.display_name)
		for enemy in mission.enemies():
			names.append(enemy.display_name)
	for def in WindowMode.ROSTER:
		names.append(def.display_name)
		for path in def.upgrade_paths:
			for upgrade in path:
				names.append(upgrade.display_name)
	for key in names:
		assert_true(_rows.has(key), key)


func test_every_key_used_in_code_exists() -> void:
	var key := RegEx.create_from_string("\"([A-Z][A-Z0-9]*_[A-Z0-9_]+)\"")
	var found := 0
	for path in _scripts():
		for result in key.search_all(FileAccess.get_file_as_string(path)):
			found += 1
			assert_true(_rows.has(result.get_string(1)), "%s em %s" % [result.get_string(1), path])
	assert_gt(found, 30)


func test_choosing_a_language_changes_the_texts() -> void:
	var seen := {}
	for locale in Language.LOCALES:
		TranslationServer.set_locale(locale)
		seen[Texts.t("UI_START_WAVE")] = true
	assert_eq(seen.size(), 4)


func _scripts() -> Array[String]:
	var result: Array[String] = []
	var pending := CODE_DIRS.duplicate()
	while not pending.is_empty():
		var dir: String = pending.pop_back()
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				result.append(dir + "/" + file)
		for sub in DirAccess.get_directories_at(dir):
			pending.append(dir + "/" + sub)
	return result
