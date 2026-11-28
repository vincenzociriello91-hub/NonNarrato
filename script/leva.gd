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
	# Anelli di ferro dal plinto alla carrucola: la catena del foglio arriva a 30 pixel, qui prosegue su e di lato.
	# Ferro scuro (gli anelli non hanno mappa delle normali: con la luce piena sembrerebbero perline chiare).
	var tratti := [[Vector2(-9, -30), Vector2(-9, CATENA_ALTA)], [Vector2(-9, CATENA_ALTA), Vector2(fino_a, CATENA_ALTA)]]
	for tratto: Array in tratti:
		var da: Vector2 = tratto[0]
		var a: Vector2 = tratto[1]
		var passi := int(da.distance_to(a) / 3.0)
		var lungo := (a - da).normalized()
		var largo := Vector2(-lungo.y, lungo.x)
		for i in passi:
			var anello := Polygon2D.new()
			# Anello di faccia (ovale lungo 4, largo 2) e anello di taglio (sottile), alternati.
			var mezzo_l := 2.0
			var mezzo_w := 1.0 if i % 2 == 0 else 0.5
			anello.polygon = PackedVector2Array([lungo * mezzo_l, largo * mezzo_w, -lungo * mezzo_l, -largo * mezzo_w])
			anello.color = Color(0.13, 0.12, 0.15) if i % 2 == 0 else Color(0.09, 0.085, 0.1)
			anello.position = da.lerp(a, (i + 0.5) / passi)
			anello.light_mask = 0
			anello.z_index = -1
			add_child(anello)
	for dove: Vector2 in [Vector2(-9, CATENA_ALTA), Vector2(fino_a, CATENA_ALTA)]:
		var carrucola := Polygon2D.new()
		var punti := PackedVector2Array()
		for k in 8:
			punti.append(Vector2(2.5, 0).rotated(TAU * k / 8.0))
		carrucola.polygon = punti
		carrucola.color = Color(0.1, 0.095, 0.11)
		carrucola.position = dove
		carrucola.light_mask = 0
		add_child(carrucola)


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
