extends SceneTree
# Foto del protagonista nel gioco con vari aspetti: -- --cartella=DIR [--dove=x,y]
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
	var prima: Dictionary = eq.call("stato")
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
	await _attendi(30)
	p.get("stanza").set("ondate_attive", false)
	for n in root.get_tree().get_nodes_in_group("nemici"):
		n.queue_free()
	var c := _arg("dove", "860,480").split(",")
	var g: Node2D = p.get("stanza").get("giocatore")
	g.position = Vector2(float(c[0]), float(c[1]))
	g.set("velocity", Vector2.ZERO)
	await _attendi(30)
	g.set_physics_process(false)
	g.set_process(false)
	var fig: Sprite2D = g.get("sprite")
	fig.flip_h = false
	var aspetti := [
		{},
		{"testa": "volto_barbaro", "busto": "pelliccia_barbaro", "braccia": "braccia_barbaro", "gambe": "stivali_barbaro", "mantello": "mantello_barbaro", "arma": "bipenne"},
		{"testa": "volto_cavaliere", "copricapo": "elmo_cavaliere", "busto": "corazza_cavaliere", "braccia": "bracciali_cavaliere", "mantello": "mantello_cavaliere", "arma": "spada_cavaliere", "mano_sinistra": "scudo_stemma"},
		{"testa": "volto_mago", "copricapo": "cappello_eremita", "busto": "veste_eremita", "braccia": "maniche_eremita", "gambe": "tunica_eremita", "mantello": "mantello_eremita", "arma": "bastone"},
		{"testa": "volto_ladro", "mantello": "nessun_mantello", "arma": "pugnale", "mano_sinistra": "secondo_pugnale"},
		{"copricapo": "elmo_sepolti", "mantello": "mantello_sepolti", "arma": "ascia_sepolti"},
	]
	var i := 0
	for a: Dictionary in aspetti:
		eq.call("ripristina")
		for posto: String in a:
			eq.call("indossa", posto, a[posto])
		i += 1
		for posa in [["fermo", 0.0], ["attacco1", 0.5]]:
			fig.call("posa", posa[0], posa[1])
			await _attendi(10)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join("%02d_%s.png" % [i, posa[0]]))
	eq.call("ripristina_stato", prima)
	quit(0)
