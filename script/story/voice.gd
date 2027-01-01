extends RefCounted

const SCRIPT := preload("res://assets/story/voices.json")
const TIMINGS := preload("res://assets/story/timings.json")


static func lines(id: String) -> Array:
	return SCRIPT.data[id][TranslationServer.get_locale()]


static func cues(id: String) -> Array:
	return TIMINGS.data[_audio_locale(id)][id]


static func clip(id: String) -> AudioStream:
	return load("res://assets/story/%s/%s.ogg" % [_audio_locale(id), id])


static func _audio_locale(id: String) -> String:
	# Keep cues and audio paired even if a localized clip is absent from an export.
	var locale := TranslationServer.get_locale()
	if id in TIMINGS.data[locale] and ResourceLoader.exists("res://assets/story/%s/%s.ogg" % [locale, id]):
		return locale
	return "en"
