class_name Consigli
extends Label
# Riga 44 (fase 14.6): il primo avvio. Chi gioca impara i comandi giocando: un consiglio breve alla volta in basso, che
# sparisce quando la mossa è stata usata (e non torna). Le mosse imparate stanno in user://consigli.cfg; l'interruttore
# "gioco/consigli" li spegne, e riaccenderlo li fa ricominciare da capo. Col bot e nelle prove non compaiono
# (attivo_in_prova per i controlli automatici).

# [id, testo con i tasti ({azione} = il tasto di quell'azione, da Controlli.tasto_di: segue la riassegnazione della riga
# 45a), testo per il tocco, contatori del rapporto che dicono che la mossa è stata usata ([] = la controlla il codice)].
# Controllo da capo (02/12/2026): i tasti non sono più scritti fissi; "tira" solo con un'arma da tiro in mano (riga 51);
# lezioni nuove per scatto, parata, cambio d'arma, arrampicata, nuoto e àncora, ognuna quando serve.
const LEZIONI := [
	["muovi", "", "Trascina la leva a sinistra per muoverti", []],
	["salta", "{salta} per saltare: tienilo premuto per saltare più in alto", "Tocca «Salto»: tienilo premuto per saltare più in alto", ["salti"]],
	["attacca", "{attacca} per colpire, tienilo premuto per caricare", "Tocca «Colpo» per colpire, tienilo premuto per caricare", ["attacchi"]],
	["rotola", "{rotola} per rotolare: si passa attraverso i colpi", "Tocca «Rotola» per passare attraverso i colpi", ["rotolate"]],
	["scatta", "{schiva} per scattare via da un colpo", "Tocca «Schiva» per scattare via da un colpo", ["scatti_avanti", "scatti_indietro"]],
	["afferra", "{afferra} vicino a leve, forzieri e altari", "Tocca «Afferra» vicino a leve, forzieri e altari", []],
	["parata", "Con lo scudo: {schiva} da fermo per parare, appena prima del colpo per rimandarlo indietro",
			"Con lo scudo: tocca «Schiva» da fermo per parare", ["parate_tentate"]],
	["fiasca", "{fiasca} per bere dalla fiasca e curarti", "Tocca «Fiasca» per bere e curarti", ["fiasche_bevute"]],
	["cambia_arma", "{cambia_arma} per passare a un'altra arma", "Tocca il tasto dell'arma per passare a un'altra", ["cambi_arma"]],
	["tira", "{tira} per colpire da lontano con l'arma in mano", "Tocca «Tira» per colpire da lontano", ["tiri"]],
	["arrampica", "Salta verso la parete ruvida per aggrapparti; su e giù per salire, la stamina cala",
			"Salta verso la parete ruvida per aggrapparti; la stamina cala", ["arrampicate"]],
	["nuota", "Sott'acqua il respiro cala: torna a galla e {salta} per uscire", "Sott'acqua il respiro cala: torna a galla e tocca «Salto» per uscire",
			["uscite_dall_acqua"]],
	["ancora", "Tieni premuto {ancora} per resistere alla corrente", "Tieni premuto «Àncora» per resistere alla corrente", []],
]
# Pulsanti del controller che stanno su un grilletto (asse), che tasto_di non vede.
const GRILLETTI := {"cambia_arma": "LT", "tira": "RB"}


var imparate: Array = []
var attivo_in_prova := false
var _attuale := ""
var _partenza_x := INF


func _ready() -> void:
	add_to_group("consigli")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	anchor_left = 0.25
	anchor_right = 0.75
	anchor_top = 0.87   # riga 48 (revisione): a 0,74 passava sopra il personaggio; qui sta fra la leva e i tasti
	anchor_bottom = 0.93
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 22)
	add_theme_color_override("font_color", Hud.TESTO)
	add_theme_color_override("font_color", Stile.TESTO)
	Stile.testo_su_scena(self)
	modulate.a = 0.0
	_carica()
	Impostazioni.cambiata.connect(_su_impostazione)


func _carica() -> void:
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, Salvataggio.file("consigli.cfg")) == OK:
		imparate = cfg.get_value("consigli", "imparate", [])


func _salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("consigli", "imparate", imparate)
	Salvataggio.scrivi_cfg(cfg, Salvataggio.file("consigli.cfg"))


func ricomincia() -> void:
	imparate = []
	_partenza_x = INF   # il movimento si misura da dove si è adesso
	_salva()


func _su_impostazione(chiave: String) -> void:
	if chiave == "gioco/consigli" and Impostazioni.leggi("gioco/consigli"):
		ricomincia()   # riaccesi: si rivedono da capo


func attuale() -> String:
	return _attuale


func impara(id: String) -> void:
	if not imparate.has(id):
		imparate.append(id)
		_salva()
		Rapporto.conta("consigli_imparati")


func _giocatore() -> Giocatore:
	return get_tree().get_first_node_in_group("giocatore") as Giocatore


func _prossimo(g: Giocatore) -> Array:
	for l: Array in LEZIONI:
		var id := String(l[0])
		if imparate.has(id):
			continue
		if not _serve(id, g):
			continue
		return l
	return []


func _serve(id: String, g: Giocatore) -> bool:
	# Si consiglia una mossa solo quando c'è da usarla. Nuotando rotolare, scattare, parare e arrampicarsi non si
	# può (foto della 0.1.129: "scatta via da un colpo" compariva sott'acqua).
	if g.in_acqua and id in ["salta", "rotola", "scatta", "parata", "arrampica", "afferra"]:
		return false
	match id:
		"afferra":
			return g.cosa_vicina() != ""
		"fiasca":
			return g.fiasche > 0 and g.vita <= g.vita_massima() / 2
		"parata":
			return g._ha_scudo()
		"cambia_arma":
			return g.armi_a_disposizione().size() > 1 and imparate.has("attacca")
		"tira":
			return g.arma_distanza != ""
		"arrampica":
			var st := g.get_parent() as Stanza
			return st != null and not st.zona_scalabile(g.global_position + Vector2(float(g.verso) * 24.0, -20.0)).is_empty()
		"nuota":
			return g.in_acqua
		"ancora":
			return g.in_forza
		"scatta":
			return imparate.has("rotola")
	return true


func testo_di(l: Array) -> String:
	# Il testo per il modo di giocare di adesso, coi tasti veri (anche riassegnati).
	if Controlli.touch:
		if String(l[0]) == "afferra":
			# Revisione del 02/12: il tasto a schermo cambia nome (Leggi, Parla, Riposa...): il consiglio usa quel nome.
			var g := _giocatore()
			var nome := g.cosa_vicina() if g != null else ""
			if nome != "" and nome != "Afferra":
				return "Tocca «%s» qui accanto" % nome
		return String(l[2])
	var con_pad := Controlli.controller != ""
	if String(l[0]) == "muovi":
		return "Levetta sinistra per muoverti" if con_pad else "%s e %s per muoverti" % [Controlli.tasto_di("sinistra", false),
				Controlli.tasto_di("destra", false)]
	var testo := String(l[1])
	for azione: String in Controlli.RIASSEGNABILI:
		var segno := "{%s}" % azione
		if testo.contains(segno):
			var tasto := Controlli.tasto_di(azione, con_pad)
			if tasto == "—" and con_pad:
				tasto = String(GRILLETTI.get(azione, tasto))
			testo = testo.replace(segno, tasto)
	return testo


func _process(_delta: float) -> void:
	var spento: bool = not Impostazioni.leggi("gioco/consigli") or ((Dispositivo.in_prova or Dispositivo.bot_attivo) and not attivo_in_prova) \
			or Salvataggio.cartella == Salvataggio.CARTELLA_STRUMENTI   # le foto degli strumenti partono da una cartella pulita
	var g := _giocatore()
	if spento or g == null:
		_mostra("")
		return
	if _partenza_x == INF:
		_partenza_x = g.global_position.x
	# Le mosse fatte valgono anche se il consiglio non era ancora comparso.
	for l: Array in LEZIONI:
		if imparate.has(String(l[0])):
			continue
		for contatore: String in l[3]:
			if Rapporto.contatore(contatore) > 0:
				impara(String(l[0]))
				break
	if not imparate.has("muovi") and absf(g.global_position.x - _partenza_x) > 120.0:
		impara("muovi")
	if _attuale == "afferra" and Input.is_action_just_pressed("afferra"):
		impara("afferra")
	if _attuale == "ancora" and g.ancorato:
		impara("ancora")
	# Con la barra di un boss in basso il consiglio sale sotto il messaggio (in basso le scritte si sovrapponevano).
	var hud := get_parent()
	var con_boss: bool = hud != null and float(hud.get("boss_vita") if hud.get("boss_vita") != null else -1.0) >= 0.0
	anchor_top = 0.2 if con_boss else 0.87
	anchor_bottom = 0.26 if con_boss else 0.93
	var l := _prossimo(g)
	if l.is_empty():
		_mostra("")
		return
	_attuale = String(l[0])
	_mostra(testo_di(l))


func _mostra(testo: String) -> void:
	if testo == "":
		_attuale = ""
		modulate.a = move_toward(modulate.a, 0.0, 0.05)
		return
	text = testo
	modulate.a = move_toward(modulate.a, 0.9, 0.05)
