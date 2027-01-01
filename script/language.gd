extends Node

signal changed

const FILE := "user://language.cfg"
const ARABIC := preload("res://assets/ui/NotoSansArabic.ttf")
const MESSAGES := preload("res://assets/ui/arabic.json")
var arabic: bool:
	get: return TranslationServer.get_locale() == "ar"


func _ready() -> void:
	var catalog := Translation.new()
	catalog.locale = "ar"
	for source in MESSAGES.data:
		catalog.add_message(source, MESSAGES.data[source])
	TranslationServer.add_translation(catalog)
	for font in [ThemeDB.fallback_font, preload("res://assets/ui/pause/BebasNeue-Regular.ttf"),
			preload("res://assets/story/Kalam-Regular.ttf")]:
		font.fallbacks = [ARABIC]
	var settings := ConfigFile.new()
	settings.load(FILE)
	var default_locale := "ar" if OS.get_locale_language() == "ar" else "en"
	var saved: String = settings.get_value("game", "locale", default_locale)
	TranslationServer.set_locale(saved if saved in ["en", "ar"] else default_locale)


func toggle() -> void:
	TranslationServer.set_locale("en" if arabic else "ar")
	changed.emit()
	var settings := ConfigFile.new()
	settings.set_value("game", "locale", TranslationServer.get_locale())
	if settings.save(FILE) != OK:
		push_warning("Could not save language preference.")
