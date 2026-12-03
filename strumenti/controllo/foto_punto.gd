extends SceneTree
# Una foto in un punto, in un file preciso (per più punti c'è foto.gd):
#   DISPLAY=:77 godot --rendering-driver vulkan --path . -s res://strumenti/controllo/foto_punto.gd -- --dove=x,y --file=PATH [--qualita=alta] [--verso=1]
# Rifatto il 02/12/2026 (l'originale era fuori dal repository ed è andato perso).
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
	root.get_node("Impostazioni").call("scrivi", "grafica/qualita", _arg("qualita", "alta"))
	p = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	await _attendi(60)
	while not p.get("titolo").visible:
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")
		await process_frame
	p.call("entra_per_strumento")
	await _attendi(120)
	var c := _arg("dove", "560,480").split(",")
	var g: Node2D = p.get("stanza").get("giocatore")
	g.position = Vector2(float(c[0]), float(c[1]))
	g.set("velocity", Vector2.ZERO)
	(g.get("camera") as Camera2D).reset_smoothing()
	var verso := int(_arg("verso", "1"))
	Input.action_press("destra" if verso > 0 else "sinistra")
	await _attendi(2)
	Input.action_release("destra" if verso > 0 else "sinistra")
	await _attendi(50)
	await RenderingServer.frame_post_draw
	var file := _arg("file", "/tmp/foto_punto.png")
	root.get_texture().get_image().save_png(file)
	print("FOTO ", file)
	quit(0)
