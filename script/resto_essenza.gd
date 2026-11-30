class_name RestoEssenza
extends Node2D
# Riga 28: l'essenza persa morendo, dove si è morti: una sagoma pallida che brilla. Afferra = la si riprende tutta;
# giù + Afferra = si libera il fantasma del Non Narrato (forte quanto l'essenza), da chiamare quando serve.

var quante := 0
var _luce: PointLight2D
var _t := 0.0


func _ready() -> void:
	add_to_group("interagibili")
	var s := SpriteAnimato.new()
	s.carica("protagonista")
	s.riproduci("fermo")
	s.modulate = Color(0.75, 0.8, 1.0, 0.45)
	s.light_mask = 0
	s.material = Effetti.materiale_luminoso()
	add_child(s)
	_luce = Effetti.luce(Color(0.7, 0.75, 1.0), 60.0, 0.8)
	_luce.position = Vector2(0, -20)
	add_child(_luce)


func puo_interagire() -> bool:
	return quante > 0


func etichetta() -> String:
	return "Libera" if Input.is_action_pressed("giu") else "Riprendi"


func interagisci(_g: Node) -> void:
	if quante <= 0:
		return
	if Input.is_action_pressed("giu"):
		Crescita.libera_fantasma()
		Effetti.scoppio(get_parent(), global_position + Vector2(0, -22), Color(0.75, 0.8, 1.0, 0.8), 24, 70.0, 1.0, -30.0)
		Rapporto.conta("fantasmi_liberati")
	else:
		Crescita.riprendi_resto()
		Effetti.scoppio(get_parent(), global_position + Vector2(0, -22), Color(0.85, 0.8, 1.0, 0.9), 18, 90.0, 0.6, -60.0)
		Rapporto.conta("essenza_ripresa")
	Suoni.suona("carica_piena", global_position, -4.0, 0.8)
	quante = 0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	_luce.energy = 0.7 + 0.2 * sin(_t * 2.5)
