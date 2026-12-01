class_name Ricordo
extends Node2D
# Riga 46d (spunti da This War of Mine): un ricordo di chi c'era prima, lasciato nel sogno (una lettera, un quaderno,
# un oggetto). Afferra = "Leggi": la sua storia (dati/testi.json "ricordi"), poi resta nel diario dei ricordi
# (Crescita.ricordi) e si rilegge al leggio del rifugio. Raccolto, non torna.

var id := ""
var _luce: PointLight2D


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("ricordi")
	var s := SpriteAnimato.new()
	s.carica("libri")
	s.scale = Vector2.ONE * s.scala_base * 0.5   # un quaderno solo, non una pila
	s.modulate = Color(0.95, 0.85, 0.7)
	s.light_mask = Effetti.L_DAVANTI
	add_child(s)
	_luce = Effetti.luce(Color(1.0, 0.85, 0.6), 34.0, 0.5, 12.0)   # un filo di luce: si nota, non abbaglia
	_luce.position = Vector2(0, -8)
	add_child(_luce)


static func dati(chi: String) -> Dictionary:
	return (Dialogo.testi().get("ricordi", {}) as Dictionary).get(chi, {})


static func tutti() -> Array:
	return (Dialogo.testi().get("ricordi", {}) as Dictionary).keys()


static func pagine(chi: String) -> Array:
	var d := dati(chi)
	var fuori: Array = []
	for r: Variant in d.get("testo", []):
		fuori.append({"chi": String(d.get("titolo", "Un ricordo")), "verso": "pagina", "testo": String(r)})
	return fuori


func puo_interagire() -> bool:
	return true


func etichetta() -> String:
	return "Leggi"


func interagisci(_g: Node) -> void:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	remove_from_group("interagibili")
	Crescita.carica()
	if not Crescita.ricordi.has(id):
		Crescita.ricordi.append(id)
		Crescita.salva()
	Rapporto.conta("ricordi_trovati")
	if d != null:
		await d.mostra(pagine(id))
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.45 + 0.1 * sin(Time.get_ticks_msec() * 0.003)
