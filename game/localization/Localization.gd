class_name Localization
extends RefCounted

const DEFAULT_LOCALE := "uk"
const LOCALES := ["uk", "en"]

static var reported_missing: Dictionary = {}

static func apply_locale(locale: String) -> void:
	TranslationServer.set_locale(locale if locale in LOCALES else DEFAULT_LOCALE)

static func text(key: String, arguments: Dictionary = {}) -> String:
	var translated := String(TranslationServer.translate(key))
	return checked(key, translated).format(arguments)

static func quantity(key: String, count: int, arguments: Dictionary = {}) -> String:
	var plural := key + ".plural"
	var translated := String(TranslationServer.translate_plural(key, plural, count))
	var values := arguments.duplicate()
	values.count = count
	return checked(key, translated if translated != plural else key).format(values)

static func checked(key: String, translated: String) -> String:
	if not translated.is_empty() and translated != key:
		return translated
	if not reported_missing.has(key):
		reported_missing[key] = true
		push_warning("Відсутній переклад · %s" % key)
	return "Текст недоступний" if TranslationServer.get_locale() == "uk" else "Text unavailable"
