class_name Riposo
extends Node2D
# Riga 41 (fase 14.3): l'altare del riposo. Un altare basso con le candele (penitenza e candele, come vuole la guida di
# stile). Afferra = "Riposa": vita piena, fiasca ricaricata, partita salvata, e da qui si riparte con "Continua".

const COLORE := Color(1.0, 0.78, 0.45)

var _luce: PointLight2D
var _fiamme: Array = []


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("riposi")
	var base := SpriteAnimato.new()
	base.carica("piedistallo")
	base.light_mask = Effetti.L_DAVANTI
	add_child(base)
	var candele := SpriteAnimato.new()
	candele.carica("candele")
	candele.position = Vector2(-20, 0)   # a terra accanto al piedistallo (sopra sembrava sospeso: prova della disposizione)
	candele.light_mask = Effetti.L_DAVANTI
	add_child(candele)
	_luce = Effetti.luce(COLORE, 80.0, 0.9, 26.0)
	_luce.position = Vector2(0, -30)
	add_child(_luce)


func puo_interagire() -> bool:
	return true


func etichetta() -> String:
	return "Riposa"


func interagisci(g: Node) -> void:
	var gio := g as Giocatore
	if gio == null:
		return
	gio.vita = gio.vita_massima()
	gio.fiasche = gio.fiasche_massime()
	gio.armi_cambiate.emit()
	gio.inginocchia(1.4)
	var p := get_tree().current_scene
	if p != null and "punto_riposo" in p:
		p.set("punto_riposo", global_position)
		if Partita.attiva:
			Partita.salva(p)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -30), COLORE, 14, 40.0, 0.8, -40.0)
	Suoni.suona("cura", global_position)
	var al_sicuro := Rifugio.deposita() if not Dispositivo.bot_attivo else 0   # riga 46a: lo zaino si svuota qui
	var testo := "Riposi. La fiasca si riempie; da qui riprenderai."
	if al_sicuro > 0:
		testo += " %d materiali al sicuro." % al_sicuro
	get_tree().call_group("hud", "messaggio", testo, 2.5)
	Rapporto.conta("riposi")


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.8 + 0.12 * sin(Time.get_ticks_msec() * 0.003)
