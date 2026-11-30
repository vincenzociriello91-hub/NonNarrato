class_name Fantasma
extends Node2D
# Riga 28: il fantasma del Non Narrato. Combatte accanto a chi gioca per un po' (più a lungo e più forte quanta più
# essenza aveva), con lo stile di chi gioca (se rotola spesso, rotola verso i nemici), poi si dissolve in polvere.
# I nemici non lo prendono di mira: è un sogno.

const VELOCITA := 150.0
const PORTATA := 30.0
const OGNI := 0.75

var forza := 10
var _durata := 10.0
var _t := 0.0
var _t_colpo := 0.0
var _figura: SpriteAnimato
var _verso := 1
var colpi_dati := 0


func _ready() -> void:
	_durata = clampf(6.0 + forza * 0.5, 6.0, 30.0)
	_figura = SpriteAnimato.new()
	_figura.carica("protagonista")
	_figura.riproduci("fermo")
	_figura.modulate = Color(0.75, 0.82, 1.0, 0.6)
	_figura.light_mask = 0
	add_child(_figura)
	var luce := Effetti.luce(Color(0.7, 0.78, 1.0), 50.0, 0.6)
	luce.position = Vector2(0, -22)
	add_child(luce)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -22), Color(0.75, 0.8, 1.0, 0.8), 20, 80.0, 0.8, -40.0)
	add_to_group("fantasmi")


func danno() -> int:
	return 1 + forza / 20


func _physics_process(delta: float) -> void:
	_t += delta
	_t_colpo = maxf(0.0, _t_colpo - delta)
	if _t >= _durata:
		Effetti.cenere(get_parent(), global_position + Vector2(0, -22), 30)
		queue_free()
		return
	var bersaglio := _nemico_vicino()
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	var meta: Vector2 = bersaglio.global_position if bersaglio != null else (g.global_position + Vector2(-_verso * 30.0, 0.0) if g != null else global_position)
	var dx := meta.x - global_position.x
	if absf(dx) > 2.0:
		_verso = 1 if dx > 0.0 else -1
	_figura.flip_h = _verso < 0
	if bersaglio != null and absf(dx) < PORTATA and absf(meta.y - global_position.y) < 40.0:
		if _t_colpo <= 0.0:
			_t_colpo = OGNI
			_figura.riproduci("attacco1" if colpi_dati % 2 == 0 else "attacco2", true)
			if bersaglio.subisci(danno(), global_position, 120.0, "magia"):
				colpi_dati += 1
				Rapporto.conta("colpi_del_fantasma")
	elif absf(dx) > 6.0:
		var veloce := VELOCITA * (1.6 if Memoria.abitudine_principale() == "rotolate" and absf(dx) > 80.0 else 1.0)
		global_position.x += signf(dx) * veloce * delta
		global_position.y = move_toward(global_position.y, meta.y, 200.0 * delta)
		_figura.riproduci("rotolata" if veloce > VELOCITA else "corsa")
	else:
		_figura.riproduci("fermo")
	_figura.modulate.a = 0.6 * clampf((_durata - _t) / 1.5, 0.0, 1.0)   # svanisce alla fine


func _nemico_vicino() -> Nemico:
	var migliore: Nemico = null
	var d := 300.0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var ne := n as Nemico
		if ne == null or not ne.bersagliabile() or ne.tipo in Nemico.CAPI:
			continue
		var dist := ne.global_position.distance_to(global_position)
		if dist < d:
			d = dist
			migliore = ne
	return migliore
