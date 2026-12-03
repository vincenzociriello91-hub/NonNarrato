class_name Ospite
extends Node2D
# Riga 46b: una leggenda da salvare nel sogno, poi ospite del rifugio (Ospiti per stato, umore, bisogni e doni).
# Nel sogno: Afferra = "Parla", racconta chi è e chiede di essere portata via (o lasciata lì: riga 46c anche derubata).
# Nel rifugio: dice come sta e cosa le serve; dargli quello che chiede la rende più serena.

var id := "cantore"
var nel_rifugio := false
var sprite: SpriteAnimato
var _luce: PointLight2D
var _gocce: GPUParticles2D
var _in_corso := false
var vita: Npc.Vita   # riga 59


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
	sprite.luce_di_taglio(0.6)   # controllo da capo (riga 48): inginocchiata al buio quasi spariva, come la Velata
	Ombra.aggiungi(self, sprite, 16.0)
	if nel_rifugio:
		# Riga 62c: nel rifugio l'ospite sta dove la sua giornata lo vuole a quest'ora (la candela è accanto al letto).
		position = Rifugio.giornata_di(id)["dove"]
	var candela := SpriteAnimato.new()   # revisione: una candela accesa accanto = chi non attacca (i nemici non ne hanno)
	candela.visible = not nel_rifugio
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
		var gocce := CPUParticles2D.new()   # controllo da capo: sulla scheda video (riga 58)
		gocce.amount = 6
		gocce.lifetime = 0.9
		gocce.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		gocce.emission_rect_extents = Vector2(8, 1)
		gocce.position = Vector2(0, -6)
		gocce.gravity = Vector2(0, 220)
		gocce.direction = Vector2(0, 1)
		gocce.initial_velocity_min = 5.0
		gocce.initial_velocity_max = 15.0
		gocce.scale_amount_min = 1.0
		gocce.scale_amount_max = 1.5
		gocce.color = Color(0.7, 0.85, 1.0, 0.8)
		_gocce = Effetti.su_scheda_video(gocce)
		add_child(_gocce)
	_prepara_vita(voce)


func _prepara_vita(voce: Array) -> void:
	# Riga 59: vivi anche loro. Restano seduti o in ginocchio (in piedi con l'arma sembravano nemici): il lavoro è la
	# loro arte (il Cantore dondola cantando, la Lavandaia strofina), poi seduti e chini, poi il sonno.
	var base: Array = voce[5]
	var f := float(base[1])
	vita = Npc.Vita.new(self, sprite)
	vita.nel_rifugio = nel_rifugio
	if id == "cantore":
		vita.pose = {
			"attesa": {"anim": "risveglio", "da": f, "a": f + 0.03, "periodo": 3.4},
			"lavora": {"anim": "risveglio", "da": f - 0.06, "a": f + 0.08, "periodo": 1.6, "inclina": 0.05},
			"siede": {"anim": "risveglio", "da": 0.3, "a": 0.33, "periodo": 4.0, "chino": 0.12},
			"dorme": {"anim": "dorme", "da": 0.0},
			"gesto": {"anim": "risveglio", "da": f, "a": f + 0.14},
		}
	else:
		vita.pose = {
			"attesa": {"anim": String(base[0]), "da": f, "a": f + 0.04, "periodo": 3.4},
			"lavora": {"anim": String(base[0]), "da": f - 0.08, "a": f + 0.12, "periodo": 1.1, "inclina": 0.04},
			"siede": {"anim": String(base[0]), "da": 0.85, "a": 0.9, "periodo": 4.0, "chino": 0.1},
			"dorme": {"anim": String(base[0]), "da": 1.0, "chino": 0.3},
			"gesto": {"anim": String(base[0]), "da": f, "a": 0.3},
		}
	if nel_rifugio:
		vita.posti = [0.0, -12.0, 10.0]   # nel rifugio si spostano un poco, nel sogno sono prigionieri del posto
		vita.giornata = func() -> Dictionary: return Rifugio.giornata_di(id)   # riga 62c
		vita.percorso = Rifugio.percorso
		vita.cammina = "cammina"   # da un posto all'altro camminano in piedi (strisciare seduti per la stanza era strano)
	vita.frasi = _frasi_d_ambiente
	vita.saluto = _saluto_breve
	vita.freddo = func() -> bool: return Scelte.livello() >= 3   # chi è diventato crudelissimo fa paura anche a loro
	vita.triste = func() -> bool: return nel_rifugio and int(Ospiti.stato(id)["umore"]) < 30
	vita.occupato = func() -> bool: return _in_corso
	add_child(vita)


static func _frasi(chiave: String) -> Array:
	return ((Dialogo.testi().get("frasi_npc", {}) as Dictionary).get("ospiti", {}) as Dictionary).get(chiave, [])


func _saluto_breve() -> String:
	var elenco := _frasi("saluti" if not nel_rifugio or int(Ospiti.stato(id)["umore"]) >= 30 else "tristi")
	return String(elenco[randi() % elenco.size()]) if not elenco.is_empty() else ""


func _frasi_d_ambiente() -> Array:
	if not nel_rifugio:
		return _frasi("nel_sogno")
	# Riga 62c: prima ciò che è successo (furto, incubi, una morte, un boss battuto, chi se n'è andato), poi l'ora;
	# l'umore resta (una volta su due, o sempre se dispera).
	var dell_ora := Ospiti.frasi_dell_ora(id, Rifugio.fascia(), Rifugio.eventi())
	if not dell_ora.is_empty() and Ospiti.umore_in_parole(id) != "disperato" and randf() < 0.5:
		return dell_ora
	match Ospiti.umore_in_parole(id):
		"sereno", "contento":
			return _frasi("sereni")
		"disperato":
			return _frasi("tristi")
	return _frasi("inquieti")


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
