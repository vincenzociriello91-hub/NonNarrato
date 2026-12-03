class_name Rifugio
extends RefCounted
# Riga 46a (spunti da This War of Mine, Vincenzo 01/12/2026): il rifugio in sezione su due piani, le stanze crollate che
# si riparano coi materiali, lo zaino con pochi posti e la veglia prima di partire.
# - Riparazioni: ognuna costa materiali e resta per sempre (Crescita.riparate); dà qualcosa da subito.
# - Zaino: i materiali raccolti nel sogno stanno nello zaino (Crescita.zaino) finché non si mettono al sicuro (altare del
#   riposo, livello superato); morendo si perdono. Pieno = non si raccoglie più: tornare indietro o andare avanti è una scelta.
# - Veglia: al portale, dopo il mondo, una preparazione per il sogno (Crescita.veglia, sciolta a ogni sogno nuovo).

const RIPARAZIONI := {
	# id: [nome, costo, cosa dà]
	"scala": ["La scala crollata", 10, "si sale al piano di sopra"],
	"focolare": ["Il focolare spento", 6, "una fiasca in più"],
	"dispensa": ["La dispensa", 8, "lo zaino tiene il doppio"],
	"porta": ["La porta sbarrata", 7, "di notte il rifugio si difende meglio"],   # riga 47a
}
const ORDINE := ["focolare", "porta", "scala", "dispensa"]
const RICHIEDE := {"dispensa": "scala"}   # la dispensa è al piano di sopra
const ZAINO_BASE := 5
const ZAINO_DISPENSA := 5
const VEGLIE := {
	# id: [nome, cosa dà, costo in materiali]
	"preghiera": ["Prega all'altare", "una fiasca in più per questo sogno", 0],
	"lama": ["Affila l'arma", "colpi più forti del 10% per questo sogno", 2],
	"studio": ["Rileggi il diario", "il 20% di essenza in più per questo sogno", 0],
}


static func riparata(id: String) -> bool:
	Crescita.carica()
	return Crescita.riparate.has(id)


static func riparabile(id: String) -> bool:
	return RIPARAZIONI.has(id) and not riparata(id) and (not RICHIEDE.has(id) or riparata(String(RICHIEDE[id])))


static func costo(id: String) -> int:
	return int(RIPARAZIONI[id][1]) if RIPARAZIONI.has(id) else -1


static func ripara(id: String) -> bool:
	if not riparabile(id) or Crescita.materiali < costo(id):
		return false
	Crescita.materiali -= costo(id)
	Crescita.riparate.append(id)
	Crescita.salva()
	Rapporto.conta("riparazioni")
	return true


static func fiasche_in_piu() -> int:
	return (1 if riparata("focolare") else 0) + (1 if Crescita.veglia == "preghiera" else 0)


# ------------------------------------------------------------------ le notti al rifugio (riga 47a)
# Come i giorni di This War of Mine: a ogni ritorno al rifugio (morendo o di propria volontà) passa una notte. Mentre
# sei via il rifugio vive: a volte qualcosa lo visita. Più notti passano, più spesso; la porta sbarrata e gli ospiti
# contenti lo proteggono.

const VISITA_BASE := 0.3
const VISITA_PER_NOTTE := 0.02
const VISITA_MASSIMA := 0.6
const PORTA_PROTEGGE := 0.2
const OSPITE_PROTEGGE := 0.1
const FURTO := 0.3             # frazione dei materiali al sicuro che sparisce (almeno 1)
const INCUBI_UMORE := -15


static func probabilita_visita() -> float:
	Crescita.carica()
	var p := minf(VISITA_MASSIMA, VISITA_BASE + VISITA_PER_NOTTE * Crescita.notti)
	if riparata("porta"):
		p -= PORTA_PROTEGGE
	for id: String in Ospiti.ELENCO:
		if Ospiti.contento(id):
			p -= OSPITE_PROTEGGE
	return maxf(0.0, p)


static func notte_passata(caso: RandomNumberGenerator = null) -> Dictionary:
	# Una notte in più; se qualcosa è venuto a far visita, cosa ha fatto. {"notte", "tipo": ""|"furto"|"incubi", "testo"}
	var c := caso if caso != null else RandomNumberGenerator.new()
	if caso == null:
		c.randomize()
	Crescita.carica()
	Crescita.notti += 1
	var esito := {"notte": Crescita.notti, "tipo": "", "testo": ""}
	if c.randf() < probabilita_visita():
		var feribili: Array = Ospiti.ELENCO.keys().filter(func(id: String) -> bool: return Ospiti.salvato(id))
		if Crescita.materiali > 0 and (feribili.is_empty() or c.randf() < 0.5):
			var presi := maxi(1, roundi(Crescita.materiali * FURTO))
			Crescita.materiali -= presi
			esito["tipo"] = "furto"
			esito["testo"] = "Mentre eri via qualcosa è entrato: mancano %d materiali." % presi
			Crescita.scrivi_diario("Al ritorno la dispensa era stata frugata. Impronte che non erano di nessuno.")
		elif not feribili.is_empty():
			var chi: String = feribili[c.randi() % feribili.size()]
			Ospiti.cambia_umore(chi, INCUBI_UMORE)
			esito["tipo"] = "incubi"
			esito["testo"] = "Stanotte gli incubi hanno fatto visita: %s è ferito e spaventato." % Ospiti.nome(chi)
			Crescita.scrivi_diario("%s mi ha mostrato i graffi. Gli incubi sanno dove abitiamo." % Ospiti.nome(chi))
		if esito["tipo"] != "":
			Rapporto.conta("visite_notturne")
	Crescita.salva()
	return esito


# ------------------------------------------------------------------ zaino

static func capacita_zaino() -> int:
	return ZAINO_BASE + (ZAINO_DISPENSA if riparata("dispensa") else 0)


static func spazio_zaino() -> int:
	Crescita.carica()
	return maxi(0, capacita_zaino() - Crescita.zaino)


static func metti_nello_zaino(n: int) -> int:
	# Quanti ne entrano (gli altri restano a terra).
	var dentro := mini(n, spazio_zaino())
	if dentro > 0:
		Crescita.zaino += dentro
		Crescita.salva()
	return dentro


static func deposita() -> int:
	# All'altare o passando un livello: lo zaino si svuota nei materiali che restano.
	Crescita.carica()
	var n := Crescita.zaino
	if n > 0:
		Crescita.materiali += n
		Crescita.zaino = 0
		Crescita.salva()
		Rapporto.conta("materiali_al_sicuro", n)
	if not Crescita.in_tasca.is_empty():
		# Riga 30: gli oggetti trovati, portati fin qui, restano per sempre.
		for id: Variant in Crescita.in_tasca:
			if not Crescita.sbloccati.has(id):
				Crescita.sbloccati.append(id)
		Rapporto.conta("oggetti_al_sicuro", Crescita.in_tasca.size())
		Crescita.in_tasca.clear()
		Crescita.salva()
	return n


static func perdi_zaino() -> int:
	# Morendo: quello che si portava addosso resta nel sogno.
	Crescita.carica()
	var n := Crescita.zaino
	if n > 0:
		Crescita.zaino = 0
		Crescita.salva()
		Rapporto.conta("materiali_persi", n)
	if not Crescita.in_tasca.is_empty():
		Rapporto.conta("oggetti_persi", Crescita.in_tasca.size())
		Crescita.in_tasca.clear()
		Crescita.salva()
	return n


# ------------------------------------------------------------------ veglia

static func veglie_possibili() -> Array:
	var fuori: Array = []
	for id: String in VEGLIE:
		if Crescita.materiali >= int(VEGLIE[id][2]):
			fuori.append(id)
	return fuori


static func scegli_veglia(id: String) -> bool:
	if not VEGLIE.has(id) or Crescita.materiali < int(VEGLIE[id][2]):
		return false
	Crescita.materiali -= int(VEGLIE[id][2])
	Crescita.veglia = id
	Crescita.salva()
	Rapporto.conta("veglie")
	return true


static func moltiplicatore_danno() -> float:
	return 1.1 if Crescita.veglia == "lama" else 1.0


static func essenza(n: int) -> int:
	return roundi(n * 1.2) if Crescita.veglia == "studio" else n


# ------------------------------------------------------------------ l'ora del rifugio e la giornata (riga 62c)
# Al rifugio si arriva di sera; mentre si resta il tempo passa (SECONDI_PER_ORA secondi veri per ora): sera, notte,
# alba. Gli ospiti seguono la loro giornata (dati/ospiti.json); le frasi cambiano con l'ora e con ciò che è successo.

const ORA_ARRIVO := 19.0
const SECONDI_PER_ORA := 30.0
const BASE_SCALA := Vector2(1000, 432)   # dove comincia e finisce la scala riparata (coordinate del rifugio)
const CIMA_SCALA := Vector2(672, 216)
static var origine := Vector2.ZERO        # angolo della stanza nel mondo (lo mette RifugioScena)
static var arrivo_ms := -1                # quando si è entrati (Time.get_ticks_msec), -1 = non si sa
static var come_arrivato := ""            # "morte" (rinato) o "ritorno" (tornato a piedi)
static var ultima_notte := {}             # l'esito di Rifugio.notte_passata di questo arrivo
static var memorie_viste := -1            # quante memorie dei boss c'erano all'arrivo di prima (-1 = mai)
static var memorie_nuove := false
static var ora_fissa := -1.0              # le prove la fissano


static func entra(come: String, notte: Dictionary) -> void:
	# La chiama Principale ogni volta che si arriva al rifugio.
	arrivo_ms = Time.get_ticks_msec()
	come_arrivato = come
	ultima_notte = notte
	var n := RifugioScena.memorie().size()
	memorie_nuove = memorie_viste >= 0 and n > memorie_viste
	memorie_viste = n


static func ora() -> float:
	if ora_fissa >= 0.0:
		return ora_fissa
	var passate := 0.0 if arrivo_ms < 0 else float(Time.get_ticks_msec() - arrivo_ms) / 1000.0 / SECONDI_PER_ORA
	return fmod(ORA_ARRIVO + float(Crescita.notti % 3) * 0.5 + passate, 24.0)


static func fascia(o: float = -1.0) -> String:
	var h := ora() if o < 0.0 else o
	if h >= 17.0 and h < 22.0:
		return "sera"
	if h >= 22.0 or h < 4.0:
		return "notte"
	return "alba"


static func eventi() -> Array:
	# Ciò che è successo e di cui gli ospiti parlano (chiavi delle frasi in dati/ospiti.json).
	var fuori: Array = []
	match String(ultima_notte.get("tipo", "")):
		"furto":
			fuori.append("dopo_furto")
		"incubi":
			fuori.append("dopo_incubi")
	if come_arrivato == "morte":
		fuori.append("dopo_morte")
	if memorie_nuove:
		fuori.append("dopo_boss")
	for id: String in Ospiti.ELENCO:
		if String(Ospiti.stato(id)["stato"]) == "andato":
			fuori.append("compagno_andato")
			break
	return fuori


static func punto(locale: Variant) -> Vector2:
	return origine + Vector2(float(locale[0]), float(locale[1]))


static func indice_ospite(id: String) -> int:
	# Il posto dell'ospite (lo stesso ordine di definizione()): -1 se non c'è.
	var n := 0
	for chi: String in Ospiti.ELENCO:
		if Ospiti.salvato(chi):
			if chi == id:
				return n
			n += 1
	return -1


static func giornata_di(id: String) -> Dictionary:
	# Dove sta e cosa fa adesso l'ospite: {"stato", "dove"} (coordinate del mondo), dalla sua giornata.
	var def: Dictionary = Livello.carica("rifugio")["stanze"][0]
	var i := maxi(0, indice_ospite(id))
	var sopra := riparata("scala")
	var posti: Array = def.get("posti_ospiti", []) if sopra else def.get("posti_ospiti_sotto", [])
	var casa: Array = posti[i % posti.size()] if not posti.is_empty() else [200, 432]
	var voce := Ospiti.programma(id, ora())
	var luogo := String(voce[1])
	var dove := punto(casa)
	match luogo:
		"letto":
			var letti: Array = def.get("letti", [])
			if sopra and i < letti.size():
				dove = punto(letti[i]) + Vector2(0, -12)   # disteso sul materasso (12 px sopra i piedi del letto: più su galleggiava)
		"lavoro":
			var l: Array = Ospiti.dati(id).get("lavoro", [])
			if sopra and not l.is_empty():
				dove = punto(l)
		"focolare":
			var sedili: Array = (def.get("luoghi", {}) as Dictionary).get("focolare", [])
			if not sedili.is_empty() and riparata("focolare"):
				dove = punto(sedili[i % sedili.size()])
	return {"stato": String(voce[2]), "dove": dove, "luogo": luogo}


static func percorso(da: Vector2, a: Vector2) -> Array:
	# Le tappe da un punto all'altro del rifugio: per cambiare piano si passa dalla scala (riparata).
	var sopra_da := da.y < origine.y + 320.0
	var sopra_a := a.y < origine.y + 320.0
	if sopra_da == sopra_a:
		return [a]
	var base := punto([BASE_SCALA.x, BASE_SCALA.y])
	var cima := punto([CIMA_SCALA.x, CIMA_SCALA.y])
	if sopra_da:
		return [Vector2(cima.x - 8.0, cima.y), cima + Vector2(10, 12), base, a]
	return [Vector2(base.x, base.y), cima + Vector2(10, 12), Vector2(cima.x - 8.0, cima.y), a]


# ------------------------------------------------------------------ la stanza

static func definizione() -> Dictionary:
	# Il rifugio com'è adesso: le parti riparate al loro posto, le macerie dove non lo sono ancora.
	var def: Dictionary = Livello.carica("rifugio").duplicate(true)
	var st: Dictionary = def["stanze"][0]
	var parti: Dictionary = st.get("riparazioni", {})
	for id: String in parti:
		var p: Dictionary = parti[id]
		if riparata(id):
			for chiave: String in ["piattaforme", "arredi", "torce", "postazioni", "scale"]:
				if not st.has(chiave):
					st[chiave] = []
				(st[chiave] as Array).append_array((p.get(chiave, []) as Array).duplicate(true))
		elif not RICHIEDE.has(id) or riparata(String(RICHIEDE[id])):
			var m: Array = p["macerie"]
			(st["postazioni"] as Array).append(["ripara:" + id, m[0], m[1]])
	st.erase("riparazioni")
	# Riga 46b: gli ospiti salvati. Di sopra, nelle loro stanze, se la scala è riparata; altrimenti accanto alla scala.
	var posti: Array = st.get("posti_ospiti", [[300, 216], [440, 216]]) if riparata("scala") else st.get("posti_ospiti_sotto", [[700, 432], [770, 432]])
	var n := 0
	for id: String in Ospiti.ELENCO:
		if Ospiti.salvato(id) and n < posti.size():
			(st["postazioni"] as Array).append(["ospite:" + id, posti[n][0], posti[n][1]])
			n += 1
	st.erase("posti_ospiti")
	st.erase("posti_ospiti_sotto")
	return def
