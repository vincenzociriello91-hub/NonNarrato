extends "res://script/principale/viaggio.gd"
# Principale: riscaldo degli effetti all'avvio.

var menu: Menu
var _riscaldo_finito := false
var giri_interrotti := 0   # giri delle zone interrotti perché la stanza è cambiata (per le prove)
signal riscaldo_finito


func _giro_delle_zone() -> void:
	# Dietro il velo nero la telecamera passa un attimo da ogni zona: il telefono prepara lì i disegni, le luci e le
	# texture del sotterraneo e della galleria. Prima la prima discesa nel sotterraneo dava tre scatti di fila
	# (92, 117 e 73 ms sul Pixel, rapporto della 0.1.49).
	# La stanza può cambiare durante il giro (il bot e le prove partono subito): si tiene quella di partenza e, se viene
	# sostituita, il giro si interrompe senza toccare quella nuova (revisione di Gemini, issue #11).
	var la_stanza: Stanza = stanza
	var occhio := Camera2D.new()
	mondo.add_child(occhio)
	occhio.make_current()
	la_stanza.call("_sagome_per_zona", true)
	for z: Array in la_stanza.zone_foto():
		occhio.global_position = (z[1] as Vector2) + Vector2(0, -60)
		await get_tree().process_frame
		if not is_instance_valid(la_stanza) or la_stanza != stanza:
			giri_interrotti += 1
			break
	if is_instance_valid(la_stanza) and la_stanza == stanza:
		la_stanza.call("_sagome_per_zona", false)
	if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore):
		stanza.giocatore.camera.make_current()
		stanza.giocatore.camera.reset_smoothing()
	occhio.queue_free()
	_riscaldo_finito = true
	riscaldo_finito.emit()


func _titolo_dopo_il_riscaldo() -> void:
	# La schermata iniziale arriva dopo mezzo secondo di gioco acceso dietro il velo e dopo il giro delle zone.
	# Riga 48: intanto c'è la schermata d'avvio (Avvio); il titolo arriva quando chi gioca la tocca.
	avvio = Avvio.new()
	add_child(avvio)
	await get_tree().create_timer(0.6).timeout
	if not _riscaldo_finito:
		await riscaldo_finito
	get_tree().paused = true   # pronto: la stanza dietro si ferma (nessun nemico si muove mentre si guarda l'avvio)
	avvio.pronto = true
	await avvio.finito
	mostra_titolo()


var avvio: Avvio


func _riscalda() -> void:
	# Mostra subito, dietro il velo nero, gli effetti che compariranno più tardi:
	# il dispositivo li prepara ora e non a metà di un combattimento.
	var dove := Stanza.INIZIO + Vector2(0, -130)
	Effetti.scoppio(stanza, dove, Color(1, 0.9, 0.7), 4, 30.0, 0.2, 100.0, true)
	Effetti.scoppio(stanza, dove, Color(0.5, 0.5, 0.5), 4, 30.0, 0.2, 100.0, false)
	var sfera := Proiettile.new()
	sfera.position = dove
	sfera.set("_vita", 0.25)
	stanza.add_child(sfera)
	# Anche i tiri di chi gioca, la freccia dei nemici e le munizioni a terra.
	for i in 4:
		var tiro := Proiettile.new()
		tiro.tipo = ["magia_eroe", "dardo", "freccia_eroe", "freccia"][i]
		tiro.position = dove + Vector2(20.0 + 14.0 * i, 0.0)
		stanza.add_child(tiro)
		tiro.set("_vita", 0.25)   # dopo add_child: _ready dà a ogni tipo la sua durata
	# Catena e attacco della sega a pendolo (linea e poligono illuminati): prima comparivano solo in galleria
	# e il telefono preparava lì il loro disegno, con uno scatto di 133 ms.
	var catena := Line2D.new()
	catena.width = 2.0
	catena.light_mask = Effetti.L_DAVANTI
	catena.points = PackedVector2Array([dove, dove + Vector2(0, 20)])
	var attacco := Polygon2D.new()
	attacco.polygon = PackedVector2Array([dove + Vector2(-7, -4), dove + Vector2(7, -4), dove + Vector2(4, 3)])
	attacco.light_mask = Effetti.L_DAVANTI
	for pezzo: Node2D in [catena, attacco]:
		stanza.add_child(pezzo)
		get_tree().create_timer(0.5).timeout.connect(pezzo.queue_free)
	var pacco := Raccoglibile.new()
	pacco.position = dove + Vector2(-30.0, 0.0)
	stanza.add_child(pacco)
	pacco.set("_t", Raccoglibile.DURATA - 0.3)
	# Lampo bianco del colpo ricevuto, scia della spada e frammenti dei barili.
	Effetti.lampo(stanza.giocatore.sprite, 0.3)
	stanza.giocatore.call("_fendente")
	var barile := Rompibile.new()
	barile.silenzioso = true
	barile.position = dove + Vector2(40, 0)
	stanza.add_child(barile)
	barile.subisci(9, dove, 0.0)
	# Tutte le torce accese con le ombre per qualche fotogramma, poi si torna alla regola normale.
	stanza.riscalda_luci(0.6)
	# Fogli che compaiono solo più avanti (il mimic quando si apre un forziere, le pozioni lasciate dai nemici) e la
	# cenere dei nemici battuti: sul Pixel il primo mimic e il primo bottino davano scatti di 66 e 98 ms.
	for i in Bottino.TIPI_POZIONE.size() + 1:
		var s := SpriteAnimato.new()
		s.carica("mimic" if i == 0 else "pozione_" + String(Bottino.TIPI_POZIONE[i - 1]))
		s.position = dove + Vector2(-60.0 - 16.0 * i, 0.0)
		s.modulate.a = 0.02
		stanza.add_child(s)
		get_tree().create_timer(0.5).timeout.connect(s.queue_free)
	Effetti.cenere(stanza, dove, 6)
	# Issue #22 (Pixel, 0.1.90: FPS a 36-46 nei primi 20 s di partita): anche i fogli e gli oggetti arrivati con le
	# righe 11-45 (creature, boss, NPC, altari, monete, essenza, piume e ascia) si preparano qui, dietro il velo.
	var fogli := ["penitenza", "granchio", "pesce_abissale", "medusa", "tentacolo", "collo_idra", "corpo_idra", "gigante",
			"arpia", "corvo", "ascia_lancio", "monete", "braciere", "piedistallo", "candele", "libri", "libreria",
			"velata", "protagonista", "munizioni_frecce", "munizioni_dardi", "ossa", "ossa_mucchio", "maceria",
			# riga 62c: arredi del rifugio (la prima volta che si entra non devono fermare il gioco)
			"tavolo_crescita", "banco_mercante", "letto", "letto_disfatto", "panca", "sgabello", "incudine", "credenza",
			"leggio_libro", "barile_mele", "rastrelliera_armi", "mensola_bottiglie", "secchio", "pentola", "candela_alta",
			"cassetta_mele", "focolare"]   # controllo da capo: fantasmi, resti, bottino, macerie
	for i in fogli.size():
		var f := SpriteAnimato.new()
		f.carica(String(fogli[i]))
		f.position = dove + Vector2(-60.0 - 12.0 * i, -20.0)
		f.modulate.a = 0.02
		stanza.add_child(f)
		get_tree().create_timer(0.5).timeout.connect(f.queue_free)
	for cosa: String in ["essenza", "monete"]:
		var r := Raccoglibile.new()
		r.cosa = cosa
		r.position = dove + Vector2(60.0, 0.0)
		stanza.add_child(r)
		r.set("_t", Raccoglibile.DURATA - 0.3)
	for tipo_tiro: String in ["piuma", "ascia_eroe"]:
		var t := Proiettile.new()
		t.tipo = tipo_tiro
		t.position = dove + Vector2(80.0, 0.0)
		stanza.add_child(t)
		t.set("_vita", 0.25)
	for materiale: String in ["carne", "ossa", "metallo", "legno"]:
		Effetti.impatto(stanza, dove, materiale, 1.0, 0.3)
	_giro_delle_zone()
	# L'anteprima del menu si prepara ora: aprire la pausa la prima volta non dà più uno scatto.
	menu.prepara_vetrina()
	# Tutti i pezzi del manichino per un attimo: i loro shader sono pronti prima di cambiare aspetto.
	if stanza.giocatore.sprite.has_method("riscalda"):
		stanza.giocatore.sprite.call("riscalda")
