class_name Soglia
extends Node2D
# Riga 40 (fase 9.5): la soglia del Dormiente, dove si sceglie il finale. Chiusa finché mancano i sigilli dei boss; poi
# Afferra apre la scelta: raccontare la fine (Il Sogno) o, con i sigilli dei boss segreti, svegliare il Dormiente.

const COLORE := Color(0.62, 0.55, 0.95)

var _occhio: Polygon2D
var _luce: PointLight2D
var _iride: Polygon2D
var _in_corso := false


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("soglie")
	z_index = -12
	var arco := Polygon2D.new()   # un arco basso di pietra scura con un occhio chiuso inciso
	arco.polygon = PackedVector2Array([Vector2(-26, 0), Vector2(-26, -50), Vector2(-16, -66), Vector2(0, -72), Vector2(16, -66),
			Vector2(26, -50), Vector2(26, 0)])
	arco.color = Color(0.13, 0.11, 0.16)
	arco.light_mask = Effetti.L_DAVANTI
	add_child(arco)
	_occhio = Polygon2D.new()
	_occhio.polygon = PackedVector2Array([Vector2(-12, -40), Vector2(-6, -44), Vector2(0, -45), Vector2(6, -44), Vector2(12, -40),
			Vector2(6, -38), Vector2(0, -37), Vector2(-6, -38)])
	_occhio.material = Effetti.materiale_piatto()   # non additivo: col bagliore diventava un faretto
	_occhio.light_mask = 0
	add_child(_occhio)
	# Riga 48 (revisione): iride e pupilla a fessura, altrimenti aperto era una lente bianca piena.
	_iride = Polygon2D.new()
	var giro := PackedVector2Array()
	for i in 12:
		var a := float(i) / 12.0 * TAU
		giro.append(Vector2(cos(a) * 3.6, -41.0 + sin(a) * 3.2))
	_iride.polygon = giro
	_iride.color = Color(0.5, 0.1, 0.13)
	_iride.material = Effetti.materiale_piatto()
	add_child(_iride)
	var pupilla := Polygon2D.new()
	pupilla.polygon = PackedVector2Array([Vector2(0, -44.2), Vector2(0.8, -41), Vector2(0, -37.8), Vector2(-0.8, -41)])
	pupilla.color = Color(0.02, 0.01, 0.02)
	pupilla.material = Effetti.materiale_piatto()
	_iride.add_child(pupilla)
	_luce = Effetti.luce(COLORE, 80.0, 0.0, 30.0)
	_luce.position = Vector2(0, -40)
	add_child(_luce)
	aggiorna()


func aggiorna() -> void:
	var aperta := not Finale.disponibili().is_empty()
	_occhio.color = Color(0.72, 0.66, 0.58) if aperta else Color(0.24, 0.22, 0.28)   # osso spento, non una luce piena
	_iride.visible = aperta
	_luce.energy = 0.6 if aperta else 0.0


func puo_interagire() -> bool:
	return not _in_corso


func etichetta() -> String:
	return "Soglia"


func interagisci(_g: Node) -> void:
	if _in_corso:
		return
	_in_corso = true
	aggiorna()
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var finali := Finale.disponibili()
	if d != null and finali.is_empty():
		var tutti := Finale.sigilli_per(["mid", "boss"]).size()
		await d.mostra([{"chi": "La soglia", "verso": "verso_incisione",
				"testo": "Un occhio chiuso nella pietra. Servono i sigilli dei boss: %d di %d." % [tutti - Finale.mancano(["mid", "boss"]).size(), tutti]}])
	elif d != null:
		var opzioni := ["Raccontare la fine (Il Sogno)"]
		if finali.has("dormiente"):
			opzioni.append("Svegliare il Dormiente (Il Dormiente)")
		opzioni.append("Non ancora")
		var scelta := await d.scegli({"chi": "La soglia", "verso": "verso_voce",
				"testo": "L'occhio si apre. Da qui la storia può finire."}, opzioni)
		var nome := ""
		if scelta == 0:
			nome = "sogno"
		elif scelta == 1 and finali.has("dormiente"):
			nome = "dormiente"
		var p := get_tree().current_scene
		if nome != "" and p != null and p.has_method("finale"):
			p.call_deferred("finale", nome, true)
	_in_corso = false
