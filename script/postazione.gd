class_name Postazione
extends Node2D
# Riga 42 (fase 14.4): le postazioni del rifugio.
# - "tavolo": il tavolo della crescita: apre il menu (scheda Gioco) dove si assegnano punti e abilità;
# - "leggio": il diario del Non Narrato (le ultime pagine);
# - "portale": si sceglie da quale mondo ripartire (i mondi del Percorso).

var tipo := "tavolo"
var _luce: PointLight2D


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("postazioni")
	var s := SpriteAnimato.new()
	match tipo:
		"tavolo":
			s.carica("braciere")   # il calderone della crescita (la tavoletta era un rettangolo scuro)
			_luce = Effetti.luce(Color(1.0, 0.6, 0.3), 70.0, 0.8, 24.0)
			_luce.position = Vector2(0, -26)
			add_child(_luce)
		"leggio":
			s.carica("libri")
			var piede := SpriteAnimato.new()
			piede.carica("piedistallo")
			piede.light_mask = Effetti.L_DAVANTI
			add_child(piede)
			s.position = Vector2(0, -18)
		"portale":
			var arco := Polygon2D.new()   # un arco di luce fredda: uno squarcio verso i mondi
			var punti := PackedVector2Array()
			for i in 13:
				var a := float(i) / 12.0 * TAU
				punti.append(Vector2(cos(a) * 16.0, -36.0 + sin(a) * 34.0))
			arco.polygon = punti
			arco.color = Color(0.55, 0.62, 1.0, 0.8)
			arco.material = Effetti.materiale_luminoso()
			arco.light_mask = 0
			add_child(arco)
			_luce = Effetti.luce(Color(0.55, 0.62, 1.0), 90.0, 0.9, 30.0)
			_luce.position = Vector2(0, -36)
			add_child(_luce)
	if tipo != "portale":
		s.light_mask = Effetti.L_DAVANTI
		add_child(s)


func puo_interagire() -> bool:
	return true


func etichetta() -> String:
	match tipo:
		"tavolo":
			return "Cresci"
		"leggio":
			return "Diario"
		"portale":
			return "Parti"
	return "Usa"


func interagisci(_g: Node) -> void:
	var p := get_tree().current_scene
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	match tipo:
		"tavolo":
			if p != null and "menu" in p and not Dispositivo.in_prova and not Dispositivo.bot_attivo:
				(p.get("menu") as Node).call("apri")
			Rapporto.conta("rifugio_tavolo")
		"leggio":
			var pagine: Array = Crescita.diario.slice(maxi(0, Crescita.diario.size() - 5))
			if pagine.is_empty():
				pagine = ["Il diario è ancora bianco. Ogni sogno ci scriverà sopra."]
			if d != null:
				await d.mostra(pagine.map(func(t: Variant) -> Dictionary: return {"chi": "Diario", "testo": String(t), "verso": "pagina"}))
			Rapporto.conta("rifugio_diario")
		"portale":
			if d == null:
				return
			var opzioni: Array = []
			for m: Dictionary in Percorso.mondi():
				opzioni.append(String(m.get("nome", "")))
			opzioni.append("Resta ancora")
			var scelta := await d.scegli({"chi": "Il portale", "verso": "verso_voce", "testo": "Da quale sogno vuoi ripartire?"}, opzioni)
			if scelta < Percorso.mondi().size() and p != null and p.has_method("parti_dal_rifugio"):
				p.call_deferred("parti_dal_rifugio", scelta)


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.0025)
