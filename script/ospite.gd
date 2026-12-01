class_name Ospite
extends Node2D
# Riga 46b: una leggenda da salvare nel sogno, poi ospite del rifugio (Ospiti per stato, umore, bisogni e doni).
# Nel sogno: Afferra = "Parla", racconta chi è e chiede di essere portata via (o lasciata lì: riga 46c anche derubata).
# Nel rifugio: dice come sta e cosa le serve; dargli quello che chiede la rende più serena.

var id := "cantore"
var nel_rifugio := false
var sprite: SpriteAnimato
var _luce: PointLight2D
var _gocce: CPUParticles2D
var _in_corso := false


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("ospiti")
	var voce: Array = Ospiti.ELENCO[id]
	sprite = SpriteAnimato.new()
	sprite.carica(String(voce[1]))
	sprite.posa(String(voce[5][0]), float(voce[5][1]))
	sprite.modulate = voce[2]
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	Ombra.aggiungi(self, sprite, 16.0)
	var candela := SpriteAnimato.new()   # revisione: una candela accesa accanto = chi non attacca (i nemici non ne hanno)
	candela.carica("candele")
	candela.position = Vector2(10 if id == "lavandaia" else 18, 0)   # la Lavandaia: fra la catena a terra e l'acqua
	candela.scale = Vector2.ONE * candela.scala_base * 0.7
	candela.light_mask = Effetti.L_DAVANTI
	add_child(candela)
	_luce = Effetti.luce((voce[2] as Color).lerp(Color.WHITE, 0.3), 60.0, 0.7, 30.0)
	_luce.position = Vector2(0, -28)
	add_child(_luce)
	if id == "lavandaia":
		# Panni bagnati: gocce che cadono dall'orlo della veste (la si riconosce anche al buio).
		_gocce = CPUParticles2D.new()
		_gocce.amount = 6
		_gocce.lifetime = 0.9
		_gocce.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_gocce.emission_rect_extents = Vector2(8, 1)
		_gocce.position = Vector2(0, -6)
		_gocce.gravity = Vector2(0, 220)
		_gocce.direction = Vector2(0, 1)
		_gocce.initial_velocity_min = 5.0
		_gocce.initial_velocity_max = 15.0
		_gocce.scale_amount_min = 1.0
		_gocce.scale_amount_max = 1.5
		_gocce.color = Color(0.7, 0.85, 1.0, 0.8)
		add_child(_gocce)


func puo_interagire() -> bool:
	return not _in_corso


func etichetta() -> String:
	return "Parla"


func _testi() -> Dictionary:
	return (Dialogo.testi().get("ospiti", {}) as Dictionary).get(id, {})


func _riga(testo: String) -> Dictionary:
	return {"chi": Ospiti.nome(id), "verso": "verso_voce", "testo": testo}


func interagisci(g: Node) -> void:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if d == null or _in_corso:
		return
	_in_corso = true
	if nel_rifugio:
		await _parla_nel_rifugio(d, g as Giocatore)
	else:
		await _incontro(d, g as Giocatore)
	_in_corso = false


func _incontro(d: Dialogo, g: Giocatore) -> void:
	var t := _testi()
	var righe: Array = []
	for r: Variant in t.get("incontro", []):
		righe.append(_riga(String(r)))
	await d.mostra(righe)
	# Riga 46c: anche derubarla (l'ultima opzione resta la più innocua: col bot e nelle prove si sceglie quella).
	var opzioni: Array = ["Vieni al rifugio", "Derubalo", "Resta qui"]
	var scelta := await d.scegli(_riga(String(t.get("domanda", "Mi porti via?"))), opzioni)
	if scelta == 0:
		Ospiti.salva_ospite(id)
		await d.mostra([_riga(String(t.get("grazie", "Grazie.")))])
		Crescita.scrivi_diario("Ho trovato %s nel sogno e gli ho indicato la strada del rifugio." % Ospiti.nome(id).to_lower())
		_svanisci()
	elif scelta == 1:
		Ospiti.stato(id)["stato"] = "derubato"
		if g != null:
			g.monete += Scelte.MONETE_RUBATE
			g.armi_cambiate.emit()
		Scelte.crudele(2, "leggenda")
		await d.mostra([_riga(String(t.get("derubato", "...")))])
		Crescita.scrivi_diario("Ho derubato %s. Non ha gridato." % Ospiti.nome(id).to_lower())
		_svanisci()
	Rapporto.conta("ospiti_incontrati")


func _parla_nel_rifugio(d: Dialogo, g: Giocatore) -> void:
	var t := _testi()
	var umore := Ospiti.umore_in_parole(id)
	var righe: Array = [_riga(String((t.get("umori", {}) as Dictionary).get(umore, "...")))]
	if Ospiti.contento(id):
		righe.append(_riga("Finché sto bene, te ne accorgerai laggiù: %s." % String(Ospiti.ELENCO[id][4])))
	await d.mostra(righe)
	var opzioni: Array = []
	var b := Ospiti.descrivi_bisogno(id)
	if b != "":
		opzioni.append("Dagli %s%s" % [b, "" if Ospiti.puoi_dare(id, g) else " (non li hai)"])
	opzioni.append("Raccontami di te")
	opzioni.append("Niente")
	var testo := String(t.get("chiede", "Mi servirebbe %s.")) % b if b != "" else String(t.get("non_chiede", "Per ora non mi serve nulla."))
	var scelta := await d.scegli(_riga(testo), opzioni)
	var dare := b != ""
	if dare and scelta == 0:
		if Ospiti.dai(id, g):
			await d.mostra([_riga(String(t.get("grazie_dono", "Grazie. Lo ricorderò.")))])
		else:
			await d.mostra([_riga("Non ne hai abbastanza. Tornerai.")])
	elif scelta == (1 if dare else 0):
		var storia: Array = []
		for r: Variant in t.get("storia", []):
			storia.append(_riga(String(r)))
		await d.mostra(storia)
	Rapporto.conta("ospiti_parlato")


func _svanisci() -> void:
	_in_corso = true
	remove_from_group("interagibili")
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -24), (Ospiti.ELENCO[id][2] as Color), 16, 50.0, 0.8, -50.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	tw.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.65 + 0.1 * sin(Time.get_ticks_msec() * 0.002 + float(hash(id) % 7))
