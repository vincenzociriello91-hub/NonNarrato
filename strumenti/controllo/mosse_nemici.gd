extends SceneTree
# Mosse dei nemici nel gioco vero, fotogramma per fotogramma (ROADMAP riga 10, issue #16):
#   DISPLAY=:77 godot --rendering-driver opengl3 --resolution 1496x672 --path . -s res://strumenti/controllo/mosse_nemici.gd \
#       -- --file=PATH [--tipo=scheletro] [--ogni=3]
# Una riga per mossa (fendente in combinazione, rotolata, stoccata, schivata, parata), ritagli attorno a chi gioca.
# Chi gioca resta fermo e non muore; i nemici della stanza sono tolti. Non tocca la memoria dei nemici.
var p: Node
var g: Node2D
var nem: Node2D   # il nemico fotografato: il ritaglio sta fra lui e chi gioca
func _initialize() -> void:
	_vai.call_deferred()
func _arg(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nome):
			return a.trim_prefix("--%s=" % nome)
	return base
func _attendi(n: int) -> void:
	for i in n:
		g.set("vita", 5)
		await physics_frame
func _foto(strip: Array) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	var vp := root.get_visible_rect().size
	var mondo := g.get_viewport() as SubViewport
	var tela := Vector2(mondo.size_2d_override) if mondo.size_2d_override != Vector2i.ZERO else Vector2(mondo.size)
	var dove := g.get_global_transform_with_canvas().origin
	if is_instance_valid(nem):
		dove = (dove + nem.get_global_transform_with_canvas().origin) * 0.5
	var sp := dove * (vp / tela)
	var largo := 560 if _arg("tipo", "scheletro") == "figure" else (440 if _arg("tipo", "scheletro") in ["bestione", "mago", "arciere", "saltatore", "creature", "gigante", "arpia", "mimic"] else 320)   # il bestione è più alto: ritaglio più ampio
	var alto := largo * 9 / 16
	var c := Vector2i(clampi(int(sp.x), largo / 2, int(vp.x) - largo / 2), clampi(int(sp.y) + alto / 10, alto * 9 / 10, int(vp.y) - alto / 10))
	var pezzo := im.get_region(Rect2i(c.x - largo / 2, c.y - alto * 9 / 10, largo, alto))   # spazio sopra per armi alzate
	pezzo.resize(640, 360, Image.INTERPOLATE_NEAREST)   # ingrandita: si guarda a grandezza piena
	strip.append(pezzo)
func _creatura(stanza: Node, tipo: String, dove: Vector2) -> Node2D:
	for x in stanza.find_children("*", "CharacterBody2D", true, false):
		if x.get_script() == load("res://script/nemico.gd"):
			x.remove_from_group("nemici")
			x.queue_free()
	var n: Node2D = load("res://script/nemico.gd").new()
	n.set("tipo", tipo)
	n.set("evocato", true)
	n.position = dove
	n.set("verso", -1)
	stanza.add_child(n)
	n.set("_casa", dove)
	nem = n
	return n


func _righe_figure(stanza: Node, righe: Array) -> void:
	# 1) idra: tre teste, chi si avvicina viene morso; 2) una testa tagliata e la ricrescita; 3) kraken: tentacoli che sferzano.
	g.position = Vector2(560, 480)
	(g.get("camera") as Camera2D).reset_smoothing()
	await _attendi(20)
	var n := _creatura(stanza, "idra", Vector2(660, 480))
	await _attendi(10)
	g.position = Vector2(600, 480)
	await _riga(n, 16, righe)
	for p in stanza.find_children("*", "CharacterBody2D", true, false):
		if p.get_script() == load("res://script/nemico.gd"):
			p.queue_free()
	await _attendi(10)
	n = _creatura(stanza, "idra", Vector2(700, 480))
	await _attendi(10)
	var testa: Node = (n.get("pezzi_figura") as Array)[1]
	testa.call("subisci", 10, testa.global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	n.set("_t_figura", 0.0)
	for i in 6:   # ricresce dopo 7 s: si accorcia l'attesa per vederla
		await _attendi(5)
	n.set("_morte_pezzo", [-1.0, -10.0, -1.0])
	await _riga(n, 16, righe)
	for p in stanza.find_children("*", "CharacterBody2D", true, false):
		if p.get_script() == load("res://script/nemico.gd"):
			p.queue_free()
	await _attendi(10)
	n = _creatura(stanza, "kraken", Vector2(700, 480))
	await _attendi(10)
	g.position = Vector2(650, 480)
	await _riga(n, 18, righe)


func _righe_creature(stanza: Node, righe: Array) -> void:
	# 1) granchio che si avvicina e chiude le chele; 2) pesce abissale che vede chi nuota, lampeggia e morde;
	# 3) medusa che pulsa e punge; 4) pesce che muore e sale a galla.
	var n := _creatura(stanza, "granchio", g.global_position + Vector2(90, 0))
	await _riga(n, 18, righe)
	g.position = Vector2(625, 1175)
	(g.get("camera") as Camera2D).reset_smoothing()
	Input.action_press("giu")
	await _attendi(30)
	n = _creatura(stanza, "pesce", Vector2(790, 1205))
	await _riga(n, 18, righe)
	g.position = Vector2(625, 1175)
	n = _creatura(stanza, "medusa", Vector2(660, 1150))
	await _riga(n, 14, righe)
	g.position = Vector2(625, 1175)
	n = _creatura(stanza, "pesce", Vector2(700, 1205))
	await _attendi(2)
	n.call("subisci", 10, n.global_position + Vector2(-20, 0), 0.0, "tiro")
	await _riga(n, 14, righe)
	Input.action_release("giu")


func _nemico(stanza: Node, dx: float, mosse: Array) -> Node2D:
	var script_nemico: Script = load("res://script/nemico.gd")
	for x in stanza.find_children("*", "CharacterBody2D", true, false):
		if x.get_script() == script_nemico:   # anche chi arriva dopo (ondate, vendette): uno alla volta
			x.remove_from_group("nemici")
			x.queue_free()
	var n: Node2D = load("res://script/nemico.gd").new()
	n.set("tipo", _arg("tipo", "scheletro"))
	n.set("evocato", true)
	n.position = g.global_position + Vector2(dx, 0)
	n.set("verso", -1 if dx > 0.0 else 1)
	stanza.add_child(n)
	nem = n
	n.set("mosse", (n.get("mosse") as Array) + mosse)
	return n
func _riga(n: Node2D, quante: int, righe: Array) -> void:
	var r: Array = []
	var ogni := int(_arg("ogni", "3"))
	for i in quante:
		await _attendi(ogni)
		await _foto(r)
	righe.append(r)
	n.queue_free()
	await _attendi(20)
func _vai() -> void:
	root.get_node("Impostazioni").call("scrivi", "grafica/qualita", "alta")
	root.get_node("Impostazioni").call("scrivi", "gioco/debug", false)
	p = (load("res://scene/principale.tscn") as PackedScene).instantiate()
	root.add_child(p)
	for i in 60:
		await physics_frame
	while not p.get("titolo").visible:
		var avvio: Variant = p.get("avvio")
		if avvio != null and is_instance_valid(avvio) and avvio.get("pronto"):
			avvio.call("premi")   # riga 48: la schermata d'avvio aspetta un tocco
		await process_frame
	p.call("entra_per_strumento")
	for i in 150:
		await physics_frame
	var stanza: Node = p.get("stanza")
	stanza.set("ondate_attive", false)
	var script_nemico: Script = load("res://script/nemico.gd")
	for n in stanza.find_children("*", "CharacterBody2D", true, false):
		if n.get_script() == script_nemico:   # anche quelli fuori dal gruppo (sotterraneo, addormentati)
			n.remove_from_group("nemici")
			n.queue_free()
	g = stanza.get("giocatore")
	g.position = Vector2(905, 480)   # sotto una torcia, lontano dal barile a x 812
	g.set("velocity", Vector2.ZERO)
	(g.get("camera") as Camera2D).reset_smoothing()
	await _attendi(40)
	var righe: Array = []
	if _arg("tipo", "scheletro") == "bestione":
		await _righe_bestione(stanza, righe)
	elif _arg("tipo", "scheletro") == "mago":
		await _righe_mago(stanza, righe)
	elif _arg("tipo", "scheletro") == "arciere":
		await _righe_arciere(stanza, righe)
	elif _arg("tipo", "scheletro") == "saltatore":
		await _righe_ghoul(stanza, righe)
	elif _arg("tipo", "scheletro") == "creature":
		await _righe_creature(stanza, righe)
	elif _arg("tipo", "scheletro") == "figure":
		await _righe_figure(stanza, righe)
	elif _arg("tipo", "scheletro") == "gigante":
		await _righe_gigante(stanza, righe)
	elif _arg("tipo", "scheletro") == "arpia":
		await _righe_arpia(stanza, righe)
	elif _arg("tipo", "scheletro") == "mimic":
		await _righe_mimic(stanza, righe)
	else:
		await _righe_sepolto(stanza, righe)
	_salva(righe)
	quit(0)


func _righe_gigante(stanza: Node, righe: Array) -> void:
	# 1) cammina verso chi gioca; 2) pugno (si accende di cremisi, poi colpisce); 3) schianto a terra e onda; 4) colpito e morte
	var n := _nemico(stanza, 200.0, [])
	await _attendi(2)
	n.call("_cambia", 4)
	await _riga(n, 12, righe)
	n = _nemico(stanza, 56.0, [])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "colpo")
	await _riga(n, 14, righe)
	n = _nemico(stanza, 120.0, [])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "mazzata")
	await _riga(n, 18, righe)
	n = _nemico(stanza, 70.0, [])
	await _attendi(2)
	n.call("subisci", 99, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _riga(n, 12, righe)


func _righe_arpia(stanza: Node, righe: Array) -> void:
	# 1) appollaiata, si sveglia e prende il volo; 2) grido (occhi cremisi) e picchiata; 3) artigli; 4) piume; 5) colpita e morte
	var n := _nemico(stanza, 90.0, [])
	n.queue_free()
	await _attendi(2)
	n = load("res://script/nemico.gd").new()
	n.set("tipo", "arpia")
	n.set("evocato", true)
	n.set("dorme", true)
	n.position = g.global_position + Vector2(90.0, -13.0)
	n.set("verso", -1)
	stanza.add_child(n)
	nem = n
	await _riga(n, 14, righe)
	n = _nemico(stanza, 84.0, [])
	n.position.y -= 114.0
	await _attendi(2)
	n.set("tattica", "picchiata")
	n.set("_t_ricarica", 0.0)
	await _riga(n, 22, righe)
	n = _nemico(stanza, 10.0, [])
	n.position.y -= 40.0
	await _attendi(2)
	n.call("_inizia_artigli")
	await _riga(n, 10, righe)
	n = _nemico(stanza, 84.0, ["piume"])
	n.position.y -= 114.0
	await _attendi(2)
	n.call("_inizia_piume")
	await _riga(n, 12, righe)
	n = _nemico(stanza, 60.0, [])
	n.position.y -= 50.0
	await _attendi(2)
	n.call("subisci", 99, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _riga(n, 12, righe)


func _righe_bestione(stanza: Node, righe: Array) -> void:
	# 1) colpo d'ascia; 2) carica di spalla (preparazione e corsa); 3) colpo di scudo; 4) mazzata e onda; 5) parata
	var n := _nemico(stanza, 44.0, [])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "colpo")
	await _riga(n, 16, righe)
	n = _nemico(stanza, 170.0, [])
	await _attendi(2)
	n.call("_cambia", 4)
	n.set("tattica", "carica")
	n.set("_t_tattica", 1.0)
	n.set("_t_ricarica", 0.0)
	await _riga(n, 16, righe)
	n = _nemico(stanza, 38.0, ["colpo_scudo"])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "colpo_scudo")
	await _riga(n, 10, righe)
	n = _nemico(stanza, 110.0, ["mazzata"])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "mazzata")
	await _riga(n, 18, righe)
	n = _nemico(stanza, 44.0, [])
	await _attendi(2)
	n.set("_t_parata", 0.45)
	(n.get("sprite") as Node).call("riproduci", "parata", true)
	await _riga(n, 6, righe)


func _righe_ghoul(stanza: Node, righe: Array) -> void:
	# 1) balzo; 2) artigliata; 3) tana sotto terra; 4) frenesia (ululato e tre balzi)
	var n := _nemico(stanza, 110.0, [])
	await _attendi(2)
	n.call("_inizia_balzo", g, false)
	await _riga(n, 10, righe)
	n = _nemico(stanza, 30.0, ["artigliata"])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "artigliata")
	await _riga(n, 10, righe)
	n = _nemico(stanza, 150.0, ["tana"])
	await _attendi(2)
	n.call("_inizia_tana")
	await _riga(n, 18, righe)
	n = _nemico(stanza, 120.0, ["frenesia"])
	await _attendi(2)
	n.call("_inizia_frenesia")
	await _riga(n, 18, righe)


func _righe_mimic(stanza: Node, righe: Array) -> void:
	# Revisione 62 (scelta 5): il mimic si accuccia prima del morso, poi balza. Una riga ogni fotogramma.
	var n := _nemico(stanza, 110.0, [])
	await _attendi(2)
	n.call("_inizia_balzo", g, false)
	await _riga(n, 16, righe)


func _righe_arciere(stanza: Node, righe: Array) -> void:
	# 1) dardo; 2) salto indietro tirando (gli si va addosso); 3) chiodi a terra; 4) tiro mirato
	var n := _nemico(stanza, 140.0, [])
	await _attendi(2)
	n.set("tattica", "dritto")
	n.set("mossa", "dardo")
	n.set("_lanciato", false)
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "lancia", true)
	await _riga(n, 10, righe)
	n = _nemico(stanza, 50.0, ["salto_indietro"])
	await _attendi(2)
	n.call("_inizia_salto_tiro", g)
	await _riga(n, 12, righe)
	n = _nemico(stanza, 130.0, ["chiodi"])
	await _attendi(2)
	n.set("mossa", "chiodi")
	n.set("_lanciato", false)
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "getta", true)
	await _riga(n, 12, righe)
	n = _nemico(stanza, 130.0, ["mira"])
	await _attendi(2)
	n.set("mossa", "mira")
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "mira", true)
	n.call("_inizia_mira", g)
	await _riga(n, 16, righe)
	# 5) chiodi lanciati giù dalla balconata della galleria sul pavimento di chi gioca (issue #17)
	g.position = Vector2(2520, 480)
	(g.get("camera") as Camera2D).reset_smoothing()
	await _attendi(30)
	n = _nemico(stanza, 0.0, ["chiodi"])
	n.position = Vector2(2622, 352)
	n.set("verso", -1)
	await _attendi(4)
	n.set("mossa", "chiodi")
	n.set("_lanciato", false)
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "getta", true)
	await _riga(n, 14, righe)


func _righe_mago(stanza: Node, righe: Array) -> void:
	# 1) sfera; 2) passo d'ombra (gli si va addosso); 3) sfera che insegue; 4) colonna di luce
	var n := _nemico(stanza, 120.0, [])
	await _attendi(2)
	n.set("tattica", "dritto")
	n.set("mossa", "sfera")
	n.set("_lanciato", false)
	n.call("_cambia", 6)   # LANCIA
	(n.get("sprite") as Node).call("riproduci", "lancia", true)
	await _riga(n, 12, righe)
	n = _nemico(stanza, 46.0, ["passo_ombra"])
	await _attendi(2)
	n.call("_inizia_passo_ombra", g)
	await _riga(n, 12, righe)
	n = _nemico(stanza, 130.0, ["sfera_cercante"])
	await _attendi(2)
	n.set("mossa", "sfera_cercante")
	n.set("_lanciato", false)
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "richiamo", true)
	await _riga(n, 18, righe)
	n = _nemico(stanza, 130.0, ["colonna"])
	await _attendi(2)
	n.set("mossa", "colonna")
	n.call("_cambia", 6)
	(n.get("sprite") as Node).call("riproduci", "evoca", true)
	n.call("_inizia_colonna", g)
	await _riga(n, 18, righe)


func _righe_sepolto(stanza: Node, righe: Array) -> void:
	# 1) combinazione colpo + fendente + colpo
	var n := _nemico(stanza, 34.0, ["fendente"])
	await _attendi(2)
	n.set("capacita", ["combo"])
	n.set("mossa", "colpo")
	n.call("_inizia_attacco", false, false, true)
	n.set("_combo_rimasti", 2)
	await _riga(n, 16, righe)
	# 2) rotolata attraverso chi gioca
	n = _nemico(stanza, -30.0, ["rotolata"])   # da sinistra: rotola verso destra, dove c'è spazio
	await _attendi(2)
	n.call("_cambia", 4)   # INSEGUE
	n.call("_inizia_rotolata")
	await _riga(n, 12, righe)
	# 3) stoccata (firma) da lontano
	n = _nemico(stanza, 95.0, ["stoccata"])
	await _attendi(2)
	n.call("_inizia_attacco", false, false, false, "stoccata")
	await _riga(n, 16, righe)
	# 4) schivata indietro
	n = _nemico(stanza, 36.0, [])
	await _attendi(2)
	n.call("_cambia", 4)
	n.call("_schiva_indietro", 150.0, -110.0, 0.3)
	await _riga(n, 8, righe)
	# 5) parata
	n = _nemico(stanza, 36.0, [])
	await _attendi(2)
	n.set("_t_parata", 0.45)
	(n.get("sprite") as Node).call("riproduci", "parata", true)
	await _riga(n, 8, righe)


func _salva(righe: Array) -> void:
	var w := 0
	for rr: Array in righe:
		w = maxi(w, rr.size())
	var foglio := Image.create(w * 640, righe.size() * 360, false, Image.FORMAT_RGBA8)
	for y in righe.size():
		for x in (righe[y] as Array).size():
			var im: Image = righe[y][x]
			im.convert(Image.FORMAT_RGBA8)
			foglio.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(x * 640, y * 360))
	foglio.save_png(_arg("file", "/tmp/mosse.png"))
