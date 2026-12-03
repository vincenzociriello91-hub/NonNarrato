extends SceneTree
# Foto di confronto nel gioco vero: il protagonista di adesso e uno sprite di prova (foglio esterno) accanto,
# stesse luci. godot --path . -s confronto.gd -- --foglio=DIR/nome --cartella=DIR [--dove=x,y]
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
	var imp := root.get_node("Impostazioni")
	imp.call("scrivi", "grafica/qualita", "alta")
	imp.call("scrivi", "gioco/debug", false)
	var eq := root.get_node("Equipaggiamento")
	var aspetto: Dictionary = eq.call("stato")
	eq.call("ripristina")
	p = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	await _attendi(60)
	while not p.get("titolo").visible:   # il titolo arriva dopo il giro delle zone (0.1.52)
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")   # riga 48: la schermata d'avvio aspetta un tocco
		await process_frame
	p.call("entra_per_strumento")
	await _attendi(60)
	p.get("stanza").set("ondate_attive", false)
	for n in root.get_tree().get_nodes_in_group("nemici"):
		n.queue_free()
	var c := _arg("dove", "900,480").split(",")
	var g: Node2D = p.get("stanza").get("giocatore")
	g.position = Vector2(float(c[0]), float(c[1]))
	g.set("velocity", Vector2.ZERO)
	await _attendi(30)
	g.set_physics_process(false)
	g.set_process(false)
	var fig: Sprite2D = g.get("sprite")
	fig.flip_h = false
	# Sprite di prova accanto, nello stesso modo dei nemici (colore + normali, metà grandezza).
	var base := _arg("foglio", "")
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var tex := CanvasTexture.new()
	tex.diffuse_texture = ImageTexture.create_from_image(Image.load_from_file(base + ".png"))
	tex.normal_texture = ImageTexture.create_from_image(Image.load_from_file(base + "_n.png"))
	var porta := Node2D.new()
	porta.position = g.position   # stesso posto, stessa luce: una foto per ciascuno
	p.get("stanza").add_child(porta)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.offset = -Vector2(float(dati["piedi"][0]), float(dati["piedi"][1]))
	s.scale = Vector2(0.5, 0.5)
	s.light_mask = fig.light_mask
	s.z_index = fig.z_index
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	porta.add_child(s)
	var ombra = load("res://script/ombra.gd")
	ombra.call("aggiungi", porta, s, 20.0)
	var cella: Array = dati["cella"]
	var colonne := int(dati["colonne"])
	var pose := [["fermo", 0.0, "fermo", 0], ["corsa", 0.35, "corsa", 3], ["attacco1", 0.6, "attacco", 4], ["arco", 0.5, "salto", 0]]
	var i := 0
	for posa: Array in pose:
		fig.call("posa", posa[0], posa[1])
		var k := int((dati["animazioni"][posa[2]]["frame"] as Array)[posa[3]])
		s.region_rect = Rect2((k % colonne) * int(cella[0]), (k / colonne) * int(cella[1]), int(cella[0]), int(cella[1]))
		i += 1
		for chi in ["kaykit", "quaternius"]:
			fig.visible = chi == "kaykit"
			s.visible = chi == "quaternius"
			await _attendi(12)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join("%02d_%s_%s.png" % [i, posa[0], chi]))
	eq.call("ripristina_stato", aspetto)
	quit(0)
