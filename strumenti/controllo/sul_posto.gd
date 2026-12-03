extends SceneTree
# Nemici che camminano sul posto o tremano, nel gioco normale (non la prova):
#   godot --headless --path . -s res://strumenti/controllo/sul_posto.gd -- --dove=x,y [--secondi=20]
# Mette chi gioca in un punto (fermo e invincibile), lascia fare i nemici e stampa:
# - SUL POSTO: un nemico con l'animazione di camminata che in un secondo non si sposta di 3 px;
# - TREMOLIO: un nemico che in un secondo passa più di 6 volte fra "cammina" e un'altra animazione.
# Rifatto il 02/12/2026 (l'originale era fuori dal repository ed è andato perso). Non tocca la memoria dei nemici.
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
	var c := _arg("dove", "600,480").split(",")
	var punto := Vector2(float(c[0]), float(c[1]))
	var secondi := float(_arg("secondi", "20"))
	var storia := {}   # id -> {pos, cambi, anim}
	var sul_posto := 0
	var tremolii := 0
	for f in int(secondi * 60.0):
		var g: Node2D = p.get("stanza").get("giocatore")
		g.global_position = punto
		g.set("velocity", Vector2.ZERO)
		g.set("vita", 99)
		await physics_frame
		for n: Node in root.get_tree().get_nodes_in_group("nemici"):
			var id := n.get_instance_id()
			var anim := String(n.get("sprite").get("animazione"))
			var s: Dictionary = storia.get(id, {"pos": (n as Node2D).global_position, "cambi": 0, "anim": anim})
			if anim != String(s["anim"]) and (anim == "cammina" or String(s["anim"]) == "cammina"):
				s["cambi"] = int(s["cambi"]) + 1
			s["anim"] = anim
			storia[id] = s
		if f % 60 == 59:
			for n: Node in root.get_tree().get_nodes_in_group("nemici"):
				var id := n.get_instance_id()
				if not storia.has(id):
					continue
				var s: Dictionary = storia[id]
				var mosso := (n as Node2D).global_position.distance_to(s["pos"])
				var chi := "%s a %s" % [n.get("tipo"), str((n as Node2D).global_position.round())]
				if String(s["anim"]) == "cammina" and mosso < 3.0:
					sul_posto += 1
					print("SUL POSTO %.0f s: %s" % [f / 60.0, chi])
				if int(s["cambi"]) > 6:
					tremolii += 1
					print("TREMOLIO %.0f s: %s (%d cambi in un secondo)" % [f / 60.0, chi, int(s["cambi"])])
				s["pos"] = (n as Node2D).global_position
				s["cambi"] = 0
	print("FINE sul posto %d, tremolii %d" % [sul_posto, tremolii])
	quit(0)
