class_name Titolo
extends CanvasLayer
# Schermata iniziale: il nome del gioco sopra la stanza in penombra (il gioco è in pausa dietro).
# Continua (solo se c'è un sogno da riprendere), Nuovo sogno, Impostazioni, Fai giocare il bot, Esci (solo computer).
# Con un controller si scorre con la croce o la leva; il tasto Indietro di Android, premuto due volte, chiude il gioco.

signal continua
signal nuovo_sogno
signal impostazioni
signal bot
signal esci

const VOLTE_INDIETRO_S := 2.0

var tasti := {}                 # nome -> Button (li usano le prove)
var _fondo: Control
var _colonna: VBoxContainer
var occhio: Occhio
var _descrizione: Label
var _conferma: PanelContainer
var _avviso: Label
var _versione: Label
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
	tasti["bot"] = _tasto("Fai giocare il bot", bot)
	tasti["esci"] = _tasto("Esci", esci)
	tasti["esci"].visible = not OS.has_feature("mobile")   # su Android si esce col tasto Indietro
	# Controllo da capo (riga 48, "voci del bot nel titolo"): il bot resta (serve alle prove sul telefono), ma come voce
	# di servizio in fondo, più piccola e spenta: fra le voci di chi gioca stonava. Scelta di Claude, Vincenzo può cambiarla.
	_colonna.move_child(tasti["bot"], -1)
	tasti["bot"].text = "Prova automatica (bot)"
	tasti["bot"].add_theme_font_size_override("font_size", 17)
	tasti["bot"].custom_minimum_size = Vector2(0, 40)
	tasti["bot"].modulate.a = 0.62

	_avviso = Label.new()
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.add_theme_font_size_override("font_size", 20)
	_avviso.add_theme_color_override("font_color", Stile.TESTO_SCELTO)
	Stile.testo_su_scena(_avviso)
	_avviso.modulate.a = 0.0
	_colonna.add_child(_avviso)

	_versione = Label.new()
	_versione.anchor_left = 1.0
	_versione.anchor_top = 1.0
	_versione.anchor_right = 1.0
	_versione.anchor_bottom = 1.0
	_versione.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_versione.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_versione.offset_right = -22.0
	_versione.offset_bottom = -14.0
	_versione.add_theme_font_size_override("font_size", 16)
	_versione.add_theme_color_override("font_color", Stile.TESTO_SPENTO)
	_fondo.add_child(_versione)

	_costruisci_conferma()


func _tasto(testo: String, azione: Variant) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size = Vector2(0, 54)
	b.focus_mode = Control.FOCUS_ALL
	# Riga 48: voci di solo testo (come in Blasphemous e Hollow Knight); la voce scelta ha due fili cremisi ai lati e
	# il fondo appena scaldato. Niente più scatole viola.
	var normale := StyleBoxEmpty.new()
	normale.content_margin_top = 8
	normale.content_margin_bottom = 8
	var acceso := StyleBoxFlat.new()
	acceso.bg_color = Color(0.22, 0.05, 0.07, 0.42)
	acceso.border_color = Stile.CREMISI
	acceso.border_width_left = 2
	acceso.border_width_right = 2
	acceso.content_margin_top = 8
	acceso.content_margin_bottom = 8
	for stato: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(stato, normale)
	for stato: String in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(stato, acceso)
	b.add_theme_font_override("font", Stile.carattere_titoli())
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_color_override("font_color", Stile.TESTO)
	b.add_theme_color_override("font_outline_color", Stile.CONTORNO)
	b.add_theme_constant_override("outline_size", 6)
	b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
	if azione is Signal:
		b.pressed.connect(func() -> void: (azione as Signal).emit())
	else:
		b.pressed.connect(azione as Callable)
	_colonna.add_child(b)
	return b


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
	_avviso.text = "Premi di nuovo Indietro per uscire"
	_avviso.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(_avviso, "modulate:a", 0.0, 0.5)
	return false
