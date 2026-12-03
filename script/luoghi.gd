class_name Luoghi
extends RefCounted
# Riga 47b (viaggio fra i mondi alla This War of Mine, Vincenzo 01/12/2026): i luoghi della mappa dei sogni.
# - Strada principale: i mondi di Percorso, in ordine, coi loro livelli e boss (come deciso).
# - Spedizioni brevi (dati/luoghi.json): una o due stanze per raccogliere, salvare, trovare ricordi; l'uscita riporta al
#   rifugio. Compaiono col passare delle notti (`dopo`), si consumano (svuotate danno meno: forzieri tolti) e si fanno
#   più pericolose col tempo (nemici che partono da un'ondata più avanti, cioè più forti).
# Stato in Crescita.luoghi (per posto): {id: {"visite": n}}.

const NOTTI_PER_PERICOLO := 6
const CALO_PER_VISITA := 0.35
const RESA_MINIMA := 0.25


static func _dati() -> Array:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/luoghi.json"))
	return (d as Dictionary).get("luoghi", []) if typeof(d) == TYPE_DICTIONARY else []


static func disponibili() -> Array:
	# Prima la strada principale (un luogo per mondo), poi le spedizioni già comparse.
	Crescita.carica()
	var fuori: Array = []
	var mondi := Percorso.mondi()
	for i in mondi.size():
		fuori.append({"id": "mondo:%d" % i, "tipo": "strada", "mondo": i, "nome": String((mondi[i] as Dictionary).get("nome", "")),
				"testo": "La strada del sogno: livelli, nemici che ricordano, e in fondo chi custodisce il sigillo.",
				"trova": ["essenza", "sigilli", "frammenti"], "pericolo": 2, "lunghezza": "lungo",
				"mappa": [0.5, 0.14 + 0.1 * i]})
	for l: Dictionary in _dati():
		if Crescita.notti >= int(l.get("dopo", 0)):
			var voce := l.duplicate(true)
			voce["tipo"] = "spedizione"
			fuori.append(voce)
	return fuori


static func cerca(id: String) -> Dictionary:
	for l: Dictionary in disponibili():
		if String(l["id"]) == id:
			return l
	for l: Dictionary in _dati():
		if String(l["id"]) == id:
			return l
	return {}


static func visite(id: String) -> int:
	Crescita.carica()
	return int((Crescita.luoghi.get(id, {}) as Dictionary).get("visite", 0))


static func resa(id: String, gia_contate: int = 0) -> float:
	return maxf(RESA_MINIMA, 1.0 - CALO_PER_VISITA * (visite(id) - gia_contate))


static func pericolo_ora(l: Dictionary) -> int:
	Crescita.carica()
	return mini(5, int(l.get("pericolo", 1)) + floori(Crescita.notti / float(NOTTI_PER_PERICOLO)))


static func ondata_iniziale() -> int:
	Crescita.carica()
	return clampi(1 + floori(Crescita.notti / float(NOTTI_PER_PERICOLO)), 1, 3)


static func descrivi(l: Dictionary) -> String:
	var parole_pericolo := ["", "basso", "medio", "alto", "molto alto", "mortale"]
	var righe: Array = [String(l.get("testo", ""))]
	righe.append("Si trova: %s. Pericolo %s. Viaggio %s." % [", ".join(l.get("trova", [])),
			parole_pericolo[clampi(pericolo_ora(l), 1, 5)], String(l.get("lunghezza", ""))])
	if String(l.get("tipo", "")) == "spedizione" and visite(String(l["id"])) > 0:
		righe.append("Ci sei già stato %d volte: resta %d%% di quello che c'era." % [visite(String(l["id"])), roundi(resa(String(l["id"])) * 100.0)])
	return "\n".join(righe)


static func visita(id: String) -> void:
	Crescita.carica()
	var s: Dictionary = Crescita.luoghi.get(id, {})
	s["visite"] = int(s.get("visite", 0)) + 1
	Crescita.luoghi[id] = s
	Crescita.salva()
	Rapporto.conta("spedizioni")


static func costruisci(id: String, seme: int, ripresa: bool = false) -> Dictionary:
	# ripresa: «Continua» a metà spedizione (revisione 62, 01 C-05): la visita in corso è già contata, i forzieri restano quelli.
	# Il livello della spedizione com'è adesso: i forzieri calano a ogni visita (ne resta almeno uno finché c'è resa).
	var l := cerca(id)
	if l.is_empty():
		return {}
	var def: Dictionary = Livello.carica(String(l["livello"])).duplicate(true)
	var r := resa(id, 1 if ripresa else 0)
	var pericolo := pericolo_ora(l)
	var da_salvare := ""
	for o: String in Ospiti.ELENCO:
		if Ospiti.da_incontrare(o):
			da_salvare = o
			break
	for st: Dictionary in def.get("stanze", []):
		var forzieri: Array = st.get("forzieri", [])
		st["forzieri"] = forzieri.slice(0, floori(forzieri.size() * r + 0.5))
		var pavimento := float((st.get("uscite", {}) as Dictionary).values()[0]) if not (st.get("uscite", {}) as Dictionary).is_empty() else 432.0
		# Controllo da capo (riga 47b): il pericolo è vero. Dal terzo grado (le notti passano) in ogni stanza tornano altri
		# nemici, accanto a quelli che c'erano.
		if pericolo >= 3:
			var nemici: Array = st.get("nemici", [])
			var in_piu: Array = []
			for n: Array in nemici:
				if in_piu.size() >= pericolo - 2:
					break
				if absf(float(n[2]) - pavimento) < 2.0:
					var copia := n.duplicate()
					copia[1] = clampf(float(n[1]) + 70.0, 64.0, float(st.get("largo", 768)) - 64.0)
					in_piu.append(copia)
			nemici.append_array(in_piu)
			st["nemici"] = nemici
		# Le leggende da salvare stanno anche nelle spedizioni: in fondo all'ultima stanza, chi non è ancora stato incontrato.
		if da_salvare != "" and String(st.get("tipo", "")) == "uscita":
			if not st.has("elementi"):
				st["elementi"] = []
			(st["elementi"] as Array).append({"cosa": "ospite", "id": da_salvare, "x": float(st.get("largo", 768)) * 0.72, "y": pavimento})
	var fuori := Livello.costruisci(def, seme)
	if not fuori.is_empty():
		fuori["spedizione"] = id
		fuori["ritorno_al_rifugio"] = true
	return fuori
