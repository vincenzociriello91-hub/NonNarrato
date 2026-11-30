class_name Corvo
extends Node2D
# Corvo (riga 12b, guida di stile): posato su una sporgenza, becchetta e si guarda intorno; quando chi gioca si avvicina
# (o fa rumore lì vicino) si alza in volo gracchiando e sparisce nel buio. Solo atmosfera: non fa male e non si colpisce.
# Corpo e animazioni: l'uccello di Mesh2Motion (CC0), scuro e piccolo (voce "corvo" di strumenti/render_sprite.json).

const VICINO := 110.0        # px: a questa distanza da chi gioca prende il volo
const UDITO := 170.0         # px: colpi, rotoli e scatti lo spaventano anche più lontano
const VELOCITA := 150.0

var sprite: SpriteAnimato
var verso := 1
var in_volo := false
var _vel := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	add_to_group("corvi")
	z_index = 4
	sprite = SpriteAnimato.new()
	sprite.carica("corvo")
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	sprite.luce_di_taglio(0.8)   # sulla pietra scura si legge dal filo chiaro
	sprite.riproduci("fermo")
	sprite.flip_h = verso < 0
	_t = randf() * 3.0


func _physics_process(delta: float) -> void:
	_t += delta
	if in_volo:
		_vel.y = maxf(_vel.y - 60.0 * delta, -VELOCITA)
		position += _vel * delta
		modulate.a = maxf(0.0, modulate.a - delta * 0.45)
		if modulate.a <= 0.0:
			queue_free()
		return
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g == null:
		return
	var d := g.global_position - global_position
	var rumore := g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA, Giocatore.Stato.TIRO]
	if d.length() < VICINO or (rumore and d.length() < UDITO):
		vola_via(signf(-d.x) if d.x != 0.0 else 1.0)
	elif int(_t) % 5 == 4 and sprite.animazione == "fermo":
		sprite.flip_h = not sprite.flip_h   # ogni tanto si gira a guardare dall'altra parte
		_t += 1.0


func vola_via(lato: float) -> void:
	if in_volo:
		return
	in_volo = true
	verso = int(lato)
	sprite.flip_h = verso < 0
	sprite.riproduci("vola")
	_vel = Vector2(lato * VELOCITA * 0.8, -VELOCITA * 0.6)
	Suoni.suona("pipistrello", global_position, -10.0, 1.6)   # gracchia (il verso vero arriva con i suoni, riga 14)
	Rapporto.conta("corvi_in_volo")
