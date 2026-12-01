class_name Ospiti
extends RefCounted
# Riga 46b (spunti da This War of Mine, Vincenzo 01/12/2026): le leggende salvate nel sogno vivono nel rifugio.
# Ognuna ha una storia, un bisogno a ogni sogno, un umore (0-100) che sale se l'aiuti e scende se la trascuri, se torni
# da un sogno in cui il Dormiente era agitato e se sei crudele (riga 46c). Contenta dà un dono per il sogno; a zero se ne
# va per sempre. Alla fine del gioco ognuna ha il suo epilogo (Finale.pagine). Stato in Crescita.ospiti (per posto).
# Stati: "" = mai incontrata (o lasciata lì), "salvato" = nel rifugio, "andato" = se n'è andata, "derubato" = derubata.

const ELENCO := {
	# id: [nome, foglio, tinta, posto nella stanza di prova, dono quando è contenta, posa ferma [animazione, frazione]]
	# Pose pacifiche (da fermi in piedi con l'arma sembravano nemici): il Cantore seduto contro il muro (a metà del
	# risveglio del Sepolto), la Lavandaia inginocchiata come a lavare (il mago accucciato del passo d'ombra).
	"cantore": ["Il Cantore", "scheletro", Color(0.86, 0.8, 0.72), Vector2(360, 1040), "il Dormiente si agita più piano", ["risveglio", 0.6]],
	"lavandaia": ["La Lavandaia", "mago", Color(0.72, 0.86, 1.08), Vector2(538, 1040), "un cuore in più", ["svanisce", 0.55]],
}
const UMORE_INIZIO := 60
const CONTENTA := 60
const AIUTO := 25           # un bisogno soddisfatto
const TRASCURATA := 15      # un sogno col bisogno lasciato lì
const PAURA := 5            # tornare da un sogno in cui il Dormiente era agitato (2 o più)
const BISOGNI := {
	# id: [cosa chiede, quanto]
	"monete": ["monete", 6],
	"materiali": ["materiali", 2],
	"essenza": ["essenza", 5],
}


static func stato(id: String) -> Dictionary:
	Crescita.carica()
	if not Crescita.ospiti.has(id):
		Crescita.ospiti[id] = {"stato": "", "umore": UMORE_INIZIO, "bisogno": "", "trascurata": 0}
	return Crescita.ospiti[id]


static func nome(id: String) -> String:
	return String(ELENCO[id][0]) if ELENCO.has(id) else id


static func salvato(id: String) -> bool:
	return String(stato(id)["stato"]) == "salvato"


static func da_incontrare(id: String) -> bool:
	return String(stato(id)["stato"]) == ""


static func contento(id: String) -> bool:
	return salvato(id) and int(stato(id)["umore"]) >= CONTENTA


static func salva_ospite(id: String) -> void:
	var s := stato(id)
	s["stato"] = "salvato"
	s["umore"] = UMORE_INIZIO
	s["bisogno"] = ""
	Crescita.salva()
	Rapporto.conta("ospiti_salvati")


static func cambia_umore(id: String, quanto: int) -> void:
	var s := stato(id)
	if String(s["stato"]) != "salvato":
		return
	s["umore"] = clampi(int(s["umore"]) + quanto, 0, 100)
	if int(s["umore"]) <= 0:
		s["stato"] = "andato"
		Rapporto.conta("ospiti_andati")
		Crescita.scrivi_diario("%s se n'è andato nella notte. Il suo giaciglio è freddo." % nome(id))
		Crescita.momento_cupo = true   # riga 46d: un momento a carboncino al prossimo sguardo sul mondo
	Crescita.salva()


static func a_tutti(quanto: int) -> void:
	for id: String in ELENCO:
		cambia_umore(id, quanto)


static func nuovo_sogno(agitazione: int, caso: RandomNumberGenerator = null) -> void:
	# Fra un sogno e l'altro: chi aveva un bisogno non soddisfatto si intristisce, chi torna da un sogno agitato fa
	# paura, poi a ognuno un bisogno nuovo.
	var c := caso if caso != null else RandomNumberGenerator.new()
	if caso == null:
		c.randomize()
	for id: String in ELENCO:
		if not salvato(id):
			continue
		var s := stato(id)
		if String(s["bisogno"]) != "":
			s["trascurata"] = int(s["trascurata"]) + 1
			cambia_umore(id, -TRASCURATA)
		if agitazione >= 2:
			cambia_umore(id, -PAURA)
		if salvato(id):
			s["bisogno"] = BISOGNI.keys()[c.randi() % BISOGNI.size()]
	Crescita.salva()


static func bisogno(id: String) -> String:
	return String(stato(id)["bisogno"]) if salvato(id) else ""


static func descrivi_bisogno(id: String) -> String:
	var b := bisogno(id)
	if b == "":
		return ""
	return "%d %s" % [int(BISOGNI[b][1]), String(BISOGNI[b][0])]


static func puoi_dare(id: String, g: Giocatore) -> bool:
	var b := bisogno(id)
	if b == "":
		return false
	var n := int(BISOGNI[b][1])
	match b:
		"monete":
			return g != null and g.monete >= n
		"materiali":
			return Crescita.materiali >= n
		"essenza":
			return Crescita.essenza >= n
	return false


static func dai(id: String, g: Giocatore) -> bool:
	if not puoi_dare(id, g):
		return false
	var b := bisogno(id)
	var n := int(BISOGNI[b][1])
	match b:
		"monete":
			g.monete -= n
			g.armi_cambiate.emit()
		"materiali":
			Crescita.materiali -= n
		"essenza":
			Crescita.essenza -= n
	stato(id)["bisogno"] = ""
	stato(id)["trascurata"] = 0
	cambia_umore(id, AIUTO)
	Rapporto.conta("bisogni_soddisfatti")
	return true


static func umore_in_parole(id: String) -> String:
	var u := int(stato(id)["umore"])
	if u >= 80:
		return "sereno"
	if u >= CONTENTA:
		return "contento"
	if u >= 30:
		return "inquieto"
	return "disperato"


# ------------------------------------------------------------------ doni (quando sono contenti)

static func rallenta_agitazione() -> float:
	return 1.5 if contento("cantore") else 1.0


static func vita_in_piu() -> int:
	return 1 if contento("lavandaia") else 0


# ------------------------------------------------------------------ epiloghi

static func epiloghi() -> Array:
	# Una pagina per ogni leggenda incontrata (e la Velata), secondo come è andata.
	var testi: Dictionary = Dialogo.testi().get("epiloghi", {})
	var fuori: Array = []
	for id: String in ELENCO:
		var s := stato(id)
		var chiave := String(s["stato"])
		if chiave == "salvato":
			chiave = "contento" if int(s["umore"]) >= CONTENTA else "triste"
		elif chiave == "":
			chiave = "mai"
		var voce: Dictionary = testi.get(id, {})
		if voce.has(chiave):
			fuori.append(String(voce[chiave]))
	var velata: Dictionary = testi.get("velata", {})
	var kv := "tradita" if Npc.tradita() else ("salvata" if Npc.salvata() else "mai")
	if velata.has(kv):
		fuori.append(String(velata[kv]))
	return fuori
