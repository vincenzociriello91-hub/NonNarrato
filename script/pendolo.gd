class_name Pendolo
extends Node2D
# Una scure di ferro appesa per il manico a una catena che oscilla da una trave (0.1.48: prima una sega dentata,
# fuori posto in una cripta). Ferisce chi gioca e i nemici.
# Rotolando ci si passa sotto; in piedi bisogna aspettare che sia lontana (il bot usa sicura_per()).
# La posizione del nodo è il perno in alto.

const LUNGHEZZA := 128.0
const AMPIEZZA := 1.05             # radianti (circa 60 gradi)
const PERIODO := 2.8
const RAGGIO := 14.0

var fase := 0.0
var pavimento := 480.0             # quota dei piedi sotto il pendolo (per zona e sicurezza)

var _t := 0.0
var _catena: Line2D
var _bordo_catena: Line2D   # contorno scuro: sul muro chiaro la catena sottile quasi spariva (revisione 0.1.56)
var _sega: SpriteAnimato
var _braccio: Node2D               # segue la catena: la scure ruota con l'oscillazione
var _colpo: Area2D
var _colpiti := {}


func _ready() -> void:
	# Catena di ferro scuro (anelli alternati) appesa a un gancio murato (0.1.47: prima un'asta chiara e un
	# triangolo grigio, fuori stile in una cripta). Senza luce: una linea non ha normali e sotto la torcia schiariva.
	_bordo_catena = Line2D.new()
	_bordo_catena.width = 6.0
	_bordo_catena.default_color = Catena.TAGLIO
	_bordo_catena.material = Catena.materiale()
	_bordo_catena.points = PackedVector2Array([Vector2.ZERO, Vector2(0, LUNGHEZZA)])
	add_child(_bordo_catena)
	_catena = Line2D.new()
	_catena.width = 4.0
	_catena.default_color = Catena.FACCIA   # come le catene della leva: grigio ferro con o senza torcia vicino
	_catena.material = Catena.materiale()
	_catena.texture = _anelli()
	_catena.texture_mode = Line2D.LINE_TEXTURE_TILE
	_catena.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_catena.points = PackedVector2Array([Vector2.ZERO, Vector2(0, LUNGHEZZA)])
	add_child(_catena)
	# Trave di legno murata con una piastra di ferro: la catena pende da qualcosa che la regge.
	var trave := Sprite2D.new()
	trave.centered = false
	trave.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(trave, "assi", Rect2(0, 0, 36, 6))
	trave.position = Vector2(-18, -9)
	trave.modulate = Color(0.85, 0.85, 0.85)
	trave.light_mask = Effetti.L_DAVANTI
	add_child(trave)
	for lato: float in [-1.0, 1.0]:   # staffe di ferro che murano la trave
		var staffa := Line2D.new()
		staffa.width = 2.0
		staffa.default_color = Color(0.17, 0.16, 0.19)
		staffa.points = PackedVector2Array([Vector2(lato * 15.0, -3), Vector2(lato * 8.0, 8)])
		staffa.light_mask = Effetti.L_DAVANTI
		add_child(staffa)
	# Mozzo di ferro col perno (revisione 0.1.48: prima un quadrato grigio che sembrava un segnaposto).
	for cerchio: Array in [[5.0, Color(0.15, 0.145, 0.17)], [2.0, Color(0.3, 0.285, 0.32)]]:
		var disco := Polygon2D.new()
		var punti := PackedVector2Array()
		for k in 10:
			punti.append(Vector2(cerchio[0], 0).rotated(TAU * k / 10.0))
		disco.polygon = punti
		disco.color = cerchio[1]
		disco.position = Vector2(0, -3)
		disco.light_mask = Effetti.L_DAVANTI   # con 0 la penombra generale le rende nere
		add_child(disco)
	_braccio = Node2D.new()
	add_child(_braccio)
	_sega = SpriteAnimato.new()
	_sega.carica("sega")
	_sega.light_mask = Effetti.L_DAVANTI
	_sega.position = Vector2(0, 21.6)   # nel foglio la testa della scure sta 0,9 unità (21,6 px) sopra i piedi
	_braccio.add_child(_sega)
	_sega.riproduci("gira")
	_colpo = Area2D.new()
	_colpo.collision_layer = 0
	_colpo.collision_mask = Effetti.S_BERSAGLIO_GIOCATORE | Effetti.S_BERSAGLI
	_colpo.monitorable = false
	var cerchio := CircleShape2D.new()
	cerchio.radius = RAGGIO
	var forma := CollisionShape2D.new()
	forma.shape = cerchio
	_colpo.add_child(forma)
	add_child(_colpo)
	z_index = 4
	_t = fase
	_aggiorna()
	add_to_group("trappole")


static var _texture_anelli: ImageTexture


static func _anelli() -> ImageTexture:
	# Una maglia ogni 6 pixel: anello di faccia (pieno ai lati, vuoto al centro) e anello di taglio (pieno al centro).
	if _texture_anelli == null:
		var img := Image.create(6, 3, false, Image.FORMAT_RGBA8)
		var chiaro := Color(1.0, 0.97, 1.03)   # a 1,6 sotto la torcia la catena diventava beige (revisione 0.1.48)
		var scuro := Color(0.6, 0.58, 0.64)
		for x in 6:
			for y in 3:
				var pieno := (y != 1) if x < 4 else (y == 1)
				img.set_pixel(x, y, (chiaro if x % 4 < 2 else scuro) if pieno else Color(0, 0, 0, 0))
		_texture_anelli = ImageTexture.create_from_image(img)
	return _texture_anelli


func angolo_a(t: float) -> float:
	return AMPIEZZA * sin(TAU * t / PERIODO)


func _punta(angolo: float) -> Vector2:
	return Vector2(sin(angolo), cos(angolo)) * LUNGHEZZA


func _physics_process(delta: float) -> void:
	var prima := angolo_a(_t)
	_t += delta
	_aggiorna()
	if signf(prima) != signf(angolo_a(_t)):
		Suoni.suona("pendolo", global_position + _punta(angolo_a(_t)), -6.0)
	for area in _colpo.get_overlapping_areas():
		Spuntoni.ferisci(area.get_meta("bersaglio", null), global_position + _punta(angolo_a(_t)) + Vector2(0, -20), _colpiti, _t, "pendolo")


func _aggiorna() -> void:
	var punta := _punta(angolo_a(_t))
	_catena.set_point_position(1, punta)
	_bordo_catena.set_point_position(1, punta)
	_colpo.position = punta
	_braccio.position = punta
	_braccio.rotation = -angolo_a(_t)   # il manico punta sempre al perno


func _bassa(t: float) -> bool:
	# La sega arriva all'altezza di chi sta in piedi?
	var punta := global_position + _punta(angolo_a(t))
	return punta.y + RAGGIO > pavimento - 44.0


func pericolosa() -> bool:
	return _bassa(_t)


func zona() -> Rect2:
	var mezza := LUNGHEZZA * sin(acos(clampf((pavimento - 44.0 - RAGGIO - global_position.y) / LUNGHEZZA, -1.0, 1.0))) + RAGGIO
	return Rect2(Vector2(global_position.x - mezza, pavimento - 44.0), Vector2(mezza * 2.0, 44.0))


func sicura_per(secondi: float) -> bool:
	var t := 0.0
	while t <= secondi:
		if _bassa(_t + t):
			return false
		t += 0.03
	return true


func attraversabile(x: float, verso: int, velocita: float, ritardo: float = 0.0) -> bool:
	# Si prova il passaggio più lento (parte in ritardo) e il più veloce (subito a piena velocità):
	# devono andare bene tutti e due.
	return _passaggio(x, verso, velocita, ritardo) and _passaggio(x, verso, Giocatore.VELOCITA, 0.0)


func _passaggio(x: float, verso: int, velocita: float, ritardo: float) -> bool:
	# Chi parte ora da x camminando a quella velocità passa senza che la sega lo tocchi?
	# Si simula il passaggio: dove sarà il corpo (in piedi) e dove sarà la sega, istante per istante.
	var z := zona()
	var fine := z.end.x + 10.0 if verso > 0 else z.position.x - 10.0
	var t := 0.0
	var px := x
	while (fine - px) * verso > 0.0 and t < 4.0:
		var punta := global_position + _punta(angolo_a(_t + t))
		if absf(punta.x - px) < RAGGIO + 9.0 and punta.y + RAGGIO > pavimento - 46.0:
			return false
		t += 0.02
		if t > ritardo:
			px += verso * velocita * 0.02
	return true
