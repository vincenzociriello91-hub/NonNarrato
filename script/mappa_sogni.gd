class_name MappaSogni
extends CanvasLayer
# Riga 47b: la mappa dei sogni del portale del rifugio (come la mappa dei luoghi di This War of Mine). Il rifugio in
# basso, la strada principale in alto, le spedizioni ai lati; scegliendo un luogo si leggono cosa si trova, il pericolo
# e la lunghezza, poi si parte. Tocco, controller e tastiera (i luoghi sono pulsanti). Col bot e nelle prove la scelta la
# prende da Dialogo.prossime_scelte (indice fra i luoghi disponibili; oltre l'ultimo = resta).

signal scelto(indice: int)

const CARTA := Color(0.16, 0.14, 0.13, 1.0)
const INCHIOSTRO := Color(0.72, 0.66, 0.56)
const ACCENTO := Color(0.78, 0.22, 0.2)

var luoghi: Array = []
var _info: Label
var _fondo: Control


static func scegli_luogo(albero: SceneTree) -> Dictionary:
	var luoghi_ora := Luoghi.disponibili()
	var d := albero.get_first_node_in_group("dialogo") as Dialogo
	if (Dispositivo.bot_attivo or Dispositivo.in_prova) and (d == null or not d.forza_attesa):
		var i := int(d.prossime_scelte.pop_front()) if d != null and not d.prossime_scelte.is_empty() else luoghi_ora.size()
		await albero.process_frame
		return luoghi_ora[i] if i >= 0 and i < luoghi_ora.size() else {}
	var m := MappaSogni.new()
	m.luoghi = luoghi_ora
	albero.current_scene.add_child(m)
	var pausa := not albero.paused
	if pausa:
		albero.paused = true
	var indice: int = await m.scelto
	m.queue_free()
	if pausa:
		albero.paused = false
	return luoghi_ora[indice] if indice >= 0 and indice < luoghi_ora.size() else {}


func _ready() -> void:
	layer = 19
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("mappa_sogni")
	_fondo = Control.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.draw.connect(_disegna)
	add_child(_fondo)
	var titolo := Label.new()
	titolo.text = "Mappa dei sogni"
	titolo.add_theme_font_size_override("font_size", 30)
	titolo.add_theme_color_override("font_color", INCHIOSTRO)
	titolo.anchor_left = 0.0
	titolo.anchor_right = 1.0
	titolo.offset_top = 16
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titolo)
	_info = Label.new()
	_info.anchor_left = 0.08
	_info.anchor_right = 0.92
	_info.anchor_top = 0.8
	_info.anchor_bottom = 0.98
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 18)
	_info.add_theme_color_override("font_color", INCHIOSTRO)
	add_child(_info)
	var primo: Button = null
	for i in luoghi.size():
		var l: Dictionary = luoghi[i]
		var b := Button.new()
		b.text = String(l["nome"])
		b.add_theme_font_size_override("font_size", 18)
		b.set_meta("indice", i)
		b.pressed.connect(func() -> void: scelto.emit(i))
		b.focus_entered.connect(func() -> void: _info.text = Luoghi.descrivi(l))
		b.mouse_entered.connect(func() -> void: _info.text = Luoghi.descrivi(l))
		add_child(b)
		if primo == null:
			primo = b
	var resta := Button.new()
	resta.text = "Resta ancora"
	resta.add_theme_font_size_override("font_size", 18)
	resta.pressed.connect(func() -> void: scelto.emit(-1))
	resta.focus_entered.connect(func() -> void: _info.text = "Il rifugio è caldo. Il sogno può aspettare.")
	resta.anchor_left = 0.42
	resta.anchor_right = 0.58
	resta.anchor_top = 0.71
	add_child(resta)
	get_viewport().size_changed.connect(_disponi)
	_disponi.call_deferred()
	if primo != null:
		primo.grab_focus.call_deferred()


func _disponi() -> void:
	var dim := _fondo.size
	for c: Node in get_children():
		if c is Button and c.has_meta("indice"):
			var l: Dictionary = luoghi[int(c.get_meta("indice"))]
			var p: Array = l.get("mappa", [0.5, 0.5])
			var b := c as Button
			b.position = Vector2(float(p[0]) * dim.x, float(p[1]) * dim.y * 0.78 + 50.0) - b.size * 0.5
	_fondo.queue_redraw()


func _punto_rifugio() -> Vector2:
	return Vector2(_fondo.size.x * 0.5, _fondo.size.y * 0.66)


func _disegna() -> void:
	# Carta scura, sentieri tratteggiati dal rifugio a ogni luogo (rosso quelli pericolosi), il rifugio come una fiamma.
	_fondo.draw_rect(Rect2(Vector2.ZERO, _fondo.size), CARTA)
	var r := _punto_rifugio()
	for c: Node in get_children():
		if c is Button and c.has_meta("indice"):
			var l: Dictionary = luoghi[int(c.get_meta("indice"))]
			var fine: Vector2 = (c as Button).position + (c as Button).size * 0.5
			var colore := ACCENTO if Luoghi.pericolo_ora(l) >= 3 else INCHIOSTRO.darkened(0.3)
			_fondo.draw_dashed_line(r, fine, colore, 2.0, 8.0)
	_fondo.draw_circle(r, 10.0, Color(1.0, 0.6, 0.3))
	_fondo.draw_circle(r + Vector2(0, -6), 5.0, Color(1.0, 0.85, 0.5))
	_fondo.draw_string(ThemeDB.fallback_font, r + Vector2(-34, 30), "Il rifugio", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INCHIOSTRO)
