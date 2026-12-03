extends SceneTree
# Foto di zone con alcune cose spente, per trovare la causa di un difetto spegnendo una cosa per volta (0.1.49).
# DISPLAY=:77 godot --rendering-driver opengl3 --resolution 1496x672 --path . -s res://strumenti/controllo/foto_prova.gd -- --cartella=DIR [--solo=zona,zona] [--spegni=nebbia,materiale,raggi,luci,fondamenta,sagome,muro]


func _initialize() -> void:
	_vai.call_deferred()


func _arg(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.trim_prefix("--%s=" % nome)
	return base


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _vai() -> void:
	var dir := _arg("cartella", "/tmp/zone")
	DirAccess.make_dir_recursive_absolute(dir)
	var imp := root.get_node("Impostazioni")
	var prima := {"grafica/qualita": imp.call("leggi", "grafica/qualita"), "controlli/modo": imp.call("leggi", "controlli/modo"),
			"gioco/debug": imp.call("leggi", "gioco/debug")}
	imp.call("scrivi", "grafica/qualita", _arg("qualita", "alta"))
	imp.call("scrivi", "controlli/modo", "touch")
	imp.call("scrivi", "gioco/debug", false)
	var p: Node = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	await _attendi(60)
	while not p.get("titolo").visible:   # il titolo arriva dopo il giro delle zone (0.1.52)
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")   # riga 48: la schermata d'avvio aspetta un tocco
		await process_frame
	p.call("entra_per_strumento")
	await _attendi(120)
	var solo := _arg("solo", "")
	# Dalla stanza già creata: nominare Stanza qui la compilerebbe prima che il gioco sia pronto.
	var zone: Array = (p.get("stanza").get_script() as GDScript).get_script_constant_map()["ZONE_FOTO"]
	for z: Array in zone:
		if solo != "" and not (z[0] as String) in solo.split(","):
			continue
		var g: Node2D = p.get("stanza").get("giocatore")
		g.position = z[1]
		g.set("velocity", Vector2.ZERO)
		_spegni(p.get("stanza"))
		await _attendi(70)   # la telecamera arriva, le sagome cambiano zona, le torce si accendono
		(g.get("camera") as Camera2D).reset_smoothing()
		await _attendi(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("%s.png" % z[0]))
		print("ZONA ", z[0])
	for chiave: String in prima:
		imp.call("scrivi", chiave, prima[chiave])
	quit(0)


func _spegni(st: Node) -> void:
	var cosa := _arg("spegni", "")
	if "nebbia" in cosa:
		for n in st.get("_nebbie"): (n as CanvasItem).visible = false
	if "materiale" in cosa:
		for n in st.get_tree().get_nodes_in_group("muro_fondo"): (n as CanvasItem).material = null
	if "raggi" in cosa:
		for n in st.get("raggi"): (n as CanvasItem).visible = false
	if "luci" in cosa:
		for n in st.find_children("*", "PointLight2D", true, false): (n as Light2D).enabled = false
	if "fondamenta" in cosa:
		for n in st.get_tree().get_nodes_in_group("tele_dense"):
			if (n as Node).get_meta("tela")[0] == "fondamenta": (n as CanvasItem).visible = false
	if "muro" in cosa:   # riga 55: per vedere gli strati lontani da soli
		for n in st.get_tree().get_nodes_in_group("muro_fondo"): (n as CanvasItem).visible = false
	if "sagome" in cosa:
		for n in st.get_tree().get_nodes_in_group("sagome_primo_piano"): (n as CanvasItem).visible = false
