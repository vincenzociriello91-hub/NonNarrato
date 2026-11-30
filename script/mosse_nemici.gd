class_name MosseNemici
## Scheda delle mosse dei nemici (dati/mosse_nemici.json, ROADMAP riga 10, issue #16).
## Mosse di base sempre; le altre si sbloccano crescendo (livello da veterano, ondata, capacità della nemesi)
## fino al tetto del tipo; oltre il tetto restano la mossa firma e quelle che hanno funzionato di più.
## I conti delle riuscite stanno in Memoria.tattiche[tipo]["mossa:<nome>"] (stessa memoria delle tattiche, mai azzerata).

const PERCORSO := "res://dati/mosse_nemici.json"
const ESPLORAZIONE := 0.2   # ogni tanto si prova una mossa diversa dalla migliore

static var _scheda := {}


static func scheda() -> Dictionary:
	if _scheda.is_empty():
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO))
		_scheda = letto if letto is Dictionary else {"errore": "scheda illeggibile"}
	return _scheda


static func di(tipo: String) -> Dictionary:
	var d: Variant = scheda().get(tipo, {})
	return d if d is Dictionary else {}


static func mossa(tipo: String, nome: String) -> Dictionary:
	return (di(tipo).get("mosse", {}) as Dictionary).get(nome, {})


static func tempi(tipo: String, nome: String) -> Array:
	return mossa(tipo, nome).get("tempi", [])


static func sbloccata(dati_mossa: Dictionary, livello: int, ondata: int, capacita: Array) -> bool:
	# Basta una condizione.
	if dati_mossa.get("base", false):
		return true
	var s: Dictionary = dati_mossa.get("sblocco", {})
	if s.has("livello") and livello >= int(s["livello"]):
		return true
	if s.has("ondata") and ondata >= int(s["ondata"]):
		return true
	return s.has("capacita") and capacita.has(String(s["capacita"]))


static func riuscita(conti: Dictionary, nome: String, chi: String = "") -> float:
	# Riga 24: se il quaderno di "chi" ha una regola per la situazione di adesso (provata abbastanza), vale quella.
	if chi != "":
		var r: Array = Memoria.regola(chi, Memoria.situazione(), "mossa:" + nome)
		if int(r[0]) >= Memoria.PROVE_PER_REGOLA:
			return (1.0 + float(r[1])) / (2.0 + float(r[0]))
	var c: Array = conti.get("mossa:" + nome, [0, 0])
	return (1.0 + float(c[1])) / (2.0 + float(c[0]))   # mai provata: metà


static func attive(tipo: String, livello: int, ondata: int, capacita: Array, caso: RandomNumberGenerator,
		conti: Dictionary = {}) -> Array:
	var mosse: Dictionary = di(tipo).get("mosse", {})
	var base: Array = []
	var sbloccate: Array = []
	for nome: String in mosse:
		var m: Dictionary = mosse[nome]
		if m.get("base", false):
			base.append(nome)
		elif sbloccata(m, livello, ondata, capacita):
			sbloccate.append(nome)
	var tetto := int(di(tipo).get("tetto", 0))
	if sbloccate.size() > tetto:
		var punti := {}
		for nome: String in sbloccate:
			punti[nome] = riuscita(conti, nome) + caso.randf() * 0.2 + (10.0 if mosse[nome].get("firma", false) else 0.0)
		sbloccate.sort_custom(func(a: String, b: String) -> bool: return float(punti[a]) > float(punti[b]))
		sbloccate = sbloccate.slice(0, tetto)
	return base + sbloccate


static func preferita(candidate: Array, conti: Dictionary, caso: RandomNumberGenerator, chi: String = "") -> String:
	# Fra più mosse possibili: quella che ha funzionato di più, a volte una a caso (per imparare).
	if candidate.is_empty():
		return ""
	if caso.randf() < ESPLORAZIONE:
		return candidate[caso.randi() % candidate.size()]
	# Curiosità (issue #19): una mossa mai provata da questo tipo di nemico si prova presto, almeno una volta su due.
	var nuove: Array = candidate.filter(func(nome: String) -> bool: return int((conti.get("mossa:" + nome, [0, 0]) as Array)[0]) == 0)
	if not nuove.is_empty() and nuove.size() < candidate.size() and caso.randf() < 0.5:
		return nuove[caso.randi() % nuove.size()]
	# A parità (per esempio mai provate) una a caso fra le migliori: prima vinceva sempre la prima dell'elenco e le mosse
	# nuove non comparivano mai (issue #19).
	var migliori: Array = []
	var meglio := -1.0
	for nome: String in candidate:
		var r := riuscita(conti, nome, chi)
		if r > meglio + 0.0001:
			meglio = r
			migliori = [nome]
		elif absf(r - meglio) <= 0.0001:
			migliori.append(nome)
	return migliori[caso.randi() % migliori.size()]
