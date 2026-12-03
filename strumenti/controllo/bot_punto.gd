extends SceneTree
# Mette il personaggio in un punto e fa andare il bot verso una meta, stampando dove si trova ogni mezzo secondo.
# Serve a capire i blocchi visti nella partita completa del bot (11.3). Uso:
# godot --headless --fixed-fps 60 --path . -s res://strumenti/controllo/bot_punto.gd -- --da=x,y --a=x,y [--secondi=60]
# oppure -- --da=x,y --rompi=ripiano_legno (rompe una struttura col metodo del bot)
# Non tocca la memoria dei nemici; i nemici restano dove sono (si può spegnerli con --senza_nemici).

var p: Node


func _initialize() -> void:
	_vai.call_deferred()


func _arg(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.trim_prefix("--%s=" % nome)
		if a == "--" + nome:
			return "si"
	return base


func _punto(testo: String) -> Vector2:
	var parti := testo.split(",")
	return Vector2(float(parti[0]), float(parti[1]))


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _vai() -> void:
	p = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	await _attendi(60)
	while not p.get("titolo").visible:   # il titolo arriva dopo il giro delle zone (0.1.52)
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")   # riga 48: la schermata d'avvio aspetta un tocco
		await process_frame
	p.call("entra_per_strumento")
	await _attendi(90)
	var stanza: Node = p.get("stanza")
	if _arg("senza_nemici", "") != "":
		for n: Node in stanza.get_tree().get_nodes_in_group("nemici"):
			n.queue_free()
	var g: CharacterBody2D = stanza.get("giocatore")
	g.global_position = _punto(_arg("da", "560,480"))
	g.velocity = Vector2.ZERO
	await _attendi(10)
	# Niente nomi di classe qui: con -s gli autoload non sono ancora pronti quando lo script si compila.
	var bot: Node = (load("res://script/bot.gd") as GDScript).new()
	bot.set("_principale", p)
	bot.set("scritta", false)
	p.add_child(bot)
	var classe_stanza := load("res://script/stanza.gd") as GDScript
	var nav: RefCounted = (load("res://script/navigatore.gd") as GDScript).new(classe_stanza.call("superfici"),
			classe_stanza.call("passaggi_speciali"))
	nav.set("condizione", func(nome: String) -> bool: return p.get("stanza").call("condizione", nome))
	bot.set("_nav", nav)
	var meta := _punto(_arg("a", "250,480"))
	var finito := [false]
	var rompi := _arg("rompi", "")   # --rompi=nome: invece di andare a una meta, rompe quella struttura (muro, assi, ripiano)
	var segui := func() -> void:
		if rompi != "":
			var esito_r: bool = await bot.call("_rompi_struttura", p.get("stanza").get("meccanismi")[rompi])
			print("ESITO _rompi_struttura: ", esito_r)
		else:
			var esito: bool = await bot.call("_vai_a", meta, 14.0)
			print("ESITO _vai_a: ", esito)
		finito[0] = true
	segui.call()
	var secondi := float(_arg("secondi", "60"))
	for i in int(secondi * 2.0):
		if finito[0]:
			break
		await _attendi(30)
		var gg: CharacterBody2D = p.get("stanza").get("giocatore")
		print("%5.1fs %s stato %d acqua %s sott %s arma %s energia %.0f verso %d" % [i * 0.5, str(gg.global_position.round()),
				int(gg.get("stato")), gg.get("in_acqua"), gg.get("sott_acqua"), gg.get("arma_distanza"), float(gg.get("energia")),
				int(gg.get("verso"))])
	quit(0)
