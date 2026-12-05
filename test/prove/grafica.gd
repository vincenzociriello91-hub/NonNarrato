extends "res://test/prove/nemici.gd"
# Prove: HUD, ombre, atmosfera, figure, fogli e modelli, armonia, occhio.

func _prova_hud() -> void:
	# Issue #9.3 (Gemini): cambiando arma in fretta con le munizioni finite il lampo rosso è uno solo e alla fine il
	# colore torna bianco (prima più tween insieme lo lasciavano rosso).
	var hud_l := get_tree().get_first_node_in_group("hud")
	var g_l := _g()
	if hud_l != null and g_l != null:
		var arma_prima: String = g_l.arma_distanza
		var frecce_prima: int = int(g_l.munizioni.get("frecce", 0))
		g_l.arma_distanza = "frecce"
		g_l.munizioni["frecce"] = 0
		var tween_prima := get_tree().get_processed_tweens().size()
		for k in 4:
			hud_l.call("_su_armi")
			await _fotogrammi(2)
		var tween_in_piu := get_tree().get_processed_tweens().size() - tween_prima
		var rosso := (hud_l.get("_risorse") as CanvasItem).modulate.g < 0.9
		await _fotogrammi(40)
		var bianco := (hud_l.get("_risorse") as CanvasItem).modulate.is_equal_approx(Color.WHITE)
		g_l.munizioni["frecce"] = frecce_prima
		g_l.arma_distanza = arma_prima
		hud_l.call("_su_armi")
		_verifica("hud: un solo lampo rosso per le munizioni finite e poi il colore torna bianco (issue #9.3)", rosso and bianco
				and tween_in_piu <= 1, "rosso %s bianco %s tween in più %d" % [rosso, bianco, tween_in_piu])
	# Issue #8 (0.1.50): HUD rifatto. Con tutto acceso insieme (vita al minimo, stamina e respiro, quattro pozioni,
	# didascalie, messaggio lungo, scritta del forziere, tasti a schermo) nessuna parte ne copre un'altra, tutto sta
	# dentro lo schermo e nessuna scritta è tagliata; anche con l'HUD più grande e per chi è mancino.
	var hud: Hud = _principale.hud
	var g := _g()
	var prima := {"acc/didascalie": Impostazioni.leggi("acc/didascalie"), "gioco/dimensione_hud": Impostazioni.leggi("gioco/dimensione_hud"),
			"controlli/mancino": Impostazioni.leggi("controlli/mancino")}
	var touch_prima := Controlli.touch
	var vita_prima := g.vita
	Impostazioni.scrivi("acc/didascalie", true)
	Controlli.touch = true
	hud.call("_aggiorna_touch")
	# La perdita si vede: calando la vita resta una scia, che poi sparisce.
	g.vita = 5
	g.vita_cambiata.emit(5, Giocatore.VITA_MASSIMA)
	await _fotogrammi(60)
	g.vita = 2
	g.vita_cambiata.emit(2, Giocatore.VITA_MASSIMA)
	await _fotogrammi(2)
	var scia: float = hud.barre_scia("vita")
	await _fotogrammi(90)
	_verifica("hud: la vita persa resta come scia per un attimo, poi sparisce", scia > 0.2 and hud.barre_scia("vita") < 0.01,
			"scia %.2f, poi %.2f" % [scia, hud.barre_scia("vita")])
	var arma_hud: String = Equipaggiamento.indossati.get("arma", "")
	g.arma_distanza = "frecce"   # riga 51: con l'arco in mano l'indicatore mostra le frecce
	await _fotogrammi(2)
	_verifica("hud: l'arma scelta è evidenziata", hud.scelta_evidenziata().size.x > 0.0)
	Equipaggiamento.indossa("arma", arma_hud)
	var grande := DisplayServer.get_name() != "headless" or get_viewport().get_visible_rect().size.x >= 1000.0
	for giro: Array in [[-1.0, false], [1.4, false], [-1.0, true], [1.4, true]]:
		Impostazioni.scrivi("gioco/dimensione_hud", giro[0])
		Impostazioni.scrivi("controlli/mancino", giro[1])
		g.vita = 1
		g.vita_cambiata.emit(1, Giocatore.VITA_MASSIMA)
		for tipo: String in Bottino.TIPI_POZIONE:
			g.bevi(tipo, "media")
		hud.didascalia("Passi alle tue spalle")
		hud.didascalia("Dardo in arrivo da destra")
		hud.didascalia("Ruggito del bestione")
		hud.messaggio("Il Boia Sfregiato ti riconosce: «Ricordo la tua lama e il tuo modo di schivare. Stavolta non ti volterò le spalle.»", 3.0)
		hud.didascalia_oggetto("Forziere: pozione di salute media, pozione di velocità grande, dardi ×4, frecce ×3")
		for f in 30:
			g.stamina = Giocatore.STAMINA_MASSIMA * 0.3
			g.respiro = Giocatore.RESPIRO_MASSIMO * 0.5
			await _fotogrammi(1)
		var nome := "grandezza %s%s" % [str(giro[0]), ", mancino" if giro[1] else ""]
		var tutto_acceso: bool = hud.fiato_visibile() and hud.pozioni_visibili() == 4 and hud.didascalie_visibili() == 3
		_verifica("hud (%s): tutto acceso insieme" % nome, tutto_acceso)
		_verifica("hud (%s): nessuna scritta dei tasti tagliata" % nome, hud.tasti_tagliati().is_empty(), str(hud.tasti_tagliati()))
		if grande:   # senza schermo la finestra è minuscola: messaggio e didascalie vanno a capo per forza
			_verifica("hud (%s): nessuna scritta tagliata" % nome, hud.scritte_tagliate().is_empty(), str(hud.scritte_tagliate()))
			_verifica("hud (%s): nessuna parte ne copre un'altra" % nome, hud.sovrapposizioni().is_empty(), str(hud.sovrapposizioni()))
			_verifica("hud (%s): tutto dentro lo schermo" % nome, hud.fuori_schermo().is_empty(), str(hud.fuori_schermo()))
		else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
			_salta("hud (%s): scritte tagliate, sovrapposizioni, tutto dentro lo schermo" % nome)
		g.effetti.clear()
	for chiave: String in prima:
		Impostazioni.scrivi(chiave, prima[chiave])
	g.stamina = Giocatore.STAMINA_MASSIMA
	g.respiro = Giocatore.RESPIRO_MASSIMO
	g.vita = vita_prima
	g.vita_cambiata.emit(vita_prima, Giocatore.VITA_MASSIMA)
	Controlli.touch = touch_prima
	hud.call("_aggiorna_touch")
	await _fotogrammi(60)


func _prova_ombre() -> void:
	# Ombre corte e sfumate dei corpi (0.1.31): macchia a terra e sagome stese lontano dalle luci, niente coni neri.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var senza: Array = []
	var corpi: Array = [_g()]
	corpi.append_array(get_tree().get_nodes_in_group("nemici"))
	corpi.append_array(get_tree().get_nodes_in_group("casse"))
	corpi.append_array(get_tree().get_nodes_in_group("forzieri"))
	for n: Node in stanza.find_children("*", "", true, false):
		if n is Rompibile or n is EnigmaBracieri.Braciere:
			corpi.append(n)
	for c: Node in corpi:
		if not c.get_children().any(func(f: Node) -> bool: return f is Ombra):
			senza.append(c.name)
	_verifica("ombre: personaggio, nemici, casse, barili, forzieri e bracieri hanno l'ombra", senza.is_empty(), str(senza))
	_verifica("ombre: le torce fanno ombra ai corpi", get_tree().get_nodes_in_group(Ombra.GRUPPO_LUCI).size() >= Stanza.TORCE.size())
	_verifica("ombre: piegate dalla parte opposta alla luce", Ombra.inclinazione(50.0, 80.0) > 0.0
			and Ombra.inclinazione(-50.0, 80.0) < 0.0 and absf(Ombra.inclinazione(1e5, 10.0)) <= 0.51)
	var vecchia: String = Impostazioni.leggi("grafica/qualita")
	Impostazioni.scegli_qualita("alta")
	await _fotogrammi(4)
	var ombra := _g().ombra
	var torcia: Vector2 = Stanza.TORCE[2]   # sul pavimento della cripta
	var esiti := {}
	for lato: float in [1.0, -1.0]:
		_g().global_position = Vector2(torcia.x + lato * 70.0, Stanza.PAVIMENTO)
		_g().velocity = Vector2.ZERO
		await _fotogrammi(30)   # la stanza accende le torce in vista ogni 0,25 s
		var punta := Vector2.ZERO
		for s: Node in ombra.get_children():
			if s is Sprite2D and (s as Sprite2D).material != null and (s as Sprite2D).material.get("shader") == Ombra.materiale().shader and (s as Sprite2D).visible:
				punta = (s as Sprite2D).transform * Vector2(0.0, -40.0)   # dove finisce la testa dell'ombra
				break
		esiti[lato] = punta
		_verifica("ombre: vicino alla torcia (%s) c'è la sagoma, corta e stesa lontano dalla fiamma" % ("destra" if lato > 0 else "sinistra"),
				ombra.sagome_visibili >= 1 and ombra.distanza_terra == 0.0 and signf(punta.x) == lato
				and punta.y > 4.0 and punta.y < 20.0 and absf(punta.x) < 22.0,
				"sagome %d, terra %.1f, punta %s" % [ombra.sagome_visibili, ombra.distanza_terra, str(punta)])
	var macchia := ombra.get_child(0) as Sprite2D
	var piena := macchia.modulate.a
	_g().global_position = Vector2(torcia.x + 70.0, Stanza.PAVIMENTO - 70.0)
	_g().velocity = Vector2.ZERO
	await _fotogrammi(2)
	_verifica("ombre: in aria la macchia si stringe e sbiadisce", ombra.distanza_terra > 50.0 and macchia.modulate.a < piena * 0.5,
			"terra %.1f, alfa %.2f -> %.2f" % [ombra.distanza_terra, piena, macchia.modulate.a])
	await _fotogrammi(40)
	Impostazioni.scegli_qualita("bassa")
	await _fotogrammi(4)
	_verifica("ombre: con la qualità bassa solo la macchia", Dispositivo.profilo.get("ombre_corpi", -1) == 0
			and ombra.sagome_visibili == 0 and ombra.visible)
	Impostazioni.scrivi("grafica/ombre_corpi", 1)
	await _fotogrammi(4)
	_verifica("ombre: si scelgono a mano", Dispositivo.profilo.get("ombre_corpi", -1) == 1 and ombra.sagome_visibili == 1)
	# Ombre dei muri (0.1.32): corte e sfumate, accese in automatico da "media" in su, sì/no a mano.
	Impostazioni.scegli_qualita("alta")
	await _fotogrammi(20)
	var muri := get_tree().get_nodes_in_group(Stanza.MURO_FONDO).filter(func(n: Node) -> bool: return stanza.is_ancestor_of(n))
	var lungo := float(Effetti.materiale_muro().get_shader_parameter("lunghezza"))
	_verifica("ombre dei muri: accese con la qualità alta, corte", muri.size() > 50 and lungo > 0.0 and lungo <= 64.0
			and muri.all(func(n: CanvasItem) -> bool: return n.material == Effetti.materiale_muro()) and stanza.torce_con_ombra() > 0,
			"muri %d, lunghezza %.0f" % [muri.size(), lungo])
	_verifica("ombre dei muri: solo muri e pilastri (non corpi e oggetti)", not _g().find_children("*", "LightOccluder2D", true, false).any(
			func(o: LightOccluder2D) -> bool: return o.sdf_collision))
	Impostazioni.scegli_qualita("bassa")
	await _fotogrammi(4)
	_verifica("ombre dei muri: spente con la qualità bassa, senza materiale", stanza.torce_con_ombra() == 0
			and muri.all(func(n: CanvasItem) -> bool: return n.material == null))
	Impostazioni.scrivi("grafica/luci_ombra", 3)   # valore delle versioni vecchie (quante torce): ora vale "sì"
	await _fotogrammi(4)
	_verifica("ombre dei muri: i valori vecchi valgono sì", Dispositivo.profilo.get("luci_con_ombra", -1) == 1 and stanza.torce_con_ombra() > 0)
	Impostazioni.scegli_qualita(vecchia)
	await _fotogrammi(4)


func _prova_atmosfera() -> void:
	# Grafica, tappa 1 (0.1.36): bagliore, colori del film, raggi di luce, livello ultra.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	var mancanti: Array = []
	for livello: String in Dispositivo.LIVELLI:
		for chiave in ["bagliore", "raggi", "toni", "particelle", "ombre_corpi"]:
			if not (Dispositivo.PROFILI[livello] as Dictionary).has(chiave):
				mancanti.append("%s:%s" % [livello, chiave])
	_verifica("atmosfera: ogni livello ha bagliore, raggi e colori", mancanti.is_empty() and Dispositivo.LIVELLI.has("ultra"), str(mancanti))
	var d := Dispositivo
	_verifica("atmosfera: ultra solo sopra il Pixel 8 Pro", d.consiglia_da({"gpu": "Adreno (TM) 750", "ram_mb": 12000, "core": 8})[0] == "ultra"
			and d.consiglia_da({"gpu": "Mali-G715", "ram_mb": 11570, "core": 9, "classe_prestazioni": 34})[0] == "alta"
			and d.consiglia_da({"gpu": "Adreno (TM) 740", "ram_mb": 12000, "core": 8})[0] == "alta"
			and d.consiglia_da({"gpu": "Adreno (TM) 750", "ram_mb": 8000, "core": 8})[0] == "alta")
	# Telefoni di punta del 2025-2026, non solo il Pixel (Vincenzo, 02/12/2026: "il Pixel è solo un banco di prova").
	var punta := {"Mali-G1-Ultra MC12": "ultra", "Xclipse 960": "ultra", "Xclipse 950": "ultra", "Adreno (TM) 840": "ultra",
			"PowerVR D-Series DXT-48-1536": "ultra", "Immortalis-G925": "ultra", "Xclipse 920": "alta", "Mali-G715": "alta"}
	var sbagliati := []
	for gpu in punta:
		if d.consiglia_da({"gpu": gpu, "ram_mb": 12000, "core": 8})[0] != punta[gpu]:
			sbagliati.append(gpu)
	if d.consiglia_da({"gpu": "Sconosciuta", "ram_mb": 12000, "core": 8, "classe_prestazioni": 36})[0] != "ultra":
		sbagliati.append("classe 36")
	if d.consiglia_da({"gpu": "Sconosciuta", "ram_mb": 12000, "core": 8, "classe_prestazioni": 34})[0] != "alta":
		sbagliati.append("classe 34")
	_verifica("atmosfera: i telefoni di punta di oggi hanno ultra", sbagliati.is_empty(), str(sbagliati))
	var vecchia: String = Impostazioni.leggi("grafica/qualita")
	Impostazioni.scegli_qualita("alta")
	await _fotogrammi(6)
	var vista := _principale.get("_vista") as TextureRect
	var accesi: bool = _principale.bagliore.render_target_update_mode == SubViewport.UPDATE_ALWAYS and vista.material != null \
			and bool((vista.material as ShaderMaterial).get_shader_parameter("toni")) and stanza.raggi.size() >= 6 \
			and stanza.raggi.all(func(r: Node2D) -> bool: return r.visible)
	_verifica("atmosfera: con la qualità alta bagliore, colori del film e raggi", accesi,
			"raggi %d" % stanza.raggi.size())
	Impostazioni.scegli_qualita("bassa")
	await _fotogrammi(6)
	var spenti: bool = _principale.bagliore.render_target_update_mode == SubViewport.UPDATE_DISABLED \
			and stanza.raggi.all(func(r: Node2D) -> bool: return not r.visible)
	_verifica("atmosfera: con la qualità bassa niente bagliore né raggi (costano)", spenti)
	Impostazioni.scrivi("grafica/bagliore", 2)
	Impostazioni.scrivi("grafica/raggi", 1)
	await _fotogrammi(6)
	_verifica("atmosfera: si scelgono a mano", _principale.bagliore.render_target_update_mode == SubViewport.UPDATE_ALWAYS
			and stanza.raggi[0].visible and int(Dispositivo.profilo.get("bagliore", 0)) == 2)
	Impostazioni.scegli_qualita("ultra")
	await _fotogrammi(6)
	_verifica("atmosfera: il livello ultra esiste e si sceglie", Dispositivo.livello == "ultra" and float(Dispositivo.profilo["particelle"]) > 1.0)
	Impostazioni.scegli_qualita(vecchia)
	await _fotogrammi(6)


const POGGIANO := ["forziere", "forziere_oro", "barile", "barile_grande", "cassa", "braciere", "ossa", "sarcofago", "piedistallo",
		"libri", "catena", "monete", "monete_mucchio", "rocce", "ossa_mucchio", "libreria", "libri_fila", "candele"]
const NON_OGGETTI := ["muro", "fondamenta", "lastra", "grata", "protagonista", "scheletro", "mago", "arciere", "bestione",
		"saltatore", "pipistrello", "mimic", "granchio", "pesce_abissale", "medusa", "tentacolo", "collo_idra", "corpo_idra", "dardo", "freccia", "sega", "spuntoni", "montacarichi", "piastra"]


func _oggetti_della_stanza(stanza: Stanza) -> Array:
	# Oggetti e arredi disegnati (non muri, non personaggi): [foglio, rettangolo nel mondo, piedi].
	var voci: Array = []
	for n: Node in stanza.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		var nome := str(s.get("_nome")) if s.get("_nome") != null else ""
		if nome == "" or not s.is_visible_in_tree() or s.get_parent() is Parallax2D:
			continue
		if NON_OGGETTI.any(func(e: String) -> bool: return nome.begins_with(e)):
			continue
		var r := s.get_rect()
		var t := s.get_global_transform()
		var a := t * r.position
		var b := t * r.end
		voci.append([nome, Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()), s.global_position.y])
	return voci


var _pieni := {}


func _z_assoluto(n: CanvasItem) -> int:
	var z := 0
	var c: Node = n
	while c is CanvasItem:
		z += (c as CanvasItem).z_index
		if not (c as CanvasItem).z_as_relative:
			break
		c = c.get_parent()
	return z


func _rett_pieno(s: Sprite2D) -> Rect2:
	# Rettangolo dei soli pixel pieni del fotogramma mostrato, nel mondo (le celle hanno margini vuoti).
	var tex := s.texture
	if tex is CanvasTexture:
		tex = (tex as CanvasTexture).diffuse_texture
	var reg := Rect2i(s.region_rect) if s.region_enabled else Rect2i(Vector2i.ZERO, tex.get_size())
	var chiave := "%d:%s" % [tex.get_instance_id(), reg]
	if not _pieni.has(chiave):
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		var usato := img.get_region(reg).get_used_rect()
		_pieni[chiave] = Rect2(usato.position, usato.size)
	var r := s.get_rect()
	var u: Rect2 = _pieni[chiave]
	var locale := Rect2(r.position + u.position * (r.size / Vector2(reg.size)), u.size * (r.size / Vector2(reg.size)))
	var t := s.get_global_transform()
	var a := t * locale.position
	var b := t * locale.end
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


var _aperture_fogli := {}


func _apertura(s: Sprite2D) -> Rect2:
	# Riquadro (nel mondo) dei pixel in cui un muro con apertura differisce dal muro pieno dello stesso foglio.
	var nome := str(s.get("_nome"))
	var tex := (s.texture as CanvasTexture).diffuse_texture
	var chiave := "%s:%d" % [nome, tex.get_width()]
	if not _aperture_fogli.has(chiave):
		var img := tex.get_image()
		var pieno_tex := (SpriteAnimato.foglio("muro" + (SpriteAnimato.SUFFISSO_DOPPIA if tex.get_width() > 120 else ""))["texture"] as CanvasTexture).diffuse_texture
		var pieno := pieno_tex.get_image()
		for i: Image in [img, pieno]:
			if i.is_compressed():
				i.decompress()
		var minimo := Vector2i(1 << 20, 1 << 20)
		var massimo := Vector2i(-1, -1)
		for y in mini(img.get_height(), pieno.get_height()):
			for x in mini(img.get_width(), pieno.get_width()):
				var a := img.get_pixel(x, y)
				var b := pieno.get_pixel(x, y)
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25:
					minimo = Vector2i(mini(minimo.x, x), mini(minimo.y, y))
					massimo = Vector2i(maxi(massimo.x, x), maxi(massimo.y, y))
		_aperture_fogli[chiave] = Rect2(minimo, massimo - minimo + Vector2i.ONE) if massimo.x >= 0 else Rect2()
	var u: Rect2 = _aperture_fogli[chiave]
	if u.size == Vector2.ZERO:
		return Rect2()
	var r := s.get_rect()
	var k := r.size / Vector2(tex.get_size())
	var t := s.get_global_transform()
	var a := t * (r.position + u.position * k)
	var b := t * (r.position + u.end * k)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


func _rett_globale(s: Sprite2D) -> Rect2:
	var r := s.get_rect()
	var t := s.get_global_transform()
	var a := t * r.position
	var b := t * r.end
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


func _rettangoli_neri(immagine: Image) -> Array:
	# Rettangoli neri pieni sullo schermo (issue #7): zone quasi nere, piene per più del 90% del loro riquadro.
	# Le sagome vere (rocce, edera, archi bui) sono irregolari e restano sotto. Tarata sulle foto della 0.1.43.
	var img := immagine.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	var w := maxi(1, img.get_width() / 4)
	var h := maxi(1, img.get_height() / 4)
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var scuro := PackedByteArray()
	scuro.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			scuro[y * w + x] = 1 if (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) * 255.0 < 6.0 else 0
	var trovati: Array = []
	for i in w * h:
		if scuro[i] != 1:
			continue
		var pila := PackedInt32Array([i])
		scuro[i] = 2
		var quanti := 0
		var x0 := w
		var x1 := 0
		var y0 := h
		var y1 := 0
		while not pila.is_empty():
			var k := pila[pila.size() - 1]
			pila.resize(pila.size() - 1)
			quanti += 1
			var px := k % w
			var py := k / w
			x0 = mini(x0, px)
			x1 = maxi(x1, px)
			y0 = mini(y0, py)
			y1 = maxi(y1, py)
			for v: int in [k - 1 if px > 0 else -1, k + 1 if px < w - 1 else -1, k - w, k + w]:
				if v >= 0 and v < w * h and scuro[v] == 1:
					scuro[v] = 2
					pila.append(v)
		var bw := x1 - x0 + 1
		var bh := y1 - y0 + 1
		if quanti >= 20 and bw >= 6 and bh >= 5 and float(quanti) / (bw * bh) >= 0.9:
			trovati.append(Rect2(x0 * 4, y0 * 4, bw * 4, bh * 4))
	return trovati


func _prova_disposizione() -> void:
	# Issue #7: oggetti e arredi senza sovrapposizioni e appoggiati, sagome in primo piano irregolari, scritte dei
	# tasti intere, nessun nemico nascosto sotto un tasto, niente rettangoli neri sullo schermo.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	var voci := _oggetti_della_stanza(stanza)
	var sopra: Array = []
	for i in voci.size():
		for j in range(i + 1, voci.size()):
			var x: Rect2 = (voci[i][1] as Rect2).intersection(voci[j][1])
			var coppia := [voci[i][0], voci[j][0]]
			if x.size.x > 3.0 and x.size.y > 3.0 and not ("statua" in coppia and "piedistallo" in coppia):   # la statua ci sta sopra
				sopra.append("%s@%d / %s@%d" % [voci[i][0], voci[i][1].position.x, voci[j][0], voci[j][1].position.x])
	_verifica("disposizione: nessun oggetto o arredo dentro un altro", sopra.is_empty() and voci.size() > 40,
			"%d oggetti %s" % [voci.size(), str(sopra)])
	# Oggetti e arredi mezzi nascosti da piattaforme, pietra o assi disegnate davanti (Odin, 0.1.46: la statua della
	# cripta era per metà dietro la piattaforma). Poggiare sul bordo di una lastra copre i piedi di qualche pixel: si
	# conta solo una parte coperta più alta di 12 pixel.
	var coperti: Array = []
	# I veli delle stanze segrete coprono apposta quello che c'è dentro finché non si rompe il muro.
	var veli: Array = []
	for m: Variant in stanza.meccanismi.values():
		if m is Struttura:
			veli.append_array((m as Struttura).veli)
	var tele: Array = []
	for n: Node in stanza.get_tree().get_nodes_in_group(SpriteAnimato.GRUPPO_TELE):
		if not stanza.is_ancestor_of(n) or not (n as CanvasItem).is_visible_in_tree():
			continue
		if veli.any(func(v: Node) -> bool: return v == n or v.is_ancestor_of(n)):
			continue
		tele.append(n)
	for n: Node in stanza.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		var nome := str(s.get("_nome")) if s.get("_nome") != null else ""
		# I pilastri reggono una piattaforma: la loro cima sta dietro per davvero. Edera e stendardi sul muro di fondo
		# contano (Vincenzo, 0.1.46: edera attaccata alla piattaforma sospesa).
		if nome == "" or not s.is_visible_in_tree() or s.get_parent() is Parallax2D or nome == "pilastro" \
				or NON_OGGETTI.any(func(e: String) -> bool: return nome.begins_with(e)):
			continue
		var r := _rett_pieno(s)
		for tela: Node in tele:
			var c := tela as Sprite2D
			if _z_assoluto(c) <= _z_assoluto(s):
				continue   # disegnata dietro (z assoluto: la torcia sta in un nodo a -30, revisione 0.1.48)
			var x := r.intersection(_rett_globale(c))
			# Il bordo del pavimento su cui poggia sta 9 pixel sopra i piedi: conta solo pietra che sale più in alto.
			if x.size.x > 3.0 and x.size.y > 12.0 and _rett_globale(c).position.y < s.global_position.y - 12.0:
				coperti.append("%s@%d,%d dietro %s@%d,%d per %d px" % [nome, r.position.x, r.end.y, c.get_meta("tela")[0], _rett_globale(c).position.x, _rett_globale(c).position.y, x.size.y])
				break
	_verifica("disposizione: nessun oggetto mezzo nascosto da piattaforme, pietra o assi", coperti.is_empty(), str(coperti))
	# Decorazioni del muro (stendardi, edera, torce) davanti ad archi, finestre, porte, cancelli e muri rotti
	# (Vincenzo, 0.1.46: stendardo appeso davanti a un arco). L'apertura è dove il riquadro differisce dal muro pieno.
	var aperture: Array = []
	for n: Node in stanza.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		var nome := str(s.get("_nome")) if s.get("_nome") != null else ""
		# Gli archi degli strati lontani (riga 55, figli di un Parallax2D) non stanno sul muro: non contano.
		if nome.begins_with("muro_") and nome != "muro_crepe" and s.is_visible_in_tree() and not s.get_parent() is Parallax2D:
			aperture.append([nome, _apertura(s)])
	var davanti: Array = []
	for n: Node in stanza.find_children("*", "Sprite2D", true, false):
		var s := n as Sprite2D
		var nome := str(s.get("_nome")) if s.get("_nome") != null else ""
		if not (nome.begins_with("stendardo") or nome.begins_with("rampicante") or nome in ["torcia", "statua"]) or not s.is_visible_in_tree() \
				or s.get_parent() is Parallax2D or s.is_in_group(Stanza.GRUPPO_SAGOME):
			continue
		var r := _rett_pieno(s)
		for ap: Array in aperture:
			# Le colonne del muro di fondo contano solo per le statue: davanti a una colonna la statua ci si confonde
			# (revisione 0.1.48); stendardi, edera e torce sulle colonne vanno bene.
			if ap[0] == "muro_colonna" and nome != "statua":
				continue
			var x := r.intersection((ap[1] as Rect2).grow(8.0))   # neanche appoggiati sopra l'architrave
			if x.size.x > 1.0 and x.size.y > 1.0:
				davanti.append("%s@%d,%d davanti a %s@%d,%d" % [nome, r.position.x, r.position.y, ap[0], (ap[1] as Rect2).position.x, (ap[1] as Rect2).position.y])
	_verifica("disposizione: stendardi, edera e torce non coprono archi, finestre e porte", davanti.is_empty(), str(davanti))
	# Archi, finestre e porte dei muri non finiscono dietro una sporgenza di pietra (revisione: arco tagliato a metà).
	var tagliate: Array = []
	for ap: Array in aperture:
		if ap[0] == "muro_colonna":
			continue
		var r: Rect2 = ap[1]
		for tela: Node in tele:
			var c := tela as Sprite2D
			var x := r.intersection(_rett_globale(c))
			# Il pavimento davanti alla soglia di una porta o di un arco (fino a 14 px) è giusto: la porta poggia a terra.
			var soglia := r.end.y - _rett_globale(c).position.y <= 14.0
			if x.size.x > 4.0 and x.size.y > 6.0 and x.size.y < r.size.y - 2.0 and not soglia:
				tagliate.append("%s@%d,%d dietro %s@%d,%d" % [ap[0], r.position.x, r.position.y, c.get_meta("tela")[0], _rett_globale(c).position.x, _rett_globale(c).position.y])
				break
	_verifica("disposizione: archi, finestre e porte dei muri non sono tagliati da sporgenze", tagliate.is_empty(), str(tagliate))
	# La scure del pendolo non passa davanti a una finestra: dentro il raggio di luce sbiadiva e non si vedeva dove
	# fosse la lama (revisione 0.1.48, torre).
	var davanti_pendolo: Array = []
	for m: Variant in stanza.meccanismi.values():
		if m is Pendolo:
			var pen := m as Pendolo
			for k in 9:
				var testa := pen.global_position + pen._punta(Pendolo.AMPIEZZA * (k / 4.0 - 1.0))
				var area := Rect2(testa - Vector2.ONE * Pendolo.RAGGIO, Vector2.ONE * Pendolo.RAGGIO * 2.0)
				for ap: Array in aperture:
					if ap[0] != "muro_colonna" and area.intersects(ap[1]):
						davanti_pendolo.append("%s@%d,%d" % [ap[0], (ap[1] as Rect2).position.x, (ap[1] as Rect2).position.y])
	_verifica("disposizione: la scure del pendolo non passa davanti ad archi e finestre", davanti_pendolo.is_empty(), str(davanti_pendolo))
	# Edera: pende da un bordo o da una piattaforma e sta lontana dalle fiamme (revisione della 0.1.47).
	var sostegni: Array[Rect2] = stanza._sostegni()
	var torce: Array = []
	for n: Node in stanza.find_children("*", "Sprite2D", true, false):
		if str(n.get("_nome")) == "torcia":
			torce.append(_rett_pieno(n as Sprite2D))
	# Torce lontane dalla pietra piena: una torcia sul bordo di un blocco era tagliata a metà con la sua luce
	# (revisione 0.1.48, sotterraneo).
	var torce_male: Array = []
	for f: Rect2 in torce:
		for b: Rect2 in stanza._rett_solidi:
			if f.grow(8.0).intersects(b):
				torce_male.append("torcia@%d,%d contro la pietra@%d,%d" % [f.position.x, f.end.y, b.position.x, b.position.y])
	_verifica("disposizione: nessuna torcia tocca la pietra piena", torce_male.is_empty(), str(torce_male))
	var edera_male: Array = []
	for n: Node in stanza.get_children():
		var s := n as SpriteAnimato
		if s == null or not str(s._nome).begins_with("rampicante") or s.is_in_group(Stanza.GRUPPO_SAGOME):
			continue
		var r := _rett_pieno(s)
		var appesa := sostegni.any(func(b: Rect2) -> bool:
			return absf(b.end.y - (s.position.y - s.piedi().y)) <= 4.0 and b.position.x < r.end.x and b.end.x > r.position.x)
		if not appesa:
			edera_male.append("%s@%d,%d appesa a niente" % [s._nome, s.position.x, s.position.y])
		# Pende e non tocca terra (revisione 0.1.48: arrivata al pavimento sembrava un mucchio di sassi).
		var sotto := Rect2(r.position.x, r.end.y, r.size.x, 10.0)
		for b: Rect2 in sostegni:
			if sotto.intersects(b):
				edera_male.append("%s@%d,%d tocca terra" % [s._nome, s.position.x, s.position.y])
				break
		for f: Rect2 in torce:
			if r.intersects(f.grow(24.0)):
				edera_male.append("%s@%d,%d sopra una fiamma" % [s._nome, s.position.x, s.position.y])
	_verifica("disposizione: l'edera pende da un bordo e sta lontana dalle fiamme", edera_male.is_empty(), str(edera_male))
	# Niente edera disegnata dentro i riquadri del muro: a metà muro non pende da niente (revisione 0.1.48).
	var muri_edera: Array = []
	var conf: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/render_sprite.json"))
	for v: Dictionary in (conf as Dictionary)["voci"]:
		if str(v["nome"]).begins_with("muro") and JSON.stringify(v.get("pezzi", [])).contains("rampicante"):
			muri_edera.append(v["nome"])
	_verifica("disposizione: nessun riquadro di muro ha edera disegnata dentro", muri_edera.is_empty(), str(muri_edera))
	# Archi e porte del muro solo dove sotto c'è un pavimento (revisione 0.1.49: porte a metà muro). Si controlla con dati
	# indipendenti da `Stanza._porte_senza_pavimento` (issue #9: la prova di prima ripeteva la stessa regola dopo che la
	# stanza aveva già murato le porte sbagliate, e non poteva fallire): le superfici dove si cammina davvero, quelle del
	# navigatore. Ogni porta rimasta ne ha una sotto; ogni porta murata non ne ha (altrimenti si è murato un passaggio).
	var superfici := Stanza.superfici()
	var sotto_porta := func(x: float, piede: float) -> bool:
		for sup: Dictionary in superfici:
			if absf(float(sup["y"]) - piede) <= 10.0 and float(sup["x0"]) <= x - 12.0 and float(sup["x1"]) >= x + 12.0:
				return true
		return false
	var porte_sospese: Array = []
	for n: Node in stanza.get_children():
		var t := n as SpriteAnimato
		if t != null and str(t._nome) in ["muro_arco", "muro_porta"] and not sotto_porta.call(t.position.x, t.position.y):
			porte_sospese.append("%s@%d,%d" % [t._nome, t.position.x, t.position.y])
	var murate_male: Array = []
	for p: Vector2 in stanza.porte_murate:
		if sotto_porta.call(p.x, p.y):
			murate_male.append(str(p.round()))
	_verifica("disposizione: archi e porte del muro hanno un pavimento sotto", porte_sospese.is_empty(), str(porte_sospese))
	_verifica("disposizione: nessuna porta murata sopra un pavimento dove si cammina", murate_male.is_empty(),
			"murate %d, sopra un pavimento %s" % [stanza.porte_murate.size(), str(murate_male)])
	# Il montacarichi corre fra la trave e il pavimento: niente arredi nel suo pozzo (revisione: stendardo sulla corsa).
	var monta: Node2D = stanza.meccanismi["montacarichi"]
	var pozzo := Rect2(monta.global_position.x - 40.0, 20.0, 80.0, float(monta.get("basso")) - 20.0)
	var nel_pozzo: Array = []
	for v: Array in voci:
		if (v[1] as Rect2).intersects(pozzo) and not (v[0] as String).begins_with("montacarichi"):
			nel_pozzo.append("%s@%d" % [v[0], (v[1] as Rect2).position.x])
	_verifica("disposizione: niente arredi nel pozzo del montacarichi", nel_pozzo.is_empty(), str(nel_pozzo))
	var spazio := stanza.get_world_2d().direct_space_state
	var sospesi: Array = []
	for v: Array in voci:
		if not (v[0] as String) in POGGIANO:
			continue
		var r: Rect2 = v[1]
		for frazione: float in [0.2, 0.8]:
			var x := r.position.x + r.size.x * frazione
			var q := PhysicsRayQueryParameters2D.create(Vector2(x, float(v[2]) - 6.0), Vector2(x, float(v[2]) + 8.0),
					Effetti.S_MONDO | Effetti.S_PIATTAFORME)
			if spazio.intersect_ray(q).is_empty():
				sospesi.append("%s@%d" % [v[0], x])
	_verifica("disposizione: ogni oggetto poggia su qualcosa di solido", sospesi.is_empty(), str(sospesi))
	var sagome_dritte: Array = []
	for n: Node in get_tree().get_nodes_in_group(Stanza.GRUPPO_SAGOME):
		if n is Polygon2D:
			var cime := {}
			for p: Vector2 in (n as Polygon2D).polygon:
				if p.y < 0.0:
					cime[roundi(p.y)] = true
			if cime.size() < 6:
				sagome_dritte.append("roccia con %d altezze" % cime.size())
		elif n is Sprite2D and _riempimento(n as Sprite2D) > 0.8:
			sagome_dritte.append(str((n as Sprite2D).get("_nome")))
	_verifica("disposizione: le sagome in primo piano sono irregolari (niente blocchi neri)",
			sagome_dritte.is_empty() and get_tree().get_nodes_in_group(Stanza.GRUPPO_SAGOME).size() >= 10, str(sagome_dritte))

	# Tasti a schermo: scritte intere con ogni arma e ogni oggetto vicino, e trasparenti sopra un nemico.
	var hud: Hud = _principale.hud
	var touch_prima := Controlli.touch
	Controlli.touch = true
	hud.call("_aggiorna_touch")
	var g := _g()
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")   # riga 51: si rimette l'arma in mano
	var tagliati: Array = []
	for arma: String in g.armi_a_disposizione():   # riga 51: il tasto Arma dice l'arma in mano
		Equipaggiamento.indossa("arma", arma)
		hud.call("_su_armi")
		tagliati.append_array(hud.tasti_tagliati())
	for scritta: String in ["Apri", "Leva", "Afferra"]:
		hud.call("_scrivi_tasto", "afferra", scritta)
		tagliati.append_array(hud.tasti_tagliati())
	Equipaggiamento.indossa("arma", arma_prima)
	hud.call("_su_armi")
	_verifica("tasti a schermo: nessuna scritta tagliata (anche \"Frecce\")", tagliati.is_empty()
			and hud.testo_tasto("cambia_arma") == Armi.NOMI_TASTO[Armi.famiglia(arma_prima)], str(tagliati))
	var centro := hud.centro_tasto("salta")
	_verifica("tasti a schermo: la regola del nemico sotto il tasto", hud.tasto_sopra("salta", centro)
			and not hud.tasto_sopra("salta", centro + Vector2(400, 0)))
	if DisplayServer.get_name() != "headless":
		# Con lo schermo vero: un nemico portato sotto un tasto lo rende trasparente, poi il tasto torna pieno.
		await _sposta(Vector2(560, Stanza.PAVIMENTO))
		Controlli.touch = true   # spostandosi coi tasti simulati il gioco era tornato alla tastiera
		hud.call("_aggiorna_touch")
		var nascosto := _bersaglio_colpi("scheletro", 1.0)
		await _fotogrammi(1)

		for giro in 20:   # la telecamera si muove ancora: si corregge il posto del nemico finché il suo centro è sotto il tasto
			var scarto: Vector2 = centro - _principale.schermo_da_mondo(nascosto.centro())
			var in_gioco: Vector2 = scarto * (_principale._filtro.size / _principale._vista.size)
			nascosto.global_position += _principale.mondo.get_canvas_transform().basis_xform_inv(in_gioco)
			await _fotogrammi(4)
		var sbiadito := hud.tasto_trasparenza("salta") < 0.5 and hud.qualcuno_sotto_i_tasti() >= 1
		# Le cose vere della stanza sotto quel tasto (un barile della cripta) lo terrebbero trasparente anche dopo: per
		# questo controllo si nascondono e poi si rimettono (riga 46: falliva per il barile, non per il tasto).
		var tolti: Array = []
		for gruppo: String in ["rompibili", "casse", "porte", "interagibili"]:
			for n: Node in get_tree().get_nodes_in_group(gruppo):
				if n is Node2D and (n as Node2D).visible and n != nascosto \
						and hud.tasto_sopra("salta", _principale.schermo_da_mondo((n as Node2D).global_position + Vector2(0, -12))):
					(n as Node2D).visible = false
					tolti.append(n)
		var dove: Vector2 = _principale.schermo_da_mondo(nascosto.centro())
		nascosto.global_position += Vector2(4000, 0)
		await _fotogrammi(20)
		var tornato := is_equal_approx(hud.tasto_trasparenza("salta"), 1.0)
		_verifica("tasti a schermo: un nemico sotto un tasto lo rende trasparente, poi torna pieno", sbiadito and tornato,
				"tasto %s, nemico %s, sbiadito %s, tornato %s" % [centro, dove, sbiadito, tornato])
		for n: Node in tolti:
			if is_instance_valid(n):
				(n as Node2D).visible = true
		nascosto.queue_free()
		# Lo stesso con un forziere ancora chiuso (revisione 0.1.56: «Colpo» copriva il forziere del salone).
		var chiuso: Forziere = null
		for n: Node in get_tree().get_nodes_in_group("forzieri"):
			if n is Forziere and not (n as Forziere).aperto:
				chiuso = n
				break
		var sbiadito_f := false
		if chiuso != null:
			var posto_prima := chiuso.global_position
			for giro in 20:
				var scarto_f: Vector2 = centro - _principale.schermo_da_mondo(chiuso.global_position + Vector2(0, -12))
				var in_gioco_f: Vector2 = scarto_f * (_principale._filtro.size / _principale._vista.size)
				chiuso.global_position += _principale.mondo.get_canvas_transform().basis_xform_inv(in_gioco_f)
				await _fotogrammi(4)
			sbiadito_f = hud.tasto_trasparenza("salta") < 0.5
			chiuso.global_position = posto_prima
			await _fotogrammi(20)
		_verifica("tasti a schermo: un forziere chiuso sotto un tasto lo rende trasparente", sbiadito_f,
				"forziere %s" % [chiuso])
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("tasti a schermo: un nemico sotto un tasto lo rende trasparente, poi torna pieno")
	Controlli.touch = touch_prima
	hud.call("_aggiorna_touch")

	# Niente rettangoli neri pieni sullo schermo in nessuna zona (solo con lo schermo vero).
	if DisplayServer.get_name() != "headless":
		var neri: Array = []
		for z: Array in Stanza.ZONE_FOTO:
			await _sposta(z[1])
			await _fotogrammi(60)
			await RenderingServer.frame_post_draw
			for r: Rect2 in _rettangoli_neri(get_viewport().get_texture().get_image()):
				neri.append("%s %s" % [z[0], r])
		_verifica("schermo: nessun rettangolo nero pieno in nessuna zona", neri.is_empty(), str(neri))
		# La fessura del montacarichi a piattaforma alzata non è una striscia quasi nera (revisione 0.1.56: luminosità 8
		# contro 20 del pavimento, sotto la soglia dei rettangoli neri pieni ma letta come un buco disegnato male).
		# Stanza nuova e nemici in tregua: nel giro delle zone chi gioca può morire e la stanza ricomincia (mc liberato).
		_principale.ricomincia_stanza()
		await _fotogrammi(20)
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			(n as Nemico).tregua(true)
		var mc: Node = _principale.stanza.meccanismi["montacarichi"]
		await _sposta(Vector2(mc.position.x - 60.0, Stanza.PAVIMENTO - 2.0))
		for i in 700:
			if not is_instance_valid(mc) or mc.call("fermo_in_alto"):
				break
			await _fotogrammi(1)
		if not is_instance_valid(mc):
			mc = _principale.stanza.meccanismi["montacarichi"]
		await _fotogrammi(4)
		await RenderingServer.frame_post_draw
		var schermo := get_viewport().get_texture().get_image()
		if schermo.is_compressed():
			schermo.decompress()
		var lum := func(punto: Vector2) -> float:
			var somma := 0.0
			var p: Vector2 = _principale.schermo_da_mondo(punto) * (Vector2(schermo.get_size()) / get_viewport().get_visible_rect().size)
			for dx in range(-6, 7, 3):
				var c := schermo.get_pixelv(Vector2i(clampi(int(p.x) + dx, 0, schermo.get_width() - 1),
						clampi(int(p.y), 0, schermo.get_height() - 1)))
				somma += c.get_luminance()
			return somma / 5.0
		var nel_vano: float = lum.call(Vector2(mc.position.x, Stanza.PAVIMENTO + 4.0))
		var accanto: float = lum.call(Vector2(mc.position.x - 70.0, Stanza.PAVIMENTO + 4.0))
		_verifica("la fessura del montacarichi non è una striscia nera", mc.call("fermo_in_alto") and nel_vano > accanto * 0.5,
				"vano %.3f, pavimento accanto %.3f" % [nel_vano, accanto])
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("nessun rettangolo nero pieno nelle zone")
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


func _altezza_foglio(nome: String) -> float:
	# Altezza visibile (pixel pieni) in pixel di gioco, nel primo fotogramma della posa da fermo (o del primo).
	var posa := _posa_foglio(nome)
	var img: Image = posa[0]
	var rett: Rect2i = posa[1]
	var alto := -1
	var basso := -1
	for y in range(rett.position.y, rett.end.y):
		for x in range(rett.position.x, rett.end.x):
			if img.get_pixel(x, y).a > 0.4:
				if alto < 0:
					alto = y
				basso = y
				break
	return float(basso - alto + 1) / float(posa[2]) if alto >= 0 else 0.0


func _posa_foglio(nome: String) -> Array:
	# [immagine, rettangolo del primo fotogramma della posa da fermo (o del primo), densità del foglio].
	var voce := SpriteAnimato.foglio(nome)
	var dati: Dictionary = voce["dati"]
	var img := ((voce["texture"] as CanvasTexture).diffuse_texture as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var indice := 0
	var anim: Dictionary = dati.get("animazioni", {})
	for posa: String in ["fermo", "cammina"]:
		if anim.has(posa) and not (anim[posa]["frame"] as Array).is_empty():
			indice = int(anim[posa]["frame"][0])
			break
	var rett: Rect2i
	if dati.has("fotogrammi"):
		var f: Array = dati["fotogrammi"][indice]
		rett = Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3]))
	else:
		var cella := Vector2i(int(dati["cella"][0]), int(dati["cella"][1]))
		var colonne := maxi(1, img.get_width() / cella.x)
		rett = Rect2i(Vector2i(indice % colonne, indice / colonne) * cella, cella)
	return [img, rett, int(dati.get("densita", 1))]


func _prova_proporzioni() -> void:
	# Issue #3: una scala unica per tutto (Stanza.PIXEL_PER_METRO: un umano di 1,8 m è alto 45 pixel di gioco).
	# Ogni foglio ha un'altezza ammessa in metri; chi esce dalla sua misura è fuori scala.
	var fuori: Array = []
	var misure := {}
	for nome: String in Stanza.MISURE_VERE:
		var metri: Array = Stanza.MISURE_VERE[nome]
		var alto := _altezza_foglio(nome) / Stanza.PIXEL_PER_METRO
		misure[nome] = snappedf(alto, 0.01)
		if alto < float(metri[0]) or alto > float(metri[1]):
			fuori.append("%s %.2f m (ammessi %.1f-%.1f)" % [nome, alto, metri[0], metri[1]])
	_verifica("proporzioni: ogni cosa nella sua misura rispetto alla scala unica", fuori.is_empty()
			and misure.size() >= 20, str(fuori) if not fuori.is_empty() else str(misure))
	# Ciò che tocca il gioco: la cassa disegnata alta come il suo corpo (chi ci sale sopra non ci affonda dentro),
	# il forziere largo quanto dicono i nemici che lo scansano, il mimic grande come il forziere che imita.
	var cassa := _altezza_foglio("cassa")
	var forziere := _altezza_foglio("forziere")
	_verifica("proporzioni: cassa alta come il suo corpo, mimic come il forziere", absf(cassa - 32.0) <= 7.0
			and absf(_altezza_foglio("mimic") - forziere) <= 2.0, "cassa %.0f px, forziere %.0f, mimic %.0f" % [cassa, forziere,
			_altezza_foglio("mimic")])


# Armonia (ROADMAP 11.2, 0.1.46): stessa densità di pixel per tutto e colori nella stessa famiglia (base grigia e
# spenta, un solo accento). Gli accenti voluti (pozioni, oro) sono le sole eccezioni ai colori.
const ARMONIA_ACCENTI := ["pozione_salute", "pozione_stamina", "pozione_mana", "pozione_velocita", "forziere_oro"]
const ARMONIA_CROMA_MAX := 0.16      # colore medio (massimo - minimo dei canali) dei pixel pieni
const ARMONIA_LUCE := [0.10, 0.45]   # luminosità media dei pixel pieni: né sparire al buio né brillare
const ARMONIA_FIGURE := ["scheletro", "mago", "arciere", "bestione", "saltatore", "pipistrello", "mimic"]


func _colori_posa(nome: String) -> Vector2:
	# (luminosità media, colore medio) dei pixel pieni del primo fotogramma della posa da fermo.
	var posa := _posa_foglio(nome)
	var img: Image = posa[0]
	var rett: Rect2i = posa[1]
	var luce := 0.0
	var croma := 0.0
	var pieni := 0
	for y in range(rett.position.y, rett.end.y):
		for x in range(rett.position.x, rett.end.x):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				luce += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				croma += maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
				pieni += 1
	return Vector2(luce, croma) / float(maxi(1, pieni))


func _prova_armonia() -> void:
	var senza_doppia: Array = []
	var stonati: Array = []
	var nomi: Array = []
	for file: String in DirAccess.get_files_at("res://arte/sprite"):
		if not file.ends_with(".json") or file.ends_with(SpriteAnimato.SUFFISSO_DOPPIA + ".json"):
			continue
		var nome := file.get_basename()
		if nome == "protagonista":   # figura viva: la doppia definizione la fa FiguraViva
			continue
		nomi.append(nome)
		if not SpriteAnimato.ha_doppia(nome):
			senza_doppia.append(nome)
		else:
			var uno: Dictionary = SpriteAnimato.foglio(nome)["dati"]
			var due: Dictionary = SpriteAnimato.foglio(nome + SpriteAnimato.SUFFISSO_DOPPIA)["dati"]
			# Stessa grandezza nel gioco, entro il 15% (il ritaglio segue i pixel pieni: nella definizione normale le
			# parti più sottili di mezzo pixel spariscono). Dardo, ascia da lancio e arco della balestra sono sottili: lì conta la densità.
			var largo := absf(float(due["cella"][0]) * 0.5 - float(uno["cella"][0])) / float(uno["cella"][0])
			var alto := absf(float(due["cella"][1]) * 0.5 - float(uno["cella"][1])) / float(uno["cella"][1])
			if int(due.get("densita", 1)) != 2 or (not nome in ["dardo", "balestra", "freccia", "ascia_lancio"] and (largo > 0.15 or alto > 0.15)):
				senza_doppia.append(nome + " (doppia sbagliata)")
		if nome in ARMONIA_ACCENTI or nome.begins_with("muro") or nome in ["fondamenta", "lastra", "lastra_crepata"]:
			continue
		var m := _colori_posa(nome)
		if m.y > ARMONIA_CROMA_MAX or m.x < float(ARMONIA_LUCE[0]) or m.x > float(ARMONIA_LUCE[1]):
			stonati.append("%s luce %.2f colore %.2f" % [nome, m.x, m.y])
	_verifica("armonia: ogni foglio ha la doppia definizione (stessa densità di pixel per tutto)",
			senza_doppia.is_empty() and nomi.size() >= 50, str(senza_doppia) if not senza_doppia.is_empty() else "%d fogli" % nomi.size())
	_verifica("armonia: colori nella stessa famiglia (base spenta, accenti solo dove voluti)", stonati.is_empty(),
			str(stonati) if not stonati.is_empty() else "ok")
	# I colori dei nemici fatti col manichino valgono davvero (dalla 0.1.40 alla 0.1.45 non valevano: balestriere
	# scuro la metà, sepolti senza la pelle chiara).
	var scuri: Array = []
	for nome: String in ARMONIA_FIGURE:
		var l := _colori_posa(nome).x
		if l < float(ARMONIA_LUCE[0]) + 0.02:
			scuri.append("%s %.2f" % [nome, l])
	_verifica("armonia: i nemici si leggono al buio (colori del manichino applicati)", scuri.is_empty(), str(scuri))


func _riempimento(s: Sprite2D) -> float:
	var tex := s.texture
	if tex is CanvasTexture:
		tex = (tex as CanvasTexture).diffuse_texture
	if tex == null:
		return 0.0
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var r := Rect2i(s.region_rect) if s.region_enabled else Rect2i(Vector2i.ZERO, img.get_size())
	var pieni := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				pieni += 1
	return float(pieni) / maxf(1.0, float(r.size.x * r.size.y))


func _prova_figure() -> void:
	# Grafica, tappa 2 (0.1.37): personaggio e nemici in doppia definizione, fogli ritagliati.
	var nomi := ["scheletro", "mago", "arciere", "bestione", "saltatore", "pipistrello", "mimic"]
	var problemi: Array = []
	for nome: String in nomi:
		var uno: Dictionary = SpriteAnimato.foglio(nome)["dati"]
		if not SpriteAnimato.ha_doppia(nome):
			problemi.append(nome + ": manca _x2")
			continue
		var due: Dictionary = SpriteAnimato.foglio(nome + SpriteAnimato.SUFFISSO_DOPPIA)["dati"]
		if int(due.get("densita", 1)) != 2 or int(due["cella"][1]) != int(uno["cella"][1]) * 2:
			problemi.append(nome + ": densità o cella")
		# Stessi tempi di gioco: stesse animazioni, stessi fotogrammi, stessi fps.
		for anim: String in uno["animazioni"]:
			var a: Dictionary = uno["animazioni"][anim]
			var b: Dictionary = (due["animazioni"] as Dictionary).get(anim, {})
			if b.is_empty() or (a["frame"] as Array).size() != (b["frame"] as Array).size() or not is_equal_approx(float(a["fps"]), float(b["fps"])):
				problemi.append("%s: tempi di %s" % [nome, anim])
		# Ogni fotogramma ritagliato sta nel foglio ed è largo uguale ai due lati dei piedi (girato non si sposta).
		for dati: Dictionary in [uno, due]:
			var tex: Texture2D = (SpriteAnimato.foglio(nome if dati == uno else nome + SpriteAnimato.SUFFISSO_DOPPIA)["texture"] as CanvasTexture).diffuse_texture
			var fotogrammi: Array = dati.get("fotogrammi", [])
			var px := float(dati["piedi"][0])
			for r: Array in fotogrammi:
				if r[0] < 0 or r[1] < 0 or r[0] + r[2] > tex.get_width() or r[1] + r[3] > tex.get_height() \
						or absf(2.0 * (px - float(r[4])) - float(r[2])) > 1.0:
					problemi.append("%s: rettangolo %s" % [nome, r])
					break
			if fotogrammi.is_empty():
				problemi.append(nome + ": foglio non ritagliato")
	_verifica("figure: ogni nemico ha il foglio doppio, con gli stessi tempi e i fotogrammi ritagliati", problemi.is_empty(), str(problemi))
	# Il foglio ritagliato pesa meno di quello a celle intere: scheletro sotto 1 milione di pixel.
	var tex_s: Texture2D = (SpriteAnimato.foglio("scheletro")["texture"] as CanvasTexture).diffuse_texture
	_verifica("figure: fogli ritagliati più leggeri", tex_s.get_width() * tex_s.get_height() < 1000000, "%dx%d" % [tex_s.get_width(), tex_s.get_height()])
	# Risoluzione del mondo: al doppio solo con figure dettagliate, ×2 o più e risoluzione interna piena.
	var finestra := Vector2i(2992, 1344)
	var vecchia: String = Impostazioni.leggi("grafica/qualita")
	Impostazioni.scegli_qualita("alta")
	await _fotogrammi(4)
	var piena := Dispositivo.risoluzione_interna(finestra)
	Impostazioni.scrivi("grafica/risoluzione", 0.5)
	var meta := Dispositivo.risoluzione_interna(finestra)
	Impostazioni.scrivi("grafica/risoluzione", 1.0)
	Impostazioni.scrivi("grafica/figure", 0)
	await _fotogrammi(4)
	var senza := Dispositivo.risoluzione_interna(finestra)
	_verifica("figure: sul Pixel in alta il mondo si disegna al doppio", int(piena["densita"]) == 2 and piena["resa"] == (piena["dimensione"] as Vector2i) * 2
			and int(meta["densita"]) == 1 and int(senza["densita"]) == 1 and senza["resa"] == senza["dimensione"], "%s %s %s" % [piena, meta, senza])
	# Riga 54 (issue #25): mondo a metà esatta dello schermo, ×2 (Pixel 1496×672, Odin 960×540), anche in bassa.
	Impostazioni.scrivi("grafica/figure", -1)
	Impostazioni.scegli_qualita("bassa")
	await _fotogrammi(4)
	var pixel := Dispositivo.risoluzione_interna(Vector2i(2992, 1344))
	var odin := Dispositivo.risoluzione_interna(Vector2i(1920, 1080))
	var piccolo := Dispositivo.risoluzione_interna(Vector2i(1280, 720))
	_verifica("scala ×2: il mondo a metà dello schermo anche in bassa (Pixel 1496×672, Odin 960×540, 720p 640×360)",
			pixel["resa"] == Vector2i(1496, 672) and odin["resa"] == Vector2i(960, 540) and piccolo["resa"] == Vector2i(640, 360),
			"%s %s %s" % [pixel["resa"], odin["resa"], piccolo["resa"]])
	Impostazioni.scegli_qualita("alta")
	Impostazioni.scrivi("grafica/figure", 0)
	await _fotogrammi(4)
	# Cambio dal vivo: nemici, personaggio e mondo passano all'altra definizione senza cambiare grandezza né animazione.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var n: Nemico = null
	for x: Node in get_tree().get_nodes_in_group("nemici"):
		if x is Nemico and (x as Nemico).tipo == "scheletro":
			n = x
			break
	var g := _g()
	var misure := {}
	for scelta in [0, 1]:
		Impostazioni.scrivi("grafica/figure", scelta)
		await _fotogrammi(4)
		var attesa := 2 if scelta == 1 and float(_principale.get("_scala")) >= 4.0 else 1   # riga 54
		var mondo_vp: SubViewport = _principale.mondo
		misure[scelta] = {
			"densita": SpriteAnimato.densita_figure, "nemico": n.sprite.densita_px if n != null else -1,
			"figura": (g.sprite as FiguraViva).anteprima().get_size().y, "scala": g.sprite.scale.y,
			"anim": n.sprite.animazione if n != null else "", "mondo": mondo_vp.size.y, "attesa": attesa,
		}
		_verifica("figure: %s, densità %d" % ["dettagliate" if scelta == 1 else "normali", attesa],
				SpriteAnimato.densita_figure == attesa and (n == null or n.sprite.densita_px == attesa)
				and int((g.sprite as FiguraViva).anteprima().get_size().y) == 96 * attesa and is_equal_approx(g.sprite.scale.y, 1.0 / attesa)
				and ((attesa == 1 and mondo_vp.size_2d_override == Vector2i.ZERO) or (attesa == 2 and mondo_vp.size.y == mondo_vp.size_2d_override.y * 2)),
				str(misure[scelta]))
	if n != null:
		# Stesso fotogramma nei due fogli: alto uguale in pixel di gioco (senza i 2 pixel di margine del foglio).
		var idx := int((n.sprite.get("_anim")["frame"] as Array)[n.sprite.fotogramma])
		var r1: Array = SpriteAnimato.foglio("scheletro")["dati"]["fotogrammi"][idx]
		var r2: Array = SpriteAnimato.foglio("scheletro" + SpriteAnimato.SUFFISSO_DOPPIA)["dati"]["fotogrammi"][idx]
		var alto1 := float(r1[3]) - 4.0
		var alto2 := (float(r2[3]) - 4.0) / 2.0
		_verifica("figure: il nemico resta grande uguale e con la stessa animazione",
				absf(alto1 - alto2) <= 1.5 and misure[0]["anim"] == misure[1]["anim"], "%.1f %.1f %s" % [alto1, alto2, misure])
	# Contorno chiaro dell'accessibilità e ombra: spessore e sfocatura in pixel di gioco.
	_verifica("figure: contorno e ombra seguono la densità", float(Effetti.materiale_contorno(Color.WHITE, 2).get_shader_parameter("spessore")) == 2.0
			and float(Ombra.materiale(2).get_shader_parameter("densita")) == 2.0 and Ombra.materiale(2).shader == Ombra.materiale(1).shader)
	Impostazioni.scrivi("grafica/figure", -1)
	Impostazioni.scegli_qualita(vecchia)
	await _fotogrammi(6)


# Lunghezze vere delle armi in mano, in metri (umano di 1,8 m): spade a una mano 0,7-1,25, pugnali 0,25-0,55, spadoni
# 1,1-1,9, asce a una mano 0,45-1,1, bipenni 0,8-1,7, bastoni 1,2-2,1, bacchette 0,25-0,7.
const LUNGHEZZE_ARMI := {"spada": [0.7, 1.25], "stocco": [0.7, 1.3], "spada_bronzo": [0.6, 1.2], "pugnale": [0.25, 0.55],
		"spadone": [1.1, 1.9], "ascia": [0.45, 1.1], "ascia_bronzo": [0.45, 1.1], "bipenne": [0.8, 1.7], "bastone": [1.2, 2.1],
		"bacchetta": [0.25, 0.7]}


func _prova_lama_avanti(m: Node, sk: Skeleton3D) -> void:
	# Riga 49 (issue #25): nelle clip a mani vuote (camminata, corsa, nuoto, attese) l'arma in mano punta in avanti, mai
	# indietro, di lato o a picco verso terra, in tutte e due le mani (la sinistra non nelle clip dello scudo). Si misura la
	# spada vera (punta e manico del modello) sullo scheletro in posa, non il verso calcolato dal generatore.
	var crea: GDScript = load("res://strumenti/crea_manichino.gd")
	var lettore := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var rovesciate: Array = []
	var clip_viste := 0
	# Controllo da capo (riga 49): tutte le lame e le asce a una mano, non solo la spada.
	var coppie: Array = []
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("punta") and String(mi.get_meta("fonte", "")) in ["spada", "stocco", "spada_bronzo", "pugnale", "ascia", "ascia_bronzo"]:
			coppie.append([String(mi.name), "hand_l" if "Offhand" in String(mi.name) else "hand_r"])
	for coppia: Array in coppie:
		var spada := m.find_child(coppia[0], true, false) as MeshInstance3D
		var mano := sk.find_bone(coppia[1])
		var punta: Vector3 = spada.get_meta("punta")
		var asse := 0 if absf(punta.x) > 0.5 else (1 if absf(punta.y) > 0.5 else 2)
		var aabb := spada.mesh.get_aabb()
		var cima_l := aabb.get_center() + punta * aabb.size[asse] * 0.5
		var fondo_l := aabb.get_center() - punta * aabb.size[asse] * 0.5
		for clip: String in lettore.get_animation_list():
			if not crea.call("_clip_a_mani_vuote", clip) or (coppia[1] == "hand_l" and "Shield" in clip):
				continue
			clip_viste += 1
			var a := lettore.get_animation(clip)
			for passo in 8:
				var t := a.length * passo / 8.0
				sk.reset_bone_poses()
				for tr in a.get_track_count():
					if a.track_get_type(tr) != Animation.TYPE_ROTATION_3D:
						continue
					var osso := sk.find_bone(String(a.track_get_path(tr)).get_slice(":", 1))
					if osso >= 0:
						sk.set_bone_pose_rotation(osso, a.rotation_track_interpolate(tr, t))
				var in_mano := _posa_globale(sk, mano) * spada.transform
				var verso := (in_mano * cima_l - in_mano * fondo_l).normalized()
				if verso.z < 0.5 or verso.y < -0.4 or verso.y > 0.65 or absf(verso.x) > 0.55:
					rovesciate.append("%s %s %s@%.2f %s" % [coppia[0], coppia[1], clip, t, verso.snapped(Vector3.ONE * 0.01)])
					break
	sk.reset_bone_poses()
	_verifica("armi: nelle clip a mani vuote la lama punta in avanti in tutte e due le mani, per ogni lama e ascia (%d armi)" % coppie.size(),
			clip_viste >= 20 and coppie.size() >= 4 and rovesciate.is_empty(), "%d clip, rovesciate %s" % [clip_viste, rovesciate.slice(0, 8)])


static func _posa_globale(sk: Skeleton3D, osso: int) -> Transform3D:
	# Posa di un osso calcolata a mano risalendo i genitori (fuori dall'albero lo scheletro non si aggiorna da solo).
	var t := Transform3D.IDENTITY
	while osso >= 0:
		t = Transform3D(Basis(sk.get_bone_pose_rotation(osso)).scaled(sk.get_bone_pose_scale(osso)), sk.get_bone_pose_position(osso)) * t
		osso = sk.get_bone_parent(osso)
	return t


func _prova_impugnature(sk: Skeleton3D) -> void:
	# Issue #1 (Vincenzo, 0.1.40 sul Pixel): la spada era tenuta dalla punta. Ogni arma: manico in mano, punta verso
	# fuori; la forma lo conferma (guardia delle lame vicino alla mano, testa di asce e bastoni dalla parte della punta).
	var crea: GDScript = load("res://strumenti/crea_manichino.gd")
	var lame := ["spada", "stocco", "spadone", "spada_bronzo", "pugnale"]
	var teste := ["ascia", "ascia_bronzo", "bipenne", "bastone"]
	var armi := 0
	var storte: Array = []
	var misure: Array = []
	var fuori_scala: Array = []
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("punta"):
			continue
		armi += 1
		var punta: Vector3 = mi.get_meta("punta")
		var asse := 0 if absf(punta.x) > 0.5 else (1 if absf(punta.y) > 0.5 else 2)
		var aabb := mi.mesh.get_aabb()
		var mezzo := punta * aabb.size[asse] * 0.5
		var cima := mi.transform * (aabb.get_center() + mezzo)     # nello spazio dell'osso della mano
		var fondo := mi.transform * (aabb.get_center() - mezzo)
		var lungo := cima.distance_to(fondo)
		# La mano (origine dell'osso, al polso) stringe l'impugnatura: il punto dell'arma più vicino sta entro un palmo,
		# nel primo 40% dal manico (non l'asse della scatola: nelle asce la testa lo sposta di lato).
		var t := 1.0
		var dall_asse := 9.0
		for sup in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(sup)[Mesh.ARRAY_VERTEX]:
				var q := mi.transform * p
				if q.length() < dall_asse:
					dall_asse = q.length()
					t = clampf((q - fondo).dot(cima - fondo) / (lungo * lungo), 0.0, 1.0)
		var fonte := String(mi.get_meta("fonte"))
		# L'arco si tiene nel mezzo (riga 51): presa fra il 40% e il 60%, nessuna punta da allontanare dal polso.
		var ok := (cima.length() > fondo.length() and t < 0.4 or fonte == "arco" and absf(t - 0.5) < 0.1) and dall_asse < 0.18
		if fonte in lame or fonte in teste:
			var prof: Array = crea.profilo_arma(mi.mesh, asse)
			var k := 0
			for i in prof.size():
				if prof[i] > prof[k]:
					k = i
			var verso_punta := k * 2 >= prof.size() if punta[asse] > 0 else k * 2 < prof.size()
			ok = ok and (verso_punta if fonte in teste else not verso_punta)
		if not ok:
			storte.append("%s (%s) t %.2f asse %.2f" % [mi.name, fonte, t, dall_asse])
		# Resto della 11.1 (riga 6 della roadmap): ogni arma alla stessa scala del corpo (umano di 1,8 m), con la sua
		# lunghezza vera in metri dentro una tolleranza dichiarata per tipo (fonte del modello).
		misure.append("%s %.2f" % [fonte, lungo])
		if LUNGHEZZE_ARMI.has(fonte):
			var limiti: Array = LUNGHEZZE_ARMI[fonte]
			if lungo < float(limiti[0]) or lungo > float(limiti[1]):
				fuori_scala.append("%s (%s) %.2f m, ammessi %.2f-%.2f" % [mi.name, fonte, lungo, limiti[0], limiti[1]])
	_verifica("armi impugnate dal manico con la punta verso fuori", armi >= 16 and storte.is_empty(), "%d armi, storte %s" % [armi, storte])
	_verifica("armi alla stessa scala del corpo (lunghezza vera per tipo)", fuori_scala.is_empty(),
			"fuori scala %s; misure %s" % [str(fuori_scala), ", ".join(misure)])
	# Elmi e cappelli sull'osso della testa e dritti (l'alto del modello verso l'alto a riposo); vestiti legati allo scheletro.
	var fuori_posto: Array = []
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		var attacco := mi.get_parent() as BoneAttachment3D
		if attacco == null:
			if mi.get_parent() == sk and (mi.skin == null or mi.skin.get_bind_count() == 0):
				fuori_posto.append(String(mi.name) + ": non segue il corpo")
			continue
		if not mi.has_meta("fonte") or mi.has_meta("punta"):
			continue
		var osso := sk.find_bone(attacco.bone_name)
		var a_riposo := sk.get_bone_global_rest(osso) * mi.transform
		var testa := String(attacco.bone_name) == "Head"
		if testa and a_riposo.basis.y.normalized().dot(Vector3.UP) < 0.7:
			fuori_posto.append(String(mi.name) + ": girato")
		if testa and a_riposo.origin.distance_to(sk.get_bone_global_rest(osso).origin) > 0.25:
			fuori_posto.append(String(mi.name) + ": lontano dalla testa")
		if not testa and not String(attacco.bone_name).begins_with("hand"):
			fuori_posto.append(String(mi.name) + ": sull'osso " + attacco.bone_name)
	_verifica("armature al loro posto e nel verso giusto", fuori_posto.is_empty(), str(fuori_posto))


func _prova_quaternius() -> void:
	# Grafica, tappa 2 seconda parte (0.1.38): il Non Narrato col corpo Quaternius (proporzioni vere).
	var m := (load(FiguraViva.MANICHINO) as PackedScene).instantiate()
	var sk := m.get_node("Rig/Skeleton3D") as Skeleton3D
	_verifica("quaternius: scheletro con proporzioni vere (dita, clavicole, bacino)", sk.get_bone_count() >= 60
			and sk.find_bone("pelvis") >= 0 and sk.find_bone("hand_r") >= 0 and sk.find_bone("index_01_l") >= 0, str(sk.get_bone_count()))
	# Ogni azione di gioco, gruppo di mosse e prova del menu ha la sua clip nel manichino.
	var figura: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/figure/protagonista.json"))
	var lettore := m.get_node("AnimationPlayer") as AnimationPlayer
	var mancanti: Array = []
	var clip: Array = []
	for a: Dictionary in figura["animazioni"] + figura["prove"]:
		clip.append(a["clip"])
	for g: Dictionary in (figura["mosse"] as Dictionary).values():
		for c: Dictionary in (g["animazioni"] as Dictionary).values():
			if c.has("clip"):
				clip.append(c["clip"])
	for c: String in clip:
		if not lettore.has_animation(c):
			mancanti.append(c)
	_verifica("quaternius: ogni clip c'è (UAL e KayKit adattate)", mancanti.is_empty() and not figura.has("ossa"), str(mancanti))
	# Le clip KayKit adattate muovono le ossa Quaternius e chiudono le dita sull'impugnatura.
	var adattata := lettore.get_animation("KK_Dodge_Backward")
	var dita := adattata.find_track(NodePath("Rig/Skeleton3D:index_01_r"), Animation.TYPE_ROTATION_3D) >= 0
	var gomito := adattata.find_track(NodePath("Rig/Skeleton3D:lowerarm_r"), Animation.TYPE_ROTATION_3D) >= 0
	_verifica("quaternius: animazioni KayKit adattate allo scheletro nuovo", dita and gomito
			and adattata.find_track(NodePath("Rig/Skeleton3D:lowerarm.r"), Animation.TYPE_ROTATION_3D) < 0)
	# Mantelli generati, legati a petto, bacino e cosce; testa scoperta senza il corpo sotto i vestiti.
	var mantello := sk.get_node_or_null("Mantello__Viandante") as MeshInstance3D
	var testa := sk.get_node_or_null("Corpo__Testa") as MeshInstance3D
	# Solo i triangoli della testa: il punto più basso usato sta sopra le spalle.
	var testa_ok := testa != null and testa.mesh.get_surface_count() > 0
	var basso := 9.0
	if testa_ok:
		var arr := testa.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			basso = minf(basso, v[i].y)
		testa_ok = basso > 1.3
	_verifica("quaternius: mantelli legati alle ossa e testa scoperta solo testa", mantello != null and mantello.skin != null
			and mantello.skin.get_bind_count() == 4 and testa_ok, "punto più basso della testa %.2f" % basso)
	# Nemici nello stesso stile (0.1.39): fatti col manichino, ogni pezzo e ogni clip c'è, fogli in doppia definizione.
	var fogli: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/render_sprite.json"))
	var problemi: Array = []
	var visti := 0
	for voce: Dictionary in fogli["voci"]:
		if not ["scheletro", "mago", "arciere", "bestione", "saltatore"].has(voce["nome"]):
			continue
		visti += 1
		if voce.get("scena", "") != FiguraViva.MANICHINO:
			problemi.append(voce["nome"] + ": non usa il manichino")
		for p: String in voce.get("mostra", []):
			if m.find_child(p, true, false) == null:
				problemi.append(voce["nome"] + ": manca " + p)
		for a: Dictionary in voce["animazioni"]:
			if not lettore.has_animation(a["clip"]):
				problemi.append(voce["nome"] + ": manca la clip " + a["clip"])
		if not SpriteAnimato.ha_doppia(voce["nome"]):
			problemi.append(voce["nome"] + ": manca il foglio doppio")
	_verifica("quaternius: nemici fatti coi pezzi e le animazioni del protagonista", visti == 5 and problemi.is_empty(), str(problemi))
	# Armi, scudi ed elmi nello stile nuovo (0.1.40): ogni pezzo KayKit di armi ed elmi è stato rifatto, con una forma vera.
	var rifatti := 0
	var vuoti: Array = []
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("fonte"):
			rifatti += 1
			if mi.mesh == null or mi.mesh.get_surface_count() == 0 or mi.mesh.get_aabb().size.length() < 0.05:
				vuoti.append(String(mi.name))
	var fogli_nuovi := true
	for n: String in ["pipistrello", "pozione_salute", "dardo", "munizioni_frecce"]:
		var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % n))
		fogli_nuovi = fogli_nuovi and typeof(dati) == TYPE_DICTIONARY
	var pozione: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/pozione_salute.json"))
	_verifica("armi, scudi ed elmi rifatti nello stile nuovo; pozioni, pipistrello e munizioni nuovi", rifatti >= 30 and vuoti.is_empty()
			and fogli_nuovi and (pozione["animazioni"] as Dictionary).has("grande"), "%d rifatti, vuoti %s" % [rifatti, vuoti])
	# Ambienti e arredi nello stesso stile (0.1.41): muri, pavimenti e oggetti della stanza dai modelli Quaternius e Poly Haven.
	var vecchi: Array = []
	for voce: Dictionary in fogli["voci"]:
		if String(voce["nome"]).begins_with("muro") or voce["nome"] in ["lastra", "fondamenta", "pilastro", "torcia", "cassa", "barile", "forziere", "forziere_oro", "mimic", "braciere", "stendardo"]:
			if not JSON.stringify(voce).contains("sorgenti3d/ambienti/"):
				vecchi.append(voce["nome"])
	var arredi_mancanti: Array = []
	for a: Array in Stanza.ARREDI:
		if typeof(JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % a[0]))) != TYPE_DICTIONARY \
				or not ResourceLoader.exists("res://arte/sprite/%s.png" % a[0]):
			arredi_mancanti.append(a[0])
	_verifica("ambienti e arredi nello stile nuovo", vecchi.is_empty() and arredi_mancanti.is_empty() and Stanza.ARREDI.size() >= 15,
			"vecchi %s, arredi mancanti %s" % [vecchi, arredi_mancanti])
	_prova_impugnature(sk)
	_prova_lama_avanti(m, sk)
	m.free()
	# Nel gioco: un materiale per superficie, con rilievo (normali) e pieghe (occlusione) sulla giubba.
	var fv := _g().sprite as FiguraViva
	var giubba: Array = fv.get("_pezzi").get("Viandante__Giubba", [])
	var con_rilievo := false
	if not giubba.is_empty():
		var mat := (giubba[0] as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		con_rilievo = mat != null and mat.get_shader_parameter("usa_n") == 1.0 and mat.get_shader_parameter("usa_o") == 1.0
	var maniche: Array = fv.get("_pezzi").get("Viandante__Maniche", [])
	var due := not maniche.is_empty() and (maniche[2] as Array).size() == (maniche[0] as MeshInstance3D).mesh.get_surface_count() \
			and (maniche[0] as MeshInstance3D).mesh.get_surface_count() >= 2
	_verifica("quaternius: stoffa e pelle con i loro materiali, rilievo e pieghe", con_rilievo and due)


func _prova_forward_plus(_g_: Giocatore) -> void:   # issue #27: anche la parte 3D
	# Riga 53 (issue #25): Forward+ su tutti i dispositivi, telefoni compresi (prima Mobile).
	var pc := String(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	var telefono := String(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"))
	_verifica("grafica: Forward+ su computer e telefoni", pc == "forward_plus" and telefono == "forward_plus", "%s / %s" % [pc, telefono])
	# Issue #27: anche la parte 3D usa Forward+. Il manichino del protagonista si fotografa con luce ambiente e occlusione
	# ambientale (SSAO, solo Forward+) al posto di "senza luci"; le armi restano disegnate sopra al corpo.
	var camere := _g_.sprite.find_children("*", "Camera3D", true, false)
	var con_ssao := 0
	for c: Camera3D in camere:
		# SSAO acceso secondo il profilo (in "bassa" no, come le normali della figura).
		if c.environment != null and c.environment.ambient_light_energy > 0.9 \
				and c.environment.ssao_enabled == bool(Dispositivo.profilo.get("figura_normali", true)):
			con_ssao += 1
	var sopra := FiguraViva._shader_colore_sopra.code if FiguraViva._shader_colore_sopra != null else ""
	_verifica("grafica: il manichino del protagonista con luce ambiente e SSAO (Forward+), armi sempre sopra",
			con_ssao >= 1 and not FiguraViva.SHADER_COLORE.contains("unshaded") and sopra.contains("depth_test_disabled"),
			"%d camere con SSAO su %d" % [con_ssao, camere.size()])
	# Controllo da capo (riga 53): non solo il testo. Con lo schermo vero e Forward+, la foto del manichino con l'occlusione
	# ambientale accesa è diversa da quella con l'occlusione spenta (le pieghe e le giunture si scuriscono).
	if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus" and not camere.is_empty():
		var cam: Camera3D = camere[0]
		var env_prima := cam.environment
		var fig := _g_.sprite
		cam.environment = FiguraViva.ambiente_forward(true)
		fig.call("_ridisegna")
		await _fotogrammi(3)
		var con: Image = fig.call("immagine")
		cam.environment = FiguraViva.ambiente_forward(false)
		fig.call("_ridisegna")
		await _fotogrammi(3)
		var senza: Image = fig.call("immagine")
		cam.environment = env_prima
		fig.call("_ridisegna")
		var diversi := 0
		var pieni := 0
		for y in range(0, con.get_height(), 2):
			for x in range(0, con.get_width(), 2):
				var a := con.get_pixel(x, y)
				if a.a < 0.5:
					continue
				pieni += 1
				var b := senza.get_pixel(x, y)
				if absf(a.get_luminance() - b.get_luminance()) > 0.02:
					diversi += 1
		_verifica("grafica: sull'immagine del manichino l'occlusione ambientale (SSAO) si vede davvero",
				pieni > 50 and diversi > pieni / 50, "%d pixel diversi su %d" % [diversi, pieni])
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("forward+: occlusione ambientale vista sull'immagine del manichino", "serve lo schermo vero" if DisplayServer.get_name() == "headless" else "serve Forward+")
	var strumento := FileAccess.get_file_as_string("res://strumenti/render_sprite.gd")
	_verifica("grafica: i fogli si fotografano con luce ambiente e SSAO (Forward+), armi sempre sopra",
			strumento.contains("ssao_enabled = true") and strumento.contains("cull_back, depth_test_disabled, specular_disabled"),
			"")


func _prova_ui_viva(g: Giocatore) -> void:
	# Riga 58 (issue #25, punto 10): menu, titolo, schermata d'avvio e HUD non stanno fermi.
	# Menu e titolo: braci su scheda video accese e vento che cambia davvero nel tempo (la spinta delle braci varia).
	for nome: String in ["titolo", "menu"]:
		var radice: Node = _principale.titolo if nome == "titolo" else _principale.menu
		var particelle := radice.find_children("*", "GPUParticles2D", true, false)
		var acceso := not particelle.is_empty()
		for pt: GPUParticles2D in particelle:
			acceso = acceso and pt.emitting and pt.amount > 0 and pt.process_material != null
		# Il vento va e viene in 8 s: due soli campioni possono cadere vicini. Si guarda il campo in 5 s.
		var vento_a := INF
		var vento_b := -INF
		for i in 11:
			for pt: GPUParticles2D in particelle:
				var gx := (pt.process_material as ParticleProcessMaterial).gravity.x
				vento_a = minf(vento_a, gx)
				vento_b = maxf(vento_b, gx)
			await _fotogrammi(30)
		_verifica("%s: braci (particelle su scheda video) accese e vento che cambia nel tempo" % nome,
				acceso and vento_b - vento_a > 5.0, "%d gruppi, vento fra %.1f e %.1f" % [particelle.size(), vento_a, vento_b])
	# Avvio: la pupilla cambia posto e l'occhio sbatte (la palpebra scende a metà almeno una volta in dieci secondi).
	var a := Avvio.new()
	_principale.add_child(a)
	await _fotogrammi(170)
	var minimo := Vector2(INF, INF)
	var massimo := Vector2(-INF, -INF)
	var palpebra_minima := 1.0
	for i in 100:
		await _fotogrammi(6)
		minimo = minimo.min(a.sguardo)
		massimo = massimo.max(a.sguardo)
		palpebra_minima = minf(palpebra_minima, a.palpebra)
	_verifica("avvio: la pupilla si sposta di molti pixel e l'occhio sbatte",
			(massimo - minimo).x > 8.0 and palpebra_minima < 0.5, "sguardo %s..%s palpebra minima %.2f" % [minimo, massimo, palpebra_minima])
	a.queue_free()
	# HUD: con la vita alla soglia di pericolo della musica la barra batte (a intervalli: colpo e pausa); piena, no.
	var hud: Hud = _principale.hud
	var barre: Object = hud.get("_barre")
	var soglia := int((JSON.parse_string(FileAccess.get_file_as_string("res://dati/musica.json")) as Dictionary)["pericolo"]["vita"])
	g = _g()   # durante le attese una morte può aver rifatto la stanza: il giocatore passato non esiste più
	var vita_prima := g.vita
	var massima := Giocatore.VITA_MASSIMA
	var colpi: Array = []
	for vita: int in [massima, soglia, soglia + 1]:
		g.vita = vita
		g.vita_cambiata.emit(vita, massima)
		var alto := 0.0
		var basso := 1.0
		for i in 80:
			await _fotogrammi(1)
			alto = maxf(alto, barre.battito)
			basso = minf(basso, barre.battito)
		colpi.append([hud.vita_pulsa(), alto, basso])
	g.vita = vita_prima
	g.vita_cambiata.emit(vita_prima, massima)
	_verifica("hud: la barra della vita batte (colpo e pausa) alla soglia di pericolo, ferma con la vita piena o sopra la soglia",
			not colpi[0][0] and colpi[0][1] < 0.01 and colpi[1][0] and colpi[1][1] > 0.8 and colpi[1][2] < 0.05
			and not colpi[2][0] and colpi[2][1] < 0.01, str(colpi))


func _prova_profondita(_g_: Giocatore) -> void:
	# Riga 55 (issue #25): da 5 a 7 strati con velocità proprie (cielo, quattro strati lontani, muro di fondo, sagome davanti),
	# prospettiva atmosferica, lontano sfocato, nebbia e raggi fra gli strati, varchi del muro bucati davvero.
	var st: Stanza = _principale.stanza
	var strati := st.strati_lontani
	var velocita_crescenti := strati.size() >= 5
	for i in range(1, strati.size()):
		velocita_crescenti = velocita_crescenti and strati[i].scroll_scale.x > strati[i - 1].scroll_scale.x \
				and strati[i].z_index > strati[i - 1].z_index and strati[i].scroll_scale.x < 1.0
	var sagome := get_tree().get_nodes_in_group(Stanza.GRUPPO_SAGOME).size()
	_verifica("profondità: almeno 7 piani con velocità proprie (cielo, 4 strati lontani, muro, sagome davanti), dal lento al veloce",
			velocita_crescenti and sagome > 0, "%d strati, %d sagome" % [strati.size(), sagome])
	# Prospettiva atmosferica, misurata sui colori veri degli shader e non sulla formula: il lontano è più vicino al colore
	# della nebbia, più chiaro e meno contrastato del vicino.
	var nebbia: Color = Stanza.COLORI_ZONA[st.zona_tinta if st.zona_tinta != "" else "cripta"]
	var misure: Array = []
	var nodi := 0
	var raggi := 0
	var sfocati: Array = []
	for strato: Parallax2D in strati.slice(1):
		var m := strato.get_meta("materiale") as ShaderMaterial
		var ombra: Color = m.get_shader_parameter("ombra")
		var luce: Color = m.get_shader_parameter("luce")
		var media := ombra.lerp(luce, 0.5)
		misure.append([Vector3(media.r - nebbia.r, media.g - nebbia.g, media.b - nebbia.b).length(), luce.get_luminance() - ombra.get_luminance(), media.get_luminance()])
		sfocati.append(float(m.get_shader_parameter("raggio")))
		nodi += strato.get_child_count()
		for n: Node in strato.get_children():
			if n is Polygon2D and (n as Polygon2D).material is CanvasItemMaterial \
					and ((n as Polygon2D).material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
				raggi += 1
	var atmosfera := misure.size() >= 4
	for i in range(1, misure.size()):
		# misure[0] è il più lontano: avvicinandosi ci si allontana dalla nebbia, il contrasto cresce, la luce cala.
		atmosfera = atmosfera and misure[i][0] > misure[i - 1][0] and misure[i][1] > misure[i - 1][1] and misure[i][2] < misure[i - 1][2]
	_verifica("profondità: il lontano è più sbiadito, più chiaro e verso la nebbia, il vicino più scuro e contrastato", atmosfera, str(misure))
	_verifica("profondità: lo strato più lontano è sfocato, il più vicino è nitido", sfocati.size() >= 4 and sfocati[0] > 0.0
			and sfocati[sfocati.size() - 1] == 0.0 and sfocati[0] >= sfocati[1], str(sfocati))
	_verifica("profondità: nebbia e raggi fra gli strati, con pochi nodi (tessere ripetute)", raggi >= 2 and nodi < 60
			and strati.slice(1).all(func(x: Parallax2D) -> bool: return x.repeat_size.x > 0.0 and x.repeat_size.y > 0.0), "raggi %d, nodi %d" % [raggi, nodi])
	# Archi, grate, cancelli e brecce del muro hanno il buco vero al centro (dietro si vedono gli strati), il muro pieno no.
	var bucati: Array = []
	for nome: String in ["muro_arco", "muro_grata", "muro_cancello", "muro_varco", "muro", "muro_varco2"]:
		var img := ((SpriteAnimato.foglio(nome + SpriteAnimato.SUFFISSO_DOPPIA)["texture"] as CanvasTexture).diffuse_texture).get_image()
		if img.is_compressed():
			img.decompress()
		var trasparenti := 0
		for y in range(img.get_height() / 4, img.get_height() * 3 / 4):
			for x in range(img.get_width() / 4, img.get_width() * 3 / 4):
				if img.get_pixel(x, y).a < 0.1:
					trasparenti += 1
		bucati.append(trasparenti)
	_verifica("profondità: archi, grate, cancelli e brecce del muro sono bucati, il muro pieno no",
			bucati[0] > 300 and bucati[1] > 300 and bucati[2] > 300 and bucati[3] > 1500 and bucati[4] == 0 and bucati[5] > 1500, str(bucati))
	var brecce := 0
	for n: Node in st.get_children():
		if n is SpriteAnimato and str(n.get("_nome")).begins_with("muro_varco"):
			brecce += 1
	_verifica("profondità: nel muro di fondo ci sono brecce verso gli strati lontani", brecce >= 3, str(brecce))
	# Nessuna breccia coperta in parte da pietra disegnata davanti (pilastri, blocchi): sembrerebbe un adesivo tagliato.
	var coperte: Array = []
	for n: Node in st.get_children():
		if not (n is SpriteAnimato and str(n.get("_nome")).begins_with("muro_varco")):
			continue
		var buco := _apertura(n as Sprite2D)
		for tela: Node in get_tree().get_nodes_in_group(SpriteAnimato.GRUPPO_TELE):
			if not st.is_ancestor_of(tela) or not (tela as CanvasItem).is_visible_in_tree():
				continue
			var x := buco.intersection(_rett_globale(tela as Sprite2D))
			if x.size.x > 3.0 and x.size.y > 3.0:
				coperte.append("%s@%d,%d" % [n.get("_nome"), (n as Node2D).position.x, (n as Node2D).position.y])
				break
	_verifica("profondità: nessuna breccia è coperta in parte da pietra davanti (pilastri, blocchi)", coperte.is_empty(), str(coperte))


func _prova_luce_acqua(g: Giocatore) -> void:
	# Riga 56 (issue #25): luce di taglio anche sul protagonista (corpo, armatura, armi), foschia illuminata attorno ai
	# fuochi, acqua con rifrazione, caustiche, creste e riflesso che sfuma senza gradini.
	var taglio := g.sprite.get_node_or_null("Taglio") as Sprite2D
	await _fotogrammi(2)
	_verifica("luce: il protagonista ha la luce di taglio e segue la figura (texture e verso)", taglio != null and taglio.visible
			and taglio.texture == g.sprite.texture and taglio.flip_h == g.sprite.flip_h and taglio.modulate.a > 0.3,
			str(taglio != null))
	var st: Stanza = _principale.stanza
	var foschie := get_tree().get_nodes_in_group("foschie").size()
	var torce := st._torce.size()
	_verifica("luce: ogni torcia accende la foschia attorno (con il bagliore acceso)", (int(Dispositivo.profilo.get("bagliore", 1)) == 0
			and foschie == 0) or (int(Dispositivo.profilo.get("bagliore", 1)) > 0 and foschie >= torce), "%d foschie, %d torce" % [foschie, torce])
	var acque := st.find_children("*", "Acqua", true, false)
	var codice := ""
	if not acque.is_empty():
		codice = Acqua.SHADER
	_verifica("acqua: rifrazione dello sfondo, caustiche, creste e riflesso che sfuma", not acque.is_empty()
			and codice.contains("piega") and codice.contains("caustiche") and codice.contains("cresta")
			and not codice.contains("smoothstep(0.0, 70.0, sotto)) * 0.42"), str(acque.size()))
	# Controllo da capo (riga 56): l'acqua si guarda sull'immagine, non solo nel codice. Dalla riva della vasca, due foto a
	# mezzo secondo di distanza: dentro l'acqua i pixel cambiano (onde, caustiche, creste), sul muro asciutto sopra no.
	if DisplayServer.get_name() != "headless" and not acque.is_empty():
		await _sposta(Vector2(500, Stanza.PAVIMENTO_SOTTO), 1)
		_rilascia_tutto()
		await _fotogrammi(40)
		var prima := get_viewport().get_texture().get_image()
		await _fotogrammi(30)
		var dopo := get_viewport().get_texture().get_image()
		var zona_acqua := Rect2(Vector2(580, 1062), Vector2(220, 100))   # nella vista (chi gioca è sulla riva a x 500)
		var zona_muro := Rect2(Vector2(580, 900), Vector2(220, 60))
		var acqua_px := _cambio_pixel(prima, dopo, zona_acqua)
		var muro_px := _cambio_pixel(prima, dopo, zona_muro)
		# Riflessi e rifrazione: accesi e spenti a un fotogramma di distanza (il resto della stanza quasi non cambia).
		var a_vasca: Acqua = acque[0]
		a_vasca.imposta_riflessi(true)   # sul computer la qualità consigliata può averli spenti
		await _fotogrammi(2)
		await RenderingServer.frame_post_draw
		var con := get_viewport().get_texture().get_image()
		a_vasca.imposta_riflessi(false)
		await _fotogrammi(1)
		await RenderingServer.frame_post_draw
		var senza := get_viewport().get_texture().get_image()
		a_vasca.imposta_riflessi(bool(Dispositivo.profilo.get("riflessi", true)))
		var rifl_acqua := _cambio_pixel(con, senza, zona_acqua)
		var rifl_muro := _cambio_pixel(con, senza, zona_muro)
		_verifica("acqua: sull'immagine la superficie si muove (onde e caustiche) più del muro, e riflessi e rifrazione si vedono",
				acqua_px > 0.01 and acqua_px > muro_px * 1.5 and rifl_acqua > 0.01 and rifl_acqua > rifl_muro * 4.0,
				"moto acqua %.4f / muro %.4f; riflessi acqua %.4f / muro %.4f" % [acqua_px, muro_px, rifl_acqua, rifl_muro])
		await _sposta(Stanza.INIZIO, 1)
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("acqua: onde, caustiche e creste sull'immagine")


func _prova_fluidita(g: Giocatore) -> void:
	# Riga 57 (issue #25): mosse di nemici e boss ad almeno 30 fotogrammi al secondo nei fogli, il protagonista a 60 (si
	# fotografa dal manichino in tempo reale); la durata di ogni animazione resta quella dei tempi di gioco.
	var lente: Array = []
	var voci := 0
	# Controllo da capo (riga 57): tutte le voci con figure animate (fps_minimo), non una lista scritta a mano.
	var animate: Array = []
	var tutte_voci: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/render_sprite.json"))
	for v: Dictionary in (tutte_voci as Dictionary).get("voci", []):
		if v.has("fps_minimo") and FileAccess.file_exists("res://arte/sprite/%s_x2.json" % String(v["nome"])):
			animate.append(String(v["nome"]))
	for nome: String in animate:
		var dati: Dictionary = SpriteAnimato.foglio(nome + SpriteAnimato.SUFFISSO_DOPPIA)["dati"]
		var anim: Dictionary = dati.get("animazioni", {})
		if not anim.is_empty():
			voci += 1
		for a: String in anim:
			var v: Dictionary = anim[a]
			if (v["frame"] as Array).size() > 1 and float(v["fps"]) < 29.5:
				lente.append("%s/%s %d" % [nome, a, int(v["fps"])])
	_verifica("animazioni: tutte le figure animate (%d) ad almeno 30 fotogrammi al secondo" % animate.size(),
			voci == animate.size() and animate.size() >= 15 and lente.is_empty(), str(lente))
	var figura: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/figure/protagonista.json"))
	_verifica("animazioni: il protagonista a 60 fotogrammi al secondo", float(figura.get("fps_minimo", 0)) >= 60.0
			and g.sprite != null, str(figura.get("fps_minimo")))
	# Le durate nei fogli (fotogrammi / fps) restano quelle scritte nelle voci: i tempi di gioco non cambiano.
	var voci_json: Dictionary = {}
	var testo := FileAccess.get_file_as_string("res://strumenti/render_sprite.json")
	var tutto: Variant = JSON.parse_string(testo)
	for v: Dictionary in (tutto as Dictionary).get("voci", []):
		voci_json[String(v.get("nome", ""))] = v
	var diverse: Array = []
	for nome: String in animate:
		var anim: Dictionary = SpriteAnimato.foglio(nome + SpriteAnimato.SUFFISSO_DOPPIA)["dati"]["animazioni"]
		for a: Dictionary in (voci_json.get(nome, {}) as Dictionary).get("animazioni", []):
			if not (a.has("frame") and a.has("fps") and anim.has(a["nome"])) or int(a["frame"]) <= 1:
				continue
			var dentro: Dictionary = anim[a["nome"]]
			var nel_foglio := float((dentro["frame"] as Array).size()) / float(dentro["fps"])
			var scritta := float(a["frame"]) / float(a["fps"])
			if absf(nel_foglio - scritta) > 0.02:
				diverse.append("%s/%s %.2f invece di %.2f" % [nome, a["nome"], nel_foglio, scritta])
	_verifica("animazioni: le durate nei fogli sono quelle delle voci (tempi di gioco invariati)", voci_json.size() > 10
			and diverse.is_empty(), str(diverse))


func _prova_hdr(g: Giocatore) -> void:
	# Riga 56c: con Forward+ e il profilo "hdr" l'immagine del mondo passa da un viewport HDR (Principale.luce): sotto il
	# bianco identica, sopra (fuochi, magie) oltre il bianco col glow del motore. Altrimenti come prima.
	var profili_ok := not bool(Dispositivo.PROFILI["bassa"]["hdr"]) and not bool(Dispositivo.PROFILI["media"]["hdr"]) \
			and bool(Dispositivo.PROFILI["alta"]["hdr"]) and bool(Dispositivo.PROFILI["ultra"]["hdr"])
	# Issue #27: la misura del bot sul Pixel (0.1.126) dà all'HDR 0,2 FPS: acceso di serie in alta e ultra.
	_verifica("hdr: acceso di serie in alta e ultra", profili_ok)
	_verifica("hdr: impostazione a mano nella scheda Grafica, fra i dettagli, col suo controllo",
			Impostazioni.PREDEFINITE.get("grafica/hdr", 0) == -1 and Impostazioni.scheda_di("grafica/hdr") == "grafica"
			and "grafica/hdr" in Impostazioni.DETTAGLI_GRAFICA and (_principale.menu.get("_controlli") as Dictionary).has("grafica/hdr"))
	var livello_prima: String = Impostazioni.leggi("grafica/qualita")
	var caldo_prima := Dispositivo.riduzione_caldo
	Impostazioni.scegli_qualita("ultra")
	Dispositivo.riduzione_caldo = 1
	Dispositivo.applica()
	var col_caldo: bool = Dispositivo.profilo.get("hdr", true)
	Dispositivo.riduzione_caldo = caldo_prima
	Dispositivo.applica()
	_verifica("hdr: il caldo lo spegne", not col_caldo)
	var possibile := RenderingServer.get_current_rendering_method() == "forward_plus"
	var mondo: SubViewport = _principale.mondo
	Impostazioni.scrivi("grafica/hdr", 1)
	await _fotogrammi(3)
	var luce: SubViewport = _principale.luce_hdr
	var amb: Environment = luce.world_3d.environment if luce != null and luce.world_3d != null else null
	var acceso_ok: bool = _principale.hdr_attivo == possibile and not mondo.use_hdr_2d \
			and (not possibile or (luce.use_hdr_2d and luce.render_target_update_mode == SubViewport.UPDATE_ALWAYS
				and luce.size == mondo.size and amb != null and amb.glow_enabled and amb.glow_hdr_threshold >= 1.0
				and amb.background_mode == Environment.BG_CANVAS and luce.find_children("*", "Camera3D", true, false).size() == 1
				and bool(_principale._materiale_vista.get_shader_parameter("hdr"))
				and _principale._materiale_vista.get_shader_parameter("sorgente") == luce.get_texture()))
	_verifica("hdr: acceso = passaggio HDR dopo il mondo (il mondo resta com'è), glow del motore solo sopra il bianco",
			acceso_ok, "Forward+ %s" % possibile)
	# Con lo schermo vero, nello stesso fotogramma (niente differenze di animazione): l'immagine del mondo (com'era prima)
	# contro quella del passaggio HDR riportata allo schermo con Color.linear_to_srgb (non con lo shader della vista).
	# Sotto il bianco deve restare uguale; vicino ai fuochi il glow aggiunge, e qualche pixel deve superare il bianco.
	if possibile and DisplayServer.get_name() != "headless":
		g.global_position = Vector2(1600, Stanza.PAVIMENTO - 1.0)   # galleria, fra le torce
		await _fotogrammi(40)
		await RenderingServer.frame_post_draw
		var a := mondo.get_texture().get_image()
		var b := luce.get_texture().get_image()
		var n := 0
		var diversi := 0
		var differenza := 0.0
		var sat_a := 0.0
		var sat_b := 0.0
		var neri := 0.0
		var nn := 0
		var oltre := 0
		for y in range(0, mini(a.get_height(), b.get_height()), 2):
			for x in range(0, mini(a.get_width(), b.get_width()), 2):
				var ca := a.get_pixel(x, y)
				var lb := b.get_pixel(x, y)
				if maxf(lb.r, maxf(lb.g, lb.b)) > 1.0:
					oltre += 1
				if maxf(ca.r, maxf(ca.g, ca.b)) > 0.84:
					continue
				var cb := Color(lb.r, lb.g, lb.b).linear_to_srgb()
				var d := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0
				n += 1
				differenza += d
				if d > 2.0:
					diversi += 1
				sat_a += ca.s
				sat_b += cb.s
				if ca.get_luminance() < 0.08:
					nn += 1
					neri += (cb.get_luminance() - ca.get_luminance()) * 255.0
		var media := differenza / maxf(n, 1)
		var parte := float(diversi) / maxf(n, 1)
		var sat := absf(sat_b - sat_a) / maxf(n, 1) * 255.0
		var neri_medi := absf(neri) / maxf(nn, 1)
		_verifica("hdr: con lo schermo vero, sotto il bianco l'immagine è quella di prima (glow solo attorno ai fuochi)",
				n > 5000 and media < 1.0 and parte < 0.06 and sat < 2.0 and neri_medi < 2.0,
				"differenza media %.2f/255, pixel cambiati %.1f%%, saturazione %.2f/255, neri %.2f/255" % [media, parte * 100.0, sat, neri_medi])
		_verifica("hdr: con le torce in vista qualche pixel va oltre il bianco (è lì che nasce il glow)", oltre > 0, "%d pixel" % oltre)
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("hdr: immagine uguale sotto il bianco, pixel oltre il bianco", "serve lo schermo vero" if possibile else "serve Forward+")
	Impostazioni.scrivi("grafica/hdr", 0)
	await _fotogrammi(3)
	var spento_ok: bool = not _principale.hdr_attivo and not mondo.use_hdr_2d \
			and (luce == null or luce.render_target_update_mode == SubViewport.UPDATE_DISABLED) \
			and not bool(_principale._materiale_vista.get_shader_parameter("hdr")) \
			and _principale._materiale_vista.get_shader_parameter("sorgente") == mondo.get_texture()
	_verifica("hdr: spento = vista sul mondo come prima, passaggio HDR fermo (non costa)", spento_ok)
	Impostazioni.scrivi("grafica/hdr", -1)
	Impostazioni.scegli_qualita(livello_prima)
	await _fotogrammi(3)


func _prova_sfondo_3d(_g_: Giocatore) -> void:
	# Riga 56b (issue #27): lo sfondo lontano come scena 3D vera (Forward+): gallerie su tutta l'altezza della stanza,
	# nebbia volumetrica, SSAO, bagliore, illuminazione globale solo se chiesta; la telecamera 3D segue quella del gioco.
	# Con il profilo che non lo vuole (o con Compatibility) restano gli strati 2D.
	var st: Stanza = _principale.stanza
	var atteso := Sfondo3D.disponibile() and bool(Dispositivo.profilo.get("sfondo_3d", false))
	_verifica("sfondo 3D: c'è solo quando il renderer e il profilo lo permettono, altrimenti gli strati 2D",
			is_instance_valid(st.sfondo_3d) == atteso and (atteso or st.strati_lontani.size() >= 5),
			"atteso %s, profilo %s" % [atteso, Dispositivo.profilo.get("sfondo_3d")])
	if not atteso:   # revisione 62 (10 C-11)
		_salta("sfondo 3D vero (gallerie in 3D, nebbia volumetrica)", "serve Forward+ e il profilo che lo vuole")
	var s := Sfondo3D.new()
	add_child(s)
	s.costruisci(Rect2(0, -288, 1200, 1600), [480.0, 1040.0], Stanza.COLORI_ZONA["cripta"], false)
	var colonne := 0
	for m: Node in s.vista.find_children("*", "MultiMeshInstance3D", true, false):
		colonne += (m as MultiMeshInstance3D).multimesh.instance_count
	var piani: Array = s.get("_piani")
	var copre := not piani.is_empty() and float(piani.min()) <= -1040.0 / 25.0 + 0.01 and float(piani.max()) >= 288.0 / 25.0
	s.segui(Vector2(100, 400), Vector2(748, 336))
	var x1 := s.telecamera.position.x
	s.segui(Vector2(600, 400), Vector2(748, 336))
	var segue := s.telecamera.position.x - x1 > 15.0 and s.vista.size == Vector2i(748, 336)
	_verifica("sfondo 3D: gallerie dal pavimento più basso alla cima, colonne, telecamera che segue il gioco",
			copre and colonne > 30 and segue, "piani %d, colonne %d, segue %s" % [piani.size(), colonne, segue])
	_verifica("sfondo 3D: nebbia volumetrica, SSAO e bagliore (Forward+), illuminazione globale solo se chiesta",
			s.ambiente.volumetric_fog_enabled and s.ambiente.ssao_enabled and s.ambiente.glow_enabled and not s.ambiente.sdfgi_enabled, "")
	s.queue_free()


func _prova_schermo_veloce(_g_: Giocatore) -> void:
	# Riga 61 (issue #25 punto 13): 90/120 Hz dove lo schermo li regge, FSR 1 fra i filtri, "ultra" con tutto al massimo
	# (anche la frequenza consigliata).
	var modi_prima: Array = Dispositivo.modi_schermo.duplicate()
	var livello_prima: String = Dispositivo.livello
	Dispositivo.modi_schermo = [{"id": 1, "w": 2992, "h": 1344, "hz": 120.0}, {"id": 2, "w": 2992, "h": 1344, "hz": 60.0}]
	var possibili := Dispositivo.fps_possibili()
	Dispositivo.livello = "ultra"
	var in_ultra := Dispositivo.fps_consigliati()
	Dispositivo.livello = "alta"
	var in_alta := Dispositivo.fps_consigliati()
	Dispositivo.modi_schermo = [{"id": 3, "w": 2400, "h": 1080, "hz": 90.0}, {"id": 4, "w": 2400, "h": 1080, "hz": 60.0}]
	var possibili_90 := Dispositivo.fps_possibili()
	Dispositivo.livello = "ultra"
	var ultra_a_90 := Dispositivo.fps_consigliati()   # controllo da capo (riga 61): uno schermo a 90 Hz
	Dispositivo.modi_schermo = [{"id": 2, "w": 1920, "h": 1080, "hz": 60.0}]
	Dispositivo.livello = "ultra"
	var ultra_a_60 := Dispositivo.fps_consigliati()
	Dispositivo.modi_schermo = modi_prima
	Dispositivo.livello = livello_prima
	_verifica("schermo veloce: 90 e 120 solo se lo schermo li regge; in ultra il consigliato è il massimo (fino a 120)",
			possibili.has(120) and in_ultra == 120 and in_alta == 60 and ultra_a_60 == 60 and possibili_90.has(90)
			and not possibili_90.has(120) and ultra_a_90 == 90, "%s, ultra %d, alta %d, ultra su 60 Hz %d; a 90 Hz %s, ultra %d"
			% [possibili, in_ultra, in_alta, ultra_a_60, possibili_90, ultra_a_90])
	var shader := FileAccess.get_file_as_string("res://shader/vista.gdshader")
	var crediti := FileAccess.get_file_as_string("res://CREDITS.md")
	# Revisione 62 (10 C-12): "fsr" fra le scelte del controllo del menu, e sceglierla cambia davvero il filtro.
	var menu_f: Menu = _principale.menu
	var voce_filtro: Dictionary = (menu_f.get("_controlli") as Dictionary).get("grafica/filtro", {})
	var nel_menu := (voce_filtro.get("opzioni", []) as Array).any(func(o: Array) -> bool: return String(o[0]) == "fsr")
	var filtro_prima: Variant = Impostazioni.leggi("grafica/filtro")
	menu_f.scegli("grafica/filtro", "fsr")
	var scelto: bool = Impostazioni.leggi("grafica/filtro") == "fsr"
	Impostazioni.scrivi("grafica/filtro", filtro_prima)
	_verifica("schermo veloce: FSR 1 di AMD fra i filtri di ingrandimento, con la licenza nei crediti",
			shader.contains("vec3 fsr(") and shader.contains("filtro == 3") and crediti.contains("Advanced Micro Devices")
			and nel_menu and scelto, "nel menu %s, scelto %s" % [nel_menu, scelto])
	# Controllo da capo (riga 61): non basta il nome nel codice, si guarda l'immagine. Un bordo netto (diagonale) ingrandito
	# ×1,5: l'FSR deve lasciarlo più nitido del filtro liscio (meno pixel di passaggio) senza cambiarne la luce media.
	if DisplayServer.get_name() != "headless":
		var nitido := await _ingrandisci_bordo(0)
		var fsr := await _ingrandisci_bordo(3)
		var bilineare := _bordo_bilineare()
		_verifica("schermo veloce: l'FSR ingrandisce più nitido del bilineare semplice e liscia la scala del filtro nitido, con la stessa luce (misurato sull'immagine)",
				fsr.x < bilineare.x and fsr.x > nitido.x and absf(fsr.y - bilineare.y) < 0.05,
				"pixel di passaggio fsr %.0f, bilineare %.0f, nitido %.0f; luce %.3f / %.3f" % [fsr.x, bilineare.x, nitido.x, fsr.y, bilineare.y])
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("schermo veloce: FSR più nitido del filtro liscio sull'immagine")
	# Riga 63c (punto 1): la grana di pellicola dei colori del film si vede nel buio, non nel chiaro, e non c'è senza i colori
	# del film. Si misura sull'immagine: quanto cambiano in media due pixel vicini di un'immagine piatta (la sfumatura dei
	# bordi scuri cambia piano, la grana no).
	if DisplayServer.get_name() != "headless":
		var buio_film := await _ruvido_vista(0.08, true)
		var buio_senza := await _ruvido_vista(0.08, false)
		var chiaro_film := await _ruvido_vista(0.85, true)
		_verifica("grafica: la grana di pellicola c'è nel buio con i colori del film, non nel chiaro e non senza i colori del film (misurato sull'immagine)",
				buio_film > 0.002 and buio_film > 3.0 * (buio_senza + 0.0002) and buio_film > 2.0 * chiaro_film,
				"buio con film %.4f, buio senza %.4f, chiaro con film %.4f" % [buio_film, buio_senza, chiaro_film])
		# Riga 63c (punto 1): l'aria sopra i miraggi sposta davvero l'immagine dietro nel centro e lascia ferma quella ai bordi
		# (niente cucitura). Righe verticali di 4 pixel, con e senza lo shader sopra.
		var con_aria := await _righe_con_aria(true)
		var senza_aria := await _righe_con_aria(false)
		var centro := 0.0
		var bordo := 0.0
		for y in range(32, 64):
			for x in range(32, 64):
				centro += absf(con_aria.get_pixel(x, y).r - senza_aria.get_pixel(x, y).r)
		for y in range(0, 96):
			for x in range(0, 3):
				bordo += absf(con_aria.get_pixel(x, y).r - senza_aria.get_pixel(x, y).r)
				bordo += absf(con_aria.get_pixel(95 - x, y).r - senza_aria.get_pixel(95 - x, y).r)
		centro /= 1024.0
		bordo /= 576.0
		_verifica("grafica: l'aria sopra i miraggi sposta l'immagine nel centro e non ai bordi (misurato sull'immagine)",
				centro > 0.03 and bordo < 0.01, "differenza al centro %.3f, ai bordi %.3f" % [centro, bordo])
	else:
		_salta("grafica: grana di pellicola nel buio sull'immagine")
		_salta("grafica: aria sopra i miraggi sull'immagine")
	var ultra: Dictionary = Dispositivo.PROFILI["ultra"]
	var alta: Dictionary = Dispositivo.PROFILI["alta"]
	var massimo := true
	for chiave: String in ultra:
		var u: Variant = ultra[chiave]
		var a: Variant = alta.get(chiave, u)
		if (u is float or u is int) and float(u) < float(a):
			massimo = false
		if u is bool and a == true and u == false:
			massimo = false
	_verifica("schermo veloce: in ultra ogni voce del profilo è almeno quanto in alta", massimo, str(ultra))
	# Issue #28: in secondo piano il disegno si ferma, al ritorno (o al ritorno del fuoco) riparte.
	var prima_flag: bool = Dispositivo.ferma_disegno_in_pausa
	Dispositivo.ferma_disegno_in_pausa = true
	Dispositivo._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var fermo := not RenderingServer.render_loop_enabled
	Dispositivo._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var ripartito := RenderingServer.render_loop_enabled
	Dispositivo._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	Dispositivo._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var col_fuoco := RenderingServer.render_loop_enabled
	Dispositivo.ferma_disegno_in_pausa = prima_flag
	RenderingServer.render_loop_enabled = true
	_verifica("schermo: in secondo piano il disegno si ferma e al ritorno riparte (issue #28)", fermo and ripartito and col_fuoco,
			"%s %s %s" % [fermo, ripartito, col_fuoco])


func _cambio_pixel(a: Image, b: Image, mondo: Rect2) -> float:
	# Quanto cambiano in media i pixel fra due foto dello schermo, nel rettangolo del mondo dato (portato sullo schermo).
	var k := Vector2(a.get_size()) / get_viewport().get_visible_rect().size   # unità dell'interfaccia -> pixel della foto
	var da: Vector2 = _principale.schermo_da_mondo(mondo.position) * k
	var a_: Vector2 = _principale.schermo_da_mondo(mondo.end) * k
	var r := Rect2i(Vector2i(da), Vector2i(a_ - da)).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	if r.size.x <= 0 or r.size.y <= 0:
		return 0.0
	var somma := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			somma += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			n += 1
	return somma / maxf(1.0, float(n))


func _immagine_bordo() -> Image:
	var src := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			src.set_pixel(x, y, Color.WHITE if x > y * 0.6 + 12.0 else Color.BLACK)
	return src


func _misura_bordo(img: Image) -> Vector2:
	var passaggio := 0
	var somma := 0.0
	for y in range(8, 88):
		for x in range(4, 92):
			var l := img.get_pixel(x, y).get_luminance()
			somma += l
			if l > 0.12 and l < 0.88:
				passaggio += 1
	return Vector2(passaggio, somma / (80.0 * 88.0))


func _righe_con_aria(con: bool) -> Image:
	# Righe verticali bianche e nere di 4 pixel (96x96); con `con`, sopra c'è lo shader dei miraggi.
	var src := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			src.set_pixel(x, y, Color.WHITE if (x / 4) % 2 == 0 else Color.BLACK)
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var righe := TextureRect.new()
	righe.texture = ImageTexture.create_from_image(src)
	righe.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(righe)
	if con:
		var aria := ColorRect.new()
		aria.size = Vector2(96, 96)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shader/miraggio.gdshader")
		mat.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
		mat.set_shader_parameter("forza", 4.0)
		aria.material = mat
		vp.add_child(aria)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


func _ruvido_vista(grigio: float, toni: bool) -> float:
	# L'immagine piatta del grigio dato passa dallo shader della vista (filtro nitido); restituisce la differenza media di
	# luce fra pixel vicini nel centro dell'immagine.
	var src := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	src.fill(Color(grigio, grigio, grigio))
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rett := ColorRect.new()
	rett.size = Vector2(96, 96)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shader/vista.gdshader")
	mat.set_shader_parameter("sorgente", ImageTexture.create_from_image(src))
	mat.set_shader_parameter("toni", toni)
	rett.material = mat
	vp.add_child(rett)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	var somma := 0.0
	var n := 0
	for y in range(24, 72):
		for x in range(24, 71):
			somma += absf(img.get_pixel(x, y).get_luminance() - img.get_pixel(x + 1, y).get_luminance())
			n += 1
	return somma / float(n)


func _bordo_bilineare() -> Vector2:
	var img := _immagine_bordo()
	img.resize(96, 96, Image.INTERPOLATE_BILINEAR)
	return _misura_bordo(img)


func _ingrandisci_bordo(filtro: int) -> Vector2:
	# Un'immagine 64x64 con un bordo diagonale bianco/nero, ingrandita a 96x96 dallo shader della vista col filtro dato.
	# Restituisce (pixel di passaggio fra scuro e chiaro, luce media).
	var src := _immagine_bordo()
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rett := ColorRect.new()
	rett.size = Vector2(96, 96)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shader/vista.gdshader")
	mat.set_shader_parameter("sorgente", ImageTexture.create_from_image(src))
	mat.set_shader_parameter("filtro", filtro)
	mat.set_shader_parameter("nitidezza", 2.0)
	rett.material = mat
	vp.add_child(rett)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return _misura_bordo(img)


func _prova_avvio() -> void:
	# Riga 48b: la schermata d'avvio. L'occhio si apre, il nome compare, l'invito a toccare solo a gioco pronto; un tocco
	# prima che sia pronto non fa niente, dopo chiude l'avvio (segnale finito, nodo tolto).
	var a := Avvio.new()
	_principale.add_child(a)
	var finito := [false]
	a.finito.connect(func() -> void: finito[0] = true)
	await _fotogrammi(60)
	var tocco := InputEventScreenTouch.new()
	tocco.pressed = true
	a._input(tocco)   # non ancora pronto: non succede niente
	await _fotogrammi(150)
	var aperto := a.apertura > 0.95 and (a.get("_nome") as Label).modulate.a > 0.5 and (a.get("_invito") as Label).modulate.a == 0.0
	await _scatta("avvio_occhio")
	a.pronto = true
	await _fotogrammi(90)
	var invito := (a.get("_invito") as Label).modulate.a > 0.0
	await _scatta("avvio_pronto")
	var presto: bool = is_instance_valid(a) and not finito[0]
	a._input(tocco)
	await _fotogrammi(70)
	_verifica("avvio: l'occhio si apre e compare il nome; l'invito a toccare solo a gioco pronto; un tocco porta avanti",
			presto and aperto and invito and finito[0] and not is_instance_valid(a), "presto %s aperto %s invito %s finito %s" % [presto, aperto, invito, finito[0]])


func _prova_occhio() -> void:
	# Riga 60: l'occhio (Occhio), lo stesso nell'avvio, nel menu e nel titolo. Simmetrico (bordo e vene uguali allo
	# specchio), segue un tocco, col tempo la pupilla si fa fessura, la seconda palpebra passa, compaiono riflessi (anche di
	# una nemesi viva); cambia con morti, scelte e tempo lontano dal gioco. Nel menu e nel titolo sta dentro il suo fregio.
	var memoria_vera := Memoria.stato()
	var crescita_vera := Crescita.stato()
	var partita_vera: Dictionary = Partita.dati.duplicate()
	Crescita.ripristina_stato({})
	Memoria.sogni = 0
	Memoria.nemesi = [{"id": "nocchio", "tipo": "mago", "nome": "Lume Storto", "titolo": "", "potere": 1, "vittorie": 1,
			"sconfitte": 0, "lezione": "", "capacita": []}]
	Partita.dati = {}
	var a := Avvio.new()
	_principale.add_child(a)
	var o: Occhio = a.occhio
	o.leggi_stato()
	await _fotogrammi(200)
	# Simmetria: ogni punto del bordo e delle vene ha il suo gemello allo specchio rispetto al centro dell'occhio.
	var c: Vector2 = o.get("_occhio_c")
	var punti: Array = Array(o.forma_occhio(1.0, 0.0))
	for linea: PackedVector2Array in o.vene():
		punti.append_array(Array(linea))
	var storti := 0
	for p: Vector2 in punti:
		var specchio := Vector2(2.0 * c.x - p.x, p.y)
		var vicino := INF
		for q: Vector2 in punti:
			vicino = minf(vicino, q.distance_to(specchio))
		if vicino > 0.5:
			storti += 1
	_verifica("occhio: simmetrico, né destro né sinistro", storti == 0 and punti.size() > 60, "punti %d storti %d" % [punti.size(), storti])
	# Segue il dito: un trascinamento a destra, poi a sinistra e in basso (pixel a grandezza 1, massimo 30 di lato).
	var s: Vector2 = o.size
	var dito := InputEventScreenDrag.new()
	dito.position = o.centro_sullo_schermo() + Vector2(s.y * 0.5, 0.0)
	o._input(dito)
	await _fotogrammi(40)
	var a_destra: float = o.sguardo.x
	dito.position = o.centro_sullo_schermo() + Vector2(-s.y * 0.4, s.y * 0.4)   # in basso a sinistra, a 45 gradi
	o._input(dito)
	await _fotogrammi(40)
	var a_sinistra: Vector2 = o.sguardo
	_verifica("occhio: segue il dito", a_destra > 15.0 and a_sinistra.x < -15.0 and a_sinistra.y > 3.0, "%.1f %s" % [a_destra, a_sinistra])
	# Col tempo: fessura, seconda palpebra, battiti, riflessi (fino a 16 secondi).
	var max_fessura := 0.0
	var max_membrana := 0.0
	var min_palpebra := 1.0
	var foto_fessura := false
	var foto_membrana := false
	for i in 960:
		await _fotogrammi(1)
		max_fessura = maxf(max_fessura, o.fessura)
		max_membrana = maxf(max_membrana, o.membrana)
		min_palpebra = minf(min_palpebra, o.palpebra)
		if o.fessura > 0.9 and not foto_fessura:
			foto_fessura = true
			await _scatta("occhio_fessura")
		if o.membrana > 0.8 and not foto_membrana:
			foto_membrana = true
			await _scatta("occhio_membrana")
	var visti: Array = o.riflessi_visti
	var nemesi_vista := visti.has("nemesi:Lume Storto")
	var cosa_vista := visti.has("figura") or visti.has("porta") or visti.has("candela")
	_verifica("occhio: pupilla a fessura, seconda palpebra, battiti, riflessi di cose e di una nemesi",
			max_fessura > 0.9 and max_membrana > 0.5 and min_palpebra < 0.5 and nemesi_vista and cosa_vista,
			"fessura %.2f membrana %.2f palpebra minima %.2f riflessi %s" % [max_fessura, max_membrana, min_palpebra, visti])
	# Chi gioca lascia il segno: si guardano colori e apertura, non le formule.
	var luce := func(col: Color) -> float: return 0.3 * col.r + 0.59 * col.g + 0.11 * col.b
	var sclera0: Color = o.colore_sclera()
	var iride0: Color = o.colore_iride()
	var aperto0: float = o.aperto()
	var vene0: int = o.vene().size()
	# Le foto degli stati a occhio aperto: niente battiti per un po' (erano capitate tutte dentro un battito lento).
	(o.get("_battiti") as Array).clear()
	o.set("_t_battito", o.tempo + 6.0)
	await _fotogrammi(20)
	await _scatta("occhio_nuovo")
	Memoria.sogni = 70
	o.leggi_stato()
	await _fotogrammi(2)
	var sclera_m: Color = o.colore_sclera()
	var morti_ok: bool = (sclera_m.r - sclera_m.g) > (sclera0.r - sclera0.g) + 0.1 and o.aperto() < aperto0 * 0.85 \
			and o.vene().size() > vene0 and o.crepe() > 0
	await _scatta("occhio_morti")
	_verifica("occhio: tante morti = arrossato, stanco, crepato", morti_ok,
			"sclera %s -> %s aperto %.2f -> %.2f vene %d -> %d crepe %d" % [sclera0, sclera_m, aperto0, o.aperto(), vene0, o.vene().size(), o.crepe()])
	Memoria.sogni = 0
	Crescita.crudelta = 12
	o.leggi_stato()
	await _fotogrammi(2)
	var iride_c: Color = o.colore_iride()
	var sclera_c: Color = o.colore_sclera()
	await _scatta("occhio_crudele")
	Crescita.crudelta = 0
	Crescita.misericordia = 6
	Crescita.sigilli = ["sigillo_cripta", "sigillo_sotto"]
	o.leggi_stato()
	await _fotogrammi(2)
	var iride_p: Color = o.colore_iride()
	var sclera_p: Color = o.colore_sclera()
	await _scatta("occhio_pietoso")
	var crudele_ok: bool = iride_c.g > iride_c.r and iride_c.g > iride_c.b and luce.call(sclera_c) < luce.call(sclera0)
	var pietoso_ok: bool = iride_p.r > 0.6 and iride_p.g > 0.45 and iride_p.b < iride_p.g * 0.6 and luce.call(sclera_p) > luce.call(sclera0) + 0.1
	_verifica("occhio: verde malato e scuro verso il Dormiente, oro e bianco verso il sigillo", crudele_ok and pietoso_ok,
			"iride %s / crudele %s / pietoso %s; sclera %s / %s / %s" % [iride0, iride_c, iride_p, sclera0, sclera_c, sclera_p])
	# Chi torna dopo tanto tempo trova l'occhio più aperto (ora dell'ultimo salvataggio della partita).
	Crescita.ripristina_stato({})
	Partita.dati = {"sogno": 3, "quando": Time.get_unix_time_from_system() - 40.0 * 86400.0}
	o.leggi_stato()
	var aperto_lontano: float = o.aperto()
	Partita.dati = {"sogno": 3, "quando": Time.get_unix_time_from_system() - 600.0}
	o.leggi_stato()
	_verifica("occhio: più aperto se torni dopo tanto", aperto_lontano > o.aperto() * 1.2, "%.2f contro %.2f" % [aperto_lontano, o.aperto()])
	# Revisione della riga 60: la seconda palpebra è una lente col bordo curvo (mai una striscia dritta); la pupilla è
	# storta (ovale e fuori centro) e più grande verso il Dormiente; con le morti la palpebra di sopra cala.
	Partita.dati = {}
	Crescita.ripristina_stato({})
	Memoria.sogni = 0
	o.leggi_stato()
	await _fotogrammi(2)
	var bordo := o.velo_bordo(1.0)
	var corda: Vector2 = bordo[bordo.size() - 1] - bordo[0]
	var gobba := 0.0
	for q: Vector2 in bordo:
		gobba = maxf(gobba, absf((q - bordo[0]).cross(corda.normalized())))
	var pu0: Dictionary = o.pupilla()
	var ovale := absf((pu0["semiassi"] as Vector2).x - (pu0["semiassi"] as Vector2).y) > 0.01 and (pu0["centro"] as Vector2).y > 0.02
	var alto_largo := func() -> float:   # quanto sale la palpebra di sopra rispetto a quanto scende quella di sotto
		var r := Rect2(o.get("_occhio_c"), Vector2.ZERO)
		for q: Vector2 in o.forma_occhio(1.0, 0.0):
			r = r.expand(q)
		var cc: Vector2 = o.get("_occhio_c")
		return (cc.y - r.position.y) / maxf(0.001, r.end.y - cc.y)
	var su_giu0: float = alto_largo.call()
	Memoria.sogni = 70
	o.leggi_stato()
	var su_giu_m: float = alto_largo.call()
	Memoria.sogni = 0
	Crescita.crudelta = 12
	o.leggi_stato()
	var pu_c: Dictionary = o.pupilla()
	var pupilla_grande := (pu_c["semiassi"] as Vector2).x > (pu0["semiassi"] as Vector2).x * 1.25
	_verifica("occhio: seconda palpebra curva, pupilla storta e più grande col Dormiente, palpebra calata con le morti",
			gobba > o.call("_largo") * 0.1 and ovale and pupilla_grande and su_giu_m < su_giu0 * 0.88,
			"gobba %.1f pupilla %s / %s su-giù %.2f -> %.2f" % [gobba, pu0, pu_c, su_giu0, su_giu_m])
	Crescita.ripristina_stato({})
	o.leggi_stato()
	# Con lo schermo vero: l'alone cala in modo continuo lungo un raggio (niente bande di dischi sovrapposti).
	if DisplayServer.get_name() != "headless":
		a.get("_polvere").clear()
		await _fotogrammi(3)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var fattore := float(img.get_height()) / get_viewport().get_visible_rect().size.y
		var cima := o.ingombro().position.y * fattore
		var cx := int(o.centro_sullo_schermo().x * fattore)
		var medie: Array = []   # luminosità media a blocchi di 8 righe (9 colonne), dalla cima dell'occhio in su
		var y := int(cima) - 6
		while y - 8 > int(cima - 230.0 * float(o.scala) * fattore) and y > 10:
			var somma := 0.0
			for yy in 8:
				for xx in range(-4, 5):
					somma += img.get_pixel(cx + xx, y - yy).get_luminance()
			medie.append(somma / 72.0 * 255.0)
			y -= 8
		var salti := 0
		var piatti := 0
		for i in range(1, medie.size()):
			var d: float = float(medie[i - 1]) - float(medie[i])
			if d > 1.6:
				salti += 1
			elif d < 0.02:
				piatti += 1
		_verifica("occhio: l'alone cala senza bande", medie.size() > 8 and float(medie[0]) > float(medie[medie.size() - 1]) + 2.0
				and salti == 0 and piatti <= medie.size() / 4, "medie %s" % [medie])
		# E il bianco dell'occhio: lungo la riga di mezzo, dal bordo dell'iride verso l'angolo, la luminosità cambia a
		# passi non più grandi del dithering (prima: anelli a gradini). Vene e seconda palpebra spente per la misura.
		(o.get("_venature") as Control).visible = false
		o.set("_membrana_da", -1.0)
		o.set("_t_membrana", o.tempo + 30.0)
		(o.get("_battiti") as Array).clear()
		o.set("_t_battito", o.tempo + 30.0)
		var a_sinistra_dito := InputEventScreenDrag.new()   # l'iride guarda a sinistra: a destra resta tanto bianco
		a_sinistra_dito.position = o.centro_sullo_schermo() + Vector2(-600.0, 0.0)
		o._input(a_sinistra_dito)
		await _fotogrammi(40)
		await RenderingServer.frame_post_draw
		var img2 := get_viewport().get_texture().get_image()
		var kk := float(o.call("_k"))
		var c0 := o.centro_sullo_schermo()
		var riga := int(c0.y * fattore)
		var da_x := int((c0.x + (o.sguardo.x + 72.0 + 6.0) * kk) * fattore)
		var a_x := int((c0.x + float(o.call("_largo")) * 0.9) * fattore)
		var salto_max := 0.0
		var prima := -1.0
		for x in range(da_x, a_x):
			var l := img2.get_pixel(x, riga).get_luminance() * 255.0
			if prima >= 0.0:
				salto_max = maxf(salto_max, absf(l - prima))
			prima = l
		(o.get("_venature") as Control).visible = true
		_verifica("occhio: il bianco dell'occhio sfuma senza gradini", a_x - da_x > 40 and salto_max <= 3.0,
				"da %d a %d, salto massimo %.2f" % [da_x, a_x, salto_max])
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("occhio: alone e bianco dell'occhio senza bande")
	a.queue_free()
	# Menu e titolo: lo stesso occhio, piccolo, dentro il fregio (anche spalancato e stanco), che segue il dito e prende lo
	# stato di adesso quando la schermata si apre.
	var menu: Menu = _principale.menu
	var titolo: Titolo = _principale.titolo
	for nome: String in ["menu", "titolo"]:
		Memoria.sogni = 0
		Crescita.crudelta = 12
		Partita.dati = {"sogno": 3, "quando": Time.get_unix_time_from_system() - 40.0 * 86400.0}
		if nome == "menu":
			menu.apri()
		else:
			titolo.mostra()
		await _fotogrammi(30)
		var mo: Occhio = menu.occhio if nome == "menu" else titolo.occhio
		var verde: bool = mo.colore_iride().g > mo.colore_iride().r
		var dentro := mo.is_visible_in_tree() and mo.size.y > 20.0 and Rect2(Vector2.ZERO, mo.size).encloses(mo.ingombro())
		var testi_fuori := true   # titolo e scritte sopra e sotto non toccano il rettangolo dell'occhio
		var radice: Node = menu if nome == "menu" else titolo
		for l: Label in radice.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and l.text != "" and l.get_global_rect().intersects(mo.get_global_rect()):
				testi_fuori = false
		Memoria.sogni = 70
		if nome == "menu":
			menu.chiudi()
			menu.apri()
		else:
			titolo.nascondi()
			titolo.mostra()
		await _fotogrammi(4)
		# Piccolo: uno stato solo, il più forte (qui morti e crudeltà insieme: mai vene e iride verde mescolate).
		var stanco := mo.rossore > 0.9 and Rect2(Vector2.ZERO, mo.size).encloses(mo.ingombro()) \
				and (float(mo.call("_r")) == 0.0 or float(mo.call("_p")) == 0.0)
		dito.position = mo.centro_sullo_schermo() + Vector2(600, 0)
		mo._input(dito)
		await _fotogrammi(40)
		var segue := mo.sguardo.x > 15.0
		await _scatta("occhio_" + nome)
		if nome == "menu":
			menu.chiudi()
		else:
			titolo.nascondi()
		_verifica("occhio: anche nel %s, dentro il fregio, fuori dai testi, segue il dito e cambia con chi gioca" % nome,
				dentro and testi_fuori and verde and stanco and segue,
				"dentro %s testi %s verde %s stanco %s segue %.1f rett %s ingombro %s" % [dentro, testi_fuori, verde, stanco,
				mo.sguardo.x, Rect2(Vector2.ZERO, mo.size), mo.ingombro()])
	Partita.dati = partita_vera
	Memoria.ripristina_stato(memoria_vera)
	Crescita.ripristina_stato(crescita_vera)
	await _fotogrammi(4)
