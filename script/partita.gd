extends Node
# La partita in corso (il sogno di adesso), per il tasto "Continua" della schermata iniziale.
# Si salva a ogni nuova ondata, a ogni nuovo sogno, ogni 20 secondi di gioco, quando il gioco va in secondo
# piano (Android può chiuderlo da lì senza avvisare) e quando si torna al titolo. Scrittura sicura: Salvataggio.
# Cosa resta fra un sogno e l'altro (nemesi, veterani, aspetto, tesori) sta già in Memoria ed Equipaggiamento:
# qui c'è solo il sogno di adesso. Riprendendo si riparte dall'inizio della stanza, all'ondata salvata.

const VERSIONE := 2   # riga 36: 2 = mondo, livello e seme del livello
const OGNI := 20.0

var percorso := "user://partita.cfg"   # le prove usano un file a parte
var dati := {}                          # vuoto = nessuna partita da riprendere
var attiva := false                     # si salva solo mentre chi gioca sta giocando (no titolo, no bot, no prove)
var salvataggi := 0
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	percorso = Salvataggio.nel_posto("partita.cfg")   # riga 45b: il posto scelto
	carica()


func carica() -> void:
	var cfg := ConfigFile.new()
	dati = {}
	if Salvataggio.leggi_cfg(cfg, percorso) != OK:
		return
	var versione := int(cfg.get_value("partita", "versione", 0))
	var letti: Variant = cfg.get_value("partita", "dati", {})
	if versione < 1 or versione > VERSIONE or not letti is Dictionary or not (letti as Dictionary).has("sogno"):
		return   # formato sconosciuto: meglio nessuna partita che una partita sbagliata
	dati = converti(letti, versione)


func converti(vecchi: Dictionary, versione: int) -> Dictionary:
	# Riga 36: un salvataggio di una versione vecchia si porta al formato di adesso invece di scartarlo.
	# Un formato nuovo = VERSIONE + 1 e un passo qui sotto (la prova parte dalla versione 1).
	var d := vecchi.duplicate(true)
	if versione < 2:
		d["mondo"] = 0
		d["livello"] = 0
		d["seme"] = 0
	return d


func esiste() -> bool:
	return not dati.is_empty()


func salva(principale: Node) -> bool:
	# Fotografa il sogno di adesso dalla scena principale (sogno, stanza, giocatore).
	if principale == null or not "stanza" in principale:
		return false
	var stanza: Stanza = principale.get("stanza")
	if not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return false
	var g := stanza.giocatore
	if g.stato == Giocatore.Stato.MORTO:
		return false   # durante la morte si salva dopo, a sogno nuovo
	dati = {
		"sogno": int(principale.get("sogno")),
		"ondata": stanza.ondata,
		"completato": stanza.sogno_completato,
		"vita": g.vita,
		"energia": g.energia,
		"munizioni": g.munizioni.duplicate(),
		"arma": g.arma_distanza,
		"mondo": int(principale.get("mondo_attuale")),
		"livello": int(principale.get("livello_attuale")),
		"seme": int(principale.get("seme_livello")),
		"fiasche": g.fiasche,
		"monete": g.monete,
		"rifugio": bool(principale.get("in_rifugio")),
		"spedizione": String((principale.get("livello_attivo") as Dictionary).get("spedizione", "")),
		"area_finita": int(principale.get("area_finita_nel_sogno")),   # revisione 62, scelta 7: il Custode una volta per sogno
		"riposo": [principale.get("punto_riposo").x, principale.get("punto_riposo").y] if principale.get("punto_riposo") is Vector2 else [],
		"quando": Time.get_unix_time_from_system(),
	}
	var cfg := ConfigFile.new()
	cfg.set_value("partita", "versione", VERSIONE)
	cfg.set_value("partita", "dati", dati)
	_t = 0.0
	var ok := Salvataggio.scrivi_cfg(cfg, percorso)
	if ok:
		salvataggi += 1
		if Crescita.ultimo_sogno != int(dati["sogno"]):
			Crescita.ultimo_sogno = int(dati["sogno"])   # revisione 62 (scelta 3): resta anche se la partita si cancella
			Crescita.salva()
	return ok


func applica(stanza: Stanza) -> void:
	# Rimette nel giocatore della stanza appena creata quello che aveva (la stanza è già all'ondata giusta).
	if not esiste() or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	var g := stanza.giocatore
	g.vita = clampi(int(dati.get("vita", g.vita_massima())), 1, g.vita_massima())   # revisione 62 (01 C-07): i cuori in più restano
	g.energia = clampf(float(dati.get("energia", Giocatore.ENERGIA_MASSIMA)), 0.0, Giocatore.ENERGIA_MASSIMA)
	var m: Variant = dati.get("munizioni", {})
	if m is Dictionary:
		for tipo: String in Giocatore.MUNIZIONI_MASSIME:
			g.munizioni[tipo] = clampi(int((m as Dictionary).get(tipo, g.munizioni[tipo])), 0, g.munizioni_massime(tipo))
	g.fiasche = clampi(int(dati.get("fiasche", g.fiasche_massime())), 0, g.fiasche_massime())
	g.monete = maxi(0, int(dati.get("monete", 0)))
	var r: Variant = dati.get("riposo", [])
	if r is Array and (r as Array).size() == 2:
		g.position = Vector2(float(r[0]), float(r[1]))   # riga 41: si riprende dall'ultimo altare del riposo
	# Riga 51: il tiro segue l'arma in mano (salvata con l'equipaggiamento): "arma" dei salvataggi vecchi non si usa più.


func cancella() -> void:
	Salvataggio.cancella(percorso)
	dati = {}


func descrizione() -> String:
	# Per il tasto "Continua": "Sogno 3 · seconda ondata".
	if not esiste():
		return ""
	var nomi := ["", "prima", "seconda", "terza", "quarta", "quinta", "sesta"]
	var o := int(dati.get("ondata", 1))
	var testo := "Sogno %d · %s ondata" % [int(dati.get("sogno", 1)), nomi[o] if o < nomi.size() else str(o) + "ª"]
	if bool(dati.get("completato", false)):
		testo = "Sogno %d · tutte le ondate superate" % int(dati.get("sogno", 1))
	if int(dati.get("livello", 0)) > 0 or int(dati.get("mondo", 0)) > 0:
		var d := Percorso.livello(int(dati.get("mondo", 0)), int(dati.get("livello", 0)))
		testo = "Sogno %d · %s" % [int(dati.get("sogno", 1)), String(d.get("nome", ""))]
	return testo


func _process(delta: float) -> void:
	if not attiva or get_tree().paused:
		return
	_t += delta
	if _t >= OGNI:
		salva(get_tree().current_scene)


func _notification(cosa: int) -> void:
	if cosa in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if attiva and is_inside_tree():
			salva(get_tree().current_scene)
