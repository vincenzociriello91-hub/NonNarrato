class_name Uscita
extends Node2D
# Riga 36 (fase 9.1): il varco che porta al livello successivo (Afferra = "Prosegui"). Uno squarcio di luce fredda nel
# sogno, alto quanto una porta. Nella stanza di prova si apre a sogno quieto (tutte le ondate superate); nei livelli
# costruiti sta sull'uscita dell'ultima stanza ed è sempre aperto.

const LARGO := 26.0
const ALTO := 64.0
const COLORE := Color(0.62, 0.66, 0.95)

var aperta := true
var usata := false
var ritorno := false   # riga 38: riporta da dove si è venuti (area segreta)
var _squarcio: Polygon2D
var _luce: PointLight2D
var _t := 0.0


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("uscite")
	z_index = -5
	_squarcio = Polygon2D.new()
	var punti := PackedVector2Array()
	for i in 13:
		var a := float(i) / 12.0 * TAU
		punti.append(Vector2(cos(a) * LARGO * 0.5 * (0.6 + 0.4 * absf(cos(a))), -ALTO * 0.5 + sin(a) * ALTO * 0.5))
	_squarcio.polygon = punti
	_squarcio.color = COLORE
	_squarcio.material = Effetti.materiale_luminoso()
	_squarcio.light_mask = 0
	add_child(_squarcio)
	_luce = Effetti.luce(COLORE, 90.0, 0.9, 30.0)
	_luce.position = Vector2(0, -ALTO * 0.5)
	add_child(_luce)
	_aggiorna()


func apri(si: bool) -> void:
	aperta = si
	_aggiorna()


func _aggiorna() -> void:
	visible = aperta
	if _luce != null:
		_luce.enabled = aperta


func _process(delta: float) -> void:
	_t += delta
	if _squarcio != null:
		_squarcio.scale = Vector2(1.0 + 0.08 * sin(_t * 2.3), 1.0 + 0.03 * sin(_t * 1.7))
		_squarcio.modulate.a = 0.55 + 0.25 * sin(_t * 3.1)


func puo_interagire() -> bool:
	return aperta and not usata


func etichetta() -> String:
	return "Prosegui"


func interagisci(_g: Node) -> void:
	if not puo_interagire():
		return
	usata = true
	Rapporto.conta("uscite_prese")
	var p := get_tree().current_scene
	var st := get_parent() as Stanza
	if st != null and bool(st.livello.get("ritorno_al_rifugio", false)) and p != null and p.has_method("torna_al_rifugio"):
		p.call_deferred("torna_al_rifugio")   # riga 47b: dalla fine di una spedizione si torna a casa col bottino
	elif ritorno and p != null and p.has_method("torna_dall_area_segreta"):
		p.call_deferred("torna_dall_area_segreta")
	elif p != null and p.has_method("passa_livello"):
		p.call_deferred("passa_livello")
