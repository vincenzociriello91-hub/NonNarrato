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
	Stile.titolo(titolo, 30, Stile.OSSO)   # riga 48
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
	_info.add_theme_color_override("font_color", Stile.TESTO)
	add_child(_info)
	var primo: Button = null
	for i in luoghi.size():
		var l: Dictionary = luoghi[i]
		var b := Button.new()
		b.text = String(l["nome"])
		b.add_theme_font_size_override("font_size", 18)
		b.theme = Stile.tema()
		b.set_meta("indice", i)
		b.pressed.connect(func() -> void: scelto.emit(i))
		b.focus_entered.connect(func() -> void:
			_info.text = Luoghi.descrivi(l)
			_fondo.queue_redraw())
		b.mouse_entered.connect(func() -> void: _info.text = Luoghi.descrivi(l))
		add_child(b)
		if primo == null:
			primo = b
	var resta := Button.new()
	resta.text = "Resta ancora"
	resta.add_theme_font_size_override("font_size", 18)
	resta.theme = Stile.tema()
	resta.pressed.connect(func() -> void: scelto.emit(-1))
	resta.focus_entered.connect(func() -> void:
		_info.text = "Il rifugio è caldo. Il sogno può aspettare."
		_fondo.queue_redraw())
	resta.anchor_left = 0.42
	resta.anchor_right = 0.58
	resta.anchor_top = 0.74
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
	# Riga 48 (revisione): pietra scura con la vignetta, sentieri d'argento dal rifugio a ogni luogo; il sentiero della
	# voce scelta è cremisi pieno; i luoghi pericolosi hanno il tratteggio cremisi. Il rifugio è una candela.
	var dim := _fondo.size
	_fondo.draw_rect(Rect2(Vector2.ZERO, dim), Color(0.03, 0.027, 0.035))
	for i in 8:   # vignetta: anelli sempre più scuri verso i bordi
		var f := 1.0 - float(i) / 8.0
		_fondo.draw_circle(dim * Vector2(0.5, 0.45), dim.length() * 0.42 * f, Color(0.075, 0.065, 0.07, 0.12))
	var r := _punto_rifugio()
	var scelto := get_viewport().gui_get_focus_owner()
	for c: Node in get_children():
		if c is Button and c.has_meta("indice"):
			var b := c as Button
			var l: Dictionary = luoghi[int(b.get_meta("indice"))]
			var fine := b.position + b.size * 0.5
			var dir := (fine - r).normalized()
			var arrivo := fine - dir * minf(b.size.x, b.size.y * 2.0) * 0.55   # la linea si ferma al bordo del nome
			if b == scelto:
				_fondo.draw_line(r, arrivo, Stile.CREMISI, 2.5)
			else:
				var colore := Color(Stile.CREMISI, 0.7) if Luoghi.pericolo_ora(l) >= 3 else Color(Stile.ARGENTO, 0.45)
				_fondo.draw_dashed_line(r, arrivo, colore, 1.5, 7.0)
	_fondo.draw_rect(Rect2(r + Vector2(-3, -12), Vector2(6, 12)), Stile.OSSO)   # candela
	_fondo.draw_circle(r + Vector2(0, -16), 3.5, Color(0.95, 0.78, 0.45))
	var font := ThemeDB.fallback_font
	var testo := tr("Il rifugio")
	var largo := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_fondo.draw_string(font, r + Vector2(-largo * 0.5, 22), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stile.ARGENTO)
