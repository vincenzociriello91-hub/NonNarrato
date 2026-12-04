extends "res://script/stanza/costruzione.gd"
# Stanza: sotterraneo, segreti, mappa.

const INIZIO := Vector2(250, 480)

# Mensole a metà parete (si attraversano salendo, ci si posa sopra lasciando la parete): per riprendere fiato.
const MENSOLE := [Rect2(126, 760, 22, 10), Rect2(84, 700, 22, 10), Rect2(1236, 760, 26, 10)]
const MURO_SOTTO: Array[String] = [
	"mmcvmomgmmomcm",
	"cmmgmommmomgmm",
	"mmmmomammomkmc",
	"mgmmomcmmommmm",
	"mmcmomgmcommmm",
	"cmmmommmmomgmm",
	"mmgmomcmmommcm",
	"mmmcommmmommmm",
]

const POSTO_VELATA := Vector2(1165, 384)
const POSTO_SOGLIA := Vector2(2600, 480)   # riga 40: nel salone
const POSTO_RIPOSO := Vector2(576, 480)    # riga 41: l'altare del riposo nella sala della cripta (non sotto la lapide: Afferra sceglierebbe a caso)
const CATENA_TORRE := Vector2(2216, 138)   # riga 41: in cima alla torre ovest; la catena scende lungo lo zoccolo
func _sotterraneo() -> void:
	# Roccia: parete sinistra fin giù, pareti del pozzo, pavimenti, vasca, arco, pilastro, parete est.
	_blocco(Rect2(0, SOTTO, 48, FONDO_SOTTO - SOTTO), false, false)        # parete sinistra
	_blocco(Rect2(48, SOTTO, 36, PAVIMENTO_SOTTO - SOTTO), false, true)    # pozzo: lato ovest
	_blocco(Rect2(148, SOTTO, 52, 390), false, true)                         # pozzo: lato est (fino a 990, sotto si passa)
	_blocco(Rect2(48, PAVIMENTO_SOTTO, 102, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)   # pavimento sotto il pozzo
	_blocco(Rect2(150, PAVIMENTO_SOTTO, 180, 20), true, false)              # lastra sopra stanzino e cunicolo
	_blocco(Rect2(240, 1060, 90, 26), false, false)                          # soffitto del cunicolo (alto 34: si passa rotolando)
	_blocco(Rect2(150, 1120, 280, FONDO_SOTTO - 1120), true, false)         # fondo di stanzino, cunicolo e fossa
	_blocco(Rect2(430, PAVIMENTO_SOTTO, 130, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)   # pavimento prima della vasca
	_blocco(Rect2(560, 1240, 520, FONDO_SOTTO - 1240), false, false)        # fondo della vasca
	# Una colonna che sale dal fondo della vasca fino alla volta: la camera sopra l'acqua era un muro vuoto
	# (revisione 0.1.49). Solo aspetto: sott'acqua ci si passa accanto.
	_pilastri.append(Vector2(632, 1240))
	# Una catena con l'uncino pende dalla volta sopra l'acqua, accanto alla gabbia (revisione 0.1.56: prima due catene
	# che finivano nel vuoto).
	Catena.disegna(self, PackedVector2Array([Vector2(1010, SOTTO), Vector2(1010, 1000)]), -15)
	var uncino := Line2D.new()
	uncino.points = PackedVector2Array([Vector2(0, 0), Vector2(0, 7), Vector2(-2, 10), Vector2(-5, 10), Vector2(-6, 7)])
	uncino.width = 2.0
	uncino.default_color = Catena.STAFFA
	uncino.position = Vector2(1010, 1000)
	uncino.material = Catena.materiale()
	uncino.z_index = -15
	add_child(uncino)
	_blocco(Rect2(700, SOTTO, 280, 500), false, true)                        # arco di roccia: si passa solo sott'acqua
	_blocco(Rect2(1080, PAVIMENTO_SOTTO, 220, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)  # pavimento della camera est
	_blocco(Rect2(1200, SOTTO, 36, 360), false, true)                        # pilastro della risalita (fino a 960)
	_blocco(Rect2(1300, SOTTO, LARGHEZZA_SOTTO - 1300, FONDO_SOTTO - SOTTO), false, false)  # parete est
	for m: Rect2 in MENSOLE:
		_piattaforma(m.position.x, m.position.y, m.size.x)
	_piattaforma(1236, PAVIMENTO, 64)                                          # botola dell'alcova (dal basso si passa)
	# Muro di fondo del sotterraneo, più scuro, e il fondo dei buchi nel pavimento.
	for r in MURO_SOTTO.size():
		for c in MURO_SOTTO[r].length():
			var sigla: String = MURO_SOTTO[r][c]
			var riquadro := Rect2(c * RIQUADRO, SOTTO + r * RIQUADRO, RIQUADRO, RIQUADRO)
			# Niente aperture sopra o dentro l'acqua: erano porte con le sbarre su cui non si arriva (revisione 0.1.47).
			if sigla in ["g", "k", "a", "p"] and ACQUE.any(func(q: Dictionary) -> bool:
					return riquadro.end.x > (q["rett"] as Rect2).position.x and riquadro.position.x < (q["rett"] as Rect2).end.x \
							and riquadro.end.y > float(q["superficie"]) - 110.0):
				sigla = "m"
			var t := _sprite(SIGLE[sigla], Vector2(c * RIQUADRO + RIQUADRO * 0.5, SOTTO + (r + 1) * RIQUADRO), Effetti.L_SFONDO, -50)
			t.modulate = Color(0.46, 0.48, 0.6)
	for buco: Rect2 in [Rect2(84, PAVIMENTO, 64, SOTTO - PAVIMENTO), Rect2(1236, PAVIMENTO + 8, 64, SOTTO - PAVIMENTO - 8)]:
		_buco(buco)
	# Stanzetta segreta dentro il ripiano: dietro il muro crepato, al buio finché non lo si rompe.
	_fondo_scuro(Rect2(48, 410, 140, 70), -45, 0.5)
	_sprite("candele", Vector2(66, PAVIMENTO), Effetti.L_DAVANTI, 0)
	var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 70.0, 1.1, 40.0)
	lume.position = Vector2(66, 462)
	add_child(Ombra.luce(lume))
	var velo_stanza := _velo(Rect2(48, 410, 140, 70), 12, 0.62)
	_struttura("muro_ripiano", "muro", Vector2(188, 410), Vector2(12, 70), 3, [velo_stanza])
	# Camera ovest: assi di legno sopra la fossa (dentro, il cunicolo e lo stanzino col forziere).
	var velo_fossa := _velo(Rect2(150, 1050, 280, 96), 12, 0.62)   # copre anche il pavimento dello stanzino (revisione 0.1.49)
	_struttura("assi", "legno", Vector2(330, PAVIMENTO_SOTTO), Vector2(100, 10), 2, [velo_fossa])
	_forziere("forziere_sotto", Vector2(196, 1120), false)
	# Ripiano di legno con dei dardi sopra: rompendolo (per esempio con un tiro verso l'alto) cadono a terra.
	var ripiano := _struttura("ripiano_legno", "legno", Vector2(440, 960), Vector2(100, 10), 2, [])
	ripiano.da_sotto = true
	var dardi := Raccoglibile.new()
	dardi.cosa = "dardi"
	dardi.quante = 4
	dardi.permanente = true
	dardi.position = Vector2(490, 960)
	add_child(dardi)
	# Il lambda non cattura "dardi" ma un riferimento debole: se i dardi sono già stati raccolti (e liberati) prima che il
	# ripiano si rompa, catturarli dava "Lambda capture at index 0 was freed" (visto in una partita del bot, 04/12/2026).
	var dardi_deboli: WeakRef = weakref(dardi)
	ripiano.rotta.connect(func() -> void:
		var d := dardi_deboli.get_ref() as Raccoglibile
		if d != null:
			var tw := d.create_tween()
			tw.tween_property(d, "position:y", float(PAVIMENTO_SOTTO), 0.35).set_ease(Tween.EASE_IN))
	# Vasca allagata.
	for a: Dictionary in ACQUE:
		var acqua := Acqua.new()
		acqua.rett = a["rett"]
		add_child(acqua)


func _buco(r: Rect2) -> void:
	# Un buco nel pavimento visto di fronte: buio che si fa più nero scendendo, stipiti di pietra ai lati
	# (revisione 0.1.49: era un rettangolo nero col bordo dritto). In fondo, la luce fredda che scende nel pozzo.
	var fondo := Polygon2D.new()
	fondo.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var alto := Color(0.42, 0.4, 0.48)
	var basso := Color(0.04, 0.035, 0.05)
	fondo.vertex_colors = PackedColorArray([alto, alto, basso, basso])
	fondo.texture = SpriteAnimato.foglio("fondamenta")["texture"]   # pietra delle pareti del pozzo, che si perde nel buio
	fondo.uv = fondo.polygon
	fondo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo.material = Catena.materiale()
	fondo.z_index = -45
	add_child(fondo)
	for x: float in [r.position.x, r.end.x - 4.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 4, r.size.y))
		stipite.position = Vector2(x, r.position.y)
		stipite.modulate = Color(0.8, 0.8, 0.85)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -44
		add_child(stipite)
	var luce := Effetti.luce(Color(0.5, 0.6, 0.85), 220.0, 1.0, 40.0)
	luce.add_to_group(LUCI_ATMOSFERA)
	luce.position = Vector2(r.get_center().x, SOTTO + 120.0)
	luce.range_item_cull_mask = Effetti.L_SFONDO | Effetti.L_DAVANTI
	add_child(luce)


func _velo(rett: Rect2, z: int, luce: float) -> Polygon2D:
	# Muratura che copre una stanza segreta finché non si rompe il muro: bordo spezzato come pietra rotta
	# (revisione 0.1.49: un rettangolo scuro a bordi netti sembrava un errore di disegno).
	var caso := RandomNumberGenerator.new()
	caso.seed = int(rett.position.x * 31.0 + rett.position.y)
	var punti := PackedVector2Array()
	var passo := 6.0
	var lati := [[rett.position, Vector2(rett.end.x, rett.position.y)], [Vector2(rett.end.x, rett.position.y), rett.end],
			[rett.end, Vector2(rett.position.x, rett.end.y)], [Vector2(rett.position.x, rett.end.y), rett.position]]
	for lato: Array in lati:
		var da: Vector2 = lato[0]
		var a: Vector2 = lato[1]
		var n := maxi(1, int(da.distance_to(a) / passo))
		var dentro := (rett.get_center() - (da + a) * 0.5).normalized()
		for k in n:
			var p := da.lerp(a, float(k) / n)
			punti.append(p + dentro * caso.randf_range(0.0, 5.0))
	var v := Polygon2D.new()
	v.polygon = punti
	v.texture = SpriteAnimato.foglio("fondamenta")["texture"]
	v.uv = punti
	v.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	v.light_mask = Effetti.L_DAVANTI
	v.z_index = z
	v.color = Color(luce, luce, luce * 1.08)
	add_child(v)
	return v


func _fondo_scuro(rett: Rect2, z: int, luce: float) -> Sprite2D:
	# Roccia scura (fondamenta) per riempire un buco o coprire una stanza segreta.
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, "fondamenta", Rect2(Vector2.ZERO, rett.size))
	s.position = rett.position
	s.light_mask = Effetti.L_SFONDO if z < 0 else Effetti.L_DAVANTI
	if z < 0:
		s.add_to_group(MURO_FONDO)
	s.z_index = z
	s.modulate = Color(luce, luce, luce * 1.08)
	add_child(s)
	return s


func _struttura(nome: String, tipo: String, dove: Vector2, misura: Vector2, vita: int, veli: Array) -> Struttura:
	var st := Struttura.new()
	st.nome = nome
	st.tipo = tipo
	st.position = dove
	st.misura = misura
	st.vita = vita
	for v: CanvasItem in veli:
		st.veli.append(v)
	st.z_index = 2
	add_child(st)
	meccanismi[nome] = st
	return st


func _segreti_della_cripta() -> void:
	# Righe 33, 38-41, 46b-46d: segreti, altare, scorciatoia, soglia, Velata, ospiti e viandante della stanza di prova.
	# Controllo da capo (02/12/2026): sono gli stessi "elementi" che ogni livello può avere nei suoi dati
	# (`_metti_elementi`): un solo sistema per la stanza di prova e per i mondi.
	var elenco: Array = [
		{"cosa": "lapide", "murale": true, "pos": Vector2(516, PAVIMENTO),   # a 60 px dall'altare: a 16 Afferra le confondeva
			"testo": "«Dove le candele non si spengono, dietro la pietra che suona vuota, dorme un pezzo del sigillo.»"},
		{"cosa": "frammento", "pos": Vector2(110, PAVIMENTO)},
		{"cosa": "frammento", "sigillo": "sigillo_sotto", "pos": Vector2(1240, PAVIMENTO_SOTTO)},
		{"cosa": "lapide", "murale": true, "pos": Vector2(400, PAVIMENTO_SOTTO),
			"testo": "«Sotto l'acqua c'è un arco. Oltre l'arco, dove il buio finisce, il secondo pezzo.»"},
		{"cosa": "frammento", "sigillo": "sigillo_torre", "pos": Vector2(2100, 136)},   # non fra il forziere e la catena
		{"cosa": "lapide", "murale": true, "pos": Vector2(1450, PAVIMENTO),
			"testo": "«Il terzo pezzo sta dove la torre tocca il cielo. Ci arriva solo chi sale.»"},
		{"cosa": "riposo", "pos": POSTO_RIPOSO},
		{"cosa": "scorciatoia", "id": "catena_torre", "pos": CATENA_TORRE, "fondo": PAVIMENTO - 10.0},
		{"cosa": "soglia", "pos": POSTO_SOGLIA},
		{"cosa": "npc", "pos": POSTO_VELATA},
		{"cosa": "viandante", "pos": Scelte.posto_viandante(Sogno.numero)},
		{"cosa": "porta", "pos": Vector2(2030, PAVIMENTO)},
	]
	for id: String in Ospiti.ELENCO:
		elenco.append({"cosa": "ospite", "id": id, "pos": Ospiti.ELENCO[id][3]})
	_metti_elementi(elenco)
	for chi: String in Ricordo.tutti():   # riga 46d: i ricordi di chi c'era prima, finché non si leggono
		var posto: Array = Ricordo.dati(chi).get("posto", [])
		if posto.size() == 2 and not Crescita.ricordi.has(chi):
			var r := Ricordo.new()
			r.id = chi
			r.position = Vector2(posto[0], posto[1])
			add_child(r)


func _metti_elementi(elenco: Array) -> void:
	# Elementi di una stanza come dati: {"cosa", "pos", ...}. Nei livelli li porta nel mondo `Livello` (chiave
	# "elementi" della stanza, coordinate locali "x", "y"; "fondo" per le scorciatoie).
	for e: Dictionary in elenco:
		var pos: Vector2 = e["pos"]
		var nodo: Node2D = null
		match String(e["cosa"]):
			"lapide", "frammento", "porta":
				var seg := Segreto.new()
				seg.tipo = String(e["cosa"])
				seg.testo = String(e.get("testo", ""))
				seg.murale = bool(e.get("murale", false))
				if e.has("sigillo"):
					seg.sigillo = String(e["sigillo"])
				if e.has("sigilli"):
					seg.sigilli_richiesti = e["sigilli"]
				if e.has("area"):
					seg.area = String(e["area"])
				if seg.tipo == "porta":
					seg.z_index = -12
				nodo = seg
			"riposo":
				nodo = Riposo.new()   # riga 41
			"scorciatoia":
				var sc := Scorciatoia.new()
				sc.id = String(e.get("id", "scorciatoia_%d_%d" % [roundi(pos.x), roundi(pos.y)]))
				sc.fondo = float(e.get("fondo", pos.y + 200.0))
				sc.lato = int(e.get("lato", -1))
				nodo = sc
			"soglia":
				nodo = Soglia.new()   # riga 40
			"npc":
				nodo = Npc.new()   # riga 39: la Velata
			"ospite":
				if Ospiti.da_incontrare(String(e["id"])):   # riga 46b: finché non si è deciso che fare di loro
					var o := Ospite.new()
					o.id = String(e["id"])
					nodo = o
			"viandante":
				# Riga 46c: in certi sogni un viandante ferito (le prove lo mettono da sé).
				if Scelte.attive() and not Dispositivo.in_prova and Scelte.viandante_in_questo_sogno(Sogno.numero):
					nodo = Viandante.new()
		if nodo != null:
			nodo.position = pos
			add_child(nodo)


func esplora_mappa() -> void:
	# Riga 33: la mappa si disegna dove passa chi gioca. Controllo da capo: anche nei livelli (`luogo_mappa`).
	if is_instance_valid(giocatore):
		Crescita.esplora(giocatore.global_position + Vector2(0, -20), luogo_mappa())


func luogo_mappa() -> String:
	return "" if livello.is_empty() else "%s@%d" % [String(livello.get("nome", "")), int(livello.get("seme", 0))]


func sospetti() -> Array:
	# I muri crepati ancora interi vicino alle parti già viste: la mappa li segna con un punto di domanda.
	var elenco: Array = []
	for s: Node in get_tree().get_nodes_in_group("strutture"):
		var st := s as Struttura
		if st != null and st.integra and is_ancestor_of(st) and Crescita.vista(st.global_position, luogo_mappa()):
			elenco.append(st.global_position + st.misura * 0.5)
	return elenco


func _resti_e_fantasmi() -> void:
	# Riga 28: dove sei morto resta l'essenza (RestoEssenza); dove sei morto le volte prima, una sagoma pallida che si
	# sfalda avvicinandosi (i fantasmi delle partite passate). Controllo da capo: anche nei livelli (`dove_fu`).
	var resto: Dictionary = Crescita.resto
	var punto_resto := dove_fu(resto) if int(resto.get("quante", 0)) > 0 else Vector2.INF
	if punto_resto != Vector2.INF:
		var r := RestoEssenza.new()
		r.quante = int(resto["quante"])
		r.position = punto_resto
		add_child(r)
	for p: Array in Crescita.morti_passate:
		var voce := {"x": p[0], "y": p[1]}
		if p.size() >= 6:
			voce.merge({"livello": p[2], "stanza": p[3], "lx": p[4], "ly": p[5]})
		var dove := dove_fu(voce, false)
		if dove == Vector2.INF or (punto_resto != Vector2.INF and dove.distance_to(punto_resto) < 4.0):
			continue
		var f := aggiungi_finto("figura", Rect2(dove, Vector2(-1 if (int(p[0]) % 2) == 0 else 1, 0)), "protagonista")
		f.colore = Color(0.72, 0.78, 1.0, 0.32)


func luogo_di(punto: Vector2) -> Dictionary:
	# Dove si trova un punto in un livello: nome del livello, della stanza e posizione dentro la stanza ({} fuori).
	if livello.is_empty():
		return {}
	var st := Livello.stanza_di(livello, punto)
	if st.is_empty():
		return {}
	return {"livello": String(livello.get("nome", "")), "stanza": String(st["nome"]),
			"locale": punto - (st["rett"] as Rect2).position}


func dove_fu(voce: Dictionary, anche_altrove: bool = true) -> Vector2:
	# Il punto di un resto o di una morte passata in questa stanza o livello (INF = non è qui). Nei livelli le stanze si
	# rimescolano: si cerca la stessa stanza; se nel sogno di adesso non c'è, il resto (non i fantasmi) aspetta
	# all'ingresso del livello, così l'essenza non si perde per un rimescolamento.
	if livello.is_empty():
		return Vector2(float(voce["x"]), float(voce["y"])) if not voce.has("livello") else Vector2.INF
	if String(voce.get("livello", "")) != String(livello.get("nome", "")):
		return Vector2.INF
	for st: Dictionary in livello["stanze"]:
		if String(st["nome"]) == String(voce.get("stanza", "")):
			return (st["rett"] as Rect2).position + Vector2(float(voce["lx"]), float(voce["ly"]))
	return (livello["inizio"] as Vector2) + Vector2(48, 0) if anche_altrove else Vector2.INF


func _crea_giocatore(dove: Vector2 = INIZIO) -> void:
	giocatore = Giocatore.new()
	giocatore.position = dove
	giocatore.add_to_group("giocatore")
	add_child(giocatore)
	giocatore.limiti(Rect2i(estensione()))
