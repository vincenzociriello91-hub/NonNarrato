class_name Veggente
extends Node2D
# Riga 21 (fase 15.9): la pietra veggente su un piedistallo. Guardandola (Afferra) per qualche secondo si vede ciò che è
# finto (Finto.rivela); poi la pietra si spegne e torna a brillare dopo un po'. Il Sasso di Morgana del Mondo 1 userà lo
# stesso Stanza.rivela_finti.

const RIVELA := 6.0
const RICARICA := 14.0

var _t_ricarica := 0.0
var _pietra: Polygon2D
var _luce: PointLight2D


func _ready() -> void:
	add_to_group("interagibili")
	set_meta("materiale", "pietra")
	var piedistallo := SpriteAnimato.new()
	piedistallo.carica("piedistallo")
	piedistallo.light_mask = Effetti.L_DAVANTI
	add_child(piedistallo)
	var alto := float(piedistallo.dimensione().y)
	_pietra = Polygon2D.new()
	_pietra.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(-3, -6), Vector2(2, -8), Vector2(6, -3), Vector2(4, 1)])
	_pietra.position = Vector2(0, -alto)
	_pietra.color = Color(0.62, 0.5, 0.9)
	_pietra.material = Effetti.materiale_luminoso()
	_pietra.light_mask = 0
	add_child(_pietra)
	_luce = Effetti.luce(Color(0.6, 0.45, 1.0), 50.0, 0.7)
	_luce.position = _pietra.position + Vector2(0, -4)
	add_child(_luce)


func puo_interagire() -> bool:
	return _t_ricarica <= 0.0


func etichetta() -> String:
	return "Guarda"


func interagisci(_g: Node) -> void:
	if not puo_interagire():
		return
	_t_ricarica = RICARICA
	var stanza := get_parent() as Stanza
	if stanza != null:
		stanza.rivela_finti(RIVELA)
	Effetti.scoppio(get_parent(), global_position + _pietra.position, Color(0.7, 0.55, 1.0, 0.9), 18, 90.0, 0.6, 0.0)
	Suoni.suona("carica_piena", global_position, -4.0, 0.7)
	Rapporto.conta("pietre_veggenti")


func _process(delta: float) -> void:
	_t_ricarica = maxf(0.0, _t_ricarica - delta)
	var accesa := _t_ricarica <= 0.0
	_pietra.color = Color(0.62, 0.5, 0.9) if accesa else Color(0.3, 0.28, 0.36)
	_luce.energy = (0.7 + 0.15 * sin(Time.get_ticks_msec() * 0.004)) if accesa else 0.1
