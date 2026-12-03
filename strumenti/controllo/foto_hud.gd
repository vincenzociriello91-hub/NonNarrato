extends SceneTree
# Foto dell'HUD in ogni situazione (fase 11.4). Uso:
# DISPLAY=:77 godot --rendering-driver opengl3 --resolution 1496x672 --path . -s res://strumenti/controllo/foto_hud.gd -- --cartella=DIR [--solo=a,b]
# Rimette impostazioni toccate. Non tocca la memoria.

var p: Node
var imp: Node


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


func _g() -> Node2D:
	return p.get("stanza").get("giocatore")


func _vai_a(pos: Vector2) -> void:
	var g := _g()
	g.position = pos
	g.set("velocity", Vector2.ZERO)
	await _attendi(70)
	(g.get("camera") as Camera2D).reset_smoothing()
	await _attendi(4)


func _foto(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("%s.png" % nome))
	print("FOTO ", nome)


func _vai() -> void:
	var dir := _arg("cartella", "/tmp/hud")
	DirAccess.make_dir_recursive_absolute(dir)
	imp = root.get_node("Impostazioni")
	var chiavi := ["grafica/qualita", "controlli/modo", "gioco/debug", "acc/didascalie", "acc/danni"]
	var prima := {}
	for c in chiavi:
		prima[c] = imp.call("leggi", c)
	imp.call("scrivi", "grafica/qualita", _arg("qualita", "alta"))
	imp.call("scrivi", "controlli/modo", _arg("modo", "touch"))
	imp.call("scrivi", "gioco/debug", false)
	imp.call("scrivi", "acc/didascalie", true)
	imp.call("scrivi", "acc/danni", 0.0)   # invincibile: se il personaggio muore a metà, le foto si bloccano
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
	var hud: Node = p.get("hud")
	var solo := _arg("solo", "")
	var casi := ["base", "ferito", "esausto", "sott_acqua", "armi", "messaggi", "bot", "luce", "buio"]
	for caso: String in casi:
		if solo != "" and not caso in solo.split(","):
			continue
		var g := _g()
		g.set("vita", 5)
		g.call("emit_signal", "vita_cambiata", 5, 5)
		match caso:
			"base":
				await _vai_a(Vector2(560, 480))
			"ferito":
				await _vai_a(Vector2(560, 480))
				g.set("vita", 1)
				g.call("emit_signal", "vita_cambiata", 1, 5)
				g.call("bevi", "salute", "piccola")
				g.call("bevi", "velocita", "grande")
				g.call("bevi", "velocita", "media")
				hud.call("didascalia_oggetto", "Pozione di velocità grande (×2)", Color(0.6, 0.8, 1.0))
				await _attendi(2)
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.45)
			"esausto":
				await _vai_a(Vector2(1450, 480))
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.08)
				g.set("_esausto", true)
			"sott_acqua":
				await _vai_a(Vector2(820, 1150))
				g.set("respiro", g.get("RESPIRO_MASSIMO") * 0.4)
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.6)
			"armi":
				await _vai_a(Vector2(2440, 480))
				var m: Dictionary = g.get("munizioni")
				m["dardi"] = 0
				g.set("arma_distanza", "frecce")
				g.call("emit_signal", "armi_cambiate")
			"messaggi":
				await _vai_a(Vector2(250, 480))
				hud.call("messaggio", "Silenzio d'Altri Tempi: «Ho imparato ad atterrarti addosso.» — ha la pelle più dura", 5.0, true)   # il caso più lungo
				hud.call("didascalia", "Passi alle tue spalle")
				hud.call("didascalia", "Dardo in arrivo")
				hud.call("didascalia_oggetto", "Forziere: pozione di salute media, dardi ×4, frecce ×3")
				await _attendi(30)
			"bot":
				await _vai_a(Vector2(1760, 480))
				var strato := CanvasLayer.new()
				strato.layer = 12
				var e := Label.new()
				e.set_anchors_preset(Control.PRESET_CENTER_TOP)
				e.grow_horizontal = Control.GROW_DIRECTION_BOTH
				e.position.y = 4.0
				e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				e.add_theme_font_size_override("font_size", 15)
				e.add_theme_color_override("font_color", Color(0.72, 0.7, 0.78))
				e.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
				e.add_theme_constant_override("outline_size", 4)
				var st := StyleBoxFlat.new()
				st.bg_color = Color(0.025, 0.02, 0.04, 0.86)
				st.border_color = Color(0.4, 0.38, 0.45)
				st.border_width_bottom = 1
				st.content_margin_left = 10
				st.content_margin_right = 10
				st.content_margin_top = 1
				st.content_margin_bottom = 2
				e.add_theme_stylebox_override("normal", st)
				e.text = "Bot livello 3 · partita (23) · premi pausa per fermarlo"
				strato.add_child(e)
				root.add_child(strato)
				await _attendi(3)
				await _foto(dir, caso)
				strato.queue_free()
				continue
			"luce":
				await _vai_a(Vector2(2050, 312))
			"buio":
				await _vai_a(Vector2(400, 1040))
				g.set("vita", 3)
				g.call("emit_signal", "vita_cambiata", 3, 5)
		for i in 20:   # le barre compaiono in 0,25 s: si tengono i valori fino alla foto
			if caso == "ferito":
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.45)
			elif caso == "esausto":
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.08)
			elif caso == "sott_acqua":
				g.set("respiro", g.get("RESPIRO_MASSIMO") * 0.4)
				g.set("stamina", g.get("STAMINA_MASSIMA") * 0.6)
			await _attendi(1)
		await _foto(dir, caso)
	for chiave: String in prima:
		imp.call("scrivi", chiave, prima[chiave])
	quit(0)
