class_name Leva
extends Node2D
# Una leva di legno e ferro su un plinto di pietra: col tasto "afferra" (accanto) si tira e si rilascia.
# Apre e chiude ciò che comanda (di solito una Porta). Una catena va dalla leva alla carrucola sopra la porta
# (0.1.47): si vede cosa muove.

var nome := ""
var bersaglio: Node              # ha apri() e chiudi()
var accesa := false
var sprite: SpriteAnimato


func _ready() -> void:
	sprite = SpriteAnimato.new()
	sprite.carica("leva")
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	sprite.riproduci("spenta")
	z_index = -2
	add_to_group("interagibili")
	if bersaglio is Node2D:
		_catena((bersaglio as Node2D).global_position.x - global_position.x)


const CATENA_ALTA := -66.0   # quota della carrucola sopra la porta (la porta è alta 60)


func _catena(fino_a: float) -> void:
	# Catena di ferro (le stesse maglie del pendolo) dal plinto alla carrucola sopra la leva, poi lungo il muro fino
	# alla carrucola sopra la porta, un po' lenta in mezzo (0.1.48, revisione: prima una linea di puntini).
	var su := Vector2(-9, CATENA_ALTA)
	var la := Vector2(fino_a, CATENA_ALTA)
	var linea := Line2D.new()
	linea.width = 3.0
	linea.default_color = Color(0.34, 0.32, 0.37)   # ferro: scuro (0.13) spariva sul muro e restavano solo i monconi
	linea.texture = Pendolo._anelli()
	linea.texture_mode = Line2D.LINE_TEXTURE_TILE
	linea.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	linea.light_mask = 0
	linea.z_index = -1
	linea.add_point(Vector2(-9, -30))
	linea.add_point(su)
	for k in range(1, 12):
		var f := k / 12.0
		linea.add_point(su.lerp(la, f) + Vector2(0, sin(f * PI) * 5.0))
	linea.add_point(la)
	add_child(linea)
	for dove: Vector2 in [su, la]:
		var staffa := Polygon2D.new()
		staffa.polygon = PackedVector2Array([Vector2(-2, -9), Vector2(2, -9), Vector2(2, 0), Vector2(-2, 0)])
		staffa.color = Color(0.2, 0.19, 0.22)
		staffa.position = dove
		staffa.light_mask = 0
		add_child(staffa)
		var ruota := Polygon2D.new()
		var cerchio := PackedVector2Array()
		for k in 12:
			cerchio.append(Vector2(4.5, 0).rotated(TAU * k / 12.0))
		ruota.polygon = cerchio
		ruota.color = Color(0.36, 0.34, 0.39)
		ruota.position = dove
		ruota.light_mask = 0
		add_child(ruota)
		var mozzo := Polygon2D.new()
		mozzo.polygon = PackedVector2Array([Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(1.5, 1.5), Vector2(-1.5, 1.5)])
		mozzo.color = Color(0.08, 0.075, 0.09)
		mozzo.position = dove
		mozzo.light_mask = 0
		add_child(mozzo)


func puo_interagire() -> bool:
	return true


func etichetta() -> String:
	return "Leva"


func interagisci(_g: Node) -> void:
	accesa = not accesa
	sprite.riproduci("tira" if accesa else "rilascia", true)
	Rapporto.conta("leve_tirate")
	Rapporto.evento("leva", {"nome": nome, "accesa": accesa})
	Suoni.suona("leva", global_position)
	Controlli.vibra(0.3, 0.06)
	if bersaglio != null:
		if accesa:
			bersaglio.apri()
		else:
			bersaglio.chiudi()
