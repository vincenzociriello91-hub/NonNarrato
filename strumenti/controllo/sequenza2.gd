extends SceneTree
# Sequenze di movimento nel gioco vero, ritagliate attorno al personaggio: -- --file=PATH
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
func _foto(g: Node2D, strip: Array) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var vp := root.get_visible_rect().size
	var cam := g.get_viewport().get_camera_2d()
	# il personaggio è circa al centro dello schermo (telecamera che lo segue): ritaglio fisso
	var mondo := g.get_viewport() as SubViewport
	var tela := Vector2(mondo.size_2d_override) if mondo.size_2d_override != Vector2i.ZERO else Vector2(mondo.size)
	var sp := g.get_global_transform_with_canvas().origin * (vp / tela)
	var c := Vector2i(clampi(int(sp.x), 110, int(vp.x) - 110), clampi(int(sp.y) + 40, 170, int(vp.y) - 90))
	strip.append(im.get_region(Rect2i(c.x - 110, c.y - 170, 220, 260)))
func _vai() -> void:
	root.get_node("Impostazioni").call("scrivi", "grafica/qualita", "alta")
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
	await _attendi(150)
	var stanza: Node = p.get("stanza")
	for n in stanza.get_tree().get_nodes_in_group("nemici"):
		n.call("tregua", true)
	var g: Node2D = stanza.get("giocatore")
	var righe: Array = []
	# 1) arrampicata sul pilastro dell'uscita (sotterraneo): aggancio e due cicli
	g.position = Vector2(1246, 950); g.set("velocity", Vector2.ZERO); (g.get("camera") as Camera2D).reset_smoothing()
	var r: Array = []
	Input.action_press("sinistra")
	await _attendi(4)
	Input.action_release("sinistra")
	Input.action_press("su")
	for i in 16:
		await _attendi(3); await _foto(g, r)
	righe.append(r)
	r = []
	for i in 16:
		await _attendi(3); await _foto(g, r)
	Input.action_release("su")
	righe.append(r)
	# 2) giro: corsa a destra, poi a sinistra
	g.position = Vector2(560, 480); g.set("velocity", Vector2.ZERO); (g.get("camera") as Camera2D).reset_smoothing()
	await _attendi(30)
	r = []
	Input.action_press("destra")
	await _attendi(14)
	Input.action_release("destra")
	Input.action_press("sinistra")
	for i in 16:
		await _attendi(1); await _foto(g, r)
	Input.action_release("sinistra")
	righe.append(r)
	var w := 0
	for rr: Array in righe:
		w = maxi(w, rr.size())
	var foglio := Image.create(w * 220, righe.size() * 260, false, Image.FORMAT_RGBA8)
	for y in righe.size():
		for x in (righe[y] as Array).size():
			var im: Image = righe[y][x]
			im.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(im, Rect2i(0, 0, 220, 260), Vector2i(x * 220, y * 260))
	foglio.save_png(_arg("file", "/tmp/seq.png"))
	quit(0)
