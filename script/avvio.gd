class_name Avvio
extends CanvasLayer
# Schermata d'avvio (riga 48): nel buio un grande occhio si apre piano, tentacoli che ondeggiano ai bordi, polvere
# sospesa; poi il nome inciso e "Tocca per svegliarti". Copre la preparazione del gioco dietro il velo; quando il gioco
# è pronto e chi gioca tocca (o preme un tasto), l'occhio si chiude e arriva la schermata iniziale.
# Solo per chi gioca: nelle prove e col bot non compare (Principale).

signal finito

const APRE := 2.6              # secondi per aprire l'occhio
const NOME_DA := 2.0           # il nome compare da qui
const INVITO_DA := 3.4         # l'invito a toccare compare da qui (e solo a gioco pronto)
const CHIUDE := 0.7
const OCCHIETTI := [[0.2, 0.22, 3.0, 17.0], [0.83, 0.3, 3.6, 13.0], [0.12, 0.5, 4.4, 11.0], [0.9, 0.12, 5.0, 10.0], [0.3, 0.06, 5.6, 9.0]]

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
var _caso := RandomNumberGenerator.new()

# Riga 60: l'occhio è ambiguo (simmetrico, di nessuno), quasi umano ma sbagliato, e cambia con chi gioca.
const ATTESA_SGUARDO := 2.5    # secondi senza tocchi, poi torna a guardarsi intorno
const MEMBRANA_DURA := 1.2
const RIFLESSO_DURA := 1.4
var sguardo := Vector2.ZERO    # -1..1: dove guarda
var palpebra := 0.0            # battito: 0 aperta, 1 chiusa
var membrana := 0.0            # seconda palpebra trasparente, 0..1 dai due angoli verso il centro
var fessura := 0.0             # 0 pupilla tonda, 1 fessura
var stretta := 0.0             # pupilla che si stringe male
var riflesso := ""             # cosa compare nella pupilla adesso ("" niente)
var riflessi_visti: Array = []
var rossore := 0.0             # dalle morti: vene, crepe, colore della sclera
var pesantezza := 0.0          # dalle morti: palpebre basse, occhiaie
var pendenza := 0.0            # -1 verso il Dormiente (crudeltà), +1 verso il sigillo (pietà e frammenti)
var assenza := 0.0             # 0..1: da quanto non si gioca (occhio più aperto)
var nemesi_riflesse: Array = []   # [nome, tipo] delle nemesi vive
var _occhio_c := Vector2.ZERO
var _mira := Vector2.ZERO
var _t_mira := 99.0
var _battiti: Array = []       # [inizio, durata, chiusura]
var _t_battito := 1.8
var _t_membrana := 3.0
var _membrana_da := -1.0
var _t_pupilla := 2.0
var _pupilla_da := -1.0
var _pupilla_tipo := ""
var _pupille := 0
var _t_riflesso := 2.5
var _riflesso_da := -1.0
var _riflesso_forma := ""
var _riflessi := 0
var _vene: Array = []          # tracciati in coordinate dell'occhio (-1..1), a coppie specchiate
var _crepe: Array = []
var _caso_occhio := RandomNumberGenerator.new()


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
	_caso_occhio.randomize()
	_prepara_vene()
	leggi_stato()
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
	for p: Array in _polvere:
		var v: Vector2 = p[0]
		v.y -= float(p[1]) * delta
		v.x += sin(tempo * 0.5 + float(p[3])) * 0.002 * delta
		if v.y < -0.02:
			v = Vector2(_caso.randf(), 1.02)
		p[0] = v
	_anima_occhio(delta)
	_disegno.queue_redraw()


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag or evento is InputEventScreenTouch or evento is InputEventMouse:
		_mira = evento.get("position")   # l'occhio segue il dito o il mouse
		_t_mira = 0.0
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
	# Bagliore dietro l'occhio, che respira: cremisi, oppure oro o verde malato secondo chi gioca.
	var respiro := 0.85 + 0.15 * sin(tempo * 1.3)
	var alone := colore_iride().darkened(0.1)
	for i in 6:
		var r := (260.0 - i * 38.0) * k
		_disegno.draw_circle(c, r, Color(alone, 0.035 * apertura * respiro))
	# Tentacoli ai bordi (mai dietro il nome): lunghezze e posti diversi, si arricciano in punta.
	var posti := [[0.02, 250.0, 1.0], [0.1, 170.0, 1.0], [0.19, 120.0, 1.0], [0.8, 140.0, -1.0], [0.9, 230.0, -1.0], [0.985, 175.0, -1.0]]
	for i in posti.size():
		var pt: Array = posti[i]
		_tentacolo(Vector2(s.x * float(pt[0]), s.y + 10.0), float(pt[1]) * k, float(pt[2]), float(i), k)
	# Altri occhi, piccoli, che si aprono nel buio dopo il grande.
	for i in OCCHIETTI.size():
		var o: Array = OCCHIETTI[i]
		var ap := clampf((tempo - float(o[2])) / 1.4, 0.0, 1.0) * apertura
		if _chiude < 0.0 and fmod(tempo + float(i) * 1.7, 5.3) < 0.14:
			ap *= 0.1   # ogni tanto sbattono
		_occhietto(Vector2(s.x * float(o[0]), s.y * float(o[1])), float(o[3]) * k, ap)
	# Polvere sospesa: si vede solo vicino alla luce dell'occhio.
	for p: Array in _polvere:
		var q := Vector2((p[0] as Vector2).x * s.x, (p[0] as Vector2).y * s.y)
		var luce := clampf(1.0 - q.distance_to(c) / (420.0 * k), 0.0, 1.0)
		_disegno.draw_circle(q, float(p[2]) * k, Color(0.85, 0.78, 0.66, 0.08 + 0.35 * luce * apertura))
	_occhio(c, k)


func _largo() -> float:
	return 160.0 * _disegno.size.y / 720.0


func _alto() -> float:
	return 64.0 * _disegno.size.y / 720.0 * apertura * aperto() * (1.0 - palpebra)


func _punto_bordo(t: float, alto: float, largo: float, f: float, alza: float) -> Vector2:
	# Simmetrico a destra e a sinistra (né occhio destro né sinistro): solo coseni di 2t e seni di t, niente caruncola.
	var storto := 1.0 + 0.035 * cos(t * 2.0) + 0.02 * sin(t)
	var y := sin(t) * (alto * f + alza) * (1.0 - 0.22 * absf(cos(t))) * storto
	if sin(t) < 0.0:
		y *= 1.12   # la palpebra di sopra è più gonfia
	return _occhio_c + Vector2(cos(t) * largo * (0.94 + 0.06 * f) * storto, y)


func forma_occhio(f: float, alza: float) -> PackedVector2Array:
	var punti := PackedVector2Array()
	var alto := _alto()
	var largo := _largo()
	for i in 40:
		punti.append(_punto_bordo(float(i) / 40.0 * TAU, alto, largo, f, alza))
	return punti


func vene() -> Array:
	# Le vene visibili adesso, in pixel dello schermo (sono di più e più rosse con le morti).
	var largo := _largo()
	var alto := _alto()
	var elenco: Array = []
	for i in mini(_vene.size(), 2 * (4 + int(rossore * 8.0))):
		var linea := PackedVector2Array()
		for p: Vector2 in _vene[i]:
			linea.append(_occhio_c + Vector2(p.x * largo, p.y * alto))
		elenco.append(linea)
	return elenco


func crepe() -> int:
	return int(clampf((rossore - 0.35) / 0.65, 0.0, 1.0) * float(_crepe.size()))


func aperto() -> float:
	# Le morti appesantiscono le palpebre; chi torna dopo tanto tempo trova l'occhio spalancato.
	return (1.0 - 0.35 * pesantezza) * (1.0 + 0.35 * assenza)


func colore_iride() -> Color:
	var base := Color(0.36, 0.06, 0.08)
	return base.lerp(Stile.ORO_SIGILLO, pendenza) if pendenza > 0.0 else base.lerp(Stile.VERDE_DORMIENTE, -pendenza)


func colore_sclera() -> Color:
	var base := Color(0.6, 0.53, 0.41)
	base = base.lerp(Stile.SCLERA_SIGILLO if pendenza > 0.0 else Stile.SCLERA_DORMIENTE, absf(pendenza) * 0.8)
	return base.lerp(Stile.SCLERA_STANCA, rossore * 0.55)


func _prepara_vene() -> void:
	# Tracciati in coordinate dell'occhio (-1..1), sempre a coppie specchiate; l'ordine sparpaglia le prime coppie.
	var cv := RandomNumberGenerator.new()
	cv.seed = 7
	for i: int in [0, 6, 3, 9, 1, 7, 4, 10, 2, 8, 5, 11]:
		var a := PI * 0.5 + (float(i) + 0.5) / 12.0 * PI + cv.randf_range(-0.08, 0.08)
		var p := Vector2(cos(a) * 0.9, sin(a) * 0.78)
		var meta := Vector2(cos(a) * 0.42, sin(a) * 0.7)
		var linea: Array = [p]
		for j in 5:
			linea.append(p.lerp(meta, float(j + 1) / 6.0) + Vector2(cv.randf_range(-0.035, 0.035), cv.randf_range(-0.08, 0.08)))
		_vene.append(linea)
		_vene.append(_specchia(linea))
	for i in 3:   # crepe: dal bordo verso l'iride, spezzate
		var p := Vector2(-0.86 + 0.05 * i, cv.randf_range(-0.35, 0.35))
		var linea: Array = [p]
		for j in 4:
			p += Vector2(cv.randf_range(0.06, 0.12), cv.randf_range(-0.18, 0.18))
			linea.append(p)
		_crepe.append(linea)
		_crepe.append(_specchia(linea))


func _specchia(linea: Array) -> Array:
	var copia: Array = []
	for q: Vector2 in linea:
		copia.append(Vector2(-q.x, q.y))
	return copia


func leggi_stato() -> void:
	# L'occhio cambia con chi gioca: le morti (arrossato, stanco, crepato), le scelte (oro verso il sigillo, verde malato
	# verso il Dormiente), le nemesi vive (riflesse nella pupilla), quanto tempo è passato dall'ultima partita.
	Crescita.carica()
	rossore = clampf((float(Memoria.sogni) - 3.0) / 45.0, 0.0, 1.0)   # ogni morte è un sogno nuovo
	pesantezza = rossore * 0.8
	var pieta := minf(float(Crescita.misericordia + 2 * Crescita.sigilli.size()), 9.0) / 9.0
	pendenza = clampf(pieta - float(Scelte.livello()) / 3.0, -1.0, 1.0)
	nemesi_riflesse.clear()
	for rec: Dictionary in Memoria.nemesi:
		nemesi_riflesse.append([String(rec.get("nome", "")), String(rec.get("tipo", ""))])
	assenza = 0.0
	var quando := float(Partita.dati.get("quando", 0.0))
	if quando > 0.0:   # l'ora dell'ultimo salvataggio della partita
		assenza = clampf(((Time.get_unix_time_from_system() - quando) / 86400.0 - 1.0) / 20.0, 0.0, 1.0)


func _anima_occhio(delta: float) -> void:
	var s := _disegno.size
	_occhio_c = Vector2(s.x * 0.5, s.y * 0.36)
	# Segue il dito (o il mouse); senza tocchi torna a guardarsi intorno.
	_t_mira += delta
	var meta := Vector2(sin(tempo * 0.37) * 0.6, sin(tempo * 0.23) * 0.25)
	if _t_mira < ATTESA_SGUARDO:
		meta = ((_mira - _occhio_c) / maxf(1.0, s.y * 0.4)).limit_length(1.0)
	sguardo = sguardo.lerp(meta, 1.0 - exp(-delta * 7.0))
	# Palpebre a ritmo strano: battiti semplici, doppi con una chiusura a metà, oppure lenti e incompleti.
	if tempo >= _t_battito:
		match _caso_occhio.randi() % 3:
			0:
				_battiti.append([tempo, 0.16, 1.0])
			1:
				_battiti.append_array([[tempo, 0.12, 1.0], [tempo + 0.2, 0.12, 1.0], [tempo + 0.55, 0.3, 0.7]])
			_:
				_battiti.append([tempo, 1.1, 0.6])
		_t_battito = tempo + _caso_occhio.randf_range(1.4, 6.0)
	palpebra = 0.0
	for b: Array in _battiti.duplicate():
		var f := (tempo - float(b[0])) / float(b[1])
		if f > 1.0:
			_battiti.erase(b)
		elif f >= 0.0:
			palpebra = maxf(palpebra, float(b[2]) * sin(PI * f))
	# Seconda palpebra trasparente: dai due angoli verso il centro, e torna indietro.
	if tempo >= _t_membrana:
		_membrana_da = tempo
		_t_membrana = tempo + _caso_occhio.randf_range(4.5, 9.0)
	membrana = 0.0
	if _membrana_da >= 0.0 and tempo - _membrana_da < MEMBRANA_DURA:
		membrana = 0.9 * pow(sin(PI * (tempo - _membrana_da) / MEMBRANA_DURA), 0.6)
	# Pupilla: una volta diventa fessura di scatto (e si riapre piano), la volta dopo si stringe male, a scatti.
	if tempo >= _t_pupilla:
		_pupilla_da = tempo
		_pupilla_tipo = "fessura" if _pupille % 2 == 0 else "stretta"
		_pupille += 1
		_t_pupilla = tempo + _caso_occhio.randf_range(2.5, 5.0)
	fessura = 0.0
	stretta = 0.0
	if _pupilla_da >= 0.0:
		var d := tempo - _pupilla_da
		if _pupilla_tipo == "fessura" and d < 1.6:
			fessura = clampf(d / 0.12, 0.0, 1.0) * clampf((1.6 - d) / 0.5, 0.0, 1.0)
		elif _pupilla_tipo == "stretta" and d < 0.9:
			stretta = sin(PI * d / 0.9) * (0.7 + 0.3 * signf(sin(d * 40.0)))
	# Riflessi di cose che non ci sono; con le nemesi vive, una volta su due c'è una di loro.
	if tempo >= _t_riflesso:
		_riflesso_da = tempo
		if not nemesi_riflesse.is_empty() and _riflessi % 2 == 1:
			var n: Array = nemesi_riflesse[(_riflessi / 2) % nemesi_riflesse.size()]
			riflesso = "nemesi:" + String(n[0])
			_riflesso_forma = String(n[1])
		else:
			riflesso = ["figura", "porta", "candela"][_caso_occhio.randi() % 3]
			_riflesso_forma = riflesso
		riflessi_visti.append(riflesso)
		_riflessi += 1
		_t_riflesso = tempo + _caso_occhio.randf_range(3.5, 7.0)
	if _riflesso_da >= 0.0 and tempo - _riflesso_da > RIFLESSO_DURA:
		riflesso = ""
		_riflesso_da = -1.0


func _occhio(c: Vector2, k: float) -> void:
	var largo := _largo()
	var alto := _alto()
	var forma := func(f: float, alza: float) -> PackedVector2Array:
		var punti := PackedVector2Array()
		for i in 41:
			punti.append(_punto_bordo(float(i) / 40.0 * TAU, alto, largo, f, alza))
		return punti
	# Palpebre: carne scura e gonfia attorno (più gonfia con la stanchezza).
	_disegno.draw_colored_polygon(forma.call(1.0, 9.0 * k * (1.0 + pesantezza)), Color(0.12, 0.09, 0.09))
	_disegno.draw_colored_polygon(forma.call(1.0, 5.0 * k * (1.0 + pesantezza)), Color(0.2, 0.13, 0.12))
	for j in 2:   # pieghe della carne sopra e sotto l'occhio; sotto, le occhiaie crescono con le morti
		var f := 1.0 + 0.08 * float(j + 1)
		var piega := PackedVector2Array()
		for i in 15:
			var t := PI * (1.1 + 0.8 * float(i) / 14.0)
			piega.append(c + Vector2(cos(t) * largo * (0.75 - 0.06 * j), sin(t) * (alto * f + (9.0 + 4.0 * j) * k)))
		_disegno.draw_polyline(piega, Color(0.2, 0.12, 0.11, 0.45 - 0.15 * j), maxf(1.0, 1.3 * k))
		var sotto := PackedVector2Array()
		for i in 15:
			var t := PI * (0.12 + 0.76 * float(i) / 14.0)
			sotto.append(c + Vector2(cos(t) * largo * (0.7 - 0.08 * j), sin(t) * (alto * (0.9 + 0.1 * j) + (8.0 + 5.0 * j) * k * (1.0 + pesantezza))))
		_disegno.draw_polyline(sotto, Color(0.2 + 0.1 * pesantezza, 0.1, 0.11, 0.4 - 0.15 * j + 0.3 * pesantezza),
				maxf(1.0, (1.1 + 2.0 * pesantezza) * k))
	if alto < 2.0 * k:
		_disegno.draw_line(c - Vector2(largo, 0), c + Vector2(largo, 0), Color(0.28, 0.2, 0.18), 2.0 * k)
		return
	# Sclera: il colore dice chi sei stato (strati che si stringono, più scura verso il bordo).
	var sclera := colore_sclera()
	for st: Array in [[1.0, 0.6], [0.86, 0.8], [0.7, 0.92], [0.5, 1.0]]:
		var tono := sclera * float(st[1])
		tono.a = 1.0
		_disegno.draw_colored_polygon(forma.call(float(st[0]), 0.0), tono)
	for linea: PackedVector2Array in vene():
		_disegno.draw_polyline(linea, Color(0.5 + 0.2 * rossore, 0.1, 0.1, 0.35 + 0.45 * rossore), maxf(1.0, (1.0 + 0.6 * rossore) * k))
	for i in crepe():
		var crepa := PackedVector2Array()
		for p: Vector2 in _crepe[i]:
			crepa.append(c + Vector2(p.x * largo, p.y * alto))
		_disegno.draw_polyline(crepa, Color(0.12, 0.04, 0.04, 0.85), maxf(1.0, 1.3 * k))
	# Iride che si muove come acqua o fumo: fili che si piegano col tempo e ombre che girano lente.
	var g := c + Vector2(sguardo.x * 30.0, sguardo.y * 10.0) * k
	var ri := minf(56.0 * k, alto * 1.02)
	var col := colore_iride()
	_disegno.draw_circle(g, ri * 1.04, col.darkened(0.7))
	_disegno.draw_circle(g, ri, col)
	for i in 40:
		var a0 := float(i) / 40.0 * TAU
		var filo := PackedVector2Array()
		for j in 5:
			var r := lerpf(0.28, 0.96, float(j) / 4.0)
			var a := a0 + 0.35 * r * sin(tempo * 0.8 + r * 5.0 + a0 * 2.0)
			filo.append(g + Vector2(cos(a), sin(a)) * ri * r)
		_disegno.draw_polyline(filo, Color(col.lightened(0.35), 0.6) if i % 2 == 0 else Color(col.darkened(0.6), 0.75), maxf(1.0, 1.4 * k))
	for m in 3:
		var ang := tempo * (0.25 + 0.1 * m) * (1.0 if m % 2 == 0 else -1.0) + m * 2.1
		var pos := g + Vector2(cos(ang), sin(ang)) * ri * 0.55
		_disegno.draw_circle(pos, ri * (0.26 + 0.05 * sin(tempo + m)), Color(col.lightened(0.25), 0.12) if m != 1 else Color(0, 0, 0, 0.16))
	# Pupilla: tonda, a fessura, o storta mentre si stringe (sempre simmetrica a destra e a sinistra).
	var rp := ri * 0.38 * (1.0 - 0.35 * stretta)
	var w := rp * lerpf(1.0, 0.16, fessura)
	var h := lerpf(rp, ri * 0.93, fessura)
	var pupilla := PackedVector2Array()
	for i in 28:
		var t := float(i) / 28.0 * TAU
		var storta := 1.0 + stretta * (0.22 * cos(2.0 * t) * sin(tempo * 11.0) + 0.1 * cos(4.0 * t))
		pupilla.append(g + Vector2(cos(t) * w, sin(t) * h) * storta)
	_disegno.draw_colored_polygon(pupilla, Color(0.015, 0.008, 0.012))
	if riflesso != "":
		_riflesso(g, w * 0.75, h * 0.75, k)
	for lato: float in [-1.0, 1.0]:   # due luci uguali, una per lato: non è l'occhio di nessuno
		_disegno.draw_circle(g + Vector2(lato * ri * 0.32, -ri * 0.46), 2.0 * k, Color(1, 0.94, 0.86, 0.55))
	# Seconda palpebra: un velo chiaro e trasparente che entra dai due angoli insieme.
	if membrana > 0.02:
		var t0 := acos(clampf(1.0 - membrana, -1.0, 1.0))
		for lato: float in [-1.0, 1.0]:
			var velo := PackedVector2Array()
			for i in 21:
				var t := lerpf(-t0, t0, float(i) / 20.0) + (PI if lato < 0.0 else 0.0)
				velo.append(_punto_bordo(t, alto, largo, 1.0, 0.0))
			_disegno.draw_colored_polygon(velo, Color(0.78, 0.82, 0.86, 0.3))
			_disegno.draw_line(velo[0], velo[velo.size() - 1], Color(0.9, 0.92, 0.95, 0.45), maxf(1.0, 1.2 * k))
	# Ombra della palpebra di sopra sulla sclera (più scura e più bassa con la stanchezza).
	var ombra := PackedVector2Array()
	for i in 21:
		var t := PI + float(i) / 20.0 * PI
		ombra.append(c + Vector2(cos(t) * largo * 0.95, sin(t) * alto * 1.05 * (1.0 - 0.22 * absf(cos(t)))))
	for i in 21:
		var t := TAU - float(i) / 20.0 * PI
		ombra.append(c + Vector2(cos(t) * largo * 0.9, sin(t) * alto * (0.6 - 0.3 * pesantezza) * (1.0 - 0.22 * absf(cos(t)))))
	_disegno.draw_colored_polygon(ombra, Color(0.05, 0.02, 0.02, 0.35 + 0.25 * pesantezza))


func _riflesso(g: Vector2, w: float, h: float, k: float) -> void:
	# Cose che non ci sono, appena visibili nel nero: una figura, una porta, una candela, o la sagoma di una nemesi.
	var d := tempo - _riflesso_da
	var f := clampf(minf(d, RIFLESSO_DURA - d) / 0.35, 0.0, 1.0)
	var chiaro := Color(0.7, 0.68, 0.72, 0.22 * f)
	var lw := maxf(1.0, k)
	match _riflesso_forma:
		"porta":
			var arco := PackedVector2Array([g + Vector2(-w * 0.5, h * 0.7)])
			for i in 9:
				var a := PI + float(i) / 8.0 * PI
				arco.append(g + Vector2(cos(a) * w * 0.5, -h * 0.2 + sin(a) * w * 0.5))
			arco.append(g + Vector2(w * 0.5, h * 0.7))
			_disegno.draw_polyline(arco, chiaro, lw)
		"candela":
			_disegno.draw_rect(Rect2(g + Vector2(-w * 0.12, 0.0), Vector2(w * 0.24, h * 0.6)), chiaro)
			_disegno.draw_circle(g + Vector2(0, -h * 0.14), maxf(1.0, w * 0.14), Color(0.95, 0.75, 0.45, 0.45 * f))
		"mago":
			_disegno.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -h * 0.75), g + Vector2(w * 0.4, h * 0.7),
					g + Vector2(-w * 0.4, h * 0.7)]), chiaro)
		"bestione":
			_disegno.draw_circle(g + Vector2(0, -h * 0.38), w * 0.28, chiaro)
			_disegno.draw_rect(Rect2(g + Vector2(-w * 0.62, -h * 0.15), Vector2(w * 1.24, h * 0.85)), chiaro)
		_:   # figura (anche le nemesi umane): testa e spalle
			_disegno.draw_circle(g + Vector2(0, -h * 0.4), w * 0.22, chiaro)
			_disegno.draw_colored_polygon(PackedVector2Array([g + Vector2(-w * 0.4, h * 0.7), g + Vector2(-w * 0.2, -h * 0.12),
					g + Vector2(w * 0.2, -h * 0.12), g + Vector2(w * 0.4, h * 0.7)]), chiaro)
			if _riflesso_forma == "arciere":
				_disegno.draw_line(g + Vector2(w * 0.5, -h * 0.4), g + Vector2(w * 0.5, h * 0.4), chiaro, lw)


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
