class_name Consigli
extends Label
# Riga 44 (fase 14.6): il primo avvio. Chi gioca impara i comandi giocando: un consiglio breve alla volta in basso, che
# sparisce quando la mossa è stata usata (e non torna). Le mosse imparate stanno in user://consigli.cfg; l'interruttore
# "gioco/consigli" li spegne, e riaccenderlo li fa ricominciare da capo. Col bot e nelle prove non compaiono
# (attivo_in_prova per i controlli automatici).

const PERCORSO := "user://consigli.cfg"
# [id, tastiera, controller, tocco, contatore del rapporto che dice che la mossa è stata usata ("" = la controlla il codice)]
const LEZIONI := [
	["muovi", "A e D per muoverti", "Levetta sinistra per muoverti", "Trascina la leva a sinistra per muoverti", ""],
	["salta", "Spazio per saltare", "A per saltare", "Tocca «Salto»: tienilo premuto per saltare più in alto", "salti"],
	["attacca", "J per colpire", "X per colpire", "Tocca «Colpo» per colpire, tienilo premuto per caricare", "attacchi"],
	["rotola", "K per rotolare (si passa attraverso i colpi)", "B per rotolare (si passa attraverso i colpi)",
			"Tocca «Rotola» per passare attraverso i colpi", "rotolate"],
	["afferra", "E vicino a leve, forzieri e altari", "LB vicino a leve, forzieri e altari", "Tocca «Afferra» vicino a leve, forzieri e altari", ""],
	["fiasca", "R per bere dalla fiasca", "Back per bere dalla fiasca", "Tocca «Fiasca» per bere e curarti", "fiasche_bevute"],
	["tira", "I per tirare", "RB per tirare", "Tocca «Tira» per colpire da lontano", "tiri"],
]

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
	if Salvataggio.leggi_cfg(cfg, PERCORSO) == OK:
		imparate = cfg.get_value("consigli", "imparate", [])


func _salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("consigli", "imparate", imparate)
	Salvataggio.scrivi_cfg(cfg, PERCORSO)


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
		match id:
			"afferra":
				if g.cosa_vicina() == "":
					continue   # si consiglia solo quando c'è qualcosa da afferrare
			"fiasca":
				if g.fiasche <= 0 or g.vita > g.vita_massima() / 2:
					continue   # solo quando serve
		return l
	return []


func _process(_delta: float) -> void:
	var spento: bool = not Impostazioni.leggi("gioco/consigli") or ((Dispositivo.in_prova or Dispositivo.bot_attivo) and not attivo_in_prova)
	var g := _giocatore()
	if spento or g == null:
		_mostra("")
		return
	if _partenza_x == INF:
		_partenza_x = g.global_position.x
	# Le mosse fatte valgono anche se il consiglio non era ancora comparso.
	for l: Array in LEZIONI:
		var contatore := String(l[4])
		if contatore != "" and Rapporto.contatore(contatore) > 0 and not imparate.has(String(l[0])):
			impara(String(l[0]))
	if not imparate.has("muovi") and absf(g.global_position.x - _partenza_x) > 120.0:
		impara("muovi")
	if _attuale == "afferra" and Input.is_action_just_pressed("afferra"):
		impara("afferra")
	var l := _prossimo(g)
	if l.is_empty():
		_mostra("")
		return
	var testo := String(l[3]) if Controlli.touch else (String(l[2]) if Controlli.controller != "" else String(l[1]))
	_attuale = String(l[0])
	_mostra(testo)


func _mostra(testo: String) -> void:
	if testo == "":
		_attuale = ""
		modulate.a = move_toward(modulate.a, 0.0, 0.05)
		return
	text = testo
	modulate.a = move_toward(modulate.a, 0.9, 0.05)
