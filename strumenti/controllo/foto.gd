extends SceneTree
# Foto mirate: godot --path . -s foto.gd -- --dove=x,y;x,y --cartella=DIR [--qualita=alta] [--verso=1]
var p: Node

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
	var dir := _arg("cartella", "/tmp")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_node("Impostazioni").call("scrivi", "grafica/qualita", _arg("qualita", "alta"))
	root.get_node("Impostazioni").call("scrivi", "gioco/debug", false)
	p = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	await _attendi(60)
	while not p.get("titolo").visible:   # il titolo arriva dopo il giro delle zone (0.1.52)
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")   # riga 48: la schermata d'avvio aspetta un tocco
		await process_frame
	p.call("entra_per_strumento")
	await _attendi(120)
	var scheda := _arg("menu", "")
	if scheda != "":
		var m: Node = p.get("menu")
		m.call("apri")
		await _attendi(10)
		m.call("mostra_scheda", scheda)
		await _attendi(20)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_arg("cartella", "/tmp").path_join("menu_%s.png" % scheda))
		quit(0)
		return
	var i := 0
	for voce in _arg("dove", "560,480").split(";"):
		var c := voce.split(",")
		var g: Node2D = p.get("stanza").get("giocatore")
		g.position = Vector2(float(c[0]), float(c[1]))
		g.set("velocity", Vector2.ZERO)
		(g.get("camera") as Camera2D).reset_smoothing()
		var verso := int(_arg("verso", "1"))
		Input.action_press("destra" if verso > 0 else "sinistra")
		await _attendi(2)
		Input.action_release("destra" if verso > 0 else "sinistra")
		await _attendi(int(_arg("attesa", "50")))
		i += 1
		var chiave := _arg("confronta", "")
		if chiave != "":
			root.get_node("Impostazioni").call("scrivi", chiave, 0)
			await _attendi(3)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join("%02d_%s_0.png" % [i, voce.replace(",", "_")]))
			root.get_node("Impostazioni").call("scrivi", chiave, -1)
			await _attendi(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("%02d_%s.png" % [i, voce.replace(",", "_")]))
	quit(0)
