class_name Postazione
extends Node2D
# Riga 42 (fase 14.4): le postazioni del rifugio.
# - "tavolo": il tavolo della crescita: apre il menu (scheda Gioco) dove si assegnano punti e abilità;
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
			s.carica("braciere")
			_luce = Effetti.luce(Color(1.0, 0.55, 0.25), 110.0, 1.0, 26.0)
			_luce.position = Vector2(0, -24)
			add_child(_luce)
		"porta":
			s.carica("grata")   # riga 47a: la porta del rifugio, sbarrata
			s.modulate = Color(0.85, 0.8, 0.75)
		"dispensa":
			s.carica("barile_grande")
			var cassa := SpriteAnimato.new()
			cassa.carica("cassa")
			cassa.position = Vector2(30, 0)
			cassa.light_mask = Effetti.L_DAVANTI
			add_child(cassa)
		"banco":
			# Controllo da capo (riga 30): il mercante del rifugio, oltre la Velata. Un forziere aperto con la merce e una candela.
			s.carica("forziere")
			var candela := SpriteAnimato.new()
			candela.carica("candele")
			candela.position = Vector2(18, -22)
			candela.scale = Vector2.ONE * candela.scala_base * 0.6
			candela.light_mask = Effetti.L_DAVANTI
			add_child(candela)
			_luce = Effetti.luce(Color(1.0, 0.75, 0.45), 60.0, 0.6, 20.0)
			_luce.position = Vector2(10, -28)
			add_child(_luce)
		"tavolo":
			s.carica("braciere")   # il calderone della crescita (la tavoletta era un rettangolo scuro)
			_luce = Effetti.luce(Color(1.0, 0.6, 0.3), 70.0, 0.8, 24.0)
			_luce.position = Vector2(0, -26)
			add_child(_luce)
		"leggio":
			s.carica("libri")
			var piede := SpriteAnimato.new()
			piede.carica("piedistallo")
			piede.light_mask = Effetti.L_DAVANTI
			add_child(piede)
			s.position = Vector2(0, -18)
		"portale":
			var arco := Polygon2D.new()   # un arco di luce fredda: uno squarcio verso i mondi
			var punti := PackedVector2Array()
			for i in 13:
				var a := float(i) / 12.0 * TAU
				punti.append(Vector2(cos(a) * 16.0, -36.0 + sin(a) * 34.0))
			arco.polygon = punti
			arco.color = Color(0.55, 0.62, 1.0, 0.8)
			arco.material = Effetti.materiale_luminoso()
			arco.light_mask = 0
			add_child(arco)
			_luce = Effetti.luce(Color(0.55, 0.62, 1.0), 90.0, 0.9, 30.0)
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


func interagisci(_g: Node) -> void:
	var p := get_tree().current_scene
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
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
		_luce.energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.0025)


# Riga 30 (controllo da capo): il banco del mercante. [nome, prezzo in monete, cosa dà]
const MERCE := [["Una fiasca riempita", 6, "fiasca"], ["Tre materiali", 8, "materiali"],
	["Una pozione grande di salute", 10, "pozione"]]


func _compra(d: Dialogo, g: Giocatore) -> void:
	if d == null or g == null:
		return
	var opzioni: Array = []
	for m: Array in MERCE:
		opzioni.append("%s (%d monete)" % [m[0], int(m[1])])
	opzioni.append("Niente")
	var scelta := await d.scegli({"chi": "Il mercante", "verso": "verso_voce",
			"testo": "Hai %d monete. Il sogno restituisce ciò che prende, a un prezzo." % g.monete}, opzioni)
	if scelta < 0 or scelta >= MERCE.size():
		return
	var merce: Array = MERCE[scelta]
	if g.monete < int(merce[1]):
		await d.mostra([{"chi": "Il mercante", "verso": "verso_voce", "testo": "Non bastano. Torna quando il sogno ti avrà pagato."}])
		return
	g.monete -= int(merce[1])
	match String(merce[2]):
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
	Rapporto.conta("acquisti_mercante")
	get_tree().call_group("hud", "messaggio", "Comprato: %s." % String(merce[0]).to_lower(), 2.5)
