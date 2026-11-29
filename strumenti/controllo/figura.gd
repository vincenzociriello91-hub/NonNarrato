extends SceneTree
# Fotogrammi del protagonista (FiguraViva) in un foglio: -- --anim=a,b,c --file=PATH [--ogni=1]
func _initialize() -> void:
	_vai.call_deferred()

func _arg(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.trim_prefix("--%s=" % nome)
	return base

func _vai() -> void:
	await process_frame
	var f: Sprite2D = (load("res://script/figura_viva.gd") as GDScript).new()
	f.call("carica", "protagonista")
	root.add_child(f)
	await process_frame
	if OS.get_cmdline_user_args().has("--senza_armi"):
		f.call("riponi_armi", true)
	var righe: Array = []
	var ogni := int(_arg("ogni", "1"))
	for nome in _arg("anim", "fermo").split(","):
		f.call("riproduci", nome, true)
		f.set("in_corso", false)
		var anim: Dictionary = f.get("_anim")
		var riga: Array = []
		var elenco: Array = anim["frame"]
		for k in range(0, elenco.size(), ogni):
			f.set("_ultimo", -1)
			f.call("_mostra", int(elenco[k]))
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			riga.append((f.call("anteprima") as Texture2D).get_image())
		righe.append(riga)
	var colonne := 0
	for r: Array in righe:
		colonne = maxi(colonne, r.size())
	var foglio := Image.create(colonne * 96, righe.size() * 96, false, Image.FORMAT_RGBA8)
	foglio.fill(Color(0.3, 0.3, 0.38))
	for y in righe.size():
		for x in (righe[y] as Array).size():
			var im: Image = righe[y][x]
			im.convert(Image.FORMAT_RGBA8)
			foglio.blend_rect(im, Rect2i(0, 0, 96, 96), Vector2i(x * 96, y * 96))
		# righe guida: piedi (20 px dal fondo) e 50 px sopra i piedi
		for x in colonne * 96:
			foglio.set_pixel(x, y * 96 + 76, Color(0.2, 0.9, 0.2))
			foglio.set_pixel(x, y * 96 + 26, Color(0.9, 0.2, 0.2))
	foglio.resize(foglio.get_width() * 2, foglio.get_height() * 2, Image.INTERPOLATE_NEAREST)
	foglio.save_png(_arg("file", "/tmp/figura.png"))
	quit(0)
