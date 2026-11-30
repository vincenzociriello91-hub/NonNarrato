class_name Percorso
extends RefCounted
# Riga 36 (fase 9.1): la strada della partita, mondi fatti di livelli in fila (res://dati/percorso.json).
# Il livello 0 del primo mondo è la stanza di prova; gli altri si costruiscono da res://livelli/ col seme del sogno.
# Alla fine dell'ultimo livello dell'ultimo mondo il sogno è finito: si ricomincia dal primo.

const PERCORSO := "res://dati/percorso.json"

static var _dati: Dictionary = {}


static func dati() -> Dictionary:
	if _dati.is_empty():
		var letti: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO))
		_dati = letti if letti is Dictionary else {"mondi": []}
	return _dati


static func mondi() -> Array:
	return dati().get("mondi", [])


static func livello(m: int, l: int) -> Dictionary:
	var tutti := mondi()
	if m < 0 or m >= tutti.size():
		return {}
	var livelli: Array = (tutti[m] as Dictionary).get("livelli", [])
	return livelli[l] if l >= 0 and l < livelli.size() else {}


static func esiste(m: int, l: int) -> bool:
	return not livello(m, l).is_empty()


static func prossimo(m: int, l: int) -> Vector2i:
	# Il livello dopo (anche nel mondo dopo); (-1, -1) = il sogno è finito.
	if esiste(m, l + 1):
		return Vector2i(m, l + 1)
	if esiste(m + 1, 0):
		return Vector2i(m + 1, 0)
	return Vector2i(-1, -1)


static func nome(m: int, l: int) -> String:
	var d := livello(m, l)
	if d.is_empty():
		return ""
	return "%s\n%s" % [String((mondi()[m] as Dictionary).get("nome", "")), String(d.get("nome", ""))]


static func costruisci(m: int, l: int, seme: int) -> Dictionary:
	# Il livello pronto per Stanza.livello; vuoto = la stanza di prova.
	var d := livello(m, l)
	if d.is_empty() or bool(d.get("stanza_di_prova", false)) or not d.has("livello"):
		return {}
	return Livello.costruisci(Livello.carica(String(d["livello"])), seme)
