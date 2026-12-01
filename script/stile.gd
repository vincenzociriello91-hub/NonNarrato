class_name Stile
extends RefCounted
# Un solo aspetto per menu, impostazioni, titolo, dialoghi e mappa (riga 48, restyling). Riferimenti studiati:
# Blasphemous e Hollow Knight (voci di solo testo con un segno sulla voce scelta, carattere romano inciso per i titoli),
# Darkest Dungeon (pannelli scuri con filo sottile, un solo colore d'accento). Colori presi dall'HUD: argento, osso,
# cremisi. Caratteri liberi (OFL): Cinzel per i titoli, Alegreya per i testi (arte/font/LICENZA.txt).

const TESTO := Color(0.86, 0.83, 0.78)          # pergamena spenta
const TESTO_SCELTO := Color(0.98, 0.93, 0.8)
const TESTO_SPENTO := Color(0.46, 0.43, 0.44)
const OSSO := Color(0.8, 0.76, 0.64)
const ARGENTO := Color(0.6, 0.58, 0.64)
const FILO := Color(0.42, 0.39, 0.42, 0.7)       # bordi sottili
const CREMISI := Color(0.66, 0.13, 0.16)
const INCHIOSTRO := Color(0.03, 0.026, 0.038)    # fondo dei pannelli
const CONTORNO := Color(0.02, 0.01, 0.02)
# Riga 60: gli accenti dell'occhio d'avvio secondo chi gioca (uno per volta, mai insieme al cremisi pieno).
const ORO_SIGILLO := Color(0.8, 0.64, 0.3)        # verso il sigillo: pietà e frammenti trovati
const VERDE_DORMIENTE := Color(0.24, 0.36, 0.13)  # verso il Dormiente: crudeltà
const SCLERA_SIGILLO := Color(0.78, 0.76, 0.7)
const SCLERA_DORMIENTE := Color(0.24, 0.27, 0.15)  # scurita di circa metà, verdastra
const SCLERA_STANCA := Color(0.72, 0.36, 0.32)    # tante morti: arrossata

static var _tema: Theme
static var _titoli: Font


static func carattere_titoli() -> Font:
	if _titoli == null:
		_titoli = load("res://arte/font/titoli.tres") as Font
	return _titoli


static func titolo(l: Label, grandezza: int, colore: Color = OSSO) -> Label:
	# Titoli incisi: carattere romano, contorno scuro e un'ombra calda bassa.
	l.add_theme_font_override("font", carattere_titoli())
	l.add_theme_font_size_override("font_size", grandezza)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", CONTORNO)
	l.add_theme_constant_override("outline_size", maxi(4, grandezza / 8))
	l.add_theme_color_override("font_shadow_color", Color(CREMISI, 0.35))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, grandezza / 20))
	return l


static func testo_su_scena(l: Label) -> void:
	# Scritte sopra il gioco senza fondo: contorno e ombra al posto del riquadro nero.
	l.add_theme_color_override("font_outline_color", CONTORNO)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)


static func pannello(alfa: float = 0.93) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(INCHIOSTRO, alfa)
	s.border_color = FILO
	s.set_border_width_all(1)
	s.border_width_top = 2
	s.set_corner_radius_all(2)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 14
	s.set_content_margin_all(22)
	return s


static func velo_basso() -> StyleBoxTexture:
	# Fascia per i dialoghi: un'ombra ovale che sfuma in ogni direzione, senza bordi netti né riquadro nero.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(INCHIOSTRO, 0.82), Color(INCHIOSTRO, 0.6), Color(INCHIOSTRO, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.72)
	tex.fill_to = Vector2(1.0, 0.72)
	tex.width = 128
	tex.height = 64
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.content_margin_left = 40
	s.content_margin_right = 40
	s.content_margin_top = 34
	s.content_margin_bottom = 18
	return s


static func _tasto_stile(sfondo: Color, bordo_sinistro: int, sotto: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = sfondo
	s.border_color = CREMISI
	s.border_width_left = bordo_sinistro
	s.border_width_bottom = 0
	s.set_corner_radius_all(1)
	s.content_margin_left = 16 + bordo_sinistro
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if sotto.a > 0.0:   # filo sotto la voce: le voci si leggono come un elenco inciso, non come scatole
		s.expand_margin_bottom = 0
		s.border_width_bottom = 1
		s.border_color = sotto if bordo_sinistro == 0 else CREMISI
	return s


static func tema() -> Theme:
	if _tema != null:
		return _tema
	var t := Theme.new()
	t.default_font = load("res://arte/font/testo.tres") as Font
	t.default_font_size = 22
	var normale := _tasto_stile(Color(INCHIOSTRO, 0.45), 0, Color(FILO, 0.45))
	var scelto := _tasto_stile(Color(0.2, 0.05, 0.07, 0.62), 3, Color(0, 0, 0, 0))
	var premuto := _tasto_stile(Color(0.3, 0.06, 0.08, 0.75), 3, Color(0, 0, 0, 0))
	var spento := _tasto_stile(Color(0, 0, 0, 0.0), 0, Color(FILO, 0.2))
	for classe: String in ["Button", "OptionButton", "CheckButton", "CheckBox", "MenuButton"]:
		t.set_stylebox("normal", classe, normale)
		t.set_stylebox("hover", classe, scelto)
		t.set_stylebox("focus", classe, scelto)
		t.set_stylebox("pressed", classe, premuto)
		t.set_stylebox("hover_pressed", classe, premuto)
		t.set_stylebox("disabled", classe, spento)
		t.set_color("font_color", classe, TESTO)
		t.set_color("font_hover_color", classe, TESTO_SCELTO)
		t.set_color("font_focus_color", classe, TESTO_SCELTO)
		t.set_color("font_pressed_color", classe, TESTO_SCELTO)
		t.set_color("font_hover_pressed_color", classe, TESTO_SCELTO)
		t.set_color("font_disabled_color", classe, TESTO_SPENTO)
	t.set_color("font_color", "Label", TESTO)
	t.set_stylebox("panel", "PanelContainer", pannello())
	t.set_stylebox("panel", "PopupMenu", pannello(0.97))
	t.set_color("font_color", "PopupMenu", TESTO)
	t.set_color("font_hover_color", "PopupMenu", TESTO_SCELTO)
	var su_menu := StyleBoxFlat.new()
	su_menu.bg_color = Color(0.2, 0.05, 0.07, 0.8)
	t.set_stylebox("hover", "PopupMenu", su_menu)
	# Cursori: un filo d'argento, la parte piena cremisi.
	var guida := StyleBoxFlat.new()
	guida.bg_color = Color(FILO, 0.6)
	guida.content_margin_top = 2
	guida.content_margin_bottom = 2
	var piena := StyleBoxFlat.new()
	piena.bg_color = CREMISI
	piena.content_margin_top = 2
	piena.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", guida)
	t.set_stylebox("grabber_area", "HSlider", piena)
	t.set_stylebox("grabber_area_highlight", "HSlider", piena)
	# Barre di scorrimento sottili.
	var binario := StyleBoxFlat.new()
	binario.bg_color = Color(FILO, 0.18)
	binario.content_margin_left = 3
	binario.content_margin_right = 3
	var presa := StyleBoxFlat.new()
	presa.bg_color = Color(ARGENTO, 0.55)
	presa.set_corner_radius_all(2)
	presa.content_margin_left = 3
	presa.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", binario)
	t.set_stylebox("grabber", "VScrollBar", presa)
	var presa_su := presa.duplicate() as StyleBoxFlat
	presa_su.bg_color = OSSO
	t.set_stylebox("grabber_highlight", "VScrollBar", presa_su)
	t.set_stylebox("grabber_pressed", "VScrollBar", presa_su)
	var riga := StyleBoxLine.new()
	riga.color = Color(FILO, 0.5)
	riga.thickness = 1
	t.set_stylebox("separator", "HSeparator", riga)
	_tema = t
	return t


static func ornamento(largo: float = 260.0) -> Control:
	# Filo con un rombo al centro, sotto i titoli.
	var c := Control.new()
	c.custom_minimum_size = Vector2(largo, 14)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var m := c.size * 0.5
		var mezzo := minf(largo, c.size.x) * 0.5
		c.draw_line(Vector2(m.x - mezzo, m.y), Vector2(m.x - 9, m.y), FILO, 1.0)
		c.draw_line(Vector2(m.x + 9, m.y), Vector2(m.x + mezzo, m.y), FILO, 1.0)
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(0, -5), m + Vector2(6, 0), m + Vector2(0, 5)]), CREMISI)
		c.draw_circle(Vector2(m.x - mezzo, m.y), 1.5, FILO)
		c.draw_circle(Vector2(m.x + mezzo, m.y), 1.5, FILO))
	return c


static func atmosfera() -> Control:
	# Issue #25 riga 58: dietro menu e titolo il vento muove nebbia e braci, così le schermate non sono ferme.
	# Nebbia lenta (lo shader della stanza) e braci cremisi che salgono (particelle sulla scheda video, la quantità
	# segue il profilo). Piano e scura: non deve rubare l'occhio alle voci.
	var a := Control.new()
	a.name = "Atmosfera"
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nuvola: Texture2D = load("res://arte/ambiente/rumore.png")
	var shader: Shader = load("res://shader/nebbia.gdshader")
	# Due veli: uno su tutto lo schermo, appena visibile, e uno più denso in basso che scorre più svelto (il vento).
	for dati: Array in [[0.0, 1.0, 0.12, Vector2(4.0, 2.0), Vector2(0.010, 0.002)], [0.55, 0.45, 0.2, Vector2(6.0, 1.2), Vector2(0.024, 0.003)]]:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("rumore", nuvola)
		m.set_shader_parameter("densita", dati[2])
		m.set_shader_parameter("ripetizioni", dati[3])
		m.set_shader_parameter("scorrimento", dati[4])
		m.set_shader_parameter("colore", Color(0.3, 0.3, 0.42))
		var velo := ColorRect.new()
		velo.name = "Velo%d" % a.get_child_count()
		velo.material = m
		velo.anchor_top = float(dati[0])
		velo.anchor_bottom = float(dati[0]) + float(dati[1])
		velo.anchor_right = 1.0
		velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		a.add_child(velo)

	var punto := Gradient.new()
	punto.offsets = PackedFloat32Array([0.0, 1.0])
	punto.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tondo := GradientTexture2D.new()
	tondo.gradient = punto
	tondo.fill = GradientTexture2D.FILL_RADIAL
	tondo.fill_from = Vector2(0.5, 0.5)
	tondo.fill_to = Vector2(1.0, 0.5)
	tondo.width = 8
	tondo.height = 8
	var vita := Gradient.new()   # nasce piano, brilla, si spegne in cremisi
	vita.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	vita.colors = PackedColorArray([Color(1, 0.6, 0.3, 0.0), Color(1, 0.55, 0.28, 0.95), Color(0.85, 0.24, 0.18, 0.7), Color(CREMISI, 0.0)])
	var rampa := GradientTexture1D.new()
	rampa.gradient = vita
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(400, 4, 1)
	p.direction = Vector3(0, -1, 0)
	p.spread = 30.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector3(14, -6, 0)
	p.scale_min = 0.5
	p.scale_max = 1.3
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 3.0
	p.turbulence_noise_scale = 4.0
	p.color_ramp = rampa
	var braci := GPUParticles2D.new()
	braci.name = "Braci"
	braci.texture = tondo
	braci.process_material = p
	braci.amount = Effetti.quantita(70)
	braci.lifetime = 8.0
	braci.preprocess = 8.0   # già piena al primo fotogramma
	braci.process_mode = Node.PROCESS_MODE_ALWAYS   # il gioco è in pausa dietro il menu
	var luminoso := CanvasItemMaterial.new()
	luminoso.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	braci.material = luminoso
	braci.emitting = true
	a.add_child(braci)
	var misura := func() -> void:
		braci.position = Vector2(a.size.x * 0.5, a.size.y + 8.0)
		p.emission_box_extents = Vector3(a.size.x * 0.5, 4.0, 1.0)
		braci.visibility_rect = Rect2(-a.size.x, -a.size.y * 1.3, a.size.x * 2.0, a.size.y * 1.4)
	a.resized.connect(misura)
	misura.call()
	# Raffiche: il vento che spinge le braci va e viene.
	var vento := braci.create_tween().set_loops()
	vento.tween_property(p, "gravity", Vector3(46, -8, 0), 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	vento.tween_property(p, "gravity", Vector3(-6, -5, 0), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return a
