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
}
const ORDINE := ["focolare", "scala", "dispensa"]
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
	return n


static func perdi_zaino() -> int:
	# Morendo: quello che si portava addosso resta nel sogno.
	Crescita.carica()
	var n := Crescita.zaino
	if n > 0:
		Crescita.zaino = 0
		Crescita.salva()
		Rapporto.conta("materiali_persi", n)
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


# ------------------------------------------------------------------ la stanza

static func definizione() -> Dictionary:
	# Il rifugio com'è adesso: le parti riparate al loro posto, le macerie dove non lo sono ancora.
	var def: Dictionary = Livello.carica("rifugio").duplicate(true)
	var st: Dictionary = def["stanze"][0]
	var parti: Dictionary = st.get("riparazioni", {})
	for id: String in parti:
		var p: Dictionary = parti[id]
		if riparata(id):
			for chiave: String in ["piattaforme", "arredi", "torce", "postazioni"]:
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
