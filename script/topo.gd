class_name Topo
extends Node2D
# Topo (riga 58, issue #25 punto 10: "niente di fermo nel mondo ... corvi e topi"): zampetta lungo il pavimento, si ferma
# ad annusare, scappa da chi gioca e si infila nel buio in fondo al suo tratto, poi torna più tardi. Solo atmosfera: non fa
# male e non si colpisce. Fatto a mano con poche forme (nelle fonti CC0 verificate non c'è un topo animato adatto).

const VELOCITA := 70.0
const FUGA := 170.0
const VICINO := 95.0
const COLORE := Color(0.25, 0.21, 0.2)   # bruno spento (riga 58: grigio sembrava un dardo caduto; revisione 62c: il bruno caldo alla torcia diventava arancio)

var da := 0.0               # tratto di pavimento (x) dove vive
var a := 0.0
var verso := 1
var in_fuga := false
var _meta := 0.0
var _pausa := 1.0
var _t := 0.0
var _corpo: Node2D
var _coda: Line2D


func _ready() -> void:
	add_to_group("topi")
	z_index = 3
	_corpo = Node2D.new()
	_corpo.scale = Vector2(1.2, 1.2)   # a 6 px non si capiva che fosse un topo; a 1,5 era lungo come un gatto (revisione 62c)
	add_child(_corpo)
	var dorso := Polygon2D.new()
	dorso.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(-4, -3), Vector2(0, -4), Vector2(4, -3), Vector2(6, -1), Vector2(5, 0)])
	dorso.color = COLORE
	dorso.light_mask = Effetti.L_DAVANTI
	_corpo.add_child(dorso)
	var orecchio := Polygon2D.new()
	orecchio.polygon = PackedVector2Array([Vector2(3, -3), Vector2(4, -5), Vector2(5, -3)])
	orecchio.color = COLORE.lightened(0.15)
	orecchio.light_mask = Effetti.L_DAVANTI
	_corpo.add_child(orecchio)
	var occhio := Polygon2D.new()   # un punto chiaro: al buio si vede che è vivo
	occhio.polygon = PackedVector2Array([Vector2(4, -2.5), Vector2(5, -2.5), Vector2(5, -1.5), Vector2(4, -1.5)])
	occhio.color = Color(0.85, 0.55, 0.45)
	occhio.material = Effetti.materiale_piatto()
	_corpo.add_child(occhio)
	_coda = Line2D.new()
	_coda.width = 1.0
	_coda.default_color = COLORE.lightened(0.1)
	_coda.light_mask = Effetti.L_DAVANTI
	_corpo.add_child(_coda)
	_meta = randf_range(da, a)
	_t = randf() * 5.0


func _physics_process(delta: float) -> void:
	_t += delta
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	if not in_fuga and g != null and absf(g.global_position.y - global_position.y) < 40.0 \
			and absf(g.global_position.x - global_position.x) < VICINO:
		in_fuga = true
		verso = -1 if g.global_position.x > global_position.x else 1
		Rapporto.conta("topi_scappati")
	if in_fuga:
		position.x += verso * FUGA * delta
		if position.x < da or position.x > a:
			# Infilato nel buio in fondo al tratto: sparisce e torna più tardi da un altro punto.
			modulate.a = maxf(0.0, modulate.a - delta * 4.0)
			if modulate.a <= 0.0:
				in_fuga = false
				position.x = randf_range(da, a)
				_pausa = randf_range(6.0, 12.0)
		_zampetta(true)
		return
	if modulate.a < 1.0:
		if _pausa > 0.0:
			_pausa -= delta
			return
		modulate.a = minf(1.0, modulate.a + delta * 2.0)
	if _pausa > 0.0:
		_pausa -= delta
		_zampetta(false)
		return
	var dx := _meta - position.x
	if absf(dx) < 2.0:
		_meta = randf_range(da, a)
		_pausa = randf_range(0.8, 3.0)   # si ferma ad annusare
		return
	verso = 1 if dx > 0.0 else -1
	position.x += verso * VELOCITA * delta
	_zampetta(true)


func _zampetta(corre: bool) -> void:
	# Corpo che sobbalza correndo, muso che annusa da fermo, coda che ondeggia.
	_corpo.scale.x = 1.2 * float(verso)
	_corpo.position.y = -absf(sin(_t * 22.0)) * 1.2 if corre else 0.0
	var muso := sin(_t * 9.0) * 0.6 if not corre else 0.0
	_corpo.rotation = muso * 0.08
	var punti := PackedVector2Array()
	for i in 5:
		var x := -5.0 - float(i) * 2.0
		punti.append(Vector2(x, -1.0 + sin(_t * (8.0 if corre else 3.0) + float(i)) * 0.8 * float(i) / 4.0))
	_coda.points = punti
