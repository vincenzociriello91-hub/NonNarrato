extends SceneTree
# Foto di ogni zona della mappa con i tasti a schermo (controllo da giocatore, issue #7).
# DISPLAY=:77 godot --rendering-driver opengl3 --resolution 1496x672 --path . -s res://strumenti/foto_zone.gd -- --cartella=DIR [--qualita=alta] [--solo=nome,nome]
# [--livello=nome --seme=N]: invece della stanza di prova, un livello costruito dai dati (una foto per stanza, fase 14.1).
# Rimette com'erano qualità e modo dei comandi (non tocca la memoria). Le zone sono in Stanza.ZONE_FOTO.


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
	var nome_livello := _arg("livello", "")
	if nome_livello != "":
		var L := load("res://script/livello.gd") as GDScript
		var def_l: Dictionary = L.call("carica", nome_livello)
		if nome_livello == "rifugio":
			# Il rifugio com'è con tutto riparato (solo per la foto: Crescita non si salva).
			var C := load("res://script/crescita.gd") as GDScript
			C.call("carica")
			C.set("riparate", ["focolare", "porta", "scala", "dispensa"])
			# Riga 62c: con gli ospiti nel rifugio (letti rifatti, giornata), salvo --senza_ospiti.
			if _arg("senza_ospiti", "") == "":
				var osp: Dictionary = C.get("ospiti")
				for id: String in (load("res://script/ospiti.gd") as GDScript).get("ELENCO"):
					osp[id] = {"stato": "salvato", "umore": 70, "bisogno": "", "trascurata": 0}
			def_l = (load("res://script/rifugio.gd") as GDScript).call("definizione")
		p.set("livello_attivo", L.call("costruisci", def_l, int(_arg("seme", "1"))))
		p.call("ricomincia_stanza")
		await _attendi(60)
	var solo := _arg("solo", "")
	var zone: Array = p.get("stanza").call("zone_foto").duplicate()
	# Riga 62c: --punti=x,y;x,y = altre foto con chi gioca in quei punti (punto_1, punto_2...).
	var n_punto := 0
	for pt: String in _arg("punti", "").split(";", false):
		n_punto += 1
		var xy := pt.split(",")
		zone.append(["punto_%d" % n_punto, Vector2(float(xy[0]), float(xy[1]))])
	for z: Array in zone:
		if solo != "" and not (z[0] as String) in solo.split(","):
			continue
		var g: Node2D = p.get("stanza").get("giocatore")
		g.position = z[1]
		g.set("velocity", Vector2.ZERO)
		await _attendi(70)   # la telecamera arriva, le sagome cambiano zona, le torce si accendono
		(g.get("camera") as Camera2D).reset_smoothing()
		await _attendi(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join("%s.png" % z[0]))
		print("ZONA ", z[0])
	for chiave: String in prima:
		imp.call("scrivi", chiave, prima[chiave])
	quit(0)
