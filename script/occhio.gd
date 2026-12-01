class_name Occhio
extends Control
# Riga 60 (issue #25 punto 12): l'occhio del Dormiente, lo stesso nell'avvio, nel menu e nel titolo.
# Ambiguo: simmetrico a destra e a sinistra, né destro né sinistro, né maschile né femminile.
# Quasi umano ma sbagliato: pupilla che si fa fessura o si stringe storta, iride che scorre come fumo, battiti a ritmo
# strano, seconda palpebra trasparente dai due angoli, riflessi di cose che non ci sono. Segue il dito o il mouse.
# Cambia con chi gioca (leggi_stato): morti, scelte morali, nemesi vive, tempo passato lontano dal gioco.
# Riga 58: si guarda intorno, sbatte e respira. Disegna da sé dentro il suo rettangolo; non prende tocchi.

const ATTESA_SGUARDO := 2.5    # secondi senza tocchi, poi torna a guardarsi intorno
const MEMBRANA_DURA := 1.2
const RIFLESSO_DURA := 1.4
const SGUARDO_X := 30.0        # quanto si sposta l'iride (pixel a grandezza 1)
const SGUARDO_Y := 10.0
const FREGIO_IN_PIU := 30.0    # menu e titolo: quanto si alza il fregio per far posto all'occhio

var centro_rel := Vector2(0.5, 0.5)   # dove sta l'occhio dentro il rettangolo
var scala := 0.0               # grandezza (1 = l'occhio grande dell'avvio a 720 righe); 0 = quanto entra nel rettangolo
var apertura := 1.0            # l'avvio lo apre e lo chiude; 0 = chiuso
var alone := false             # bagliore proprio (menu e titolo; l'avvio disegna il suo, più grande)
var tempo := 0.0
var sguardo := Vector2.ZERO    # dove guarda l'iride, in pixel a grandezza 1, sempre in movimento
var palpebra := 1.0            # 1 = aperto, scende verso 0 quando sbatte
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
var _mira := Vector2.ZERO      # dove sta il dito, nelle coordinate dello schermo
var _t_mira := 99.0
var _guarda_verso := Vector2.ZERO
var _t_sguardo := 1.0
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
var _gonfio := 1.0
var _vene: Array = []          # tracciati in coordinate dell'occhio (-1..1), a coppie specchiate
var _crepe: Array = []
var _caso_occhio := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS   # vive anche col gioco in pausa (menu, titolo)
	_caso_occhio.randomize()
	_prepara_vene()
	leggi_stato()   # menu e titolo lo rileggono quando si aprono


static func nel_fregio(fregio: Control) -> Occhio:
	# Menu e titolo: un occhio piccolo al centro del fregio sotto il titolo (copre il rombo, i fili restano ai lati).
	fregio.custom_minimum_size.y += FREGIO_IN_PIU
	var o := Occhio.new()
	o.name = "Occhio"
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.alone = true
	fregio.add_child(o)
	return o


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	tempo += delta
	_anima_occhio(delta)
	queue_redraw()


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag or evento is InputEventScreenTouch or evento is InputEventMouse:
		_mira = evento.get("position")   # l'occhio segue il dito o il mouse
		_t_mira = 0.0


func _draw() -> void:
	# Il Non Narrato respira: l'occhio si alza e si gonfia di qualche pixel, piano.
	var k := _k()
	var fiato := sin(tempo * 1.3)
	_gonfio = 1.0 + 0.025 * fiato
	var c := _occhio_c + Vector2(0, fiato * 3.0 * k)
	if alone:
		var col := colore_iride()
		var r := minf(150.0 * k, size.y * 0.5)   # schiacciato e largo: resta dentro il fregio, non copre i testi
		draw_set_transform(c, 0.0, Vector2(2.2, 1.0))
		for i in 4:
			draw_circle(Vector2.ZERO, r * (1.0 - 0.2 * i), Color(col, 0.07 * apertura))
		draw_set_transform(Vector2.ZERO)
	_occhio(c, k)


func _k() -> float:
	# Senza una scala data, la più grande che fa stare tutto (palpebre gonfie, pieghe, respiro) nel rettangolo.
	if scala > 0.0:
		return scala
	var mezzo_alto := 64.0 * aperto() * 1.03 * 1.16 + 9.0 * (1.0 + pesantezza) * 1.16 + 8.0
	return minf(size.x / 340.0, size.y / (2.0 * mezzo_alto))


func _pieghe(c: Vector2, k: float, largo: float, alto: float) -> Array:
	# [sopra 0, sotto 0, sopra 1, sotto 1]
	var elenco: Array = []
	for j in 2:
		var f := 1.0 + 0.08 * float(j + 1)
		var piega := PackedVector2Array()
		for i in 15:
			var t := PI * (1.1 + 0.8 * float(i) / 14.0)
			piega.append(c + Vector2(cos(t) * largo * (0.75 - 0.06 * j), sin(t) * (alto * f + (9.0 + 4.0 * j) * k)))
		var sotto := PackedVector2Array()
		for i in 15:
			var t := PI * (0.12 + 0.76 * float(i) / 14.0)
			sotto.append(c + Vector2(cos(t) * largo * (0.7 - 0.08 * j), sin(t) * (alto * (0.9 + 0.1 * j) + (8.0 + 5.0 * j) * k * (1.0 + pesantezza))))
		elenco.append(piega)
		elenco.append(sotto)
	return elenco


func ingombro() -> Rect2:
	# Dove disegna l'occhio a palpebre aperte, col respiro al massimo: palpebre gonfie, pieghe e occhiaie.
	var k := _k()
	var vero := palpebra
	var gonfio := _gonfio
	palpebra = 1.0
	_gonfio = 1.025
	var punti := Array(forma_occhio(1.0, 9.0 * k * (1.0 + pesantezza)))
	for linea: PackedVector2Array in _pieghe(_occhio_c, k, _largo(), _alto()):
		punti.append_array(Array(linea))
	palpebra = vero
	_gonfio = gonfio
	var r := Rect2(punti[0], Vector2.ZERO)
	for p: Vector2 in punti:
		r = r.expand(p)
	return r.grow_individual(0, 3.0 * k, 0, 3.0 * k)


func _largo() -> float:
	return 160.0 * _k() * (1.0 + (_gonfio - 1.0) * 0.4)


func _alto() -> float:
	return 64.0 * _k() * apertura * aperto() * palpebra * _gonfio


func centro_sullo_schermo() -> Vector2:
	return get_global_transform_with_canvas() * _occhio_c


func _punto_bordo(t: float, alto: float, largo: float, f: float, alza: float, c: Vector2) -> Vector2:
	# Simmetrico a destra e a sinistra (né occhio destro né sinistro): solo coseni di 2t e seni di t, niente caruncola.
	var storto := 1.0 + 0.035 * cos(t * 2.0) + 0.02 * sin(t)
	var y := sin(t) * (alto * f + alza) * (1.0 - 0.22 * absf(cos(t))) * storto
	if sin(t) < 0.0:
		y *= 1.12   # la palpebra di sopra è più gonfia
	return c + Vector2(cos(t) * largo * (0.94 + 0.06 * f) * storto, y)


func forma_occhio(f: float, alza: float) -> PackedVector2Array:
	var punti := PackedVector2Array()
	var alto := _alto()
	var largo := _largo()
	for i in 40:
		punti.append(_punto_bordo(float(i) / 40.0 * TAU, alto, largo, f, alza, _occhio_c))
	return punti


func vene() -> Array:
	# Le vene visibili adesso, nelle coordinate del rettangolo (sono di più e più rosse con le morti).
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
	_occhio_c = size * centro_rel
	# Segue il dito (o il mouse); senza tocchi si guarda intorno: scivola verso un punto, poi ne sceglie un altro.
	_t_mira += delta
	_t_sguardo -= delta
	if _t_sguardo <= 0.0:
		_t_sguardo = _caso_occhio.randf_range(1.2, 3.2)
		_guarda_verso = Vector2(_caso_occhio.randf_range(-26.0, 26.0), _caso_occhio.randf_range(-6.0, 6.0))
	if _t_mira < ATTESA_SGUARDO:
		var alto_schermo := maxf(1.0, get_viewport_rect().size.y * 0.4)
		var d := ((_mira - centro_sullo_schermo()) / alto_schermo).limit_length(1.0)
		sguardo = sguardo.lerp(Vector2(d.x * SGUARDO_X, d.y * SGUARDO_Y), 1.0 - exp(-delta * 7.0))
	else:
		sguardo = sguardo.lerp(_guarda_verso, 1.0 - exp(-1.6 * delta))
	# Palpebre a ritmo strano: battiti semplici, doppi con una chiusura a metà, oppure lenti e incompleti.
	# Non mentre si apre o si chiude (riga 58).
	if tempo >= _t_battito and apertura > 0.97:
		match _caso_occhio.randi() % 3:
			0:
				_battiti.append([tempo, 0.18, 0.96])
			1:
				_battiti.append_array([[tempo, 0.12, 0.96], [tempo + 0.2, 0.12, 0.96], [tempo + 0.55, 0.3, 0.7]])
			_:
				_battiti.append([tempo, 1.1, 0.6])
		_t_battito = tempo + _caso_occhio.randf_range(1.4, 5.5)
	var chiusura := 0.0
	for b: Array in _battiti.duplicate():
		var f := (tempo - float(b[0])) / float(b[1])
		if f > 1.0:
			_battiti.erase(b)
		elif f >= 0.0:
			chiusura = maxf(chiusura, float(b[2]) * sin(PI * f))
	palpebra = 1.0 - chiusura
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
			punti.append(_punto_bordo(float(i) / 40.0 * TAU, alto, largo, f, alza, c))
		return punti
	# Palpebre: carne scura e gonfia attorno (più gonfia con la stanchezza).
	draw_colored_polygon(forma.call(1.0, 9.0 * k * (1.0 + pesantezza)), Color(0.12, 0.09, 0.09))
	draw_colored_polygon(forma.call(1.0, 5.0 * k * (1.0 + pesantezza)), Color(0.2, 0.13, 0.12))
	var pieghe := _pieghe(c, k, largo, alto)   # pieghe della carne sopra e sotto; sotto, le occhiaie crescono con le morti
	for j in 2:
		draw_polyline(pieghe[2 * j], Color(0.2, 0.12, 0.11, 0.45 - 0.15 * j), maxf(1.0, 1.3 * k))
		draw_polyline(pieghe[2 * j + 1], Color(0.2 + 0.1 * pesantezza, 0.1, 0.11, 0.4 - 0.15 * j + 0.3 * pesantezza),
				maxf(1.0, (1.1 + 2.0 * pesantezza) * k))
	if alto < 2.0 * k:
		draw_line(c - Vector2(largo, 0), c + Vector2(largo, 0), Color(0.28, 0.2, 0.18), 2.0 * k)
		return
	# Sclera: il colore dice chi sei stato (strati che si stringono, più scura verso il bordo).
	var sclera := colore_sclera()
	for st: Array in [[1.0, 0.6], [0.86, 0.8], [0.7, 0.92], [0.5, 1.0]]:
		var tono := sclera * float(st[1])
		tono.a = 1.0
		draw_colored_polygon(forma.call(float(st[0]), 0.0), tono)
	var spostato := Transform2D(0.0, c - _occhio_c)   # col respiro l'occhio sale e scende
	for linea: PackedVector2Array in vene():
		draw_polyline(spostato * linea, Color(0.5 + 0.2 * rossore, 0.1, 0.1, 0.35 + 0.45 * rossore), maxf(1.0, (1.0 + 0.6 * rossore) * k))
	for i in crepe():
		var crepa := PackedVector2Array()
		for p: Vector2 in _crepe[i]:
			crepa.append(c + Vector2(p.x * largo, p.y * alto))
		draw_polyline(crepa, Color(0.12, 0.04, 0.04, 0.85), maxf(1.0, 1.3 * k))
	# Iride che si muove come acqua o fumo: fili che si piegano col tempo e ombre che girano lente.
	var g := c + sguardo * k
	var ri := minf(56.0 * k, alto * 1.02)
	var col := colore_iride()
	draw_circle(g, ri * 1.04, col.darkened(0.7))
	draw_circle(g, ri, col)
	for i in 40:
		var a0 := float(i) / 40.0 * TAU
		var filo := PackedVector2Array()
		for j in 5:
			var r := lerpf(0.28, 0.96, float(j) / 4.0)
			var a := a0 + 0.35 * r * sin(tempo * 0.8 + r * 5.0 + a0 * 2.0)
			filo.append(g + Vector2(cos(a), sin(a)) * ri * r)
		draw_polyline(filo, Color(col.lightened(0.35), 0.6) if i % 2 == 0 else Color(col.darkened(0.6), 0.75), maxf(1.0, 1.4 * k))
	for m in 3:
		var ang := tempo * (0.25 + 0.1 * m) * (1.0 if m % 2 == 0 else -1.0) + m * 2.1
		var pos := g + Vector2(cos(ang), sin(ang)) * ri * 0.55
		draw_circle(pos, ri * (0.26 + 0.05 * sin(tempo + m)), Color(col.lightened(0.25), 0.12) if m != 1 else Color(0, 0, 0, 0.16))
	# Pupilla: tonda, a fessura, o storta mentre si stringe (sempre simmetrica a destra e a sinistra).
	var rp := ri * 0.38 * (1.0 - 0.35 * stretta)
	var w := rp * lerpf(1.0, 0.16, fessura)
	var h := lerpf(rp, ri * 0.93, fessura)
	var pupilla := PackedVector2Array()
	for i in 28:
		var t := float(i) / 28.0 * TAU
		var storta := 1.0 + stretta * (0.22 * cos(2.0 * t) * sin(tempo * 11.0) + 0.1 * cos(4.0 * t))
		pupilla.append(g + Vector2(cos(t) * w, sin(t) * h) * storta)
	draw_colored_polygon(pupilla, Color(0.015, 0.008, 0.012))
	if riflesso != "":
		_riflesso(g, w * 0.75, h * 0.75, k)
	for lato: float in [-1.0, 1.0]:   # due luci uguali, una per lato: non è l'occhio di nessuno
		draw_circle(g + Vector2(lato * ri * 0.32, -ri * 0.46), 2.0 * k, Color(1, 0.94, 0.86, 0.55))
	# Seconda palpebra: un velo chiaro e trasparente che entra dai due angoli insieme.
	if membrana > 0.02:
		var t0 := acos(clampf(1.0 - membrana, -1.0, 1.0))
		for lato: float in [-1.0, 1.0]:
			var velo := PackedVector2Array()
			for i in 21:
				var t := lerpf(-t0, t0, float(i) / 20.0) + (PI if lato < 0.0 else 0.0)
				velo.append(_punto_bordo(t, alto, largo, 1.0, 0.0, c))
			draw_colored_polygon(velo, Color(0.78, 0.82, 0.86, 0.3))
			draw_line(velo[0], velo[velo.size() - 1], Color(0.9, 0.92, 0.95, 0.45), maxf(1.0, 1.2 * k))
	# Ombra della palpebra di sopra sulla sclera (più scura e più bassa con la stanchezza).
	var ombra := PackedVector2Array()
	for i in 21:
		var t := PI + float(i) / 20.0 * PI
		ombra.append(c + Vector2(cos(t) * largo * 0.95, sin(t) * alto * 1.05 * (1.0 - 0.22 * absf(cos(t)))))
	for i in 21:
		var t := TAU - float(i) / 20.0 * PI
		ombra.append(c + Vector2(cos(t) * largo * 0.9, sin(t) * alto * (0.6 - 0.3 * pesantezza) * (1.0 - 0.22 * absf(cos(t)))))
	draw_colored_polygon(ombra, Color(0.05, 0.02, 0.02, 0.35 + 0.25 * pesantezza))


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
			draw_polyline(arco, chiaro, lw)
		"candela":
			draw_rect(Rect2(g + Vector2(-w * 0.12, 0.0), Vector2(w * 0.24, h * 0.6)), chiaro)
			draw_circle(g + Vector2(0, -h * 0.14), maxf(1.0, w * 0.14), Color(0.95, 0.75, 0.45, 0.45 * f))
		"mago":
			draw_colored_polygon(PackedVector2Array([g + Vector2(0, -h * 0.75), g + Vector2(w * 0.4, h * 0.7),
					g + Vector2(-w * 0.4, h * 0.7)]), chiaro)
		"bestione":
			draw_circle(g + Vector2(0, -h * 0.38), w * 0.28, chiaro)
			draw_rect(Rect2(g + Vector2(-w * 0.62, -h * 0.15), Vector2(w * 1.24, h * 0.85)), chiaro)
		_:   # figura (anche le nemesi umane): testa e spalle
			draw_circle(g + Vector2(0, -h * 0.4), w * 0.22, chiaro)
			draw_colored_polygon(PackedVector2Array([g + Vector2(-w * 0.4, h * 0.7), g + Vector2(-w * 0.2, -h * 0.12),
					g + Vector2(w * 0.2, -h * 0.12), g + Vector2(w * 0.4, h * 0.7)]), chiaro)
			if _riflesso_forma == "arciere":
				draw_line(g + Vector2(w * 0.5, -h * 0.4), g + Vector2(w * 0.5, h * 0.4), chiaro, lw)
