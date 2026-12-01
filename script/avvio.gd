class_name Avvio
extends CanvasLayer
# Schermata d'avvio (riga 48): nel buio un grande occhio (Occhio, riga 60) si apre piano, tentacoli che ondeggiano ai bordi, polvere
# sospesa; poi il nome inciso e "Tocca per svegliarti". Copre la preparazione del gioco dietro il velo; quando il gioco
# è pronto e chi gioca tocca (o preme un tasto), l'occhio si chiude e arriva la schermata iniziale.
# Solo per chi gioca: nelle prove e col bot non compare (Principale).

signal finito

const APRE := 2.6              # secondi per aprire l'occhio
const NOME_DA := 2.0           # il nome compare da qui
const INVITO_DA := 3.4         # l'invito a toccare compare da qui (e solo a gioco pronto)
const CHIUDE := 0.7
# Occhi piccoli nel buio: [x, y, da quando, grandezza, apertura massima, inclinazione in gradi, ogni quanto sbatte, fase].
# Diversi fra loro: grandezze, aperture (alcuni solo una fessura), inclinazioni e ritmi.
const OCCHIETTI := [[0.2, 0.22, 3.0, 17.0, 1.0, -8.0, 5.3, 0.0], [0.83, 0.3, 3.6, 12.0, 0.35, 14.0, 3.1, 1.1],
		[0.12, 0.5, 4.4, 9.0, 0.7, 25.0, 7.4, 2.3], [0.9, 0.12, 5.0, 14.0, 0.18, -4.0, 4.2, 0.6],
		[0.3, 0.06, 5.6, 7.0, 0.55, -20.0, 2.6, 1.9], [0.72, 0.08, 6.2, 10.0, 0.25, 6.0, 6.1, 3.0]]

var pronto := false            # lo mette Principale quando la preparazione dietro il velo è finita
var chiuso := false
var tempo := 0.0
var apertura := 0.0
var _chiude := -1.0
var _fondo: ColorRect
var _disegno: Control
var _nome: Label
var _motto: Label
var _invito: Label
var _polvere: Array = []       # [posizione 0..1, velocità, grandezza, fase]
var occhio: Occhio             # riga 60: lo stesso occhio di menu e titolo (script/occhio.gd)
var sguardo: Vector2:
	get: return occhio.sguardo
var palpebra: float:
	get: return occhio.palpebra
var _caso := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 21   # sopra tutto, anche il menu
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("avvio")
	_caso.seed = 48
	_fondo = ColorRect.new()
	_fondo.color = Color(0.008, 0.006, 0.012)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fondo)
	_disegno = Control.new()
	_disegno.set_anchors_preset(Control.PRESET_FULL_RECT)
	_disegno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disegno.draw.connect(_disegna)
	_fondo.add_child(_disegno)
	occhio = Occhio.new()
	occhio.set_anchors_preset(Control.PRESET_FULL_RECT)
	occhio.centro_rel = Vector2(0.5, 0.36)
	occhio.apertura = 0.0
	occhio.alone = true   # alone continuo dell'occhio (riga 60): niente più dischi sovrapposti a bande
	_fondo.add_child(occhio)   # sopra tentacoli e polvere, sotto il nome
	_nome = Label.new()
	_nome.text = "NON NARRATO"
	Stile.titolo(_nome, 72, Stile.OSSO)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.anchor_left = 0.0
	_nome.anchor_right = 1.0
	_nome.anchor_top = 0.66
	_nome.modulate.a = 0.0
	_fondo.add_child(_nome)
	_motto = Label.new()
	_motto.text = "Il Dormiente sogna ancora."
	_motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motto.anchor_left = 0.0
	_motto.anchor_right = 1.0
	_motto.anchor_top = 0.66
	_motto.offset_top = 92
	_motto.add_theme_font_size_override("font_size", 24)
	_motto.add_theme_color_override("font_color", Stile.ARGENTO)
	_motto.modulate.a = 0.0
	_fondo.add_child(_motto)
	_invito = Label.new()
	_invito.text = "Tocca per svegliarti" if Controlli.touch else "Premi un tasto per svegliarti"
	_invito.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_invito.anchor_left = 0.0
	_invito.anchor_right = 1.0
	_invito.anchor_top = 0.9
	_invito.add_theme_font_override("font", Stile.carattere_titoli())
	_invito.add_theme_font_size_override("font_size", 20)
	_invito.add_theme_color_override("font_color", Stile.TESTO)
	_invito.modulate.a = 0.0
	_fondo.add_child(_invito)
	for i in 70:
		_polvere.append([Vector2(_caso.randf(), _caso.randf()), _caso.randf_range(0.004, 0.018), _caso.randf_range(0.8, 2.2), _caso.randf() * TAU])
	Suoni.suona("risveglio", null, -6.0, 0.7)


func _process(delta: float) -> void:
	tempo += delta
	if _chiude >= 0.0:
		_chiude += delta
		apertura = maxf(0.0, 1.0 - _chiude / (CHIUDE * 0.6))
		_fondo.modulate.a = clampf(1.0 - (_chiude - CHIUDE * 0.5) / (CHIUDE * 0.5), 0.0, 1.0)
		if _chiude >= CHIUDE and not chiuso:
			chiuso = true
			finito.emit()
			queue_free()
	else:
		apertura = clampf(tempo / APRE, 0.0, 1.0)
		apertura = apertura * apertura * (3.0 - 2.0 * apertura)
		_nome.modulate.a = clampf((tempo - NOME_DA) / 1.2, 0.0, 1.0)
		_motto.modulate.a = clampf((tempo - NOME_DA - 0.8) / 1.2, 0.0, 1.0)
		if pronto and tempo >= INVITO_DA:
			_invito.modulate.a = 0.72 + 0.26 * sin((tempo - INVITO_DA) * 2.4)   # mai quasi invisibile
	occhio.apertura = apertura
	occhio.scala = _disegno.size.y / 720.0
	occhio.raggio_alone = Vector2(330.0, 270.0) * occhio.scala
	for p: Array in _polvere:
		var v: Vector2 = p[0]
		v.y -= float(p[1]) * delta
		v.x += sin(tempo * 0.5 + float(p[3])) * 0.002 * delta
		if v.y < -0.02:
			v = Vector2(_caso.randf(), 1.02)
		p[0] = v
	_disegno.queue_redraw()


func _input(evento: InputEvent) -> void:
	if not pronto or _chiude >= 0.0 or tempo < INVITO_DA * 0.5:
		return
	var premuto := (evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed) \
			or (evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed) \
			or (evento is InputEventKey and (evento as InputEventKey).pressed and not (evento as InputEventKey).echo) \
			or (evento is InputEventJoypadButton and (evento as InputEventJoypadButton).pressed)
	if premuto:
		get_viewport().set_input_as_handled()
		premi()


func premi() -> void:
	# Chi gioca si sveglia: l'occhio si chiude e la schermata svanisce.
	if _chiude >= 0.0:
		return
	_chiude = 0.0
	Suoni.suona("ui_tocco")


func _disegna() -> void:
	var s := _disegno.size
	var c := Vector2(s.x * 0.5, s.y * 0.36)
	var k := s.y / 720.0
	# Tentacoli ai bordi (mai dietro il nome): lunghezze e posti diversi, si arricciano in punta.
	var posti := [[0.02, 250.0, 1.0], [0.1, 170.0, 1.0], [0.19, 120.0, 1.0], [0.8, 140.0, -1.0], [0.9, 230.0, -1.0], [0.985, 175.0, -1.0]]
	for i in posti.size():
		var pt: Array = posti[i]
		_tentacolo(Vector2(s.x * float(pt[0]), s.y + 10.0), float(pt[1]) * k, float(pt[2]), float(i), k)
	# Altri occhi, piccoli, che si aprono nel buio dopo il grande.
	for i in OCCHIETTI.size():
		var o: Array = OCCHIETTI[i]
		var ap := clampf((tempo - float(o[2])) / 1.4, 0.0, 1.0) * apertura * float(o[4])
		if _chiude < 0.0 and fmod(tempo + float(o[7]), float(o[6])) < 0.14:
			ap *= 0.1   # ogni tanto sbattono, ognuno col suo ritmo
		var dove := Vector2(s.x * float(o[0]), s.y * float(o[1]))
		_disegno.draw_set_transform(dove, deg_to_rad(float(o[5])))
		_occhietto(Vector2.ZERO, float(o[3]) * k, ap)
		_disegno.draw_set_transform(Vector2.ZERO)
	# Polvere sospesa: si vede solo vicino alla luce dell'occhio.
	for p: Array in _polvere:
		var q := Vector2((p[0] as Vector2).x * s.x, (p[0] as Vector2).y * s.y)
		var luce := clampf(1.0 - q.distance_to(c) / (420.0 * k), 0.0, 1.0)
		_disegno.draw_circle(q, float(p[2]) * k, Color(0.85, 0.78, 0.66, 0.08 + 0.35 * luce * apertura))


func _occhietto(c: Vector2, largo: float, ap: float) -> void:
	if ap <= 0.03:
		return
	var alto := largo * 0.42 * ap
	var punti := PackedVector2Array()
	for j in 16:
		var t := float(j) / 16.0 * TAU
		punti.append(c + Vector2(cos(t) * largo, sin(t) * alto * (1.0 - 0.2 * absf(cos(t)))))
	_disegno.draw_colored_polygon(punti, Color(0.6, 0.52, 0.4, 0.85 * ap))
	_disegno.draw_circle(c, alto * 0.9, Color(0.45, 0.08, 0.1, ap))
	_disegno.draw_line(c + Vector2(0, -alto * 0.85), c + Vector2(0, alto * 0.85), Color(0.02, 0.01, 0.02, ap), maxf(1.0, largo * 0.12))


func _tentacolo(base: Vector2, alto: float, verso: float, seme: float, k: float) -> void:
	# Si assottiglia e in punta si arriccia su sé stesso; ventose chiare sul lato interno, un filo di luce sul dorso.
	var centri := PackedVector2Array()
	var larghi: Array = []
	var n := 26
	for j in n + 1:
		var t := float(j) / n
		var onda := sin(tempo * 0.8 + seme * 1.7 + t * 3.0) * 18.0 * t * k
		var p := base + Vector2(verso * t * t * 40.0 * k + onda, -alto * minf(t, 0.78) / 0.78)
		if t > 0.78:   # ricciolo
			var a := (t - 0.78) / 0.22 * PI * 1.4
			var r := alto * 0.09 * (1.0 - (t - 0.78) / 0.22 * 0.6)
			var cima := base + Vector2(verso * 0.78 * 0.78 * 40.0 * k + sin(tempo * 0.8 + seme * 1.7 + 2.34) * 14.0 * k, -alto)
			p = cima + Vector2(verso * (r - cos(a) * r), -sin(a) * r)
		centri.append(p)
		larghi.append(lerpf(20.0, 1.4, pow(t, 0.7)) * k)
	var sinistra := PackedVector2Array()
	var destra := PackedVector2Array()
	for j in centri.size():
		var dir := (centri[mini(j + 1, centri.size() - 1)] - centri[maxi(j - 1, 0)]).normalized()
		var norm := Vector2(-dir.y, dir.x)
		sinistra.append(centri[j] + norm * float(larghi[j]))
		destra.append(centri[j] - norm * float(larghi[j]))
	var dorso := sinistra.duplicate()
	destra.reverse()
	sinistra.append_array(destra)
	_disegno.draw_colored_polygon(sinistra, Color(0.075, 0.06, 0.075))
	_disegno.draw_polyline(dorso, Color(0.32, 0.12, 0.14, 0.5), maxf(1.0, 1.4 * k))
	for j in range(3, 20, 3):
		var q := centri[j] - (destra[destra.size() - 1 - j] - centri[j]).normalized() * float(larghi[j]) * -0.55
		_disegno.draw_circle(q, float(larghi[j]) * 0.22, Color(0.28, 0.2, 0.2, 0.8))
