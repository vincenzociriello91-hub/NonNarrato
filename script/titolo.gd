class_name Titolo
extends CanvasLayer
# Schermata iniziale: il nome del gioco sopra la stanza in penombra (il gioco è in pausa dietro).
# Continua (solo se c'è un sogno da riprendere), Nuovo sogno, Impostazioni, Esci (solo computer). Riga 62d: il posto di
# salvataggio è una riga piccola sotto; bot e sviluppatore compaiono solo col menu sviluppatore aperto (sette tocchi sulla
# versione in basso a destra, o le due levette insieme).
# Con un controller si scorre con la croce o la leva; il tasto Indietro di Android, premuto due volte, chiude il gioco.

signal continua
signal nuovo_sogno
signal impostazioni
signal bot
signal esci
signal sviluppatore

const VOLTE_INDIETRO_S := 2.0

var tasti := {}                 # nome -> Button (li usano le prove)
var _fondo: Control
var _colonna: VBoxContainer
var occhio: Occhio
var _descrizione: Label
var _conferma: PanelContainer
var _avviso: Label
var _versione: Button
var _segno_svil: Label
var _t_indietro := -100.0


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_costruisci()
	visible = false


func _costruisci() -> void:
	_fondo = Control.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP   # sotto ci sono i tasti a schermo: non devono ricevere tocchi
	add_child(_fondo)
	_fondo.theme = Stile.tema()   # riga 48: stesso aspetto del menu e dei dialoghi

	# Penombra più scura in basso e ai lati: il nome resta leggibile sopra la stanza.
	var sfuma := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.015, 0.012, 0.02, 0.2), Color(0.015, 0.012, 0.02, 0.6), Color(0.01, 0.008, 0.012, 0.94)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.35)
	tex.fill_to = Vector2(1.1, 1.1)
	sfuma.texture = tex
	sfuma.set_anchors_preset(Control.PRESET_FULL_RECT)
	sfuma.stretch_mode = TextureRect.STRETCH_SCALE
	sfuma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(sfuma)
	_fondo.add_child(Stile.atmosfera())   # riga 58: nebbia e braci mosse dal vento dietro le voci

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(centro)
	_colonna = VBoxContainer.new()
	_colonna.custom_minimum_size = Vector2(460, 0)
	_colonna.add_theme_constant_override("separation", 12)
	centro.add_child(_colonna)

	var nome := Label.new()
	nome.text = "NON NARRATO"
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Stile.titolo(nome, 68, Stile.OSSO)
	_colonna.add_child(nome)
	var fregio := Stile.ornamento(260.0)   # riga 60: fili più corti, non arrivano al lampadario dello sfondo
	fregio.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_colonna.add_child(fregio)
	occhio = Occhio.nel_fregio(fregio)   # riga 60: lo stesso occhio dell'avvio, piccolo, al centro del fregio
	var motto := Label.new()
	motto.text = "l'ultima leggenda mai finita"
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	motto.add_theme_font_size_override("font_size", 24)
	motto.add_theme_color_override("font_color", Stile.ARGENTO)
	Stile.testo_su_scena(motto)
	_colonna.add_child(motto)
	var spazio := Control.new()
	spazio.custom_minimum_size = Vector2(0, 14)
	_colonna.add_child(spazio)

	tasti["continua"] = _tasto("Continua", continua)
	_descrizione = Label.new()
	_descrizione.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_descrizione.add_theme_font_size_override("font_size", 19)
	_descrizione.add_theme_color_override("font_color", Stile.ARGENTO)
	Stile.testo_su_scena(_descrizione)
	_colonna.add_child(_descrizione)
	tasti["nuovo"] = _tasto("Nuovo sogno", _chiedi_nuovo)
	tasti["posto"] = _tasto("", _cambia_posto)   # riga 45b: tre posti di salvataggio
	tasti["impostazioni"] = _tasto("Impostazioni", impostazioni)
	tasti["esci"] = _tasto("Esci", esci)
	tasti["esci"].visible = not OS.has_feature("mobile")   # su Android si esce col tasto Indietro
	# Riga 62d (issue #37): voci di servizio piccole e spente in fondo, solo col menu sviluppatore aperto.
	tasti["sviluppatore"] = _tasto("Sviluppatore", sviluppatore, 19)
	tasti["bot"] = _tasto("Prova automatica (bot)", bot, 19)
	for servizio: String in ["sviluppatore", "bot"]:
		tasti[servizio].modulate.a = 0.62
	# Il posto di salvataggio (riga 45b) resta, come riga piccola sotto le voci.
	_colonna.move_child(tasti["posto"], tasti["esci"].get_index())
	tasti["posto"].add_theme_font_size_override("font_size", 18)
	tasti["posto"].custom_minimum_size = Vector2(0, 40)
	tasti["posto"].modulate.a = 0.7

	_avviso = Label.new()
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.add_theme_font_size_override("font_size", 20)
	_avviso.add_theme_color_override("font_color", Stile.TESTO_SCELTO)
	Stile.testo_su_scena(_avviso)
	_avviso.modulate.a = 0.0
	_colonna.add_child(_avviso)

	_versione = Button.new()   # riga 62d: sette tocchi (o A sette volte col controller) aprono il menu sviluppatore
	_versione.flat = true
	_versione.focus_mode = Control.FOCUS_ALL
	_versione.anchor_left = 1.0
	_versione.anchor_top = 1.0
	_versione.anchor_right = 1.0
	_versione.anchor_bottom = 1.0
	_versione.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_versione.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_versione.offset_right = -14.0
	_versione.offset_bottom = -6.0
	_versione.add_theme_font_size_override("font_size", 16)
	for colore: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_versione.add_theme_color_override(colore, Stile.TESTO_SPENTO)
	_versione.pressed.connect(_tocco_versione)
	_fondo.add_child(_versione)
	_segno_svil = Label.new()
	_segno_svil.text = "◆ sviluppatore"
	_segno_svil.add_theme_font_size_override("font_size", 16)
	_segno_svil.add_theme_color_override("font_color", Stile.TESTO_SPENTO)
	_segno_svil.anchor_top = 1.0
	_segno_svil.anchor_bottom = 1.0
	_segno_svil.offset_left = 22.0
	_segno_svil.offset_top = -40.0
	_segno_svil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(_segno_svil)

	_costruisci_conferma()


func _tasto(testo: String, azione: Variant, grandezza: int = 25) -> Button:
	# Riga 48, riga 62d: voci di solo testo; quella scelta ha la fiammella e il filo (Stile.voce).
	var b := Button.new()
	b.text = testo
	Stile.voce(b, grandezza)
	b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
	if azione is Signal:
		b.pressed.connect(func() -> void: (azione as Signal).emit())
	else:
		b.pressed.connect(azione as Callable)
	_colonna.add_child(b)
	return b


func _tocco_versione() -> void:
	var mancano := Menu.tocco_segreto()
	var testo := Menu.testo_tocchi(mancano)
	if testo != "":
		_mostra_avviso(testo)
	if mancano == 0:
		_aggiorna_sviluppatore()


func _input(evento: InputEvent) -> void:
	if visible and not in_conferma() and Menu.combinazione_segreta(evento):
		_mostra_avviso(Menu.testo_tocchi(0))
		_aggiorna_sviluppatore()
		get_viewport().set_input_as_handled()


func _aggiorna_sviluppatore() -> void:
	var aperto: bool = Impostazioni.leggi("gioco/sviluppatore")
	tasti["sviluppatore"].visible = aperto
	tasti["bot"].visible = aperto
	_segno_svil.visible = aperto


func _mostra_avviso(testo: String) -> void:
	_avviso.text = testo
	_avviso.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_avviso, "modulate:a", 0.0, 0.5)


func _costruisci_conferma() -> void:
	_conferma = PanelContainer.new()
	_conferma.add_theme_stylebox_override("panel", Stile.pannello(0.97))
	_conferma.set_anchors_preset(Control.PRESET_CENTER)
	_conferma.visible = false
	_fondo.add_child(_conferma)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_conferma.add_child(v)
	var testo := Label.new()
	testo.text = "Il sogno in corso finirà.\nLe nemesi e i caduti ricordano comunque."
	testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(testo)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 14)
	riga.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(riga)
	var si := Button.new()
	si.text = "Nuovo sogno"
	si.custom_minimum_size = Vector2(220, 60)
	si.pressed.connect(func() -> void:
		Suoni.suona("ui_tocco")
		_conferma.visible = false
		nuovo_sogno.emit())
	riga.add_child(si)
	var no := Button.new()
	no.text = "Annulla"
	no.custom_minimum_size = Vector2(220, 60)
	no.pressed.connect(_chiudi_conferma)
	riga.add_child(no)
	tasti["conferma_si"] = si
	tasti["conferma_no"] = no


func _cambia_posto() -> void:
	Salvataggio.cambia_posto(Salvataggio.posto() % Salvataggio.POSTI + 1)
	mostra()


func _testo_posto() -> String:
	return "%s %d di %d" % [tr("Posto di salvataggio"), Salvataggio.posto(), Salvataggio.POSTI]


func mostra() -> void:
	tasti["posto"].text = _testo_posto()
	var c_e := Partita.esiste()
	tasti["continua"].visible = c_e
	_descrizione.visible = c_e
	_descrizione.text = Partita.descrizione()
	_versione.text = "Versione %s" % Aggiornatore.versione_attuale
	_aggiorna_sviluppatore()
	_conferma.visible = false
	_avviso.modulate.a = 0.0
	occhio.leggi_stato()   # riga 60: morti, scelte e nemesi di adesso
	visible = true
	_colonna.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_colonna, "modulate:a", 1.0, 0.8)
	riprendi_focus()


func nascondi() -> void:
	visible = false
	_conferma.visible = false


func riprendi_focus() -> void:
	if not visible:
		return
	var primo: Button = tasti["continua"] if tasti["continua"].visible else tasti["nuovo"]
	primo.grab_focus.call_deferred()


func in_conferma() -> bool:
	return _conferma.visible


func _chiedi_nuovo() -> void:
	if not Partita.esiste():
		nuovo_sogno.emit()
		return
	_conferma.visible = true
	_conferma.reset_size()
	_conferma.position = (_fondo.size - _conferma.size) * 0.5
	(tasti["conferma_no"] as Button).grab_focus.call_deferred()


func _chiudi_conferma() -> void:
	Suoni.suona("ui_indietro")
	_conferma.visible = false
	(tasti["nuovo"] as Button).grab_focus.call_deferred()


func indietro() -> bool:
	# Tasto Indietro di Android sul titolo: chiude la conferma; altrimenti la prima volta avvisa, la seconda esce.
	# Torna true se il gioco deve chiudersi.
	if _conferma.visible:
		_chiudi_conferma()
		return false
	var adesso := Time.get_ticks_msec() / 1000.0
	if adesso - _t_indietro <= VOLTE_INDIETRO_S:
		return true
	_t_indietro = adesso
	_mostra_avviso("Premi di nuovo Indietro per uscire")
	return false
