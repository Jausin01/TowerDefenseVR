class_name Language
## Idioma do jogo: o do sistema na primeira vez, depois o que o jogador escolher.

const FALLBACK := "en"
## Nome de cada idioma nele mesmo, para quem caiu no idioma errado se achar.
const LOCALES: Dictionary[String, String] = {
	"en": "English",
	"pt_BR": "Português",
	"es": "Español",
	"fr": "Français",
}

## Trocado nos testes, para não mexer na escolha do jogador.
static var settings_path := "user://settings.cfg"


static func load_saved() -> void:
	var settings := ConfigFile.new()
	settings.load(settings_path)
	var saved: String = settings.get_value("game", "language", "")
	TranslationServer.set_locale(saved if LOCALES.has(saved) else best_for(OS.get_locale()))


static func choose(locale: String) -> void:
	TranslationServer.set_locale(locale)
	var settings := ConfigFile.new()
	settings.load(settings_path)
	settings.set_value("game", "language", locale)
	settings.save(settings_path)


## O idioma oferecido mais próximo do código do sistema ("pt_PT" vira "pt_BR").
static func best_for(os_locale: String) -> String:
	for locale in LOCALES:
		if locale.get_slice("_", 0) == os_locale.get_slice("_", 0):
			return locale
	return FALLBACK


static func current_name() -> String:
	return LOCALES.get(TranslationServer.get_locale(), LOCALES[FALLBACK])
