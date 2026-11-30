class_name Lingua
extends RefCounted
# Riga 45b (fase 14.7): le lingue. I testi stanno in res://dati/lingue/<codice>.json (chiave = la scritta italiana
# esatta): il motore traduce da solo ogni Label e Button la cui scritta è una chiave. "gioco/lingua" sceglie la lingua.

const LINGUE := [["it", "Italiano"], ["en", "English"]]
static var _caricate := false


static func carica() -> void:
	if _caricate:
		return
	_caricate = true
	for voce: Array in LINGUE:
		var codice := String(voce[0])
		if codice == "it":
			continue
		var percorso := "res://dati/lingue/%s.json" % codice
		if not FileAccess.file_exists(percorso):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
		if not d is Dictionary:
			continue
		var t := Translation.new()
		t.locale = codice
		# Anche l'italiano come lingua vera (ogni scritta a sé stessa): senza, il motore ripiega sulla lingua di riserva
		# (l'inglese) e chi gioca in italiano vedrebbe l'inglese.
		var it := Translation.new()
		it.locale = "it"
		for chiave: String in (d as Dictionary):
			if not chiave.begins_with("_"):
				t.add_message(chiave, String(d[chiave]))
				it.add_message(chiave, chiave)
		TranslationServer.add_translation(t)
		TranslationServer.add_translation(it)


static func applica() -> void:
	carica()
	TranslationServer.set_locale(String(Impostazioni.leggi("gioco/lingua")))


static func traduci(testo: String) -> String:
	return TranslationServer.translate(testo)
