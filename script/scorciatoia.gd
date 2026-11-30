class_name Scorciatoia
extends Node2D
# Riga 41 (fase 14.3): una scorciatoia che si apre da un lato solo e poi resta aperta per sempre (Crescita.scorciatoie).
# "catena": dall'alto (Afferra, "Cala la catena") si cala una catena lungo la parete fino a "fondo"; da quel momento ci si
# arrampica da sotto (una zona scalabile in più della stanza, Stanza.scalabili_extra).

var id := "catena_torre"
var fondo := 470.0               # dove arriva la catena (y del mondo)
var lato := -1                   # parete della zona scalabile (come Stanza.SCALABILI)
var _catena: Node2D


static func aperta(nome: String) -> bool:
	return Crescita.scorciatoie.has(nome)


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("scorciatoie")
	var gancio := Polygon2D.new()   # il gancio murato in cima
	gancio.polygon = PackedVector2Array([Vector2(-5, -4), Vector2(5, -4), Vector2(5, 2), Vector2(-5, 2)])
	gancio.color = Catena.STAFFA
	gancio.material = Catena.materiale()
	add_child(gancio)
	if aperta(id):
		_cala(false)


func zona() -> Dictionary:
	return {"nome": id, "rett": Rect2(global_position.x - 8.0, global_position.y + 4.0, 16.0, fondo - global_position.y - 4.0), "lato": lato}


func puo_interagire() -> bool:
	# Solo da sopra (dalla cima), e solo finché è chiusa.
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	return not aperta(id) and g != null and g.global_position.y <= global_position.y + 8.0


func etichetta() -> String:
	return "Cala la catena"


func interagisci(_g: Node) -> void:
	if aperta(id):
		return
	Crescita.scorciatoie.append(id)
	Crescita.salva()
	_cala(true)
	get_tree().call_group("hud", "messaggio", "La catena cade fino in fondo. Ora da sotto si sale.", 3.0)
	Rapporto.conta("scorciatoie_aperte")


func _cala(con_suono: bool) -> void:
	if _catena == null:
		_catena = Node2D.new()
		add_child(_catena)
		Catena.disegna(_catena, PackedVector2Array([Vector2(0, 2), Vector2(0, fondo - global_position.y)]), 1)
	var st := get_parent()
	if st != null and "scalabili_extra" in st:
		var extra: Array = st.get("scalabili_extra")
		if extra.filter(func(z: Dictionary) -> bool: return z["nome"] == id).is_empty():
			extra.append(zona())
	if con_suono:
		Suoni.suona("leva", global_position)
