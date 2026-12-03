class_name Postazione
extends Node2D
# Riga 42 (fase 14.4): le postazioni del rifugio.
# - "tavolo": il tavolo della crescita: apre il menu sulla pagina del sogno, dove si assegnano punti e abilità;
# - "leggio": il diario del Non Narrato (le ultime pagine);
# - "portale": si sceglie da quale mondo ripartire (i mondi del Percorso), poi la veglia (riga 46a);
# - "ripara:<id>": macerie di una stanza crollata, si riparano coi materiali (Rifugio.RIPARAZIONI, riga 46a);
# - "focolare", "dispensa": le stanze riparate (fuoco acceso; casse e botti).

var tipo := "tavolo"
var _luce: PointLight2D


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("postazioni")
	var s := SpriteAnimato.new()
	if tipo.begins_with("ripara:"):
		s.carica("rocce")   # un mucchio di pietre crollate, con qualche asse spezzata sopra
		var assi := SpriteAnimato.new()
		assi.carica("ossa_mucchio")
		assi.position = Vector2(14, 0)
		assi.light_mask = Effetti.L_DAVANTI
		add_child(assi)
		_luce = Effetti.luce(Color(1.0, 0.8, 0.55), 46.0, 0.45, 14.0)   # revisione: si capisce che lì c'è qualcosa da fare
		_luce.position = Vector2(4, -10)
		add_child(_luce)
	match tipo:
		"focolare":
			# Riga 62c: un focolare vero (pietre, ceppi, brace) col fuoco che scalda la sala: fiamme, faville, fumo verso
			# la volta e l'aria che trema sopra; la luce balla col fuoco e fa le ombre dei corpi (Ombra.luce).
			s.carica("focolare")
			_luce = Effetti.luce(Color(1.0, 0.55, 0.25), 150.0, 1.25, 26.0)
			_luce.position = Vector2(0, -14)
			add_child(Ombra.luce(_luce))
			_fuoco()
			var crepita := AudioStreamPlayer2D.new()   # il fuoco si sente da vicino (arte/suoni/fuoco.ogg, CC0)
			var flusso := load("res://arte/suoni/fuoco.ogg") as AudioStreamOggVorbis
			if flusso != null:
				flusso = flusso.duplicate() as AudioStreamOggVorbis
				flusso.loop = true
				crepita.stream = flusso
				crepita.bus = &"Ambiente"
				crepita.max_distance = 320.0
				crepita.volume_db = -6.0
				crepita.autoplay = true
				crepita.name = "Crepita"
				add_child(crepita)
		"porta":
			s.carica("grata")   # riga 47a: la porta del rifugio, sbarrata
			s.modulate = Color(1.15, 1.08, 1.0)   # revisione 62c: nell'angolo buio era una sagoma nera piena
		"dispensa":
			s.carica("barile_grande")
			var cassa := SpriteAnimato.new()
			cassa.carica("cassa")
			cassa.position = Vector2(30, 0)
			cassa.light_mask = Effetti.L_DAVANTI
			add_child(cassa)
		"banco":
			# Controllo da capo (riga 30): il mercante del rifugio, oltre la Velata. Riga 62c: una bancarella col telo, la
			# merce e le monete (prima un forziere aperto: si confondeva coi forzieri del sogno).
			s.carica("banco_mercante")
			_luce = Effetti.luce(Color(1.0, 0.75, 0.45), 70.0, 0.7, 20.0)
			_luce.position = Vector2(0, -30)
			add_child(_luce)
		"tavolo":
			# Riga 62c: il tavolo della crescita (libro aperto, carte, una candela); prima un secondo calderone uguale al focolare.
			s.carica("tavolo_crescita")
			_luce = Effetti.luce(Color(1.0, 0.7, 0.4), 80.0, 0.8, 24.0)
			_luce.position = Vector2(22, -26)
			add_child(_luce)
		"leggio":
			s.carica("leggio_libro")   # riga 62c: un leggio vero col libro aperto (prima libri su un piedistallo)
			_luce = Effetti.luce(Color(0.95, 0.8, 0.6), 50.0, 0.45, 20.0)
			_luce.position = Vector2(0, -36)
			add_child(_luce)
		"portale":
			# Uno squarcio verso i mondi dentro la porta: vuoto scuro, orlo di luce fredda e un velo che respira (revisione
			# 62c: l'ovale chiaro pieno sopra la porta sembrava un adesivo e lasciava vedere la finestra della porta).
			var punti := PackedVector2Array()
			for i in 24:
				var a := float(i) / 24.0 * TAU
				punti.append(Vector2(cos(a) * 13.0, -32.0 + sin(a) * 29.0))
			var vuoto := Polygon2D.new()
			vuoto.polygon = punti
			vuoto.color = Color(0.05, 0.04, 0.1)
			vuoto.material = Effetti.materiale_piatto()
			add_child(vuoto)
			var arco := Polygon2D.new()   # il velo di luce dentro il vuoto
			var interno := PackedVector2Array()
			for v: Vector2 in punti:
				interno.append(Vector2(0, -32) + (v - Vector2(0, -32)) * 0.8)
			arco.polygon = interno
			arco.color = Color(0.32, 0.38, 0.9, 0.3)
			arco.material = Effetti.materiale_luminoso()
			arco.light_mask = 0
			add_child(arco)
			var orlo := Line2D.new()
			orlo.points = punti
			orlo.closed = true
			orlo.width = 1.5
			orlo.default_color = Color(0.55, 0.62, 1.0, 0.85)
			orlo.material = Effetti.materiale_luminoso()
			orlo.light_mask = 0
			add_child(orlo)
			_luce = Effetti.luce(Color(0.55, 0.62, 1.0), 90.0, 0.7, 30.0)
			_luce.position = Vector2(0, -36)
			add_child(_luce)
	if tipo != "portale":
		s.light_mask = Effetti.L_DAVANTI
		add_child(s)


func puo_interagire() -> bool:
	return tipo not in ["dispensa", "porta"]   # si vedono e basta: lo zaino più grande, il rifugio difeso


func id_riparazione() -> String:
	return tipo.trim_prefix("ripara:") if tipo.begins_with("ripara:") else ""


func etichetta() -> String:
	if id_riparazione() != "":
		return "Ripara (%d)" % Rifugio.costo(id_riparazione())
	match tipo:
		"focolare":
			return "Scaldati"
		"banco":
			return "Compra"
		"tavolo":
			return "Cresci"
		"leggio":
			return "Diario"
		"portale":
			return "Parti"
	return "Usa"


const SUONI := {"focolare": "bracere", "banco": "ui_apri", "tavolo": "ui_apri", "leggio": "pagina", "portale": "magia"}   # riga 62c


func interagisci(_g: Node) -> void:
	var p := get_tree().current_scene
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if SUONI.has(tipo):
		Suoni.suona(String(SUONI[tipo]), global_position)   # riga 62c: ogni postazione si sente quando la usi
		Rapporto.conta("suoni_postazioni")
	if id_riparazione() != "":
		await _ripara(d)
		return
	match tipo:
		"focolare":
			if d != null:
				await d.mostra([{"chi": "Il focolare", "verso": "verso_incisione",
						"testo": "Il fuoco scoppietta. Finché arde, porti con te una fiasca in più."}])
		"banco":
			await _compra(d, _g as Giocatore)
		"tavolo":
			if p != null and "menu" in p and not Dispositivo.bot_attivo:   # controllo da capo: anche nelle prove (si verifica)
				(p.get("menu") as Node).call("apri")
				(p.get("menu") as Node).call("mostra_scheda", "crescita")   # riga 62d: crescita e abilità stanno nel sogno
			Rapporto.conta("rifugio_tavolo")
		"leggio":
			# Riga 46d: il diario, oppure i ricordi trovati nel sogno (una lettera alla volta).
			var scelta := 0
			if d != null and not Crescita.ricordi.is_empty():
				var opzioni: Array = ["Il diario"]
				for chi: Variant in Crescita.ricordi:
					opzioni.append(String(Ricordo.dati(String(chi)).get("titolo", "Un ricordo")))
				opzioni.append("Niente")
				scelta = await d.scegli({"chi": "Il leggio", "verso": "pagina", "testo": "Cosa vuoi rileggere?"}, opzioni)
				if scelta == opzioni.size() - 1:
					return
			if scelta > 0:
				await d.mostra(Ricordo.pagine(String(Crescita.ricordi[scelta - 1])))
				Rapporto.conta("rifugio_ricordi")
				return
			var pagine: Array = Crescita.diario.slice(maxi(0, Crescita.diario.size() - 5))
			if pagine.is_empty():
				pagine = ["Il diario è ancora bianco. Ogni sogno ci scriverà sopra."]
			if d != null:
				await d.mostra(pagine.map(func(t: Variant) -> Dictionary: return {"chi": "Diario", "testo": String(t), "verso": "pagina"}))
			Rapporto.conta("rifugio_diario")
		"portale":
			if d == null:
				return
			# Riga 47b: la mappa dei sogni (strada principale e spedizioni brevi), poi la veglia.
			var luogo := await MappaSogni.scegli_luogo(get_tree())
			if luogo.is_empty() or p == null:
				return
			await _veglia(d)
			if String(luogo["tipo"]) == "strada":
				p.call_deferred("parti_dal_rifugio", int(luogo["mondo"]))
			else:
				p.call_deferred("parti_in_spedizione", String(luogo["id"]))


func _ripara(d: Dialogo) -> void:
	# Riga 46a: una stanza crollata. Costa materiali; riparata resta per sempre e il rifugio si rifà subito.
	var id := id_riparazione()
	var r: Array = Rifugio.RIPARAZIONI[id]
	var c := Rifugio.costo(id)
	var riga := {"chi": String(r[0]), "verso": "verso_incisione",
			"testo": "Riparata, %s. Servono %d materiali: ne hai %d." % [String(r[2]), c, Crescita.materiali]}
	if d == null:
		return
	if Crescita.materiali < c:
		await d.mostra([riga])
		return
	var scelta := await d.scegli(riga, ["Ripara", "Non ora"])
	if scelta != 0 or not Rifugio.ripara(id):
		return
	Suoni.suona("colpo_pesante", global_position)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -10), Color(0.75, 0.7, 0.62), 18, 70.0, 0.7, -60.0)
	Crescita.scrivi_diario("Ho rimesso in piedi %s, pietra su pietra." % String(r[0]).to_lower())
	var p := get_tree().current_scene
	if p != null and p.has_method("rifai_rifugio"):
		p.call_deferred("rifai_rifugio")


func _veglia(d: Dialogo) -> void:
	# Riga 46a: prima di partire, una preparazione per il sogno (vale fino alla prossima morte).
	var possibili := Rifugio.veglie_possibili()
	var opzioni: Array = []
	for id: String in possibili:
		var v: Array = Rifugio.VEGLIE[id]
		var costo := int(v[2])
		opzioni.append("%s: %s%s" % [v[0], v[1], " (%d materiali)" % costo if costo > 0 else ""])
	opzioni.append("Parti subito")
	var scelta := await d.scegli({"chi": "La veglia", "verso": "verso_voce",
			"testo": "Prima di scendere, la notte è lunga. Come la passi?"}, opzioni)
	if scelta < possibili.size():
		Rifugio.scegli_veglia(String(possibili[scelta]))


func _process(_delta: float) -> void:
	if _luce != null:
		var t := Time.get_ticks_msec() * 0.001
		if tipo == "focolare":
			# Il fuoco non respira piano come una candela: guizza (tre onde che non si ripetono mai uguali).
			_luce.energy = 1.15 + 0.12 * sin(t * 7.3) + 0.08 * sin(t * 13.1 + 1.7) + 0.06 * sin(t * 2.1)
			_luce.texture_scale = 1.0 + 0.04 * sin(t * 5.7)
		else:
			_luce.energy = 0.8 + 0.15 * sin(t * 2.5)


func _fuoco() -> void:
	var lingue := Gradient.new()
	lingue.offsets = PackedFloat32Array([0.0, 0.2, 0.55, 1.0])
	lingue.colors = PackedColorArray([Color(1.0, 0.95, 0.72, 1.0), Color(1.0, 0.66, 0.22, 0.95), Color(0.86, 0.26, 0.08, 0.7),
			Color(0.35, 0.05, 0.02, 0.0)])
	var f := CPUParticles2D.new()   # le fiamme: tante lingue piccole e veloci dal letto di brace
	f.position = Vector2(0, -7)
	f.amount = maxi(18, Effetti.quantita(60))
	f.lifetime = 0.55
	f.direction = Vector2.UP
	f.spread = 14.0
	f.initial_velocity_min = 18.0
	f.initial_velocity_max = 46.0
	f.gravity = Vector2(0, -40)
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	f.emission_rect_extents = Vector2(9, 2)
	f.scale_amount_min = 1.0
	f.scale_amount_max = 2.6
	f.color_ramp = lingue
	f.material = Effetti.materiale_luminoso()
	f.light_mask = 0
	f.z_index = 2
	add_child(Effetti.su_scheda_video(f))
	var faville := CPUParticles2D.new()   # faville che salgono storte e si spengono
	faville.position = Vector2(0, -10)
	faville.amount = Effetti.quantita(14)
	faville.lifetime = 2.2
	faville.direction = Vector2.UP
	faville.spread = 25.0
	faville.initial_velocity_min = 20.0
	faville.initial_velocity_max = 50.0
	faville.gravity = Vector2(0, -6)
	faville.damping_min = 4.0
	faville.damping_max = 10.0
	faville.tangential_accel_min = -12.0
	faville.tangential_accel_max = 12.0
	faville.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	faville.emission_rect_extents = Vector2(10, 2)
	faville.scale_amount_min = 0.6
	faville.scale_amount_max = 1.0
	faville.color = Color(1.0, 0.7, 0.3)
	faville.color_ramp = Effetti.sfumatura()
	faville.material = Effetti.materiale_luminoso()
	faville.light_mask = 0
	faville.z_index = 2
	add_child(Effetti.su_scheda_video(faville))
	var fumo := CPUParticles2D.new()   # il fumo sale verso la volta, si allarga e si perde
	fumo.position = Vector2(0, -22)
	fumo.amount = Effetti.quantita(10)
	fumo.lifetime = 5.0
	fumo.preprocess = 5.0
	fumo.direction = Vector2.UP
	fumo.spread = 8.0
	fumo.initial_velocity_min = 12.0
	fumo.initial_velocity_max = 20.0
	fumo.gravity = Vector2(1.5, -2.0)
	fumo.scale_amount_min = 4.0
	fumo.scale_amount_max = 9.0
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.3))
	cresce.add_point(Vector2(1, 1.0))
	fumo.scale_amount_curve = cresce
	fumo.texture = Effetti.punto_tondo()
	fumo.color = Color(0.16, 0.15, 0.17, 0.32)
	fumo.color_ramp = Effetti.sfumatura()
	fumo.z_index = -3   # dietro al focolare e a chi ci sta davanti
	add_child(Effetti.su_scheda_video(fumo))
	if int(Dispositivo.profilo.get("bagliore", 1)) > 0:
		var foschia := ColorRect.new()   # l'aria calda che trema e si accende sopra il fuoco (come le torce, riga 56)
		foschia.size = Vector2(150, 150)
		foschia.position = Vector2(-75, -100)
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/foschia.gdshader")
		m.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
		m.set_shader_parameter("fase", 0.37)
		m.set_shader_parameter("forza", 0.3)
		foschia.material = m
		foschia.light_mask = 0
		foschia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foschia.z_index = -2
		foschia.add_to_group("foschie")
		add_child(foschia)


# Riga 30 (controllo da capo): il banco del mercante. [nome, prezzo in monete, cosa dà, quanti per notte]
# Riga 62c: la merce finisce (torna con la notte dopo) e non si compra ciò che non serve (fiasche già piene).
const MERCE := [["Una fiasca riempita", 6, "fiasca", 2], ["Tre materiali", 8, "materiali", 3],
	["Una pozione grande di salute", 10, "pozione", 1]]
static var _venduti := {}          # cosa -> quanti venduti nella notte _notte_vendite
static var _notte_vendite := -1


static func scorta(cosa: String) -> int:
	# Quanti ne restano sul banco stanotte.
	if _notte_vendite != Crescita.notti:
		_notte_vendite = Crescita.notti
		_venduti = {}
	for m: Array in MERCE:
		if String(m[2]) == cosa:
			return maxi(0, int(m[3]) - int(_venduti.get(cosa, 0)))
	return 0


func _compra(d: Dialogo, g: Giocatore) -> void:
	if d == null or g == null:
		return
	var opzioni: Array = []
	var tutto_finito := true
	for m: Array in MERCE:
		var resta := scorta(String(m[2]))
		tutto_finito = tutto_finito and resta == 0
		opzioni.append("%s (%d monete)%s" % [m[0], int(m[1]), "" if resta > 0 else " - finita"])
	opzioni.append("Niente")
	var chi := "Il mercante"
	if tutto_finito:
		await d.mostra([{"chi": chi, "verso": "verso_voce", "testo": "Il banco è vuoto. Il sogno mi restituisce merce solo di notte."}])
		Rapporto.conta("mercante_vuoto")
		return
	var scelta := await d.scegli({"chi": chi, "verso": "verso_voce",
			"testo": "Hai %d monete. Il sogno restituisce ciò che prende, a un prezzo." % g.monete}, opzioni)
	if scelta < 0 or scelta >= MERCE.size():
		return
	var merce: Array = MERCE[scelta]
	var cosa := String(merce[2])
	var no := ""
	if scorta(cosa) <= 0:
		no = "Finita. Ne avrò ancora dopo un'altra notte."
	elif cosa == "fiasca" and g.fiasche >= g.fiasche_massime():
		no = "Le tue fiasche sono già piene. Tieni le monete."
	elif g.monete < int(merce[1]):
		no = "Non bastano. Torna quando il sogno ti avrà pagato."
	if no != "":
		await d.mostra([{"chi": chi, "verso": "verso_voce", "testo": no}])
		Rapporto.conta("mercante_rifiuta")
		return
	g.monete -= int(merce[1])
	_venduti[cosa] = int(_venduti.get(cosa, 0)) + 1
	match cosa:
		"fiasca":
			g.fiasche = mini(g.fiasche + 1, g.fiasche_massime())
		"materiali":
			Crescita.materiali += 3
			Crescita.salva()
		"pozione":
			var r := Raccoglibile.new()
			r.cosa = "pozione"
			r.tipo_pozione = "salute"
			r.taglia = "grande"
			r.position = global_position + Vector2(0, -6)
			get_parent().add_child(r)
	g.armi_cambiate.emit()   # monete e fiasche nell'HUD
	Suoni.suona("raccogli", global_position)
	Rapporto.conta("acquisti_mercante")
	get_tree().call_group("hud", "messaggio", "Comprato: %s." % String(merce[0]).to_lower(), 2.5)
