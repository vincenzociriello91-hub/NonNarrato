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
	# Maglie disegnate una per una (una Line2D con texture non disegnava il tratto orizzontale): ovali di faccia
	# e maglie di taglio alternate, lungo un percorso un po' lento in mezzo.
	var percorso := PackedVector2Array([Vector2(-9, -30), su])
	for k in range(1, 12):
		var f := k / 12.0
		percorso.append(su.lerp(la, f) + Vector2(0, sin(f * PI) * 5.0))
	percorso.append(la)
	Catena.disegna(self, percorso)
	# Dalla carrucola giù fino alla cima della grata: si vede cosa tira la leva (revisione 0.1.48).
	if bersaglio is Porta:
		var cima := (bersaglio as Porta).global_position.y - (bersaglio as Porta).misura.y - global_position.y
		if cima > la.y + 4.0:
			Catena.disegna(self, PackedVector2Array([la, Vector2(la.x, cima + 1.0)]))
	for dove: Vector2 in [su, la]:
		Catena.carrucola(self, dove)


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
