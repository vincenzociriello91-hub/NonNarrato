class_name Boss
extends RefCounted
# Riga 37 (fase 9.2): il sistema dei boss, uguale per i mid boss (fine livello) e i boss (fine mondo). Ogni boss è una
# voce di res://dati/boss.json: nome, virtù diventata vizio, fasi (soglie di vita), giuramento, preparazione alle
# abitudini di chi gioca, alleati della seconda fase, ricompensa e sigillo. Il comportamento sta in Nemico.

const PERCORSO := "res://dati/boss.json"
# Abitudine principale di chi gioca (Memoria.abitudine_principale) -> come il boss si prepara.
const CONTROMISURE := {"tiri": "para_tiri", "rotolate": "lunga_portata", "scatti_indietro": "lunga_portata",
	"salti": "lunga_portata", "attacchi": "guardia", "colpi_caricati": "guardia", "scatti_avanti": "guardia"}
const SPIEGA := {"para_tiri": "para metà dei tuoi tiri", "lunga_portata": "colpisce più lontano",
	"guardia": "para un colpo su tre da vicino"}
const PARA_TIRI := 0.5
const GUARDIA := 0.33
const PORTATA_LUNGA := 1.3

static var _dati: Dictionary = {}


static func tutti() -> Dictionary:
	if _dati.is_empty():
		var letti: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO))
		_dati = letti if letti is Dictionary else {}
		_dati.erase("_nota")
	return _dati


static func e_boss(tipo: String) -> bool:
	return tutti().has(tipo)


static func dati(tipo: String) -> Dictionary:
	return tutti().get(tipo, {})


static func nome(tipo: String) -> String:
	return String(dati(tipo).get("nome", tipo))


static func sottotitolo(tipo: String) -> String:
	# "la Fede fatta Fanatismo": ciò che era e ciò che è diventato.
	var d := dati(tipo)
	if not d.has("virtu"):
		return ""
	return "%s fatta %s" % [String(d["virtu"]), String(d["vizio"]).trim_prefix("il ").trim_prefix("la ").trim_prefix("lo ").trim_prefix("l'")]


static func fase_per(frazione_vita: float, soglie: Array) -> int:
	# Fase 1 sopra la prima soglia, poi una in più per ogni soglia superata (soglie in ordine decrescente).
	var f := 1
	for s: Variant in soglie:
		if frazione_vita <= float(s):
			f += 1
	return f


static func contromisura(abitudine: String) -> String:
	return String(CONTROMISURE.get(abitudine, ""))
