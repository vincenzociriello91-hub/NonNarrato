class_name OcchiNelBuio
extends Node2D
# Occhi nel buio (riga 48, atmosfera lovecraftiana): due occhi pallidi si aprono piano nelle zone lontane dalle torce,
# guardano chi gioca, ogni tanto sbattono le palpebre. Se chi gioca si avvicina o lì arriva la luce si chiudono e
# tornano solo molto più tardi; a volte un sussurro. Solo atmosfera: non fanno male e non si colpiscono.

const VICINO := 150.0          # px: più vicino di così si chiudono
const RIAPRE := Vector2(18.0, 40.0)   # secondi prima di riaprirsi dopo essersi chiusi
const APRE := 1.6              # secondi per aprirsi del tutto
const COLORE := Color(0.86, 0.8, 0.58)
const PUPILLA := Color(0.05, 0.03, 0.04)
const DISTANZA := 7.0          # px fra i due occhi
const SUSSURRO_OGNI := Vector2(25.0, 60.0)

var apertura := 0.0            # 0 chiusi, 1 aperti
var aperti := false
var _t_chiusi := 0.0
var _t_ammicca := 3.0
var _t_sussurro := 30.0
var _sguardo := Vector2.ZERO
var _caso := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("occhi_nel_buio")
	z_index = -9   # sul muro di fondo, sotto oggetti e corpi
	material = Effetti.materiale_piatto()   # non li tocca la penombra: si vedono proprio al buio
	_caso.seed = int(position.x * 13.0 + position.y * 7.0)
	_t_chiusi = _caso.randf_range(2.0, 10.0)
	_t_sussurro = _caso.randf_range(SUSSURRO_OGNI.x, SUSSURRO_OGNI.y)


func _process(delta: float) -> void:
	var stanza := get_parent() as Stanza
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	var vicino := g != null and g.global_position.distance_to(global_position) < VICINO
	var luce := stanza != null and stanza.illuminato(global_position)
	if aperti and (vicino or luce):
		aperti = false
		_t_chiusi = _caso.randf_range(RIAPRE.x, RIAPRE.y)
		Rapporto.conta("occhi_chiusi")
	elif not aperti:
		_t_chiusi -= delta
		if _t_chiusi <= 0.0 and not vicino and not luce:
			aperti = true
	var meta := 1.0 if aperti else 0.0
	_t_ammicca -= delta
	if _t_ammicca <= 0.0:
		_t_ammicca = _caso.randf_range(2.5, 7.0)
	if aperti and _t_ammicca < 0.12:
		meta = 0.1   # sbatte le palpebre
	apertura = move_toward(apertura, meta, delta / (APRE if meta > apertura else 0.25))
	if g != null:
		_sguardo = (g.global_position + Vector2(0, -20) - global_position).normalized()
	if aperti and apertura > 0.9:
		_t_sussurro -= delta
		if _t_sussurro <= 0.0:
			_t_sussurro = _caso.randf_range(SUSSURRO_OGNI.x, SUSSURRO_OGNI.y)
			Suoni.suona("sussurro", global_position, -8.0, _caso.randf_range(0.85, 1.1))
	queue_redraw()


func _draw() -> void:
	if apertura <= 0.02:
		return
	for lato: float in [-1.0, 1.0]:
		var c := Vector2(lato * DISTANZA * 0.5, 0.0)
		var alto := 1.6 * apertura
		var occhio := PackedVector2Array([c + Vector2(-2.2, 0), c + Vector2(-0.8, -alto), c + Vector2(0.8, -alto),
				c + Vector2(2.2, 0), c + Vector2(0.8, alto * 0.7), c + Vector2(-0.8, alto * 0.7)])
		draw_colored_polygon(occhio, Color(COLORE, 0.9 * apertura))
		if apertura > 0.5:   # pupilla a fessura che segue chi gioca
			var p := c + Vector2(_sguardo.x * 0.9, _sguardo.y * 0.4)
			draw_rect(Rect2(p + Vector2(-0.4, -alto * 0.8), Vector2(0.8, alto * 1.5)), PUPILLA)
