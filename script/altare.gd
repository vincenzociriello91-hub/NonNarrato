class_name Altare
extends Node2D
# Riga 30 (fase 7.3): altare del patto. Chi lo accetta (Afferra) per questo sogno perde un cuore di vita massima e
# ottiene un potere forte: i colpi da vicino fanno +1. Un patto per altare; si scioglie morendo (sogno nuovo).

var accettato := false
var _fiamma: PointLight2D


func _ready() -> void:
	add_to_group("interagibili")
	set_meta("materiale", "pietra")
	var pietra := SpriteAnimato.new()
	pietra.carica("piedistallo")
	pietra.light_mask = Effetti.L_DAVANTI
	add_child(pietra)
	var alto := float(pietra.dimensione().y)
	var segno := Polygon2D.new()   # una mano rossa incisa: il prezzo è il sangue
	segno.polygon = PackedVector2Array([Vector2(-4, -alto - 2), Vector2(4, -alto - 2), Vector2(3, -alto - 10), Vector2(-3, -alto - 10)])
	segno.color = Color(0.7, 0.12, 0.14)
	segno.material = Effetti.materiale_luminoso()
	segno.light_mask = 0
	add_child(segno)
	_fiamma = Effetti.luce(Color(0.9, 0.2, 0.2), 50.0, 0.7)
	_fiamma.position = Vector2(0, -alto - 8)
	add_child(_fiamma)


func puo_interagire() -> bool:
	return not accettato


func etichetta() -> String:
	return "Patto"


func interagisci(g: Node) -> void:
	if accettato:
		return
	accettato = true
	Crescita.patti_sogno += 1
	var gioc := g as Giocatore
	if gioc != null:
		gioc.vita = mini(gioc.vita, gioc.vita_massima())
		gioc.vita_cambiata.emit(gioc.vita, gioc.vita_massima())
	_fiamma.energy = 0.1
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -30), Color(0.8, 0.15, 0.15, 0.9), 20, 70.0, 0.7, -40.0)
	Suoni.suona("tamburo", global_position, -2.0, 0.8)
	get_tree().call_group("hud", "messaggio", "Patto: un cuore in meno, i tuoi colpi da vicino fanno +1 (fino al prossimo sogno)", 3.0)
	Rapporto.conta("patti")
