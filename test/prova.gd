extends Node
# Prova automatica sul computer: fa giocare il bot (script/bot.gd, lo stesso che gira sul telefono)
# e aggiunge qualche controllo che ha senso solo qui.
#
#   godot --headless --fixed-fps 60 --path . -- --prova                (solo logica, veloce)
#   godot --fixed-fps 60 --path . -- --prova --schermate=/cartella     (con le schermate)
#   ... --solo-foto                                                    (solo qualche schermata)
#   ... --fasi=torre,enigma_cassa                                      (solo alcune fasi del bot, per correggere)
#
# Stampa "PROVA ok/FALLITA ..." per ogni controllo e chiude con "PROVA FINE falliti: N".

const AZIONI: Array[String] = ["sinistra", "destra", "su", "giu", "salta", "attacca", "rotola", "schiva", "tira", "cambia_arma"]

var _falliti := 0
var _saltati := 0   # revisione 62 (10 C-11): controlli che senza lo schermo vero (o senza Forward+) non si possono fare
var _cartella := ""
var _scatti := 0
var _principale: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--schermate="):
			_cartella = arg.trim_prefix("--schermate=")
	_principale = get_parent()
	_esegui.call_deferred()


# ------------------------------------------------------------------ aiuti

func _g() -> Giocatore:
	return _principale.stanza.giocatore


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tieni(azione: String, n: int) -> void:
	Input.action_press(azione)
	await _fotogrammi(n)
	Input.action_release(azione)


func _tocca(azione: String) -> void:
	Input.action_press(azione)
	await _fotogrammi(2)
	Input.action_release(azione)
	await _fotogrammi(1)


func _rilascia_tutto() -> void:
	for azione in AZIONI:
		Input.action_release(azione)


func _sposta(dove: Vector2, verso: int = 1) -> void:
	_rilascia_tutto()
	var g := _g()
	g.position = dove
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(4)
	await _tieni("destra" if verso > 0 else "sinistra", 2)
	await _fotogrammi(3)


func _verifica(nome: String, riuscita: bool, dettaglio: String = "") -> void:
	print("PROVA %s: %s %s" % ["ok" if riuscita else "FALLITA", nome, dettaglio])
	if not riuscita:
		_falliti += 1


func _salta(nome: String, motivo: String = "serve lo schermo vero") -> void:
	# Revisione 62 (10 C-11): un controllo che qui non si può fare lo si dice, e si conta nella riga finale.
	print("PROVA saltata (%s): %s" % [motivo, nome])
	_saltati += 1


func _riga_finale() -> String:
	# La compilazione cerca "PROVA FINE falliti: 0": i saltati vengono dopo, sulla stessa riga.
	return "PROVA FINE falliti: %d, saltati: %d" % [_falliti, _saltati]


func _scatta(nome: String) -> void:
	if _cartella == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_scatti += 1
	var immagine := get_viewport().get_texture().get_image()
	immagine.save_png(_cartella.path_join("%02d_%s.png" % [_scatti, nome]))


# ------------------------------------------------------------------ prova

func _solo_foto() -> void:
	# Giro breve per guardare la grafica: qualche schermata in punti diversi della stanza.
	Impostazioni.ripristina()
	Impostazioni.scrivi("grafica/qualita", "alta")
	Impostazioni.scrivi("gioco/debug", false)
	await _fotogrammi(70)
	await _scatta("inizio")
	Impostazioni.scrivi("grafica/palette", false)
	await _fotogrammi(6)
	await _scatta("inizio_senza_palette")
	Impostazioni.scrivi("grafica/palette", true)
	# I nemici nuovi, fermi per la foto, e i tiri in volo.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		n.set_physics_process(false)
		if (n as Nemico).tipo == "pipistrello" and (n as Node2D).global_position.x > 2400.0:
			(n as Nemico).sprite.riproduci("vola")
			(n as Node2D).position += Vector2(-40.0, -30.0)
	await _sposta(Vector2(2420, Stanza.PAVIMENTO), 1)
	await _fotogrammi(40)
	await _scatta("sala_nemici_nuovi")
	_g().arma_distanza = "frecce"
	Input.action_press("su")
	await _tocca("tira")
	Input.action_release("su")
	await _fotogrammi(22)
	await _scatta("freccia_in_alto")
	await _sposta(Vector2(1950, Stanza.PAVIMENTO), 1)
	_g().arma_distanza = "magia"
	await _fotogrammi(30)
	await _tocca("tira")
	await _fotogrammi(18)
	await _scatta("magia_e_saltatore")
	# Scudo alzato e magia caricata.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	await _sposta(Vector2(1950, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	_g().call("_inizia_parata")
	await _fotogrammi(4)
	await _scatta("parata_con_scudo")
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _fotogrammi(30)
	_g().energia = Giocatore.ENERGIA_MASSIMA
	Input.action_press("tira")
	await _fotogrammi(60)
	Input.action_release("tira")
	await _fotogrammi(14)
	await _scatta("magia_caricata")
	await _fotogrammi(40)
	await _scatta("esplosione")
	var pacco := Raccoglibile.new()
	pacco.cosa = "frecce"
	pacco.position = Vector2(620, Stanza.PAVIMENTO)
	_principale.stanza.add_child(pacco)
	await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
	await _fotogrammi(30)
	await _scatta("munizioni_a_terra")
	for dove: Vector2 in [Vector2(560, Stanza.PAVIMENTO), Vector2(640, 289), Vector2(900, Stanza.PAVIMENTO), Vector2(1180, 383),
			Vector2(1450, Stanza.PAVIMENTO), Vector2(1760, Stanza.PAVIMENTO), Vector2(2050, 312), Vector2(2160, 136),
			Vector2(2440, Stanza.PAVIMENTO), Vector2(2560, 352), Vector2(2520, 120), Vector2(2770, Stanza.PAVIMENTO)]:
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			if (n as Node2D).global_position.distance_to(dove) < 260.0:
				n.queue_free()   # solo per le foto: nessuno disturba
		await _sposta(dove, 1)
		await _fotogrammi(50)
		await _scatta("x%d_y%d" % [int(dove.x), int(dove.y)])
	# La galleria con i meccanismi in azione: grate aperte, bracieri accesi, gradino alzato.
	var stanza: Stanza = _principale.stanza
	(stanza.meccanismi["porta_tesoro"] as Porta).apri()
	(stanza.meccanismi["porta_alcova"] as Porta).apri()
	var enigma := stanza.meccanismi["bracieri"] as EnigmaBracieri
	for i: int in enigma.ordine:
		enigma.accendi(enigma.bracieri[i])
	await _sposta(Vector2(2600, 120), 1)
	await _fotogrammi(150)
	await _scatta("bracieri_accesi")
	await _sposta(Vector2(2660, -48), -1)
	await _fotogrammi(30)
	await _scatta("nicchia")
	await _sposta(Vector2(2650, Stanza.PAVIMENTO), 1)
	await _fotogrammi(60)
	await _scatta("grata_tesoro_aperta")
	# Due aspetti a caso, sempre gli stessi.
	var caso := RandomNumberGenerator.new()
	for seme in [3, 11]:
		caso.seed = seme
		Equipaggiamento.casuale(caso)
		await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
		await _fotogrammi(30)
		await _scatta("aspetto_%d" % seme)
	Equipaggiamento.ripristina()
	# Ingrandimento: risoluzione interna al 50% con i tre filtri, poi contorni, didascalie e numeri dei danni.
	await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	Impostazioni.scrivi("grafica/risoluzione", 0.5)
	for filtro in ["nitido", "liscio", "sgsr", "fsr"]:   # riga 61: anche FSR 1
		Impostazioni.scrivi("grafica/filtro", filtro)
		await _fotogrammi(4)
		await _scatta("risoluzione_50_" + filtro)
	Impostazioni.ripristina_scheda("grafica")
	Impostazioni.scrivi("grafica/qualita", "alta")
	Impostazioni.scrivi("schermo/adatta", "riempi")
	Impostazioni.scrivi("grafica/filtro", "sgsr")
	await _fotogrammi(4)
	await _scatta("sempre_360_righe_sgsr")
	Impostazioni.ripristina_scheda("schermo")
	Impostazioni.scrivi("acc/contorni", true)
	Impostazioni.scrivi("acc/didascalie", true)
	Impostazioni.scrivi("gioco/numeri_danno", true)
	await _sposta(Vector2(1950, Stanza.PAVIMENTO), 1)
	await _fotogrammi(10)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.global_position.distance_to(_g().global_position) < 260.0:
			nemico.subisci(1, _g().global_position, 0.0)
	Suoni.suona("ruggito", _g().global_position + Vector2(160, 0))
	await _fotogrammi(8)
	await _scatta("contorni_didascalie_danni")
	Impostazioni.ripristina()
	print("PROVA FINE falliti: 0")
	get_tree().quit(0)


# Revisione 62, grave 15: i controlli lavorano su memoria e crescita "di base" scritte in user://prove/; i file veri di chi
# gioca non si toccano mai, così una prova fermata a metà non perde la memoria cresciuta. Alla fine si controlla che i
# file veri siano identici (impronta MD5) e si rimettono gli stati veri.
const FILE_VERI := ["memoria.cfg", "crescita.cfg", "partita.cfg", "posto.cfg", "comandi.cfg", "tasti.cfg", "consigli.cfg",
		"traguardi.cfg", "posto_2/crescita.cfg", "posto_2/partita.cfg", "posto_3/crescita.cfg", "posto_3/partita.cfg"]


func _impronte_file_veri() -> Dictionary:
	var d := {}
	for nome: String in FILE_VERI:
		for f: String in [Salvataggio.CARTELLA_VERA + nome, Salvataggio.CARTELLA_VERA + nome + ".bak"]:
			d[f] = FileAccess.get_md5(f) if FileAccess.file_exists(f) else ""
	return d


func _metti_da_parte() -> Dictionary:
	var d := {"memoria": Memoria.stato(), "crescita": Crescita.stato(), "impronte": _impronte_file_veri()}
	Salvataggio.usa_cartella(Salvataggio.CARTELLA_PROVE)
	Memoria.ripristina_stato({})
	return d


func _rimetti_da_parte(d: Dictionary) -> void:
	var ora := _impronte_file_veri()
	var toccati: Array = []
	for f: String in ora:
		if ora[f] != d["impronte"][f]:
			toccati.append(f)
	_verifica("i controlli non toccano i file veri di chi gioca (memoria, crescita, posti, comandi)", toccati.is_empty(),
			str(toccati))
	Salvataggio.usa_cartella(Salvataggio.CARTELLA_VERA)
	Crescita.ripristina_stato(d["crescita"])
	Memoria.ripristina_stato(d["memoria"])


func _esegui() -> void:
	if OS.get_cmdline_user_args().has("--solo-foto"):
		await _solo_foto()
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--solo-prova="):
			# Una sola prova per nome (es. --solo-prova=_prova_arena), con la memoria di base rimessa poi com'era: per
			# guardare in fretta una cosa nuova, anche con --schermate.
			await _fotogrammi(10)
			var da_parte := _metti_da_parte()
			_principale.ricomincia_stanza()
			await _fotogrammi(30)
			for n: Node in get_tree().get_nodes_in_group("nemici"):
				(n as Nemico).tregua(true)
			# Più prove separate da virgole (--solo-prova=_prova_a,_prova_b), una dopo l'altra.
			for nome: String in arg.trim_prefix("--solo-prova=").split(",", false):
				if not has_method(nome):
					# Revisione 62 (09 C-09): un nome sbagliato diceva "falliti: 0" senza aver provato niente.
					_verifica("--solo-prova: la prova %s esiste" % nome, false)
				elif get_method_argument_count(nome) > 0:
					var primo: Variant = _g()
					for m: Dictionary in get_method_list():
						if m["name"] == nome and String((m["args"] as Array)[0]["class_name"]) == "Stanza":
							primo = _principale.stanza   # _prova_sul_posto e simili vogliono la stanza
					await call(nome, primo)
				else:
					await call(nome)
			_rimetti_da_parte(da_parte)
			print(_riga_finale())
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--solo-mosse"):
		# Solo la prova delle mosse scelte dal cervello (issue #19), con la memoria di base rimessa poi com'era.
		await _fotogrammi(10)
		var da_parte := _metti_da_parte()
		_principale.ricomincia_stanza()
		await _fotogrammi(30)
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			(n as Nemico).tregua(true)
		await _prova_mosse_in_partita(_g())
		await _prova_creature(_g())
		await _prova_gigante(_g())
		await _prova_arpia(_g())
		await _prova_modo_colpo(_g())
		await _prova_colpi_in_stato(_g())
		await _prova_nemici_acqua_parete(_g())
		await _prova_proiettili(_g())
		await _prova_misure_proiettili(_g())
		await _prova_tiri_con_arma(_g())
		await _prova_scritte_brevi(_g())
		await _prova_npc_vivi(_g())
		await _prova_forward_plus(_g())
		await _prova_ui_viva(_g())
		await _prova_routine_nemici(_g())
		await _prova_occhio()
		await _prova_profondita(_g())
		await _prova_sfondo_3d(_g())
		await _prova_mondo_vivo(_g())
		await _prova_luce_acqua(_g())
		await _prova_hdr(_g())
		await _prova_fluidita(_g())
		await _prova_schermo_veloce(_g())
		await _prova_eventi(_g())
		await _prova_finti(_g())
		await _prova_arena(_g())
		_rimetti_da_parte(da_parte)
		print(_riga_finale())
		get_tree().quit()
		return
	await _fotogrammi(10)
	Impostazioni.scrivi("grafica/limite_fps", 120)   # così il bot prova anche la fase col limite di chi gioca
	var prima := {"impostazioni": Impostazioni.tutte(), "aspetto": Equipaggiamento.stato()}
	var memoria_prima := Memoria.stato()
	var cervello_prima := ConfigFile.new()
	Salvataggio.leggi_cfg(cervello_prima, Bot.ESPERIENZA_CERVELLO)
	var giri_prima: int = (cervello_prima.get_value("crescita", "cronologia", []) as Array).size()
	var xp_prima: Dictionary = cervello_prima.get_value("crescita", "abilita", {})
	var bot: Bot = _principale.avvia_bot()
	bot.chiudi_alla_fine = false
	bot.scritta = false
	bot.cartella_foto = _cartella
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--foto-ogni="):
			bot.foto_ogni = int(arg.trim_prefix("--foto-ogni="))
	bot.seme = 4242   # sul computer la partita libera va sempre allo stesso modo (sul telefono no)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fasi="):
			bot.solo_fasi = arg.trim_prefix("--fasi=").split(",")
		elif arg.begins_with("--seme-livello="):   # per provare una stanza precisa del livello (es. la pietra veggente)
			bot.seme_livello = int(arg.trim_prefix("--seme-livello="))
		elif arg.begins_with("--durata-partita="):   # partita corta, per provare in fretta ciò che le sta intorno
			bot.durata_partita = float(arg.trim_prefix("--durata-partita="))
	bot.avvia()
	var falliti_bot: int = await bot.finito
	_falliti += falliti_bot
	# Coi nemici sempre svegli una prova può essere rovinata fino all'ultimo tentativo: deve succedere di rado.
	_verifica("prove rovinate dai nemici fino all'ultimo: al massimo 2", bot.disturbate.size() <= 2,
			str(bot.disturbate.map(func(c: Dictionary) -> String: return c["nome"])))

	# Un fotogramma lento finisce nel rapporto con il contesto della partita.
	Rapporto.call("_registra_scatto", 0.12, 3)
	var ultimo: Dictionary = {}
	for e: Dictionary in Rapporto.get("_eventi"):
		if e.get("tipo", "") == "scatto":
			ultimo = e
	_verifica("scatto registrato con il contesto", ultimo.get("ms", 0.0) == 120.0 and ultimo.get("shader_nuovi", -1) == 3
			and ultimo.has("stato") and ultimo.has("torce_con_ombra"), str(ultimo))
	var dopo := {"impostazioni": Impostazioni.tutte(), "aspetto": Equipaggiamento.stato()}
	_verifica("il bot rimette impostazioni e aspetto di prima", not FileAccess.file_exists(Bot.SEGNO) and dopo == prima,
			str(dopo) if dopo != prima else "")
	# Una sola memoria che cresce: il bot non la azzera e non rimette quella di prima.
	var memoria_dopo := Memoria.stato()
	var cresciuta := int(memoria_dopo["sogni"]) >= int(memoria_prima["sogni"])
	for posto: String in (memoria_prima["veterani"] as Dictionary):
		cresciuta = cresciuta and (memoria_dopo["veterani"] as Dictionary).has(posto) \
				and float(memoria_dopo["veterani"][posto]["xp"]) >= float(memoria_prima["veterani"][posto]["xp"])
	for azione: String in (memoria_prima.get("abitudini_totali", {}) as Dictionary):
		cresciuta = cresciuta and int(memoria_dopo["abitudini_totali"].get(azione, 0)) >= int(memoria_prima["abitudini_totali"][azione])
	var xp_nuova := 0.0
	var xp_vecchia := 0.0
	for veterano: Dictionary in (memoria_dopo["veterani"] as Dictionary).values():
		xp_nuova += float(veterano["xp"])
	for veterano: Dictionary in (memoria_prima["veterani"] as Dictionary).values():
		xp_vecchia += float(veterano["xp"])
	var giro_intero := bot.solo_fasi.is_empty()   # con --fasi= il bot fa poco: si controlla solo che nulla si cancelli
	_verifica("memoria dei nemici: il bot non la cancella e i nemici crescono", cresciuta and (xp_nuova > xp_vecchia or not giro_intero),
			"xp veterani %.0f -> %.0f, sogni %d -> %d" % [xp_vecchia, xp_nuova, memoria_prima["sogni"], memoria_dopo["sogni"]])
	# Il bot cresce: la sua esperienza si somma a quella di sempre e il giro finisce nella cronologia.
	var cervello_dopo := ConfigFile.new()
	Salvataggio.leggi_cfg(cervello_dopo, Bot.ESPERIENZA_CERVELLO)
	var giri_dopo: int = (cervello_dopo.get_value("crescita", "cronologia", []) as Array).size()
	var xp_dopo: Dictionary = cervello_dopo.get_value("crescita", "abilita", {})
	var mai_scesa := true
	var salita := false
	for a: String in Bot.ABILITA:
		mai_scesa = mai_scesa and float(xp_dopo.get(a, 0.0)) >= float(xp_prima.get(a, 0.0))
		salita = salita or float(xp_dopo.get(a, 0.0)) > float(xp_prima.get(a, 0.0))
	_verifica("bot: cresce e ricorda ogni giro", giri_dopo == giri_prima + 1 and mai_scesa and (salita or not giro_intero),
			"%s -> %s" % [xp_prima, xp_dopo])
	_verifica("bot: livelli dall'esperienza", Bot.livello_da_xp(0.0) == 0 and Bot.livello_da_xp(30.0) == 1
			and Bot.livello_da_xp(750.0) == 5 and Bot.livello_da_xp(1e9) == 10)
	# Ogni giro le prove tecniche cambiano ordine: due semi diversi, due ordini diversi (e tutte le prove ci sono).
	var a := Bot.ordine_prove(1)
	var b := Bot.ordine_prove(2)
	var c := Bot.ordine_prove(3)
	var tutte := a.duplicate()
	tutte.sort()
	var attese := Bot.PROVE.duplicate()
	attese.sort()
	_verifica("bot: l'ordine delle prove cambia a ogni giro", (a != b or b != c) and tutte == attese, "%s / %s" % [a, b])
	# I controlli che seguono provano una cosa alla volta e vogliono nemici "di base": la memoria vera si mette
	# da parte e si rimette intera alla fine (niente si perde: è solo per questi controlli sul computer).
	var da_parte := _metti_da_parte()
	var memoria_vera: Dictionary = da_parte["memoria"]
	_prova_lezione_fallita()
	await _prova_controlli_del_bot()
	await _prova_impostazioni_suoni_aggiornamenti()
	await _prova_dispositivo()
	await _prova_compenetrazioni()
	await _prova_da_giocatore()
	await _prova_hud()
	_prova_avvio_bot()
	await _prova_livelli()
	await _prova_riscaldo()
	await _prova_trappole_bot()
	await _prova_ritirata_bot()
	await _prova_bot_ambiente()
	await _prova_bot_contro_tiratore()
	_prova_navigatore_impara()
	await _prova_riparo_bot()
	await _prova_ombre()
	await _prova_movimenti()
	await _prova_atmosfera()
	await _prova_figure()
	await _prova_sensazioni()
	await _prova_colpi()
	await _prova_mosse_nemici()
	await _prova_disposizione()
	await _prova_interagibili_distanti()
	_prova_proporzioni()
	_prova_armonia()
	_prova_quaternius()
	await _prova_titolo_e_salvataggi()
	await _prova_sotterraneo()
	await _prova_bottino()
	await _prova_armi_e_bestione()
	await _prova_nemesi_e_veterani()
	await _prova_meccanismi()
	await _prova_ondate()
	if bot.solo_fasi.is_empty() or bot.solo_fasi.has("prestazioni"):
		_verifica("il bot prova anche il limite FPS di chi gioca", bot.fasi.any(func(f: Dictionary) -> bool: return f["nome"] == "prestazioni_120fps"))
	print("PROVA bot: %d controlli, fasi %s" % [bot.controlli.size(), JSON.stringify(bot.fasi.map(func(f: Dictionary) -> String: return "%s %.0fs" % [f["nome"], f["secondi"]]))])
	_rimetti_da_parte(da_parte)
	_verifica("la memoria vera torna intera dopo i controlli", Memoria.stato() == memoria_vera)
	Impostazioni.ripristina()
	print(_riga_finale())
	get_tree().quit(1 if _falliti > 0 else 0)


func _prova_entra_pulito(titolo: Titolo) -> void:
	# Revisione 62, gravi 1 e 2: entrando dal titolo la scena riparte pulita (né il rifugio né l'area segreta di prima,
	# l'altare del riposo dal salvataggio) e riprendere nel rifugio non fa passare un'altra notte.
	var altare := Vector2(700, Stanza.PAVIMENTO)
	_principale.set("in_rifugio", false)
	_principale.set("punto_riposo", altare)
	Partita.salva(_principale)
	_principale.set("in_rifugio", true)
	_principale.set("in_area_segreta", true)
	_principale.set("punto_riposo", null)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var riposo: Variant = _principale.get("punto_riposo")
	var pulito: bool = not _principale.in_rifugio and not _principale.in_area_segreta and riposo == altare \
			and (Partita.dati.get("riposo", []) as Array).size() == 2
	_verifica("titolo: Continua riparte pulito (niente rifugio né area segreta di prima, l'altare dal salvataggio)", pulito,
			"rifugio %s area %s riposo %s salvato %s" % [_principale.in_rifugio, _principale.in_area_segreta, riposo,
			Partita.dati.get("riposo", [])])
	# Revisione 62 (01 C-06): a ondate finite Continua riprende lo stesso sogno (col varco aperto), non uno nuovo.
	_principale.stanza.sogno_completato = true
	var sogno_prima: int = _principale.sogno
	Partita.salva(_principale)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	_verifica("titolo: a ondate finite Continua riprende lo stesso sogno", _principale.sogno == sogno_prima
			and _principale.stanza.sogno_completato, "sogno %d (era %d), completato %s" % [_principale.sogno, sogno_prima,
			_principale.stanza.sogno_completato])
	_principale.vai_al_rifugio()
	await _fotogrammi(10)
	Partita.salva(_principale)   # "rifugio": true
	var notti := Crescita.notti
	Dispositivo.in_prova = false   # solo qui: nelle prove la notte non passa mai e il controllo non potrebbe fallire
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var nel_rifugio: bool = _principale.in_rifugio
	var dopo_ripresa := Crescita.notti
	_principale.vai_al_rifugio()   # come dopo una morte: qui la notte passa
	await _fotogrammi(4)
	var dopo_ritorno := Crescita.notti
	Dispositivo.in_prova = true
	_verifica("rifugio: Continua non fa passare un'altra notte, un ritorno vero sì", nel_rifugio and dopo_ripresa == notti
			and dopo_ritorno == notti + 1, "rifugio %s notti %d -> %d -> %d" % [nel_rifugio, notti, dopo_ripresa, dopo_ritorno])
	_principale.set("in_rifugio", false)
	_principale.call("_al_primo_livello")


func _prova_giu_salto_direzione() -> void:
	# Revisione 62 (grave 6): giù + salto tenendo una direzione: si scende attraverso la piattaforma passante senza
	# riprenderla con le mani, e dopo le piattaforme passanti reggono di nuovo.
	var calmi: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			calmi.append(n)
	var esiti: Array = []
	for verso: int in [1, -1]:
		await _sposta(Vector2(640, 280), verso)
		await _fotogrammi(20)
		var g := _g()
		var su: bool = g.is_on_floor() and g.call("_su_piattaforma")
		var y0 := g.global_position.y
		var scavalchi := Rapporto.contatore("scavalchi") + Rapporto.contatore("issate")
		Input.action_press("giu")
		Input.action_press("destra" if verso > 0 else "sinistra")
		await _fotogrammi(2)
		await _tocca("salta")
		await _fotogrammi(60)
		_rilascia_tutto()
		await _fotogrammi(30)
		var sceso := g.global_position.y > y0 + 40.0
		var regge := g.get_collision_mask_value(2)
		var ripreso := Rapporto.contatore("scavalchi") + Rapporto.contatore("issate") > scavalchi
		if not (su and sceso and regge and not ripreso):
			esiti.append("verso %d: sopra %s, sceso %s (%.0f -> %.0f), piattaforme %s, ripresa %s" % [verso, su, sceso, y0,
					g.global_position.y, regge, ripreso])
	_verifica("giù + salto con una direzione: si scende dalla piattaforma passante e poi le piattaforme reggono", esiti.is_empty(),
			str(esiti))
	for n: Node in calmi:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _aspetta_transizione(massimo: int = 400) -> void:
	for i in massimo:
		await get_tree().process_frame
		if not bool(_principale.get("_in_transizione")):
			return


func _prova_titolo_e_salvataggi() -> void:
	# Scrittura sicura: .tmp poi rinomina, copia .bak, lettura dalla copia se il file è rovinato.
	var file := "user://prova_salvataggio.cfg"
	Salvataggio.cancella(file)
	var cfg := ConfigFile.new()
	cfg.set_value("a", "b", 1)
	var primo := Salvataggio.scrivi_cfg(cfg, file)
	cfg.set_value("a", "b", 2)
	var secondo := Salvataggio.scrivi_cfg(cfg, file)
	_verifica("salvataggi: scrittura sicura con copia di riserva", primo and secondo and FileAccess.file_exists(file)
			and FileAccess.file_exists(file + ".bak") and not FileAccess.file_exists(file + ".tmp"))
	var rovinato := FileAccess.open(file, FileAccess.WRITE)
	rovinato.store_string("[a\nb = = = \"")
	rovinato.close()
	var recuperati := Salvataggio.recuperati
	var letto := ConfigFile.new()
	var esito := Salvataggio.leggi_cfg(letto, file)
	_verifica("salvataggi: un file rovinato si riprende dalla copia", esito == OK and int(letto.get_value("a", "b", 0)) == 1
			and Salvataggio.recuperati == recuperati + 1, "esito %d, valore %s" % [esito, str(letto.get_value("a", "b", 0))])
	# Revisione 62 (grave 9): un file rimasto vuoto (spegnimento brusco, disco pieno) non vale come buono: si legge la copia,
	# e scrivendo dopo la copia buona non viene sostituita da quello vuoto.
	cfg.set_value("a", "b", 3)
	Salvataggio.scrivi_cfg(cfg, file)   # file = 3 (la copia resta l'ultima buona)
	var prima_copia := ConfigFile.new()
	prima_copia.load(file + ".bak")
	var buona := int(prima_copia.get_value("a", "b", -1))
	FileAccess.open(file, FileAccess.WRITE).close()   # il file principale resta vuoto
	var letto_vuoto := ConfigFile.new()
	var esito_vuoto := Salvataggio.leggi_cfg(letto_vuoto, file)
	cfg.set_value("a", "b", 4)
	Salvataggio.scrivi_cfg(cfg, file)
	var copia := ConfigFile.new()
	copia.load(file + ".bak")
	_verifica("salvataggi: un file vuoto non vale come buono e non rovina la copia", esito_vuoto == OK
			and buona > 0 and int(letto_vuoto.get_value("a", "b", 0)) == buona and int(copia.get_value("a", "b", 0)) == buona,
			"copia buona %d, letto %s, copia dopo %s" % [buona, letto_vuoto.get_value("a", "b", 0), copia.get_value("a", "b", 0)])
	Salvataggio.cancella(file)
	_verifica("salvataggi: si cancellano anche le copie", not FileAccess.file_exists(file) and not FileAccess.file_exists(file + ".bak"))

	# Partita in corso: si salva e si riprende.
	var memoria_prima := Memoria.stato()
	var percorso_vero := Partita.percorso
	Partita.percorso = "user://prova_partita.cfg"
	Partita.cancella()
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondata = 3
	_g().vita = 5
	_g().munizioni["dardi"] = 3
	_g().arma_distanza = "frecce"
	_principale.set("sogno", 4)
	var salvata := Partita.salva(_principale)
	Partita.carica()
	_verifica("partita: si salva e si rilegge", salvata and Partita.esiste() and int(Partita.dati["ondata"]) == 3
			and int(Partita.dati["vita"]) == 5 and Partita.descrizione() == "Sogno 4 · terza ondata", Partita.descrizione())

	# Schermata iniziale: Continua riporta il sogno salvato.
	var titolo: Titolo = _principale.titolo
	_principale.mostra_titolo()
	await _fotogrammi(30)
	await _scatta("titolo")
	var hud: Hud = _principale.hud
	_verifica("titolo: si apre sopra il gioco in pausa", titolo.visible and get_tree().paused and not hud.visible
			and (titolo.tasti["continua"] as Button).visible and not Partita.attiva)
	_principale.ricomincia_stanza()   # come all'avvio: la stanza dietro il titolo è nuova
	await get_tree().process_frame
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	stanza = _principale.stanza
	_verifica("titolo: Continua riprende ondata, vita, munizioni e arma", not titolo.visible and not get_tree().paused
			and hud.visible and Partita.attiva and stanza.ondata == 3 and _g().vita == 5 and int(_g().munizioni["dardi"]) == 3
			and _g().arma_distanza == "frecce" and int(_principale.get("sogno")) == 4,
			"ondata %d vita %d dardi %d arma %s sogno %d" % [stanza.ondata, _g().vita, _g().munizioni["dardi"], _g().arma_distanza, _principale.get("sogno")])
	# Dal menu di pausa si salva e si torna al titolo.
	_g().vita = 6
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	var menu: Menu = _principale.menu
	menu.get("_al_titolo").visible = true
	(menu.get("_al_titolo") as Button).pressed.emit()
	await _fotogrammi(4)
	Partita.carica()
	_verifica("pausa: \"Salva e torna al titolo\" salva e mostra il titolo", titolo.visible and get_tree().paused and not menu.aperto
			and int(Partita.dati.get("vita", 0)) == 6 and not Partita.attiva, str(Partita.dati))
	# Impostazioni aperte dal titolo: chiudendole si resta al titolo.
	(titolo.tasti["impostazioni"] as Button).pressed.emit()
	await _fotogrammi(4)
	# Dalla 62d dal titolo si aprono subito le impostazioni (niente voci della pausa).
	var aperto_bene: bool = menu.aperto and menu.vista == "impostazioni" and not (menu.get("_al_titolo") as Button).is_visible_in_tree()
	menu.chiudi()
	await _fotogrammi(4)
	_verifica("titolo: le impostazioni si aprono e si torna al titolo", aperto_bene and titolo.visible and get_tree().paused)
	# Tasto Indietro: la prima volta avvisa, la seconda chiude (qui non si chiude davvero).
	var prima_volta := titolo.indietro()
	var seconda_volta := titolo.indietro()
	_verifica("titolo: Indietro due volte per uscire", not prima_volta and seconda_volta)
	# Nuovo sogno con una partita salvata: prima la conferma, poi un sogno nuovo dall'inizio.
	(titolo.tasti["nuovo"] as Button).pressed.emit()
	await _fotogrammi(2)
	var chiede := titolo.in_conferma()
	(titolo.tasti["conferma_si"] as Button).pressed.emit()
	await _aspetta_transizione()
	stanza = _principale.stanza
	_verifica("titolo: Nuovo sogno chiede conferma e riparte da capo", chiede and not titolo.visible and int(_principale.get("sogno")) == 5
			and stanza.ondata == 1 and _g().vita == Giocatore.VITA_MASSIMA and int(Partita.dati.get("sogno", 0)) == 5,
			"sogno %d ondata %d vita %d" % [_principale.get("sogno"), stanza.ondata, _g().vita])
	# Una nuova ondata salva la partita.
	var quante := Partita.salvataggi
	stanza.ondata = 2
	await _fotogrammi(3)
	_verifica("partita: una nuova ondata la salva", Partita.salvataggi > quante and int(Partita.dati.get("ondata", 0)) == 2)
	# Revisione 62 (01 C-07): Continua non taglia i cuori in più (statistica Vita) né la faretra (+3 dardi).
	var crescita := Crescita.stato()
	Crescita.stat["vita"] = 4
	if not Crescita.abilita.has("faretra"):
		Crescita.abilita.append("faretra")
	var vm := _g().vita_massima()
	Partita.dati["vita"] = vm
	Partita.dati["munizioni"] = {"dardi": _g().munizioni_massime("dardi")}
	Partita.applica(stanza)
	var tenuti := vm > Giocatore.VITA_MASSIMA and _g().vita == vm and int(_g().munizioni["dardi"]) == _g().munizioni_massime("dardi") \
			and _g().munizioni_massime("dardi") > int(Giocatore.MUNIZIONI_MASSIME["dardi"])
	_verifica("titolo: Continua tiene i cuori in più e la faretra", tenuti, "vita %d su %d, dardi %d" % [_g().vita, vm, _g().munizioni["dardi"]])
	Crescita.ripristina_stato(crescita)
	await _prova_entra_pulito(titolo)
	Partita.attiva = false
	Partita.cancella()
	Partita.percorso = percorso_vero
	Partita.carica()
	Memoria.ripristina_stato(memoria_prima)
	_principale.set("sogno", 1)
	_principale.ricomincia_stanza()
	await _fotogrammi(10)


func _prova_armi_e_bestione() -> void:
	# Munizioni raccolte passandoci sopra, aiuto alla mira, corazza del bestione.
	var g := _g()
	if g.stato == Giocatore.Stato.MORTO:
		await _fotogrammi(200)
		g = _g()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var salvate: Dictionary = g.munizioni.duplicate()
	g.munizioni["dardi"] = 2
	var pacco := Raccoglibile.new()
	pacco.cosa = "dardi"
	pacco.quante = 3
	pacco.position = g.global_position
	_principale.stanza.add_child(pacco)
	await _fotogrammi(6)
	_verifica("passando sopra le munizioni si raccolgono", int(g.munizioni["dardi"]) == 5 and not is_instance_valid(pacco),
			"dardi %d" % g.munizioni["dardi"])
	g.munizioni = salvate

	# Aiuto alla mira: un nemico poco sopra, davanti, viene preso anche tirando dritto; dietro no.
	# (Gli altri nemici, se ce ne sono ancora, per un attimo non contano.)
	var altri := get_tree().get_nodes_in_group("nemici")
	for n: Node in altri:
		n.remove_from_group("nemici")
	var bersaglio := Nemico.new()
	bersaglio.tipo = "arciere"
	bersaglio.position = g.global_position + Vector2(150.0, -40.0)
	bersaglio.set_physics_process(false)
	bersaglio.add_to_group("nemici")
	_principale.stanza.add_child(bersaglio)
	await _fotogrammi(2)
	var dritto := g.bersaglio_tiro(false)
	var direzione := g.direzione_tiro(false)
	bersaglio.position = g.global_position + Vector2(-150.0, -40.0)
	await _fotogrammi(2)
	var dietro := g.bersaglio_tiro(false)
	_verifica("aiuto alla mira: prende il nemico nel cono davanti, non quello alle spalle", dritto == bersaglio and dietro == null
			and direzione.y < -0.05, "direzione %s" % str(direzione))
	bersaglio.queue_free()
	for n: Node in altri:
		if is_instance_valid(n):
			n.add_to_group("nemici")

	# Corazza del bestione: da davanti para la spada, la magia passa; alle spalle la spada passa.
	var bestione := Nemico.new()
	bestione.tipo = "bestione"
	bestione.position = g.global_position + Vector2(80.0, 0.0)
	bestione.set_physics_process(false)
	_principale.stanza.add_child(bestione)
	await _fotogrammi(2)
	bestione.verso = -1
	var parate := Rapporto.contatore("parate_bestione")
	var davanti := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0)
	var magia := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0, "magia")
	bestione.stato = Nemico.Stato.PATTUGLIA
	var spalle := bestione.subisci(1, bestione.global_position + Vector2(30.0, -20.0), 100.0)
	var rotta := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0, "mischia", {"rompe": true})
	_verifica("lo spadone e le asce rompono la corazza del bestione", rotta)
	_verifica("il bestione para da davanti, non la magia né i colpi alle spalle", not davanti and magia and spalle
			and Rapporto.contatore("parate_bestione") == parate + 1, "davanti %s, magia %s, spalle %s" % [davanti, magia, spalle])
	bestione.queue_free()
	await _fotogrammi(2)

	# Scudo: da davanti para (e chi colpisce barcolla), da dietro no.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	g = _g()
	var vita := g.vita
	g.call("_inizia_parata")
	var colpito_davanti := g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 100.0)
	g.call("_inizia_parata")
	var colpito_dietro := g.subisci(1, g.global_position + Vector2(-g.verso * 30.0, -20.0), 100.0)
	_verifica("lo scudo para i colpi da davanti, non quelli alle spalle", not colpito_davanti and colpito_dietro,
			"vita %d -> %d" % [vita, g.vita])
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(60)
	# Le combinazioni: la seconda arma aggiunge un colpo ed è più veloce.
	var spada: Array = Armi.colpi("spada", "mano_vuota")
	var doppia: Array = Armi.colpi("spada", "seconda_spada")
	_verifica("seconda arma: un colpo in più e più veloce", doppia.size() == spada.size() + 1
			and float(doppia[0]["t"]) < float(spada[0]["t"]))


func _prova_nemesi_e_veterani() -> void:
	# Il bot non muore più apposta: qui si prova sul computer che chi ti uccide diventa nemesi, che a ogni
	# ritorno impara qualcosa, che ricorda l'arma che l'ha battuta, e che i veterani salgono di livello.
	var salvata := Memoria.stato()
	Memoria.ripristina_stato({})
	var finto := Nemico.new()
	finto.tipo = "scheletro"
	finto.id_posto = "prova@1"
	Memoria.nemico_ha_ucciso(finto)
	var rec: Array = Memoria.nemesi_per("scheletro")
	_verifica("chi ti uccide diventa una nemesi", rec.size() == 1 and int(rec[0]["vittorie"]) == 1)
	finto.nemesi = (rec[0] as Dictionary).duplicate()
	Memoria.nemico_ha_ucciso(finto)
	rec = Memoria.nemesi_per("scheletro")
	_verifica("la nemesi che vince ancora cresce e impara una capacità", int(rec[0]["potere"]) >= 2
			and (rec[0]["capacita"] as Array).size() == 1, str(rec[0]))
	finto.nemesi = (rec[0] as Dictionary).duplicate()
	Memoria.nemico_sconfitto(finto, "ascia")
	rec = Memoria.nemesi_per("scheletro")
	_verifica("battuta, la nemesi ricorda l'arma e impara ancora", rec[0]["arma_nemica"] == "ascia"
			and (rec[0]["capacita"] as Array).size() == 2 and Memoria.dettagli_nemesi(rec[0]).contains("ascia"), str(rec[0]))   # riga 52: nei dettagli
	# La nemesi in stanza: più vita del normale, e para spesso l'arma che l'ha battuta.
	var forte := Nemico.new()
	forte.tipo = "scheletro"
	forte.nemesi = (rec[0] as Dictionary).duplicate()
	forte.set_physics_process(false)
	_principale.stanza.add_child(forte)
	await _fotogrammi(2)
	_verifica("la nemesi torna più forte", forte.vita > int(Nemico.TIPI["scheletro"]["vita"]), "vita %d" % forte.vita)
	forte.queue_free()
	# Veterani: ogni morte dà esperienza, il livello sale piano.
	for i in 10:
		Memoria.veterano_morto("prova@1", 6.0, 2)
	var livello := Memoria.livello_veterano("prova@1")
	var veterano := Nemico.new()
	veterano.tipo = "scheletro"
	veterano.id_posto = "prova@1"
	veterano.ondata = 3
	veterano.set_physics_process(false)
	_principale.stanza.add_child(veterano)
	await _fotogrammi(2)
	_verifica("i veterani salgono di livello e tornano più forti", livello >= 2 and veterano.livello == livello
			and veterano.vita > int(Nemico.TIPI["scheletro"]["vita"]), "livello %d, vita %d" % [livello, veterano.vita])
	veterano.queue_free()
	finto.free()   # mai entrato nella scena
	await _fotogrammi(2)
	Memoria.ripristina_stato(salvata)


func _prova_meccanismi() -> void:
	# Il bot ora gioca libero (risolve enigmi e apre forzieri solo se gli va): qui ogni meccanismo
	# della galleria si prova a colpo sicuro, in una stanza nuova a nemici fermi.
	var salvati := Equipaggiamento.stato()
	Equipaggiamento.azzera_tesori()
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var m := stanza.meccanismi
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	stanza.ondate_attive = false
	var g := _g()
	# Leva e grata, forziere (vita, frecce, frammento).
	(m["leva_alcova"] as Leva).interagisci(g)
	await _fotogrammi(80)
	_verifica("la leva apre la grata dell'alcova", (m["porta_alcova"] as Porta).del_tutto_aperta())
	g.vita = 3
	g.arma_distanza = "frecce"   # dalla riga 51 il forziere ridà le munizioni dell'arma in mano: si impugna l'arco
	g.munizioni["frecce"] = 0
	var forziere := m["forziere_alcova"] as Forziere
	forziere.interagisci(g)
	await _fotogrammi(40)   # il coperchio si apre, poi esce il premio
	_verifica("il forziere cura, ridà le frecce e ha un frammento", forziere.aperto and g.vita > 3
			and int(g.munizioni["frecce"]) > 0 and forziere.contenuto.has("frammento"), str(forziere.contenuto))
	# Piastra e balestra.
	var scoccate := Rapporto.contatore("frecce_scoccate")
	await _sposta(Vector2((m["piastra_freccia"] as Node2D).global_position.x, Stanza.PAVIMENTO), -1)
	await _fotogrammi(60)
	_verifica("la piastra fa scattare la balestra", Rapporto.contatore("frecce_scoccate") > scoccate)
	# Spuntoni: chi ci resta sopra si ferisce.
	g.vita = Giocatore.VITA_MASSIMA
	var subite := Rapporto.contatore("trappole_subite")
	await _sposta(Vector2((m["spuntoni"] as Node2D).global_position.x, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	for i in 300:
		if Rapporto.contatore("trappole_subite") > subite:
			break
		await _fotogrammi(1)
	_verifica("gli spuntoni feriscono chi ci resta sopra", Rapporto.contatore("trappole_subite") > subite)
	await _sposta(Vector2(1500, Stanza.PAVIMENTO), 1)
	await _fotogrammi(60)
	g.vita = Giocatore.VITA_MASSIMA
	# Lastra fragile: crolla poco dopo che ci si sale, poi torna.
	var lastra := m["crollo1"] as PiattaformaFragile
	var crolli := Rapporto.contatore("piattaforme_crollate")
	await _sposta(lastra.global_position + Vector2(PiattaformaFragile.LARGHEZZA * 0.5, -2.0), 1)
	_rilascia_tutto()
	await _fotogrammi(150)
	var crollata := Rapporto.contatore("piattaforme_crollate") > crolli
	await _sposta(Vector2(1900, Stanza.PAVIMENTO), 1)
	await _fotogrammi(240)
	_verifica("la lastra fragile crolla e poi torna", crollata and lastra.presente)
	# Montacarichi: sale e scende da solo.
	var montacarichi := m["montacarichi"] as Node2D
	var quote := {}
	for i in 12:
		quote[roundi(montacarichi.global_position.y / 40.0)] = true
		await _fotogrammi(40)
	_verifica("il montacarichi sale e scende", quote.size() >= 3, str(quote.keys()))
	# Cassa sulla piastra: la grata del tesoro resta alzata.
	var cassa := m["cassa_enigma"] as RigidBody2D
	var piastra := m["piastra_tesoro"] as Piastra
	cassa.global_position = Vector2(piastra.global_position.x, Stanza.PAVIMENTO - 2.0)
	cassa.linear_velocity = Vector2.ZERO
	await _fotogrammi(120)
	_verifica("la cassa sulla piastra tiene alzata la grata del tesoro", piastra.da_cassa and (m["porta_tesoro"] as Porta).del_tutto_aperta())
	# Bracieri: ordine sbagliato si spengono; ordine giusto alza il gradino; il forziere d'oro dà un colore.
	var enigma := m["bracieri"] as EnigmaBracieri
	var sbagli := Rapporto.contatore("enigmi_sbagliati")
	var sbagliato: int = enigma.ordine[1]
	enigma.accendi(enigma.bracieri[sbagliato])
	await _fotogrammi(90)
	_verifica("bracieri: nell'ordine sbagliato si spengono", Rapporto.contatore("enigmi_sbagliati") > sbagli and enigma.accesi.is_empty())
	for i: int in enigma.ordine:
		enigma.accendi(enigma.bracieri[i])
	await _fotogrammi(160)
	_verifica("bracieri: nell'ordine giusto si alza il gradino segreto", enigma.soluzione and (m["gradino"] as Porta).del_tutto_aperta())
	var oro := m["forziere_oro"] as Forziere
	oro.interagisci(g)
	await _fotogrammi(40)
	_verifica("il forziere d'oro dà un colore nuovo", oro.aperto and oro.contenuto.has("colore"), str(oro.contenuto))
	Equipaggiamento.ripristina_stato(salvati)
	g.vita = Giocatore.VITA_MASSIMA


func _prova_ondate() -> void:
	# Stanza vuota -> i caduti si rialzano (più forti), quattro volte; dopo la quarta il sogno si quieta.
	var salvata := Memoria.stato()
	_principale.ricomincia_stanza()   # una stanza nuova: si parte dalla prima ondata
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var ondata_prima := stanza.ondata
	var forze: Array = []
	for giro in Stanza.ONDATE:
		if stanza.sogno_completato:
			break
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			var nemico := n as Nemico
			if nemico.get_parent() == stanza and nemico.stato != Nemico.Stato.MORTO:
				nemico.vita = 0
				nemico.call("_muori", 1.0)
		_g().vita = Giocatore.VITA_MASSIMA
		await _fotogrammi(int((Stanza.ATTESA_ONDATA + 1.0) * 60.0))
		var massima := 0
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			if (n as Nemico).stato != Nemico.Stato.MORTO:
				massima = maxi(massima, int(n.get("_forza")))
		forze.append(massima)
	# Riga 32: dopo l'ultima ondata arriva La Penitenza; battuta lei, il sogno si quieta.
	var penitenza := false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.get_parent() == stanza and nemico.stato != Nemico.Stato.MORTO:
			penitenza = penitenza or nemico.tipo == "penitenza"
			nemico.vita = 0
			nemico.call("_muori", 1.0)
	await _fotogrammi(60)
	_verifica("ondate: dopo l'ultima ondata arriva La Penitenza", penitenza)
	_verifica("ondate: i caduti tornano, ogni volta più forti, e dopo la quarta il sogno si quieta",
			stanza.sogno_completato and stanza.ondata == Stanza.ONDATE and stanza.nemici_vivi() == 0
			and forze.size() >= 3 and int(forze[1]) > int(forze[0]) and int(forze[2]) > int(forze[1]),
			"ondata %d -> %d, forza per ondata %s" % [ondata_prima, stanza.ondata, str(forze)])
	Memoria.ripristina_stato(salvata)


func _prova_controlli_del_bot() -> void:
	# Revisione 62 (09 C-10, 08 C-15, 08 C-18): i controlli del bot che prima non potevano fallire, provati su un bot nuovo
	# (non avviato). Le cose si guardano nel gioco: niente formule copiate dal bot.
	var b := Bot.new()
	_principale.add_child(b)
	b.set_process(false)   # non avviato: niente navigatore, il suo _process non deve girare
	b.set_physics_process(false)
	await _fotogrammi(2)
	# 08 C-15: un controllo fallito PRIMA di un combattimento è un errore vero; uno fallito DOPO è "disturbato".
	b.set("_in_tentativo", true)
	var inizio: Dictionary = b.call("_contatori_disturbo") if b.has_method("_contatori_disturbo") else {}
	b.call("_verifica", "controllo finto prima del combattimento", false)
	b.set("_lotte", int(b.get("_lotte")) + 1)
	b.call("_verifica", "controllo finto dopo il combattimento", false)
	b.set("_in_tentativo", false)
	var t: Array = b.get("_tentativo")
	var per_controllo := b.has_method("_disturbata_prima") and t.size() == 2 and not bool(b.call("_disturbata_prima", t[0], inizio)) \
			and bool(b.call("_disturbata_prima", t[1], inizio))
	b.set("_tentativo", [])
	_verifica("bot: un controllo fallito prima di un combattimento resta un errore (disturbato solo se il disturbo viene prima)",
			per_controllo, str(t))
	# 08 C-18: un nemico fermato in altro modo (fisica spenta) mentre si vede conta come una pausa, non solo la tregua.
	# Gli altri nemici della stanza li tiene in tregua la prova stessa: per un momento fuori dal gruppo, così conta solo questo.
	var altri_nemici: Array = get_tree().get_nodes_in_group("nemici")
	for a: Node in altri_nemici:
		a.remove_from_group("nemici")
	var fermo := _bersaglio_colpi("scheletro", 120.0)   # _bersaglio_colpi gli spegne la fisica
	await _fotogrammi(2)
	b.call("_controlla_pause")
	var pausa_vista := int(b.get("_pause_viste")) > 0
	fermo.set_physics_process(true)
	fermo.stato = Nemico.Stato.MORTO
	b.set("_pause_viste", 0)
	b.call("_controlla_pause")
	var morto_no := int(b.get("_pause_viste")) == 0
	fermo.remove_from_group("nemici")
	fermo.queue_free()
	for a: Node in altri_nemici:
		if is_instance_valid(a):
			a.add_to_group("nemici")
	_verifica("bot: un nemico fermo (fisica spenta) che si vede conta come in pausa", pausa_vista and morto_no,
			"vista %s, morto ignorato %s" % [pausa_vista, morto_no])
	# 08 C-18: un cambio d'arma dal menu che non riesce non si conta.
	b.set("_in_partita", true)
	var cambi0 := int(b.get("_cambi_dal_menu"))
	var riuscito: bool = await b.call("_cambia_dal_menu", "arma", "arma_che_non_esiste")
	b.set("_in_partita", false)
	if _principale.menu.aperto:
		_principale.menu.chiudi()
	get_tree().paused = false
	_verifica("bot: un cambio d'arma dal menu non riuscito non si conta", not riuscito and int(b.get("_cambi_dal_menu")) == cambi0,
			"riuscito %s, cambi %d -> %d" % [riuscito, cambi0, int(b.get("_cambi_dal_menu"))])
	# 09 C-10: fermato a metà, il bot lascia a chi gioca una stanza nuova col titolo, e nessun nemico resta in tregua.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var vecchia: Node = _principale.stanza
	var in_tregua := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if in_tregua < 2 and vecchia.is_ancestor_of(n) and (n as Nemico).stato != Nemico.Stato.MORTO:
			(n as Nemico).tregua(true)   # come il difetto del 26/11: nemici rimasti fermi e intoccabili
			in_tregua += 1
	Dispositivo.in_prova = false   # solo qui: nelle prove _lascia_la_stanza_a_chi_gioca non fa niente
	b.call("_lascia_la_stanza_a_chi_gioca")
	Dispositivo.in_prova = true
	await _aspetta_transizione()
	await _fotogrammi(10)
	var titolo: Titolo = _principale.titolo
	var nuova: bool = is_instance_valid(_principale.stanza) and _principale.stanza != vecchia
	var con_titolo := titolo.visible
	var fermi: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.is_queued_for_deletion() or not _principale.stanza.is_ancestor_of(nemico):
			continue
		if nemico.stato != Nemico.Stato.MORTO and (nemico.in_tregua or not nemico.is_physics_processing()):
			fermi.append("%s %s" % [nemico.tipo, nemico.global_position])
	titolo.nascondi()
	get_tree().paused = false
	_principale.hud.visible = true
	_principale.hud.in_pausa(false)
	(_principale.get("_velo") as ColorRect).color.a = 0.0
	await _fotogrammi(10)
	_verifica("bot fermato: stanza nuova, titolo, e i nemici tornano a muoversi e a farsi colpire", in_tregua == 2 and nuova
			and con_titolo and fermi.is_empty(), "in tregua prima %d, stanza nuova %s, titolo %s, fermi %s" % [in_tregua, nuova,
			con_titolo, fermi])
	b.queue_free()
	await _fotogrammi(2)


func _prova_lezione_fallita() -> void:
	# Una lezione che non funziona mai viene messa da parte: il mago non insiste con la raffica.
	var salvata := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.tattiche["mago"] = {"raffica": [9, 0], "anticipo": [3, 1], "dritto": [1, 0]}
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var raffiche := 0
	for i in 200:
		if Memoria.scegli_tattica("mago", "arretra", caso) == "raffica":
			raffiche += 1
	_verifica("la lezione che fallisce sempre viene lasciata", raffiche < 30, "raffica %d su 200" % raffiche)
	Memoria.ripristina_stato(salvata)


func _prova_impostazioni_suoni_aggiornamenti() -> void:
	# Impostazioni (schede, valori consigliati, effetti sul gioco), suoni e aggiornamento dall'app.
	Impostazioni.ripristina()
	var senza_scheda: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		if Impostazioni.scheda_di(chiave) == "":
			senza_scheda.append(chiave)
	_verifica("impostazioni: ogni chiave sta in una scheda", senza_scheda.is_empty(), str(senza_scheda))
	var menu: Menu = _principale.menu
	var senza_controllo: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		if not (menu.get("_controlli") as Dictionary).has(chiave):
			senza_controllo.append(chiave)
	_verifica("impostazioni: ogni chiave ha il suo controllo nel menu", senza_controllo.is_empty(), str(senza_controllo))
	Impostazioni.scrivi("audio/musica", 0.1)
	Impostazioni.scrivi("acc/danni", 0.5)
	Impostazioni.ripristina_scheda("audio")
	_verifica("impostazioni: il ripristino di una scheda tocca solo quella", is_equal_approx(Impostazioni.leggi("audio/musica"), 0.55)
			and is_equal_approx(Impostazioni.leggi("acc/danni"), 0.5))
	# Revisione 62 (06 C-14): il volume non riapplica la grafica, il ripristino avvisa solo per le chiavi cambiate, e un
	# cursore trascinato scrive il file una volta sola, dopo.
	var avvisi: Array = []
	var profili: Array = [0]
	var su_avviso := func(k: String) -> void: avvisi.append(k)
	var su_profilo := func() -> void: profili[0] += 1
	Impostazioni.cambiata.connect(su_avviso)
	Dispositivo.profilo_cambiato.connect(su_profilo)
	Impostazioni.salva_ora()
	for v: float in [0.31, 0.32, 0.33, 0.34]:
		Impostazioni.scrivi("audio/musica", v)
	var letto := ConfigFile.new()
	letto.load(Impostazioni.PERCORSO)
	var non_subito := not is_equal_approx(float(letto.get_value("audio", "musica", 0.0)), 0.34)
	await _fotogrammi(45)
	letto.load(Impostazioni.PERCORSO)
	var poi_scritto := is_equal_approx(float(letto.get_value("audio", "musica", 0.0)), 0.34)
	var profili_audio: int = profili[0]
	avvisi.clear()
	Impostazioni.ripristina()
	Impostazioni.cambiata.disconnect(su_avviso)
	Dispositivo.profilo_cambiato.disconnect(su_profilo)
	Impostazioni.scrivi("acc/danni", 0.5)   # come prima del controllo: lo usa la prova dei danni qui sotto
	_verifica("impostazioni: il volume non riapplica la grafica, il ripristino avvisa solo per ciò che cambia, il file si scrive dopo",
			profili_audio == 0 and avvisi.size() == 2 and avvisi.has("audio/musica") and avvisi.has("acc/danni") and non_subito
			and poi_scritto, "profili %d, avvisi %s, non subito %s, poi scritto %s" % [profili_audio, avvisi, non_subito, poi_scritto])
	# Danni ricevuti a metà: due colpi da 1 tolgono un cuore solo.
	var g := _g()
	if g.stato == Giocatore.Stato.MORTO:
		await _fotogrammi(200)
		g = _g()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_resto_danni", 0.0)
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	_verifica("accessibilità: danni a metà", g.vita == Giocatore.VITA_MASSIMA - 1, "vita %d" % g.vita)
	Impostazioni.scrivi("acc/danni", 0.0)
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	g.subisci(3, g.global_position + Vector2(30, 0), 0.0)
	_verifica("accessibilità: invincibile", g.vita == Giocatore.VITA_MASSIMA - 1, "vita %d" % g.vita)
	Impostazioni.ripristina_scheda("accessibilita")
	g.vita = Giocatore.VITA_MASSIMA
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	await _fotogrammi(40)
	Impostazioni.scrivi("acc/mira", 0)
	_verifica("accessibilità: mira assistita spenta", g.cono_mira() == 0.0 and g.bersaglio_tiro(false) == null)
	Impostazioni.scrivi("acc/mira", 2)
	_verifica("accessibilità: mira assistita forte", g.cono_mira() > Giocatore.MIRA_CONO)
	Impostazioni.scrivi("acc/contorni", true)
	var senza_contorno := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and (n as Nemico).sprite.material == null:
			senza_contorno += 1
	_verifica("accessibilità: contorni chiari sui nemici", senza_contorno == 0, "senza contorno %d" % senza_contorno)
	Impostazioni.ripristina_scheda("accessibilita")
	# Risoluzione interna e grandezza del mondo.
	var finestra := Vector2i(2992, 1344)
	var base := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: Pixel 8 Pro a ×4 come prima", int(base["scala"]) == 4 and base["dimensione"] == Vector2i(748, 336), str(base))
	Impostazioni.scrivi("schermo/scala", 3)
	var tre := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: grandezza ×3 scelta a mano", int(tre["scala"]) == 3 and (tre["dimensione"] as Vector2i).y == 448, str(tre))
	Impostazioni.scrivi("schermo/proporzioni", "16:9")
	var bande := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: 16:9 con bande", (bande["area"] as Vector2i) == Vector2i(2389, 1344), str(bande))
	Impostazioni.scrivi("grafica/risoluzione", 0.5)
	var meta := Dispositivo.risoluzione_interna(finestra)
	_verifica("grafica: risoluzione interna 50%", (meta["resa"] as Vector2i) * 2 - (meta["dimensione"] as Vector2i) == Vector2i.ZERO
			or ((meta["resa"] as Vector2i) * 2 - (meta["dimensione"] as Vector2i)).length() <= 2.0, str(meta))
	Impostazioni.ripristina_scheda("schermo")
	Impostazioni.ripristina_scheda("grafica")
	_verifica("schermo: limiti FPS sempre con 30 e 60", Dispositivo.fps_possibili().has(30) and Dispositivo.fps_possibili().has(60))
	# Suoni: ogni file c'è, i canali esistono, suonare conta, le didascalie compaiono.
	var mancanti: Array = []
	for nome in ["passo", "salto", "fendente", "colpo", "colpito", "magia", "esplosione", "forziere", "porta", "ondata", "ui_tocco"]:
		if not Suoni.ha_suono(nome):
			mancanti.append(nome)
	for nome: String in Suoni.STRATI + Suoni.AMBIENTI:
		if not ResourceLoader.exists(Suoni.CARTELLA + nome + ".ogg"):
			mancanti.append(nome)
	_verifica("suoni: file presenti", mancanti.is_empty(), str(mancanti))
	# Musica a strati: stessi 64 s per tutti (suonano insieme), si ripetono senza fine.
	var lunghezze: Array = []
	var ripetuti := true
	for nome: String in Suoni.STRATI:
		var b := load(Suoni.CARTELLA + nome + ".ogg") as AudioStreamOggVorbis
		lunghezze.append(snappedf(b.get_length(), 0.01))
		ripetuti = ripetuti and (Suoni.get("_strati") as AudioStreamSynchronized).get_sync_stream(Suoni.STRATI.find(nome)).loop
	_verifica("musica: gli strati (anche quello dei boss) lunghi uguali e ripetuti", lunghezze.all(func(l: float) -> bool: return is_equal_approx(l, 64.0)) and ripetuti,
			str(lunghezze))
	# La tensione alza e abbassa gli strati: la lotta entra in fretta ed esce piano.
	_principale.stanza.tensione_automatica = false
	Suoni.imposta_tensione(2)
	for i in 17:
		Suoni.call("_process", 0.1)
	var in_lotta: Array = Suoni.guadagni_musica()
	Suoni.imposta_tensione(0)
	for i in 10:
		Suoni.call("_process", 0.1)
	var appena_dopo: Array = Suoni.guadagni_musica()
	for i in 30:
		Suoni.call("_process", 0.1)
	var quiete: Array = Suoni.guadagni_musica()
	_principale.stanza.tensione_automatica = true
	_verifica("musica: la lotta entra in fretta ed esce piano", float(in_lotta[2]) > 0.95 and float(appena_dopo[2]) > 0.5
			and float(quiete[2]) < 0.05 and float(quiete[0]) > 0.95, "%s %s %s" % [in_lotta, appena_dopo, quiete])
	# Nemico sveglio che insegue vicino = tensione 2; nessuno = 0.
	var vicino := Nemico.new()
	vicino.tipo = "scheletro"
	vicino.position = g.global_position + Vector2(120, 0)
	_principale.stanza.add_child(vicino)
	await _fotogrammi(2)
	vicino.stato = Nemico.Stato.INSEGUE
	var con_nemico: int = _principale.stanza.tensione_musicale()
	vicino.queue_free()
	await _fotogrammi(2)
	_principale.stanza.set("_t_ultima_lotta", -99.0)
	_verifica("musica: un nemico addosso è tensione di lotta", con_nemico == 2, "tensione %d" % con_nemico)
	# Scossa della telecamera: trauma che cala da solo e sposta la vista con un rumore morbido.
	g.set("_scossa", 0.6)
	g.call("_process", 0.1)
	var spostata := g.camera.offset.length() > 0.0
	var dopo_un_attimo: float = g.trauma()
	for i in 6:
		g.call("_process", 0.1)
	_verifica("scossa: trauma che sposta la vista e cala da solo", spostata and absf(dopo_un_attimo - 0.42) < 0.01
			and g.trauma() == 0.0 and g.camera.offset == Vector2.ZERO, "%.2f %s" % [dopo_un_attimo, g.camera.offset])
	# Atterraggio pesante: il personaggio si schiaccia un attimo e torna com'era.
	g.set("_velocita_caduta", 620.0)
	g.call("_atterrato")
	var forma_vista := g.sprite.scale / g.sprite.scala_base   # senza la metà della doppia definizione
	var schiacciato := forma_vista.x > 1.1 and forma_vista.y < 0.9
	await get_tree().create_timer(0.25).timeout
	_verifica("atterraggio: schiacciato e poi di nuovo dritto", schiacciato and g.sprite.scale.is_equal_approx(g.sprite.scala_base), str(g.sprite.scale))
	# Sotterraneo: ambiente dell'acqua ed eco più lunga; sott'acqua tutto ovattato.
	Suoni.imposta_zona(true)
	for i in 22:
		Suoni.call("_process", 0.1)
	var amb: Array = Suoni.guadagni_ambiente()
	Suoni.imposta_sott_acqua(true)
	var ovattato := AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Effetti"), 0)
	Suoni.stanza_tolta()
	_verifica("suoni: sotterraneo con il suo ambiente, sott'acqua ovattato", float(amb[1]) > 0.95 and float(amb[0]) < 0.05 and ovattato
			and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Effetti"), 0) and Suoni.zona == "cripta", str(amb))
	var canali := ["Musica", "Effetti", "Ambiente", "Interfaccia"].all(func(b: String) -> bool: return AudioServer.get_bus_index(b) > 0)
	_verifica("suoni: canali musica, effetti, ambiente, interfaccia", canali)
	var prima: int = Suoni.suonati
	await _tocca("salta")
	await _fotogrammi(30)
	g.position.x += 1.0
	Suoni.suona("forziere", g.global_position)
	_verifica("suoni: si sentono salto e forziere", Suoni.suonati > prima and Suoni.ultimi.has("salto") and Suoni.ultimi.has("forziere"),
			str(Suoni.ultimi.slice(-6)))
	Impostazioni.scrivi("acc/didascalie", true)
	Suoni.suona("crollo", g.global_position + Vector2(200, 0))
	await _fotogrammi(2)
	_verifica("accessibilità: didascalia con la direzione", _principale.hud.didascalie_visibili() > 0)
	Impostazioni.ripristina_scheda("accessibilita")
	Impostazioni.scrivi("audio/generale", 0.0)
	_verifica("audio: generale a zero = tutto muto", AudioServer.is_bus_mute(0))
	Impostazioni.ripristina_scheda("audio")
	_verifica("audio: modalità notte automatica solo sul telefono", Suoni.notte_attiva() == false)
	# Aggiornamento: confronto delle versioni e controllo dell'impronta del file scaricato.
	_verifica("aggiornamento: confronto delle versioni", Aggiornatore.confronta("0.1.17", "0.1.9") > 0
			and Aggiornatore.confronta("0.1.16", "0.1.16") == 0 and Aggiornatore.confronta("0.1.2", "0.1.10") < 0)
	var prova_apk := "user://prova_impronta.bin"
	var f := FileAccess.open(prova_apk, FileAccess.WRITE)
	f.store_string("NonNarrato")
	f.close()
	var giusta := FileAccess.get_sha256(prova_apk)
	_verifica("aggiornamento: impronta giusta accettata, sbagliata rifiutata", Aggiornatore.impronta_valida(prova_apk, giusta)
			and not Aggiornatore.impronta_valida(prova_apk, "0".repeat(64)))
	# Revisione 62 (06 C-17): senza impronta (richiesta fallita) il file non si installa.
	_verifica("aggiornamento: senza impronta il file non passa", not Aggiornatore.impronta_valida(prova_apk, ""))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prova_apk))
	# Revisione 62 (06 C-13): un file-segnale rimasto da una versione vecchia non blocca più le letture da Android.
	var segno_prova := "user://prova_segno.txt"
	var vecchio := FileAccess.open(segno_prova, FileAccess.WRITE)
	vecchio.store_string("0.0.1")
	vecchio.close()
	var vecchio_ignorato: bool = not bool(Dispositivo.call("segno_valido", segno_prova)) and not FileAccess.file_exists(segno_prova)
	Dispositivo.call("scrivi_segno", segno_prova)
	var nuovo_vale: bool = bool(Dispositivo.call("segno_valido", segno_prova))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(segno_prova))
	_verifica("dispositivo: un file-segnale di un'altra versione si ignora, uno di questa no", vecchio_ignorato and nuovo_vale)
	# Issue #28: l'errore del motore di quando Android toglie lo schermo si riconosce dal codice di Vulkan, gli altri no.
	_verifica("rapporto: lo schermo tolto da Android si conta a parte, gli altri errori no",
			Rapporto.RegistroMotore.e_schermo_perso("ERRORE rendering_device_driver_vulkan.cpp:3692 (swap_chain_resize) Couldn't get Vulkan surface capabilities (VkResult error -1000000000).")
			and not Rapporto.RegistroMotore.e_schermo_perso("ERRORE rendering_device_driver_vulkan.cpp:3692 (swap_chain_resize) Couldn't get Vulkan surface capabilities (VkResult error -4).")
			and not Rapporto.RegistroMotore.e_schermo_perso("ERRORE rid_owner.h:250 (free) Attempted to free invalid ID"))
	# Issue #28: lo scaricamento tagliato andando in secondo piano (esito 4 sul Pixel) riprende da solo; un file
	# sbagliato o un server che risponde male no (quelli restano errori da mostrare).
	_verifica("aggiornamento: una connessione caduta riprende da sola, gli altri errori no",
			Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_CONNECTION_ERROR) and Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_TIMEOUT)
			and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_SUCCESS) and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR)
			and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED))
	var stato_prima: String = Aggiornatore.stato
	Aggiornatore.stato = "interrotto"
	var pulsante_interrotto := Aggiornatore.testo_pulsante()
	Aggiornatore.stato = stato_prima
	_verifica("aggiornamento: interrotto, il tasto resta \"Aggiorna\"", pulsante_interrotto.begins_with("Aggiorna") or pulsante_interrotto.begins_with("Cerca"), pulsante_interrotto)
	_verifica("aggiornamento: senza plugin sul computer (Android lo ha)", Aggiornatore.plugin == null and Aggiornatore.testo_pulsante() != "")
	# Issue #28 (controllo da capo): ripresa dal punto in cui si era fermato e un limite di tentativi con attese crescenti.
	var cartella := OS.get_user_data_dir() + "/prova_ripresa"
	DirAccess.make_dir_recursive_absolute(cartella)
	var apk := cartella + "/a.apk"
	var parte := cartella + "/a.apk.parte"
	var f1 := FileAccess.open(apk, FileAccess.WRITE)
	f1.store_buffer("ABCDE".to_utf8_buffer())
	f1.close()
	var f2 := FileAccess.open(parte, FileAccess.WRITE)
	f2.store_buffer("FGH".to_utf8_buffer())
	f2.close()
	var unito_206 := Aggiornatore.unisci_parti(apk, parte, 206) and FileAccess.get_file_as_string(apk) == "ABCDEFGH" \
			and not FileAccess.file_exists(parte)
	f2 = FileAccess.open(parte, FileAccess.WRITE)
	f2.store_buffer("TUTTO".to_utf8_buffer())
	f2.close()
	var unito_200 := Aggiornatore.unisci_parti(apk, parte, 200) and FileAccess.get_file_as_string(apk) == "TUTTO"
	DirAccess.remove_absolute(apk)
	DirAccess.remove_absolute(cartella)
	var attese_crescono := Aggiornatore.attesa_ripresa(1) < Aggiornatore.attesa_ripresa(2) \
			and Aggiornatore.attesa_ripresa(2) < Aggiornatore.attesa_ripresa(4)
	# Il ciclo: con la rete che cade sempre si riprova TENTATIVI_MASSIMI volte, poi resta un errore da mostrare.
	var in_secondo := bool(Aggiornatore.get("_in_secondo_piano"))
	Aggiornatore.set("_in_secondo_piano", true)   # niente timer veri (sul computer riaprirebbero la pagina)
	Aggiornatore.set("_tentativi", 0)
	Aggiornatore.set("_gia_scaricati", 0)
	var interrotti := 0
	for i in Aggiornatore.TENTATIVI_MASSIMI + 2:
		Aggiornatore.call("_su_scaricato", HTTPRequest.RESULT_CONNECTION_ERROR, 0, PackedStringArray(), PackedByteArray())
		if Aggiornatore.stato == "interrotto":
			interrotti += 1
		else:
			break
	var finito_in_errore: bool = Aggiornatore.stato == "errore"
	Aggiornatore.set("_in_secondo_piano", in_secondo)
	Aggiornatore.set("_tentativi", 0)
	Aggiornatore.stato = stato_prima
	_verifica("aggiornamento: riprende dal punto giusto (Range), attese crescenti, al massimo %d tentativi poi un errore" %
			Aggiornatore.TENTATIVI_MASSIMI, unito_206 and unito_200 and attese_crescono and interrotti == Aggiornatore.TENTATIVI_MASSIMI
			and finito_in_errore, "206 %s 200 %s attese %s interrotti %d errore %s" % [unito_206, unito_200, attese_crescono,
			interrotti, finito_in_errore])
	Impostazioni.ripristina()


func _prova_riparo_bot() -> void:
	# 0.1.52 (rapporto del Pixel 0.1.49: due morti contro il mago della cripta): ferito, il bot si ripara da chi tira da
	# lontano dove non lo vede, invece di allontanarsi allo scoperto. Nella sala della cripta non c'è riparo raggiungibile
	# dal mago della balconata (pilastri solo disegnati, balconata che si attraversa, sotto la terrazza l'alcova chiusa):
	# lì il bot si allontana tirando. Qui si cercano nella stanza i posti dove un riparo c'è, e ogni riparo trovato deve
	# essere davvero nascosto e sullo stesso piano.
	var bot: Bot = _principale.bot
	var trovati := 0
	var sbagliati: Array = []
	var mago := _bersaglio_colpi("mago", 200.0)
	for x in range(200, int(Stanza.LARGHEZZA) - 200, 80):
		for dx: float in [-260.0, 260.0]:
			_g().global_position = Vector2(x, Stanza.PAVIMENTO)
			mago.global_position = Vector2(x + dx, Stanza.PAVIMENTO)
			var riparo: float = bot.call("_riparo_da", mago)
			if is_nan(riparo):
				continue
			trovati += 1
			var raggio := PhysicsRayQueryParameters2D.create(mago.centro(), Vector2(riparo, Stanza.PAVIMENTO - 22.0), Effetti.S_MONDO)
			if _g().get_world_2d().direct_space_state.intersect_ray(raggio).is_empty():
				sbagliati.append(Vector2(x, riparo))
	mago.queue_free()
	_g().global_position = Stanza.INIZIO
	_g().velocity = Vector2.ZERO
	_verifica("bot: ferito trova i ripari dai maghi, e sono davvero nascosti", trovati > 0 and sbagliati.is_empty(),
			"trovati %d, sbagliati %s" % [trovati, str(sbagliati)])
	await _fotogrammi(30)


func _prova_navigatore_impara() -> void:
	# 0.1.52 (rapporti del Pixel 0.1.41: punto di stacco che oscillava di ±18 px): uno scarto che riesce resta anche
	# dopo un errore isolato, e un errore causato da un colpo nemico non cambia niente. Arco finto, tolto alla fine:
	# l'esperienza vera del bot non cambia.
	var nav := Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali())
	var arco := {"da": "prova_a", "a": "prova_b", "tipo": "salto", "stacco": 100.0, "verso": 1, "altezza": 0.0}
	var k := nav.chiave(arco)
	nav.esito(arco, true)
	nav.esito(arco, true)
	nav.esito(arco, false)
	var dopo_un_errore := float(nav.esperienza[k]["scarto"])
	nav.esito(arco, false, true)
	var dopo_un_colpo := float(nav.esperienza[k]["scarto"])
	nav.esito(arco, false)
	nav.esito(arco, false)
	var dopo_tre := float(nav.esperienza[k]["scarto"])
	nav.esperienza.erase(k)
	nav.call("_salva")
	_verifica("bot: il punto di stacco che riesce resta dopo un errore isolato e dopo un colpo nemico",
			dopo_un_errore == 0.0 and dopo_un_colpo == 0.0 and dopo_tre != 0.0,
			"%s %s %s" % [dopo_un_errore, dopo_un_colpo, dopo_tre])
	# Issue #11 (revisione di Gemini): con lo scarto 0 riuscito una volta su due e gli altri mai provati, dopo l'errore se
	# ne prova uno nuovo (a parità vince il meno provato; prima restava sempre 0).
	nav.esito(arco, true)
	nav.esito(arco, false)
	var a_parita := float(nav.esperienza[k]["scarto"])
	nav.esperienza.erase(k)
	nav.call("_salva")
	_verifica("bot: a parità il navigatore prova uno scarto mai provato", a_parita != 0.0, str(a_parita))


func _prova_trappole_bot() -> void:
	# 0.1.52 (rapporto del Pixel 0.1.49: 4 colpi degli spuntoni in 4 secondi): combattendo il bot esce dagli spuntoni
	# che stanno per scattare, dal lato più vicino.
	var sp: Spuntoni = null
	for n: Node in get_tree().get_nodes_in_group("trappole"):
		if n is Spuntoni:
			sp = n
			break
	if sp == null:
		_verifica("bot: esce dagli spuntoni che stanno per scattare", false, "nessuno spuntone")
		return
	for i in 600:
		if not sp.sicura_per(0.6) and sp.sicura_per(0.15):
			break
		await _fotogrammi(1)
	var g := _g()
	g.global_position = sp.global_position
	g.velocity = Vector2.ZERO
	await _fotogrammi(1)
	var bot: Bot = _principale.bot
	var uscito: bool = await bot.call("_esci_dalla_trappola")
	var z := sp.zona()
	_verifica("bot: esce dagli spuntoni che stanno per scattare", uscito and not z.grow(4.0).has_point(_g().global_position),
			"uscito %s, posto %s, zona %s" % [uscito, str(_g().global_position.round()), str(z)])
	await _fotogrammi(60)


func _prova_ritirata_bot() -> void:
	# 0.1.72: chiuso contro il bordo con 1 di vita, la ritirata non spostava il bot ma risultava riuscita: scelta 87854 volte
	# di fila (1481 s fermo). Ora, se non ci si allontana, la ritirata è fallita (e dopo due volte si cambia scelta).
	var g := _g()
	await _sposta(Vector2(60, Stanza.PAVIMENTO), -1)
	var n := _bersaglio_colpi("scheletro", -40.0)   # il bordo è a sinistra: il nemico sta fra il bot e... il bordo stesso
	n.global_position = g.global_position + Vector2(50.0, 0.0)
	n.verso = -1
	await _fotogrammi(3)
	g.global_position = Vector2(60, Stanza.PAVIMENTO)
	var bot: Bot = _principale.bot
	var riuscita: bool = await bot.call("_ritirata", n)
	_verifica("bot: la ritirata chiusa contro il bordo non conta come riuscita", not riuscita,
			"riuscita %s, posto %s" % [riuscita, str(_g().global_position.round())])
	n.queue_free()
	await _fotogrammi(10)


func _prova_interagibili_distanti() -> void:
	# Controllo da capo (02/12): due cose da usare con Afferra troppo vicine si confondono (la lapide a 16 px dall'altare del
	# riposo: Afferra prendeva la lapide e il bot non tornava mai al rifugio). Fra due cose alla stessa quota ci vuole la
	# distanza d'uso più mezzo corpo: stando accanto a una (a 14 px) l'altra resta più lontana.
	var vicine: Array = []
	var cose: Array = []
	for n: Node in get_tree().get_nodes_in_group("interagibili"):   # (una lambda su più righe non si legge: ciclo)
		if n is Node2D and not n is Raccoglibile and n.get_parent() == _principale.stanza:
			cose.append(n)
	for i in cose.size():
		for j in range(i + 1, cose.size()):
			var a: Node2D = cose[i]
			var b: Node2D = cose[j]
			if absf(a.global_position.y - b.global_position.y) < 14.0 \
					and absf(a.global_position.x - b.global_position.x) < Giocatore.USO_DISTANZA + 14.0:
				vicine.append("%s@%s / %s@%s" % [(a.get_script() as Script).resource_path.get_file().get_basename(), a.global_position,
						(b.get_script() as Script).resource_path.get_file().get_basename(), b.global_position])
	_verifica("stanza: due cose da usare con Afferra non stanno così vicine da confondersi", vicine.is_empty(), str(vicine))


func _prova_mosse_speciali() -> void:
	# Controllo da capo (riga 29): giù + Attacca = la mossa in più della famiglia d'arma. Si sblocca trovando un'arma di
	# quella famiglia (non quelle di partenza); costa stamina; ognuna ha i suoi numeri (stordisce, rompe, spinge, allunga).
	var aspetto := Equipaggiamento.stato()
	var crescita_prima := Crescita.stato()
	# Lo sblocco (fuori dalle prove): senza armi trovate niente; trovata la lama dei sepolti, la spada sì, l'ascia no.
	Crescita.ripristina_stato({}, false)
	Dispositivo.in_prova = false
	var nessuna := Armi.speciale_sbloccata("spada")
	Crescita.sbloccati.append("lama_sepolti")
	var spada := Armi.speciale_sbloccata("spada")
	var ascia := Armi.speciale_sbloccata("ascia")
	Dispositivo.in_prova = true
	Crescita.ripristina_stato(crescita_prima)
	_verifica("mosse speciali: si sbloccano trovando un'arma di quella famiglia", not nessuna and spada and not ascia,
			"%s %s %s" % [nessuna, spada, ascia])
	var mancano: Array = []
	var g := _g()
	for fam: String in Armi.SPECIALI:
		var id := ""
		for a: String in Armi.FAMIGLIA_DI:
			if Armi.famiglia(a) == fam and Equipaggiamento.OGGETTI.has(a):
				id = a
				break
		if id == "":
			mancano.append(fam + ": nessuna arma")
			continue
		Equipaggiamento.indossa("arma", id)
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g = _g()
		_rilascia_tutto()
		await _fotogrammi(6)
		g.stamina = Giocatore.STAMINA_MASSIMA
		var n := _bersaglio_colpi("scheletro", 34.0)
		n.vita = 20
		await _fotogrammi(2)
		var prima := Rapporto.contatore("speciale_" + fam)
		Input.action_press("giu")
		await _tocca("attacca")
		await _fotogrammi(2)
		var colpo := g.colpo_attuale()
		var stamina_dopo := g.stamina   # subito: a terra torna in fretta
		Input.action_release("giu")
		await _fotogrammi(40)
		var dati: Dictionary = Armi.SPECIALI[fam]
		var ok := String(colpo.get("speciale", "")) == String(dati["nome"]) and Rapporto.contatore("speciale_" + fam) == prima + 1 \
				and stamina_dopo <= Giocatore.STAMINA_MASSIMA - Armi.STAMINA_SPECIALE * 0.8 and n.vita < 20
		if dati.has("stordisce") and not n.stordito() and n.vita > 0:
			ok = ok and float(n.get("_t_stordito")) > 0.0 or ok and n.stato == Nemico.Stato.COLPITO
		if not ok:
			mancano.append("%s: colpo %s, vita %d, stamina %.0f" % [fam, str(colpo.get("speciale", "")), n.vita, stamina_dopo])
		n.queue_free()
		await _fotogrammi(20)
	Equipaggiamento.ripristina_stato(aspetto)
	_verifica("mosse speciali: giù + Attacca fa la mossa della famiglia, ferisce e costa stamina (tutte le famiglie)",
			mancano.is_empty(), str(mancano))
	# Senza fiato non parte: resta il colpo normale.
	g = _g()
	g.stamina = 5.0
	Input.action_press("giu")
	await _tocca("attacca")
	await _fotogrammi(2)
	var senza := g.colpo_attuale()
	Input.action_release("giu")
	await _fotogrammi(40)
	_verifica("mosse speciali: senza stamina parte il colpo normale", not senza.has("speciale"), str(senza))
	g.stamina = Giocatore.STAMINA_MASSIMA


func _prova_bot_contro_tiratore() -> void:
	# Controllo da capo (prova completa 133a): camminando sotto un mago che tira da una piattaforma, il bot schivava per un
	# minuto senza mai affrontarlo, finché moriva. Ora dopo quattro schivate dallo stesso tiratore lo va ad affrontare.
	var bot: Bot = _principale.bot
	var bot_di_prova := bot == null
	if bot_di_prova:
		bot = Bot.new()
		_principale.add_child(bot)
		bot.set("_nav", Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali()))
		(bot.get("_nav") as Navigatore).condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
		(bot.get("_caso") as RandomNumberGenerator).seed = 4242
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var mago := _bersaglio_colpi("mago", 0.0)
	mago.global_position = Vector2(640, 290)
	await _fotogrammi(2)
	mago.set_physics_process(true)
	mago.call("_cambia", Nemico.Stato.FERMO)
	var prima := Rapporto.contatore("bot_affronta_chi_tira")
	await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
	g = _g()
	for giro in 40:   # come nel caso vero: il bot aspetta lì sotto, difendendosi (fino a 40 s)
		if Rapporto.contatore("bot_affronta_chi_tira") > prima or not is_instance_valid(mago):
			break
		g.vita = Giocatore.VITA_MASSIMA
		await bot.call("_veglia", 60)
	var affrontato := Rapporto.contatore("bot_affronta_chi_tira") > prima
	_rilascia_tutto()
	_verifica("bot: sotto un mago che tira, dopo qualche schivata lo va ad affrontare invece di schivare per sempre", affrontato,
			"affrontato %s, mago %s" % [affrontato, "battuto" if not is_instance_valid(mago) or mago.stato == Nemico.Stato.MORTO else "vivo"])
	if is_instance_valid(mago):
		mago.queue_free()
	if bot_di_prova:
		bot.queue_free()
	for n: Variant in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	_g().vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_bot_ambiente() -> void:
	# Controllo da capo (riga 15): il bot usa l'ambiente come chi gioca. Sa cosa c'è dietro al nemico (trappola, acqua, vuoto)
	# e, combattendo davanti agli spuntoni, prova a spingerci il nemico con un colpo caricato.
	var bot: Bot = _principale.bot
	var bot_di_prova := bot == null   # girando da sola (--solo-prova) non c'è il bot: uno minimo, senza avviarlo
	if bot_di_prova:
		bot = Bot.new()
		_principale.add_child(bot)
		bot.set("_nav", Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali()))
		(bot.get("_nav") as Navigatore).condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
		(bot.get("_caso") as RandomNumberGenerator).seed = 4242
	var punte: Spuntoni = _principale.stanza.meccanismi["spuntoni"]
	var z := punte.zona()
	var finto := _bersaglio_colpi("scheletro", 40.0)
	finto.global_position = Vector2(z.position.x - 20.0, Stanza.PAVIMENTO)
	var davanti_trappola: String = bot.call("_ambiente_dietro", finto, 1)
	finto.global_position = Vector2(600, Stanza.PAVIMENTO)
	var aperto: String = bot.call("_ambiente_dietro", finto, 1)
	finto.global_position = Vector2(2492, 352)
	var bordo: String = bot.call("_ambiente_dietro", finto, -1)
	finto.queue_free()
	_verifica("bot e ambiente: sa cosa c'è dietro al nemico (trappola, niente, vuoto)", davanti_trappola == "trappola"
			and aperto == "" and bordo == "caduta", "%s, %s, %s" % [davanti_trappola, aperto, bordo])
	# Combattendo davanti agli spuntoni ci prova davvero (la voglia di base è alta; qui la si mette al massimo).
	var mosse_prima: Dictionary = (bot.get("_mosse") as Dictionary).duplicate(true)
	(bot.get("_mosse") as Dictionary)["scheletro"] = {"ambiente": [0, 40]}
	await _sposta(Vector2(z.position.x - 70.0, Stanza.PAVIMENTO), 1)
	var g := _g()
	var spinte := Rapporto.contatore("bot_spinte_ambiente")
	# Il Sepolto è sveglio e reagisce (para, schiva, colpisce): un incontro può finire senza l'occasione buona. Fino a tre
	# incontri, ognuno da capo (in compilazione uno solo a volte non bastava).
	for tentativo in 3:
		if Rapporto.contatore("bot_spinte_ambiente") > spinte:
			break
		await _sposta(Vector2(z.position.x - 70.0, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		var n := _bersaglio_colpi("scheletro", 40.0)
		n.global_position = Vector2(z.position.x - 22.0, Stanza.PAVIMENTO)
		n.verso = -1
		await _fotogrammi(2)
		n.set_physics_process(true)
		n.call("_cambia", Nemico.Stato.INSEGUE)
		await bot.call("_combatti_contro", n, 420)
		_rilascia_tutto()
		if is_instance_valid(n):
			n.queue_free()
		await _fotogrammi(2)
	_verifica("bot e ambiente: davanti agli spuntoni prova a spingerci il nemico", Rapporto.contatore("bot_spinte_ambiente") > spinte,
			"spinte +%d, critici del bot %d" % [Rapporto.contatore("bot_spinte_ambiente") - spinte, Rapporto.contatore("bot_critici_ambiente")])
	bot.set("_mosse", mosse_prima)
	if bot_di_prova:
		bot.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(20)


func _prova_riscaldo() -> void:
	# 0.1.52 (rapporti del Pixel): all'avvio la telecamera passa da ogni zona dietro il velo, poi torna al personaggio;
	# i fotogrammi lenti a velo chiuso si contano a parte (chi gioca non li vede).
	var cam: Camera2D = _principale.mondo.get_camera_2d()
	_verifica("avvio: giro delle zone finito e telecamera di nuovo sul personaggio",
			bool(_principale.get("_riscaldo_finito")) and cam == _g().camera, str(cam))
	_verifica("rapporto: sa quando il velo nero è chiuso", Rapporto.velo_chiuso.is_valid() and not _principale.velo_chiuso())
	# Issue #22 (controllo da capo): ogni foglio del gioco è già pronto dopo la preparazione dietro il velo, anche quelli
	# arrivati dopo (Velata, fantasmi...): la prima volta che compaiono non devono fermare il gioco.
	var non_pronti: Array = []
	for f: String in DirAccess.get_files_at("res://arte/sprite"):
		if not f.ends_with(".json") or f.ends_with("_x2.json"):
			continue
		var nome_f := f.get_basename()
		var fogli_pronti: Dictionary = SpriteAnimato._fogli
		if not fogli_pronti.has(nome_f) and not fogli_pronti.has(nome_f + "_x2"):
			non_pronti.append(nome_f)
	_verifica("avvio: tutti i fogli sono preparati dietro il velo (issue #22)", non_pronti.is_empty(), str(non_pronti))
	# Issue #9 (revisione di Gemini): bordi, contorni e maglie delle catene disegnati da pochi nodi (prima un nodo per
	# rettangolo e per maglia: 2176 nodi nella stanza; dalla 0.1.55 circa 1400). Il controllo tiene il margine.
	var nodi: int = _principale.stanza.find_children("*", "", true, false).size()
	var rettangoli_soli: int = _principale.stanza.find_children("*", "ColorRect", true, false).size()
	_verifica("prestazioni: la stanza resta sotto i 1700 nodi e i bordi non sono più un nodo a pezzo", nodi < 1700 and rettangoli_soli < 40,
			"nodi %d, ColorRect %d" % [nodi, rettangoli_soli])
	# Issue #11 (revisione di Gemini): se la stanza cambia durante il giro, il giro si ferma, non tocca la stanza nuova,
	# rimette la telecamera del personaggio e non lascia errori nel registro del motore.
	var errori_prima: int = int((Rapporto.get("_registro") as Object).get("totale"))
	var interrotti: int = int(_principale.get("giri_interrotti"))
	_principale.call("_giro_delle_zone")   # senza await, come fa _riscalda
	await _fotogrammi(3)
	_principale.ricomincia_stanza()
	await _fotogrammi(40)
	_verifica("avvio: stanza cambiata durante il giro delle zone, giro fermato senza errori",
			int(_principale.get("giri_interrotti")) > interrotti and _principale.mondo.get_camera_2d() == _g().camera
			and int((Rapporto.get("_registro") as Object).get("totale")) == errori_prima,
			"interrotti %d, errori %d -> %d" % [int(_principale.get("giri_interrotti")) - interrotti, errori_prima,
			int((Rapporto.get("_registro") as Object).get("totale"))])


func _prova_livelli() -> void:
	# Fase 14.1: livelli come dati. Il costruttore rispetta la traccia (slot fissi nello stesso ordine), mescola le stanze
	# solo dentro il livello, rifà lo stesso livello con lo stesso seme, e ogni livello costruito si attraversa.
	var def := Livello.carica("cripta_prova")
	var traccia: Array = def["traccia"]
	var sequenze := {}
	var difetti: Array = []
	var senza_strada: Array = []
	var fuori_traccia: Array = []
	for seme in range(1, 41):
		var l := Livello.costruisci(def, seme)
		difetti.append_array(Livello.controlla(l).map(func(e: String) -> String: return "%d: %s" % [seme, e]))
		if l.is_empty():
			continue
		var tipi: Array = l["stanze"].map(func(st: Dictionary) -> String: return st["tipo"])
		if tipi != traccia:
			fuori_traccia.append(seme)
		sequenze[str(l["stanze"].map(func(st: Dictionary) -> String: return st["nome"]))] = true
		var nav := Navigatore.new(l["superfici"], [])
		var da := nav.superficie_per(l["inizio"])
		var a := nav.superficie_per(l["uscita"])
		if da == "" or a == "" or (da != a and nav.percorso(da, a).is_empty()):
			senza_strada.append(seme)
	_verifica("livelli: 40 sogni, nessun difetto (stanze sovrapposte, cose nella pietra, inizio e uscita)", difetti.is_empty(), str(difetti.slice(0, 6)))
	_verifica("livelli: la traccia resta la stessa (ingresso, frammento, uscita sempre al loro posto)", fuori_traccia.is_empty(), str(fuori_traccia))
	_verifica("livelli: da ogni ingresso si arriva all'uscita", senza_strada.is_empty(), "semi senza strada %s" % [senza_strada])
	_verifica("livelli: le stanze si mescolano (almeno 10 livelli diversi su 40)", sequenze.size() >= 10, "%d diversi" % sequenze.size())
	_verifica("livelli: stesso seme, stesso livello", str(Livello.costruisci(def, 7)) == str(Livello.costruisci(def, 7)))
	var senza_uscita := def.duplicate(true)
	senza_uscita["stanze"] = (senza_uscita["stanze"] as Array).filter(func(st: Dictionary) -> bool: return st["tipo"] != "uscita")
	_verifica("livelli: se manca un tipo di stanza il costruttore non inventa niente", Livello.costruisci(senza_uscita, 1).is_empty())
	# Telecamera per stanza: in ogni stanza i limiti sono quelli della stanza (muri compresi).
	var l := Livello.costruisci(def, 3)
	_principale.livello_attivo = l
	# Revisione 62 (05 C-06): in "bassa" le luci doppie delle torce sono spente anche nelle stanze costruite dopo.
	var forzato_prima: String = Dispositivo.forzato
	Dispositivo.forzato = "bassa"
	Dispositivo.applica()
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	# Fase 14.2: all'inizio solo l'ingresso e le stanze vicine sono costruite; i nemici lontani sono fermi e nascosti.
	var st0: Stanza = _principale.stanza
	var vicine := st0.stanze_vicine()
	var costruiti_inizio := st0.pezzi_costruiti
	var lontani_fermi := true
	for i in range(vicine + 1, l["stanze"].size()):
		for nm: Nemico in st0.get("_nemici_stanza")[i]:
			if nm.is_physics_processing() or nm.visible:
				lontani_fermi = false
	_verifica("livelli a pezzi: all'inizio costruite solo le stanze vicine, nemici lontani fermi", costruiti_inizio == vicine + 1
			and lontani_fermi, "costruite %d (attese %d), lontani fermi %s" % [costruiti_inizio, vicine + 1, lontani_fermi])
	var sbagliate: Array = []
	for st: Dictionary in l["stanze"]:
		await _sposta(st["punto"])
		await _fotogrammi(6)
		var cam := _g().camera
		var atteso := Rect2i((st["rett"] as Rect2).grow(Livello.MURO))
		var visto := Rect2i(cam.limit_left, cam.limit_top, cam.limit_right - cam.limit_left, cam.limit_bottom - cam.limit_top)
		if visto != atteso:
			sbagliate.append("%s %s invece di %s" % [st["nome"], visto, atteso])
	_verifica("livelli: la telecamera mostra la stanza dove sei", sbagliate.is_empty(), str(sbagliate))
	# Arrivati all'uscita: tutte costruite (si è passati da ognuna), accese solo le vicine all'ultima.
	var pezzi: Array = st0.get("_pezzi")
	var accese: Array = []
	for i in pezzi.size():
		if pezzi[i] != null and (pezzi[i] as Node2D).visible:
			accese.append(i)
	_verifica("livelli a pezzi: in fondo al livello accese solo le stanze vicine", pezzi.all(func(x: Variant) -> bool: return x != null)
			and accese == range(pezzi.size() - 1 - vicine, pezzi.size()), "accese %s" % [accese])
	var nodi_pezzo := 0
	for n: Node in st0.find_children("Pezzo_*", "", false, false):
		nodi_pezzo += n.find_children("*", "", true, false).size()
	_verifica("livelli a pezzi: misure dei fotogrammi per stanza nel rapporto", st0.misure_pezzi().size() >= l["stanze"].size() - 1,
			str(st0.misure_pezzi().keys()))
	_verifica("livelli: zone da fotografare = una per stanza", _principale.stanza.zone_foto().size() == l["stanze"].size())
	var torce_accese: Array = []
	for t: Dictionary in st0.get("_torce"):
		if (t["davanti"] as PointLight2D).visible:
			torce_accese.append(Vector2i((t["nodo"] as Node2D).global_position))
	_verifica("livelli a pezzi: anche le stanze costruite dopo l'ingresso seguono la qualità grafica", torce_accese.is_empty(),
			"luci doppie accese in bassa %s" % [torce_accese.slice(0, 4)])
	Dispositivo.forzato = forzato_prima
	Dispositivo.applica()
	# Revisione 62 (02 C-07): l'id dei veterani dei livelli dice la stanza e la posizione dentro la stanza (uguale in ogni sogno).
	var id_buoni := true
	for i in l["stanze"].size():
		var nome_st := String(l["stanze"][i].get("nome", ""))
		for nm: Variant in st0.get("_nemici_stanza")[i]:
			if is_instance_valid(nm) and not String((nm as Nemico).id_posto).contains(":%s/" % nome_st):
				id_buoni = false
	_verifica("livelli: i veterani hanno un posto legato alla stanza, non alla x del mondo", id_buoni)
	# Revisione 62 (03 C-05): un nemico nato all'inizio che ha seguito chi gioca fino in fondo resta acceso e visibile.
	var inseguitore: Nemico = null
	var ultima_i: int = l["stanze"].size() - 1
	for i in maxi(0, ultima_i - vicine - 1):
		for nm: Variant in st0.get("_nemici_stanza")[i]:
			if inseguitore == null and is_instance_valid(nm) and (nm as Nemico).stato != Nemico.Stato.MORTO:
				inseguitore = nm
	var segue := true
	if inseguitore != null:
		var ultima: Dictionary = l["stanze"][l["stanze"].size() - 1]
		inseguitore.global_position = (ultima["punto"] as Vector2) + Vector2(-40, -20)
		st0.call("_aggiorna_pezzi", ultima, true)
		segue = inseguitore.is_physics_processing() and inseguitore.visible
	_verifica("livelli a pezzi: chi ha inseguito chi gioca in un'altra stanza non si ferma e non sparisce", inseguitore != null and segue,
			"nessun nemico lontano" if inseguitore == null else "")
	if inseguitore != null:
		inseguitore.remove_from_group("nemici")
		inseguitore.queue_free()
	# Muro di fondo (revisione 0.1.58): niente colonne d'un riquadro a metà parete, niente grate dietro le torce o a terra.
	# Revisione 62 (09 C-02): dalla 0.1.60 i riquadri stanno dentro i nodi Pezzo_<i>, non sotto la stanza: si cercano nel
	# gruppo del muro di fondo (in coordinate del mondo), e se non se ne trova nessuno il controllo fallisce.
	var muro_sbagliato: Array = []
	var riquadri := 0
	for n: Node in get_tree().get_nodes_in_group(Stanza.MURO_FONDO):
		var sp := n as SpriteAnimato
		if sp == null or not _principale.stanza.is_ancestor_of(sp) or not str(sp._nome).begins_with("muro"):
			continue
		riquadri += 1
		var dove := sp.global_position
		if sp._nome == "muro_colonna":
			muro_sbagliato.append("colonna a %s" % dove)
			continue
		if sp._nome != "muro_grata":
			continue
		var st := Livello.stanza_di(l, dove + Vector2(0, -48))
		if not st.is_empty() and dove.y > (st["rett"] as Rect2).end.y - 96.0:
			muro_sbagliato.append("grata a terra a %s" % dove)
		for t: Vector2 in l["torce"]:
			if absf(t.x - dove.x) < 60.0 and t.y > dove.y - 96.0 and t.y < dove.y:
				muro_sbagliato.append("grata dietro la torcia a %s" % dove)
	_verifica("livelli: muro di fondo senza colonne a metà, grate né a terra né dietro le torce", riquadri > 0 and muro_sbagliato.is_empty(),
			"riquadri %d %s" % [riquadri, muro_sbagliato.slice(0, 5)])
	_principale.livello_attivo = {}
	_principale.ricomincia_stanza()
	await _fotogrammi(10)


func _prova_avvio_bot() -> void:
	# Giro "solo partita" del bot (issue #13): argomenti dell'avvio da `am start` e tasto nel menu.
	var solo: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot-partita"]))
	var con_fasi: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot", "--fasi=partita"]))
	var intero: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot"]))
	_verifica("avvio del bot: --bot-partita e --bot --fasi=partita fanno solo la partita, --bot il giro intero",
			solo == ["partita"] and con_fasi == ["partita"] and intero.is_empty(), "%s %s %s" % [solo, con_fasi, intero])
	# Sulla Odin l'avvio arriva dall'extra letto dal plugin all'avvio di Dispositivo, prima di Principale._ready (issue #15).
	var avvio_prima: String = Dispositivo.avvio_bot
	Dispositivo.avvio_bot = "partita"
	var da_extra: Array = _principale.fasi_da_argomenti(_principale.argomenti_bot())
	Dispositivo.avvio_bot = avvio_prima
	_verifica("avvio del bot: l'extra nonnarrato_bot=partita del plugin fa solo la partita", da_extra == ["partita"], str(da_extra))
	var tasto: Button = null
	for b: Node in _principale.menu.find_children("*", "Button", true, false):
		if (b as Button).text == "Bot: solo partita":
			tasto = b
	_verifica("avvio del bot: nel menu c'è «Bot: solo partita», collegato all'avvio", tasto != null
			and _principale.menu.bot_partita_richiesto.get_connections().size() >= 1)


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


func _prova_da_giocatore() -> void:
	# Le cose trovate guardando il gioco come un giocatore esigente (0.1.23).
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	_verifica("da giocatore: il riquadro tecnico parte spento", Impostazioni.PREDEFINITE["gioco/debug"] == false)
	# Nessun nemico parte dentro un forziere.
	var dentro := []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		for f: Node in get_tree().get_nodes_in_group("forzieri"):
			var fz := f as Node2D
			if absf(fz.global_position.y - e.global_position.y) < 12.0 \
					and absf(fz.global_position.x - e.global_position.x) < e.mezza_larghezza() + Nemico.FORZIERE_MEZZO:
				dentro.append("%s@%s" % [e.tipo, str(e.global_position.round())])
	_verifica("da giocatore: nessun nemico parte dentro un forziere", dentro.is_empty(), str(dentro))
	# Un nemico fermo dentro un forziere se ne scosta da solo.
	var mago: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mago" and (n as Nemico).global_position.x < 1000:
			mago = n
	var forziere := stanza.meccanismi["forziere_cripta"] as Node2D
	_g().global_position = Vector2(2700, Stanza.PAVIMENTO)   # lontano: il mago resta fermo
	mago.global_position = forziere.global_position + Vector2(4, 0)
	mago.velocity = Vector2.ZERO
	await _fotogrammi(90)
	var distanza := absf(mago.global_position.x - forziere.global_position.x)
	_verifica("da giocatore: un nemico fermo esce dal forziere", distanza >= mago.mezza_larghezza() + Nemico.FORZIERE_MEZZO - 1.0,
			"%.1f px" % distanza)
	# Nessun nemico cammina sul posto contro un corpo (bug del 26/11/2026, dopo i corpi solidi della 0.1.22).
	await _prova_sul_posto(stanza)
	stanza = _principale.stanza   # la prova ricomincia la stanza
	# Frecce e dardi: puntano dove volano e, mirando, arrivano sul bersaglio nonostante la caduta.
	for tipo_colpo: String in ["freccia", "dardo", "freccia_eroe"]:
		var g_tiro := Proiettile.gravita_di(tipo_colpo)
		var da := Vector2(100, 400)
		var meta := Vector2(260, 330)
		var v := Proiettile.lancio(da, meta, 300.0, g_tiro)
		var p := da
		var migliore := 9999.0
		for passo in 120:
			v.y += g_tiro / 60.0
			p += v / 60.0
			migliore = minf(migliore, p.distance_to(meta))
		_verifica("da giocatore: %s arriva dove mira" % tipo_colpo, g_tiro > 0.0 and migliore < 6.0, "%.1f px" % migliore)
	var freccia := Proiettile.new()
	freccia.tipo = "freccia"
	freccia.autore = _g()
	freccia.velocita = Vector2(-200, 150)
	freccia.position = Vector2(300, 200)
	stanza.add_child(freccia)
	await _fotogrammi(2)
	if is_instance_valid(freccia):
		var punta := Vector2.LEFT.rotated(freccia.rotation)
		_verifica("da giocatore: la freccia nemica punta dove vola", punta.dot(freccia.velocita.normalized()) > 0.98,
				"%.2f" % punta.dot(freccia.velocita.normalized()))
		freccia.queue_free()
	# Il bot ricomincia la stanza dietro il velo nero (prima sembrava teletrasportarsi).
	var stanza_prima: Node = _principale.stanza
	var velo := _principale.get("_velo") as ColorRect
	var nero_visto := false
	var attesa: Signal = get_tree().process_frame
	_principale.ricomincia_con_velo("prova")
	for i in 120:
		await attesa
		nero_visto = nero_visto or velo.color.a > 0.95
	_verifica("da giocatore: la stanza ricomincia dietro il velo nero", nero_visto and _principale.stanza != stanza_prima
			and velo.color.a < 0.05 and not bool(_principale.get("_in_transizione")), "velo %.2f" % velo.color.a)
	stanza = _principale.stanza
	# Personaggio e nemici non fanno ombra: le loro ombre erano strisce scure dalle torce.
	var ombre := 0
	for n: Node in [_g()] + get_tree().get_nodes_in_group("nemici"):
		for o: Node in n.get_children():
			if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
				ombre += 1
	_verifica("da giocatore: personaggi senza strisce d'ombra", ombre == 0, str(ombre))
	# Neanche oggetti e meccanismi fanno ombra, e in automatico le torce non ne proiettano a nessun livello.
	var ombre_oggetti: Array = []
	for gruppo in ["rompibili", "casse", "interagibili"]:
		for n: Node in get_tree().get_nodes_in_group(gruppo):
			for o: Node in n.get_children():
				if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
					ombre_oggetti.append(n.name)
	for n: Node in stanza.find_children("*", "", true, false):
		if not (n is Struttura or n is Porta or n is EnigmaBracieri):
			continue
		for o: Node in n.get_children():
			if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
				ombre_oggetti.append(n.name)
	_verifica("da giocatore: oggetti senza strisce d'ombra", ombre_oggetti.is_empty(), str(ombre_oggetti))
	# Le torce non usano più le ombre del motore (coni neri fino al soffitto): le ombre dei muri le fa il materiale.
	var coni: Array = stanza.find_children("*", "PointLight2D", true, false).filter(
			func(l: PointLight2D) -> bool: return l.shadow_enabled)
	_verifica("da giocatore: nessuna luce con le ombre del motore (coni neri)", coni.is_empty(), str(coni.map(func(l: Node) -> String: return l.get_path())))
	# I messaggi stanno in alto e la frase del risveglio sopra il velo nero.
	var hud: Hud = _principale.hud
	var area: Vector2 = hud.get_viewport().get_visible_rect().size
	var msg := hud.get("_messaggio") as Label
	_verifica("da giocatore: i messaggi stanno in alto", msg.position.y < area.y * 0.2, "%.0f su %.0f" % [msg.position.y, area.y])
	var scritta := _principale.get("_scritta_velo") as Label
	_verifica("da giocatore: la frase del risveglio sta sopra il velo", scritta != null
			and (scritta.get_parent() as CanvasLayer).layer > hud.layer)
	# Interruttori del menu disegnati apposta (quelli di serie non si vedevano).
	var tema := (_principale.menu.get("_fondo") as Control).theme
	_verifica("da giocatore: interruttori del menu leggibili", tema.has_icon("checked", "CheckButton")
			and tema.has_icon("unchecked", "CheckButton") and tema.has_icon("checked", "CheckBox"))
	# La vendetta dice il nome di chi tornerà.
	var prima_memoria := Memoria.stato()
	var frase := ""
	for i in 40:
		var finto := Nemico.new()
		finto.tipo = "scheletro"
		frase = Memoria.nemico_sconfitto(finto, "spada")
		finto.free()
		if frase.begins_with("Vendetta"):
			break
	_verifica("da giocatore: la vendetta dice il nome", frase.begins_with("Vendetta: tornerà come ")
			and frase.length() > 28, frase)
	Memoria.ripristina_stato(prima_memoria)
	# Sotto terra le sagome della stanza spariscono (cadevano in mezzo al sotterraneo).
	_g().global_position = Vector2(600, Stanza.PAVIMENTO_SOTTO - 2)
	_g().velocity = Vector2.ZERO
	await _fotogrammi(60)
	var sopra: Array = stanza.get("_sagome_sopra")
	var sotto: Array = stanza.get("_sagome_sotto")
	_verifica("da giocatore: sotto terra le sagome della stanza spariscono", stanza.sotto_terra
			and sopra.all(func(c: CanvasItem) -> bool: return not c.visible)
			and sotto.all(func(c: CanvasItem) -> bool: return c.visible))
	# Sott'acqua il personaggio si disegna sopra il velo dell'acqua.
	var vasca: Rect2 = Stanza.ACQUE[0]["rett"]
	_g().global_position = Vector2(vasca.get_center().x, vasca.end.y - 30.0)
	_g().velocity = Vector2.ZERO
	await _fotogrammi(4)
	_verifica("da giocatore: sott'acqua il personaggio si vede", _g().sott_acqua and _g().z_index == Giocatore.Z_SOTT_ACQUA,
			"sott'acqua %s, z %d" % [str(_g().sott_acqua), _g().z_index])
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	_verifica("da giocatore: fuori dall'acqua torna normale", _g().z_index == Giocatore.Z_NORMALE)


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


func _prova_movimenti() -> void:
	# Movimenti fluidi e naturali (0.1.33): base Dead Cells, peso Blasphemous, issate alla Prince of Persia.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var g := _g()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)   # controlli del movimento sul computer: nessun nemico in mezzo
	_verifica("movimenti: densità dei fotogrammi", SpriteAnimato.densita(10, 15.0, 24.0) == 2 and SpriteAnimato.densita(9, 8.0, 24.0) == 3
			and SpriteAnimato.densita(1, 8.0, 24.0) == 1 and SpriteAnimato.densita(9, 24.0, 24.0) == 1)
	# Tutte le animazioni ad almeno 24 fotogrammi al secondo, personaggio e nemici, senza cambiare le durate.
	var lente: Array = []
	var sprite_da_guardare: Array = [g.sprite]
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		sprite_da_guardare.append((n as Nemico).sprite)
	for sp: SpriteAnimato in sprite_da_guardare:
		var tutte: Dictionary = sp.get("_dati").get("animazioni", {})
		for nome: String in tutte:
			if (tutte[nome]["frame"] as Array).size() > 1 and float(tutte[nome]["fps"]) < 23.9:
				lente.append("%s:%s %.0f" % [sp.get("_dati").get("cella", ""), nome, float(tutte[nome]["fps"])])
	_verifica("movimenti: animazioni ad almeno 24 fotogrammi al secondo", lente.is_empty(), str(lente.slice(0, 6)))
	var durate_ok := is_equal_approx(g.sprite.durata("attacco1"), 9.0 / 24.0) and is_equal_approx(g.sprite.durata("rotolata"), 8.0 / 20.0) \
			and is_equal_approx(g.sprite.durata("corsa"), 10.0 / 15.0) and is_equal_approx(g.sprite.durata("issata"), 12.0 / 26.0)
	_verifica("movimenti: le durate delle mosse non cambiano", durate_ok and absf(g.sprite.durata("issata") - Giocatore.ISSATA_DURATA) < 0.01,
			"attacco1 %.3f, issata %.3f" % [g.sprite.durata("attacco1"), g.sprite.durata("issata")])
	# In aria la posa segue la velocità: slancio, raccolta in cima, gambe tese prima di atterrare.
	g.global_position = Vector2(1700, Stanza.PAVIMENTO - 150.0)
	g.velocity = Vector2.ZERO
	await _fotogrammi(1)
	var indici: Array = []
	for vy: float in [-Giocatore.SALTO, 0.0, 300.0]:
		g.velocity.y = vy
		g.call("_aggiorna_aspetto")
		indici.append(g.sprite.fotogramma)
	var ultimo: int = (g.sprite.get("_anim")["frame"] as Array).size() - 1
	_verifica("movimenti: salto ad arco guidato dalla velocità", g.sprite.animazione == "arco" and indici[0] == 0
			and indici[1] > 0 and indici[1] < ultimo and indici[2] == ultimo, str(indici))
	# In cima al salto, tenendo premuto, la gravità pesa meno.
	g.velocity.y = -10.0
	Input.action_press("salta")
	g.call("_gravita", 1.0 / 60.0)
	Input.action_release("salta")
	_verifica("movimenti: sospensione in cima al salto", absf(g.velocity.y - (-10.0 + Giocatore.GRAVITA_SU * Giocatore.APICE_GRAVITA / 60.0)) < 0.01,
			"%.2f" % g.velocity.y)
	await _fotogrammi(60)
	# Leva appena inclinata = si cammina; la falcata segue la velocità; ci si piega nello slancio e nella frenata.
	await _sposta(Vector2(490, Stanza.PAVIMENTO), 1)   # nella cripta, fra i barili e la cassa: lontano dalle trappole
	await _fotogrammi(20)
	Input.action_press("destra", 0.4)
	await _fotogrammi(20)
	var cammina := g.sprite.animazione == "passo" and absf(g.velocity.x) < Giocatore.VELOCITA * 0.5
	var come_cammina := "%s %.0f px/s, leva %.2f" % [g.sprite.animazione, g.velocity.x, Input.get_axis("sinistra", "destra")]
	Input.action_release("destra")
	await _fotogrammi(20)
	var piega_max := 0.0
	var piega_min := 0.0
	var falcata_lenta := false
	Input.action_press("destra")
	for i in 8:
		await _fotogrammi(1)
		piega_max = maxf(piega_max, float(g.sprite.get("piega")))
		falcata_lenta = falcata_lenta or (g.sprite.animazione == "corsa" and g.sprite.velocita < 0.95)
	await _fotogrammi(20)
	Input.action_release("destra")
	for i in 10:
		await _fotogrammi(1)
		piega_min = minf(piega_min, float(g.sprite.get("piega")))
	_verifica("movimenti: si cammina con la leva appena inclinata", cammina, come_cammina)
	_verifica("movimenti: la falcata segue la velocità", falcata_lenta)
	_verifica("movimenti: ci si piega in avanti nello slancio e indietro nella frenata", piega_max > deg_to_rad(1.5) and piega_min < -deg_to_rad(1.5),
			"%.1f / %.1f gradi" % [rad_to_deg(piega_max), rad_to_deg(piega_min)])
	await _fotogrammi(20)
	# Testa contro lo spigolo di un ripiano per pochi pixel: si scivola di lato e si sale lo stesso.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var x0 := g.global_position.x
	var blocco := StaticBody2D.new()
	blocco.collision_layer = Effetti.S_MONDO
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = Vector2(40.0, 10.0)
	forma.shape = rett
	blocco.add_child(forma)
	blocco.global_position = Vector2(x0 - Giocatore.ALTO.x * 0.5 + 3.0 - 20.0, Stanza.PAVIMENTO - 60.0 - 5.0)   # copre 3 px della testa
	stanza.add_child(blocco)
	await _fotogrammi(2)
	var spigoli_prima := Rapporto.contatore("spigoli_scansati")
	Input.action_press("salta")
	var piu_alto := g.global_position.y
	for i in 40:
		await _fotogrammi(1)
		piu_alto = minf(piu_alto, g.global_position.y)
	Input.action_release("salta")
	blocco.queue_free()
	_verifica("movimenti: spigolo sopra la testa scansato", piu_alto < Stanza.PAVIMENTO - 64.0 and Rapporto.contatore("spigoli_scansati") > spigoli_prima,
			"piedi saliti fino a %.0f px" % (Stanza.PAVIMENTO - piu_alto))
	await _fotogrammi(40)
	# Bordo alto preso in aria: ci si appende e ci si issa (animazione "issata"), poi si è sopra.
	var terrazza := Rect2(1104, 384, 384, 36)
	g.global_position = Vector2(terrazza.position.x - Giocatore.ALTO.x * 0.5 - 2.0, terrazza.position.y + 46.0)
	g.velocity = Vector2.ZERO
	Input.action_press("destra")
	await _fotogrammi(3)
	var issata: bool = g.stato == Giocatore.Stato.SCAVALCO and bool(g.get("_issata")) and g.sprite.animazione == "issata"
	var y_min := g.global_position.y
	var y_max := g.global_position.y
	for i in int(Giocatore.ISSATA_DURATA * 60.0) + 10:
		await _fotogrammi(1)
		y_min = minf(y_min, g.global_position.y)
		y_max = maxf(y_max, g.global_position.y)
	Input.action_release("destra")
	_verifica("movimenti: bordo alto preso in aria = issata, poi sopra", issata and g.stato == Giocatore.Stato.NORMALE
			and absf(g.global_position.y - terrazza.position.y) < 3.0 and g.global_position.x > terrazza.position.x
			and y_max - terrazza.position.y <= Giocatore.APPESO_SOTTO + 1.0,
			"issata %s, arrivo %s, più in basso %.0f" % [str(issata), str(g.global_position.round()), y_max - terrazza.position.y])
	# Ostacolo basso da terra: si scavalca come prima (niente issata).
	_verifica("movimenti: da terra si scavalca senza issata", Giocatore.SCAVALCO_DA_TERRA <= 40.0 and Giocatore.ISSATA_DA >= 30.0)
	# Nemici: camminando partono e si fermano in un attimo, la camminata segue la velocità.
	var scheletro: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "scheletro" and (n as Nemico).is_on_floor() and (n as Nemico).stato != Nemico.Stato.MORTO:
			scheletro = n
			break
	if scheletro != null:
		scheletro.tregua(false)
		scheletro.stato = Nemico.Stato.PATTUGLIA
		scheletro.sprite.riproduci("cammina", true, 1.0)
		scheletro.set("_vx_passo", 0.0)
		scheletro.velocity.x = 30.0
		scheletro.call("_ammorbidisci_passo", 1.0 / 60.0)
		_verifica("movimenti: i nemici partono senza scatti e con passi lenti", absf(scheletro.velocity.x - Nemico.ACCELERAZIONE_PASSO / 60.0) < 0.01
				and scheletro.sprite.velocita < 0.5, "%.2f px/s, passo %.2f" % [scheletro.velocity.x, scheletro.sprite.velocita])
		# Al limite della distanza di attesa: si avvicina una volta sola e poi resta fermo (prima: passettini sul posto).
		await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
		g.verso = 1
		scheletro.tattica = "attesa"
		scheletro.stato = Nemico.Stato.INSEGUE
		scheletro.global_position = Vector2(560.0 + float(Nemico.TIPI["scheletro"]["portata"]) + 16.0 + 8.0 + 1.5, Stanza.PAVIMENTO)
		scheletro.velocity = Vector2.ZERO
		scheletro.set("_vx_passo", 0.0)
		var partenze := 0
		var prima_anim := "fermo"
		var x_inizio := scheletro.global_position.x
		for i in 100:
			await _fotogrammi(1)
			g.global_position = Vector2(560, Stanza.PAVIMENTO)
			g.velocity = Vector2.ZERO
			if scheletro.stato != Nemico.Stato.INSEGUE:
				break
			var anim := scheletro.sprite.animazione
			if anim == "cammina" and prima_anim != "cammina":
				partenze += 1
			prima_anim = anim
		_verifica("movimenti: al limite della distanza il nemico non fa passettini", partenze <= 1 and x_inizio - scheletro.global_position.x >= 4.0,
				"partenze %d, avanzato %.1f px, stato %d" % [partenze, x_inizio - scheletro.global_position.x, scheletro.stato])
		# Mezzo giro dei nemici: cambiando verso passa di fronte (fotogrammi "giro") e poi guarda dall'altra parte.
		g.global_position = Vector2(2700, Stanza.PAVIMENTO)   # lontano: altrimenti lo vede e si rigira verso di lui
		g.velocity = Vector2.ZERO
		scheletro.stato = Nemico.Stato.PATTUGLIA
		scheletro.sprite.riproduci("cammina")
		await _fotogrammi(10)
		var verso_prima := scheletro.verso
		scheletro.verso = -verso_prima
		await _fotogrammi(4)
		var a_meta := scheletro.sprite.animazione == "giro"
		await _fotogrammi(int(Nemico.GIRO_NEMICO * 60.0) + 4)
		_verifica("movimenti: i nemici si girano passando di fronte", a_meta and scheletro.sprite.flip_h == (scheletro.verso < 0),
				"giro visto %s, verso %d, specchiato %s" % [str(a_meta), scheletro.verso, str(scheletro.sprite.flip_h)])
	else:
		_verifica("movimenti: c'è uno scheletro per la prova", false)
	# Arrampicata (0.1.35, prima "da burattino"): il corpo sale a strattoni, a ogni presa, in un ciclo vero.
	var somma := 0.0
	var minimo := 9.0
	var massimo := 0.0
	for i in 100:
		var v := Giocatore.profilo_scalata(float(i) / 100.0)
		somma += v
		minimo = minf(minimo, v)
		massimo = maxf(massimo, v)
	_verifica("movimenti: arrampicata a strattoni con la stessa velocità media", absf(somma / 100.0 - 1.0) < 0.02 and minimo < 0.3 and massimo > 1.7,
			"media %.2f, min %.2f, max %.2f" % [somma / 100.0, minimo, massimo])
	g.global_position = Vector2(1246, 950)
	g.velocity = Vector2.ZERO
	g.stamina = Giocatore.STAMINA_MASSIMA
	Input.action_press("sinistra")
	await _fotogrammi(4)
	Input.action_release("sinistra")
	var aggrappato := g.stato == Giocatore.Stato.ARRAMPICATA
	Input.action_press("su")
	var vy_min := 9999.0
	var vy_max := 0.0
	var pose := {}
	var y0 := g.global_position.y
	for i in int(Giocatore.CICLO_SCALATA * 60.0):
		await _fotogrammi(1)
		if g.stato != Giocatore.Stato.ARRAMPICATA:
			break
		vy_min = minf(vy_min, absf(g.velocity.y))
		vy_max = maxf(vy_max, absf(g.velocity.y))
		pose[g.sprite.fotogramma] = true
	Input.action_release("su")
	await _fotogrammi(10)
	var fermo_in_posa: bool = g.stato == Giocatore.Stato.ARRAMPICATA and g.sprite.animazione == "arrampica" and absf(g.velocity.y) < 1.0
	_verifica("movimenti: arrampicata con un ciclo vero e spinte a ogni presa", aggrappato and pose.size() >= 16
			and vy_min < Giocatore.ARRAMPICATA_VELOCITA * 0.4 and vy_max > Giocatore.ARRAMPICATA_VELOCITA * 1.5 and y0 - g.global_position.y > 30.0,
			"pose %d, velocità %.0f-%.0f, salito %.0f px" % [pose.size(), vy_min, vy_max, y0 - g.global_position.y])
	_verifica("movimenti: fermi sulla parete si resta nella posa del ciclo", fermo_in_posa)
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	# Pose di passaggio: da un'azione all'altra il corpo sfuma invece di scattare.
	g = _g()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	await _sposta(Vector2(490, Stanza.PAVIMENTO), 1)
	await _fotogrammi(30)
	var fusioni_prima: int = g.sprite.get("fusioni")
	Input.action_press("destra")
	await _fotogrammi(3)
	var in_fusione: bool = float(g.sprite.get("_fusione")) < 1.0
	await _fotogrammi(12)
	var finita: bool = float(g.sprite.get("_fusione")) >= 1.0
	Input.action_release("destra")
	_verifica("movimenti: da un'azione all'altra il corpo sfuma (niente scatti)", int(g.sprite.get("fusioni")) > fusioni_prima and in_fusione and finita)
	# Girarsi: il corpo passa di fronte a chi guarda.
	await _fotogrammi(30)
	Input.action_press("sinistra")
	await _fotogrammi(int(Giocatore.GIRO_VISIVO * 30.0))
	var di_fronte: float = g.sprite.get("_gira")
	await _fotogrammi(int(Giocatore.GIRO_VISIVO * 60.0) + 4)
	Input.action_release("sinistra")
	_verifica("movimenti: girandosi il personaggio passa di fronte", di_fronte > 30.0 and float(g.sprite.get("_gira")) < 0.5 and g.sprite.flip_h,
			"%.0f gradi a metà" % di_fronte)
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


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


func _prova_sensazioni() -> void:
	# Libreria delle sensazioni (0.1.43): impatti per materiale, ritmi di vibrazione, telecamera da regista,
	# stelle dello stordimento, suoni nuovi.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	var g := _g()
	var regia_prima: Variant = Impostazioni.leggi("gioco/regia")
	var vibrazione_prima: Variant = Impostazioni.leggi("controlli/vibrazione")
	Impostazioni.scrivi("gioco/regia", true)
	Impostazioni.scrivi("controlli/vibrazione", true)
	# --- Impatti: ogni materiale fa particelle, e si distinguono (colore del primo strato, scintille luminose).
	var banco := Node2D.new()
	stanza.add_child(banco)
	var primi := {}
	var conteggi := {}
	var luminosi: Array = []
	for m: String in Effetti.MATERIALI:
		var prima := banco.get_child_count()
		Effetti.impatto(banco, Vector2(0, -20), m, 1.0, 1.0)
		conteggi[m] = banco.get_child_count() - prima
		var p0 := banco.get_child(prima) as CPUParticles2D
		if p0.texture != Effetti.punto_tondo():
			luminosi.append("quadratini:" + m)   # riga 11a: i granelli sono tondi (fa fallire il controllo sotto)
		primi[m] = p0.color.to_html()
		if p0.material == Effetti.materiale_luminoso():
			luminosi.append(m)
	var distinti := {}
	for m: String in primi:
		distinti[primi[m]] = true
	_verifica("sensazioni: ogni materiale fa particelle (almeno due strati)", conteggi.values().all(func(c: int) -> bool: return c >= 2), str(conteggi))
	_verifica("sensazioni: i sei materiali hanno colori diversi", distinti.size() == Effetti.MATERIALI.size() and Effetti.MATERIALI.size() == 6, str(primi))
	_verifica("sensazioni: solo il metallo ha scintille luminose", luminosi == ["metallo"], str(luminosi))
	var prima_cenere := banco.get_child_count()
	Effetti.cenere(banco, Vector2(0, -20), 24)
	_verifica("sensazioni: la cenere fa particelle grigie", banco.get_child_count() - prima_cenere >= 2
			and (banco.get_child(prima_cenere) as CPUParticles2D).color.s < 0.15)
	var sconosciuto := banco.get_child_count()
	Effetti.impatto(banco, Vector2.ZERO, "inesistente", -1.0)
	_verifica("sensazioni: un materiale sconosciuto vale pietra", banco.get_child_count() > sconosciuto)
	banco.queue_free()
	# --- materiale_di: nemici, barile, cassa, struttura, forziere, grata, sconosciuto.
	var attesi := {"scheletro": "ossa", "mago": "stoffa", "arciere": "stoffa", "saltatore": "carne", "pipistrello": "carne",
			"bestione": "carne", "mimic": "legno"}
	var sbagliati: Array = []
	for tipo: String in attesi:
		var n := Nemico.new()
		n.tipo = tipo
		if Effetti.materiale_di(n) != attesi[tipo]:
			sbagliati.append("%s %s" % [tipo, Effetti.materiale_di(n)])
		if tipo == "bestione":
			n.set("_t_parata", 0.3)
			if Effetti.materiale_di(n) != "metallo":
				sbagliati.append("bestione che para")
		n.free()
	_verifica("sensazioni: materiale dei nemici (il bestione che para è di metallo)", sbagliati.is_empty(), str(sbagliati))
	var oggetti_ok := true
	var oggetti: Array = []
	for gruppo: String in ["rompibili", "casse", "forzieri"]:
		var nodi := get_tree().get_nodes_in_group(gruppo)
		oggetti_ok = oggetti_ok and not nodi.is_empty() and Effetti.materiale_di(nodi[0]) == "legno"
		oggetti.append("%s %s" % [gruppo, Effetti.materiale_di(nodi[0]) if not nodi.is_empty() else "-"])
	_verifica("sensazioni: barili, casse e forzieri sono di legno", oggetti_ok, str(oggetti))
	var strutture := {}
	for n: Node in get_tree().get_nodes_in_group("strutture"):
		strutture[(n as Struttura).tipo] = Effetti.materiale_di(n)
	_verifica("sensazioni: le strutture sono di pietra o di legno secondo il tipo", strutture.get("muro", "") == "pietra" and strutture.get("legno", "") == "legno", str(strutture))
	_verifica("sensazioni: grate e bracieri sono di metallo, il resto pietra", Effetti.materiale_di(stanza.meccanismi["porta_alcova"]) == "metallo"
			and Effetti.materiale_di(stanza.meccanismi["gradino"]) == "pietra" and Effetti.materiale_di(null) == "pietra"
			and Effetti.materiale_di(Node.new()) == "pietra")
	# --- Ritmi di vibrazione.
	var nomi_ritmi := ["colpo_leggero", "colpo_medio", "colpo_pesante", "colpo_caricato", "carica_piena", "parata", "parata_perfetta",
			"deviazione", "esecuzione", "ferito", "atterraggio", "atterraggio_pesante", "ultimo_nemico", "morte"]
	var ritmi_male: Array = []
	for nome: String in nomi_ritmi:
		var passi: Variant = Controlli.RITMI.get(nome, [])
		if not passi is Array or (passi as Array).is_empty():
			ritmi_male.append(nome + " manca")
			continue
		for passo: Array in passi:
			if passo.size() != 3 or float(passo[0]) <= 0.0 or float(passo[0]) > 1.0 or float(passo[1]) <= 0.0 or float(passo[2]) < 0.0:
				ritmi_male.append(nome + " passo")
	_verifica("sensazioni: c'è un ritmo valido per ogni evento", ritmi_male.is_empty() and Controlli.RITMI.size() >= nomi_ritmi.size(), str(ritmi_male))
	var contati := true
	for nome: String in nomi_ritmi:
		var prima := int(Controlli.ritmi_chiesti.get(nome, 0))
		Controlli.vibra_ritmo(nome)
		contati = contati and int(Controlli.ritmi_chiesti.get(nome, 0)) == prima + 1
	Impostazioni.scrivi("controlli/vibrazione", false)
	var prima_spenta := int(Controlli.ritmi_chiesti.get("parata", 0))
	Controlli.vibra_ritmo("parata")
	Impostazioni.scrivi("controlli/vibrazione", vibrazione_prima)
	_verifica("sensazioni: ogni ritmo si conta, anche a vibrazione spenta", contati and int(Controlli.ritmi_chiesti.get("parata", 0)) == prima_spenta + 1)
	var lunghezze := {}
	for nome: String in ["colpo_leggero", "colpo_pesante", "esecuzione"]:
		var tot := 0.0
		for passo: Array in Controlli.RITMI[nome]:
			tot += float(passo[1]) + float(passo[2])
		lunghezze[nome] = tot
	_verifica("sensazioni: colpo leggero corto, pesante più lungo, esecuzione la più lunga",
			lunghezze["colpo_leggero"] < lunghezze["colpo_pesante"] and lunghezze["colpo_pesante"] < lunghezze["esecuzione"], str(lunghezze))
	# Essere feriti chiede il ritmo "ferito" e dà un colpetto di zoom.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var regia := g.regia
	_verifica("regia: figlia del giocatore col nome Regia", regia != null and g.get_node_or_null("Regia") == regia)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	await _fotogrammi(20)
	_verifica("regia: a riposo zoom 1 e nessuno spostamento", is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE and regia.spostamento == Vector2.ZERO)
	var feriti := int(Controlli.ritmi_chiesti.get("ferito", 0))
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	await _fotogrammi(3)
	_verifica("regia: essere feriti dà il ritmo \"ferito\" e un colpetto di zoom", int(Controlli.ritmi_chiesti.get("ferito", 0)) == feriti + 1 and regia.zoom_ora > 1.0,
			"zoom %.3f" % regia.zoom_ora)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	await _fotogrammi(40)
	# --- Zoom del colpo: sale, non supera 1,10 anche con tanti colpi, torna a 1.
	var zoom_conti := Rapporto.contatore("regia_zoom")
	regia.colpo(2.0)
	await _fotogrammi(2)
	var salito := regia.zoom_ora
	for i in 6:
		regia.colpo(3.0)
	await _fotogrammi(2)
	var massimo := regia.zoom_ora
	await _fotogrammi(40)
	_verifica("regia: il colpetto porta lo zoom sopra 1, mai oltre 1,10, e torna a 1", salito > 1.0 and massimo <= 1.1001 and massimo > salito
			and is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE and Rapporto.contatore("regia_zoom") == zoom_conti + 7,
			"salito %.3f, massimo %.3f, dopo %.3f" % [salito, massimo, regia.zoom_ora])
	# --- Primo piano: zoom e telecamera verso il punto, poi torna; con i limiti della stanza rispettati.
	var piani := Rapporto.contatore("regia_primi_piani")
	regia.primo_piano(g.global_position + Vector2(60, -20), 1.2, 0.3)
	var picco_zoom := 0.0
	var picco_spostamento := Vector2.ZERO
	var offset_visto := false
	for i in 24:
		await _fotogrammi(1)
		picco_zoom = maxf(picco_zoom, regia.zoom_ora)
		if regia.spostamento.length() > picco_spostamento.length():
			picco_spostamento = regia.spostamento
		offset_visto = offset_visto or g.camera.offset.length() > 1.0
	await _fotogrammi(45)
	_verifica("regia: il primo piano ingrandisce, sposta la vista verso il punto e torna a riposo",
			picco_zoom > 1.15 and picco_zoom <= 1.2001 and picco_spostamento.x > 5.0 and offset_visto
			and is_equal_approx(regia.zoom_ora, 1.0) and regia.spostamento == Vector2.ZERO and Rapporto.contatore("regia_primi_piani") == piani + 1,
			"zoom %.3f, spostamento %s" % [picco_zoom, str(picco_spostamento)])
	await _sposta(Vector2(100, Stanza.PAVIMENTO), -1)
	regia.primo_piano(Vector2(-400, Stanza.PAVIMENTO), 1.2, 0.3)
	await _fotogrammi(20)
	var meta_vista := g.camera.get_viewport_rect().size / (g.camera.zoom * 2.0)
	_verifica("regia: la vista del primo piano non esce dai limiti della stanza",
			g.camera.get_screen_center_position().x - meta_vista.x >= float(g.camera.limit_left) - 1.0,
			"centro %s, mezza vista %s" % [str(g.camera.get_screen_center_position()), str(meta_vista)])
	await _fotogrammi(50)
	# --- Rallentatore: in prova il tempo non cambia, ma si conta.
	var rallentatori := Rapporto.contatore("rallentatori")
	var velocita := Engine.time_scale
	regia.rallenta(0.3, 0.5)
	_verifica("regia: in prova il rallentatore non cambia il tempo ma conta", is_equal_approx(Engine.time_scale, velocita)
			and Rapporto.contatore("rallentatori") == rallentatori + 1, "tempo %.2f" % Engine.time_scale)
	# Fuori dalla prova: il rallentatore rallenta davvero, un fermo immagine non lo rovina, e alla fine la velocità è giusta.
	Dispositivo.in_prova = false
	var fermo_visto := false
	var rallentato_visto := false
	var normale_dopo := false
	var pausa_dopo := false
	var meno_lampi_ok := false
	if not Dispositivo.bot_attivo:
		var in_secondi := func(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
		Effetti.fermo_immagine(g, 0.1)   # fermo immagine in corso...
		fermo_visto = is_equal_approx(Engine.time_scale, 0.05)
		regia.rallenta(0.3, 0.4)         # ...e subito un rallentatore
		await in_secondi.call(0.2)       # il fermo è finito: resta il rallentatore, non la velocità piena
		rallentato_visto = is_equal_approx(Engine.time_scale, 0.3) and Effetti.fattore_regia < 1.0
		Effetti.fermo_immagine(g, 0.1)   # un fermo durante il rallentatore non fa niente
		await in_secondi.call(0.4)
		normale_dopo = is_equal_approx(Engine.time_scale, Effetti.velocita_base()) and is_equal_approx(Effetti.fattore_regia, 1.0)
		# Il rallentatore e la pausa del gioco (il menu): la velocità torna giusta anche se si mette in pausa.
		regia.rallenta(0.3, 0.3)
		get_tree().paused = true
		await in_secondi.call(0.5)
		get_tree().paused = false
		pausa_dopo = is_equal_approx(Engine.time_scale, Effetti.velocita_base()) and is_equal_approx(Effetti.fattore_regia, 1.0)
		# "Meno lampi": niente rallentatore.
		Impostazioni.scrivi("acc/meno_lampi", true)
		regia.rallenta(0.3, 0.3)
		meno_lampi_ok = is_equal_approx(Engine.time_scale, Effetti.velocita_base())
		Impostazioni.scrivi("acc/meno_lampi", false)
	Engine.time_scale = 1.0
	Effetti.fattore_regia = 1.0
	Dispositivo.in_prova = true
	if not Dispositivo.bot_attivo:
		_verifica("regia: rallentatore vero, compatibile con il fermo immagine, torna alla velocità giusta anche in pausa e con meno lampi",
				fermo_visto and rallentato_visto and normale_dopo and pausa_dopo and meno_lampi_ok,
				"fermo %s, rallentato %s, normale %s, pausa %s, meno lampi %s" % [fermo_visto, rallentato_visto, normale_dopo, pausa_dopo, meno_lampi_ok])
	# L'ultimo nemico: rallentatore (contato) + zoom + ritmo.
	var r_ultimo := Rapporto.contatore("rallentatori")
	var v_ultimo := int(Controlli.ritmi_chiesti.get("ultimo_nemico", 0))
	regia.ultimo_nemico()
	await _fotogrammi(2)
	_verifica("regia: ultimo nemico = rallentatore contato, zoom e ritmo", Rapporto.contatore("rallentatori") == r_ultimo + 1 and regia.zoom_ora > 1.0
			and int(Controlli.ritmi_chiesti.get("ultimo_nemico", 0)) == v_ultimo + 1)
	await _fotogrammi(50)
	# Muore davvero l'ultimo nemico dell'ondata: la regia lo sa (quelli del sotterraneo non contano).
	var da_uccidere: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and n.get_parent() == stanza:
			da_uccidere.append(n)
	var sotterranei := da_uccidere.filter(func(n: Node) -> bool: return n.has_meta("sotterraneo"))
	var in_ondata := da_uccidere.filter(func(n: Node) -> bool: return not n.has_meta("sotterraneo"))
	var ultimi := Rapporto.contatore("rallentatori")
	var tutti_prima := true
	for i in in_ondata.size():
		var n := in_ondata[i] as Nemico
		n.vita = 0
		n.call("_muori", 1.0)
		if i < in_ondata.size() - 1 and Rapporto.contatore("rallentatori") != ultimi:
			tutti_prima = false   # non deve scattare prima dell'ultimo
	_verifica("regia: il rallentatore scatta solo alla morte dell'ultimo nemico dell'ondata", tutti_prima and not in_ondata.is_empty()
			and Rapporto.contatore("rallentatori") == ultimi + 1, "nemici %d, sotterranei %d" % [in_ondata.size(), sotterranei.size()])
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	stanza = _principale.stanza
	g = _g()
	regia = g.regia
	# --- Regia spenta: niente zoom, niente rallentatore.
	Impostazioni.scrivi("gioco/regia", false)
	var conti_spenta := [Rapporto.contatore("regia_zoom"), Rapporto.contatore("regia_primi_piani"), Rapporto.contatore("rallentatori")]
	regia.colpo(5.0)
	regia.primo_piano(g.global_position + Vector2(60, 0))
	regia.rallenta(0.3, 0.5)
	await _fotogrammi(4)
	_verifica("regia: con \"gioco/regia\" spento lo zoom resta 1 e non conta niente", is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE
			and conti_spenta == [Rapporto.contatore("regia_zoom"), Rapporto.contatore("regia_primi_piani"), Rapporto.contatore("rallentatori")])
	Impostazioni.scrivi("gioco/regia", true)
	# --- Campo largo: solo con il profilo giusto e le figure in doppia definizione.
	var senza_chiave: Array = []
	for livello: String in Dispositivo.LIVELLI:
		if not (Dispositivo.PROFILI[livello] as Dictionary).has("campo_largo"):
			senza_chiave.append(livello)
	var d := Dispositivo.PROFILI
	_verifica("regia: campo largo solo nei livelli alta e ultra", senza_chiave.is_empty() and not d["bassa"]["campo_largo"] and not d["media"]["campo_largo"]
			and d["alta"]["campo_largo"] and d["ultra"]["campo_largo"], str(senza_chiave))
	var zone_ok := not Stanza.ZONE_LARGHE.is_empty()
	for r: Rect2 in Stanza.ZONE_LARGHE:
		zone_ok = zone_ok and r.position.x >= 0.0 and r.end.x <= float(Stanza.LARGHEZZA) and r.position.y >= float(Stanza.CIELO)
	_verifica("regia: le zone larghe stanno dentro la stanza", zone_ok)
	var densita_prima := SpriteAnimato.densita_figure
	var campo_prima: Variant = Dispositivo.profilo.get("campo_largo", false)
	Dispositivo.profilo["campo_largo"] = true
	SpriteAnimato.densita_figure = 1
	await _sposta(Vector2(2000, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_dens1 := regia.zoom_ora
	var largo_dens1 := regia.in_campo_largo
	var conti_largo := Rapporto.contatore("regia_campo_largo")
	SpriteAnimato.densita_figure = 2
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_dentro := regia.zoom_ora
	var contato := Rapporto.contatore("regia_campo_largo") == conti_largo + 1
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_fuori := regia.zoom_ora
	Dispositivo.profilo["campo_largo"] = false
	await _sposta(Vector2(2000, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_spento := regia.zoom_ora
	Dispositivo.profilo["campo_largo"] = campo_prima
	SpriteAnimato.densita_figure = densita_prima
	_verifica("regia: campo largo 0,85 nelle zone larghe solo con profilo e doppia definizione, 1 fuori",
			is_equal_approx(zoom_dens1, 1.0) and not largo_dens1 and absf(zoom_dentro - Regia.ZOOM_LARGO) < 0.005 and contato
			and is_equal_approx(zoom_fuori, 1.0) and is_equal_approx(zoom_spento, 1.0),
			"densità 1: %.3f, dentro %.3f, fuori %.3f, profilo spento %.3f" % [zoom_dens1, zoom_dentro, zoom_fuori, zoom_spento])
	# Il caldo spegne il campo largo.
	var livello_prima: String = Impostazioni.leggi("grafica/qualita")
	var caldo_prima := Dispositivo.riduzione_caldo
	Impostazioni.scegli_qualita("ultra")
	Dispositivo.riduzione_caldo = 0
	Dispositivo.applica()
	var largo_freddo: bool = Dispositivo.profilo.get("campo_largo", false)
	Dispositivo.riduzione_caldo = 1
	Dispositivo.applica()
	var largo_caldo: bool = Dispositivo.profilo.get("campo_largo", true)
	Dispositivo.riduzione_caldo = caldo_prima
	Impostazioni.scegli_qualita(livello_prima)
	_verifica("regia: il caldo spegne il campo largo", largo_freddo and not largo_caldo, "freddo %s, caldo %s" % [largo_freddo, largo_caldo])
	# --- L'impostazione ha scheda e interruttore nel menu.
	_verifica("regia: \"gioco/regia\" è nella scheda Gioco, accesa di base, col suo interruttore", Impostazioni.PREDEFINITE.get("gioco/regia", false) == true
			and Impostazioni.scheda_di("gioco/regia") == "gioco" and (_principale.menu.get("_controlli") as Dictionary).has("gioco/regia"))
	# --- Stelle dello stordimento.
	var stelle := Stordimento.new()
	_verifica("stordimento: da creato è nascosto", not stelle.visible)
	g.add_child(stelle)
	stelle.position = Vector2(0, -60)
	stelle.mostra(true)
	await _fotogrammi(5)
	var gialle := stelle.visible and stelle.is_processing() and stelle.z_index >= 20 and stelle.light_mask == 0
	stelle.mostra(true, true)
	await _fotogrammi(3)
	var rosse: bool = stelle.visible and bool(stelle.get("_rosse"))
	stelle.mostra(false)
	_verifica("stordimento: si crea, si mostra gialle e rosse e si nasconde", gialle and rosse and not stelle.visible and not stelle.is_processing())
	stelle.queue_free()
	# --- Suoni nuovi: i file ci sono e le didascalie pure.
	var suoni_nuovi := ["carica", "carica_piena", "colpo_pesante", "parata_perfetta", "esecuzione", "stordito"]
	var senza_file: Array = []
	var senza_didascalia: Array = []
	for nome: String in suoni_nuovi:
		if not Suoni.ha_suono(nome):
			senza_file.append(nome)
		if not Suoni.DIDASCALIE.has(nome):
			senza_didascalia.append(nome)
	_verifica("sensazioni: i sei suoni nuovi esistono e hanno la didascalia", senza_file.is_empty() and senza_didascalia.is_empty(), "%s %s" % [senza_file, senza_didascalia])
	var suonati := int(Suoni.suonati)
	for nome: String in suoni_nuovi:
		Suoni.suona(nome, g.global_position)
	_verifica("sensazioni: i suoni nuovi suonano", int(Suoni.suonati) == suonati + suoni_nuovi.size())
	Impostazioni.scrivi("gioco/regia", regia_prima)
	Impostazioni.scrivi("controlli/vibrazione", vibrazione_prima)
	Impostazioni.scrivi("acc/meno_lampi", false)


func _bersaglio_colpi(tipo: String, dx: float) -> Nemico:
	# Un nemico fermo (senza cervello ma col suo corpo e la sua zona da colpire) davanti a chi gioca, rivolto verso di lui.
	var n := Nemico.new()
	n.tipo = tipo
	n.evocato = true   # niente esperienza né bottino: è solo un controllo
	n.position = _g().global_position + Vector2(dx, 0.0)
	n.verso = -1 if dx > 0.0 else 1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	n.set_physics_process(false)
	return n


func _prova_mimic_si_accuccia() -> void:
	# Revisione 62 (scelta 5): anche il mimic si accuccia prima del balzo (il suo morso da 2 si vede arrivare).
	var g := _g()
	var m := _bersaglio_colpi("mimic", 90.0)
	await _fotogrammi(2)
	for i in 3:
		m.call("_physics_process", 1.0 / 60.0)   # il primo passo lo sistema sul pavimento
		await _fotogrammi(1)
	m.velocity = Vector2.ZERO
	var x0 := m.global_position.x
	var vita0 := g.vita
	m.call("_inizia_balzo", g, false)
	var fermo := true
	for i in int(Nemico.CARICA_BALZO * 60.0) - 2:
		m.call("_physics_process", 1.0 / 60.0)
		await _fotogrammi(1)
		if absf(m.global_position.x - x0) > 1.0 or g.vita < vita0:
			fermo = false
	for i in 30:
		m.call("_physics_process", 1.0 / 60.0)
		await _fotogrammi(1)
	var partito := absf(m.global_position.x - x0) > 10.0
	m.queue_free()
	g.vita = vita0
	await _fotogrammi(5)
	_verifica("mimic: si accuccia prima del balzo (fermo e innocuo), poi si lancia", fermo and partito,
			"fermo %s, partito %s (%.0f -> %.0f)" % [fermo, partito, x0, m.global_position.x if is_instance_valid(m) else -1.0])


func _prova_combattimento_62() -> void:
	# Revisione 62: (04 C-02) il tasto Arma non vale a metà di un tiro (prima lo stato TIRO non finiva più); (04 C-06) forza e
	# migliorie danno tutto il danno in più che spetta, non al massimo +1 a colpo; (04 C-05) il conto della reliquia passa
	# fra le stanze del sogno.
	# Nella prova completa le prove prima lasciano chi gioca girato o in un altro punto: si parte da un posto noto, girati
	# verso il bersaglio, con la stamina piena.
	await _sposta(Vector2(600, Stanza.PAVIMENTO))
	var g := _g()
	g.stamina = Giocatore.STAMINA_MASSIMA
	var aspetto := Equipaggiamento.stato()
	g.arma_distanza = "frecce"   # impugna l'arco
	g.munizioni["frecce"] = 5
	var arco: String = Equipaggiamento.indossati["arma"]
	Input.action_press("tira")
	await _fotogrammi(8)
	var in_tiro := g.stato == Giocatore.Stato.TIRO
	await _tocca("cambia_arma")
	var stessa: bool = Equipaggiamento.indossati["arma"] == arco
	Input.action_release("tira")
	await _fotogrammi(90)
	var finito := g.stato == Giocatore.Stato.NORMALE
	_verifica("combattimento: il tasto Arma non cambia arma a metà di un tiro, e il tiro finisce", in_tiro and stessa and finito,
			"in tiro %s, stessa arma %s, finito %s (stato %d, a terra %s, frecce %d, posto %s)" % [in_tiro, stessa, finito, g.stato,
			g.is_on_floor(), int(g.munizioni.get("frecce", 0)), str(g.global_position)])
	Equipaggiamento.ripristina_stato(aspetto)
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _fotogrammi(5)
	var n := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(3)
	var danni: Array = []
	for resto: float in [0.0, 2.5]:
		n.vita = 20
		n.apri_guardia(3.0)
		g.set("_resto_maestria", resto)
		_rilascia_tutto()
		await _tocca("attacca")
		await _fotogrammi(70)
		danni.append(20 - n.vita)
	n.queue_free()
	_verifica("combattimento: il danno in più messo da parte arriva tutto (non al massimo +1 a colpo)", int(danni[1]) - int(danni[0]) >= 2,
			"danni %s" % [danni])
	g.set("_uccisi_reliquia", 5)
	var porta: Dictionary = _principale.call("_cosa_porta", g)
	_verifica("combattimento: il conto della reliquia passa da una stanza all'altra del sogno", int(porta.get("uccisi_reliquia", 0)) == 5)
	g.set("_uccisi_reliquia", 0)
	Equipaggiamento.ripristina_stato(aspetto)
	await _fotogrammi(5)


func _prova_nemici_62() -> void:
	# Revisione 62, nemici (03 C-01, C-02, C-03, C-04, C-06, C-07): frenesia interrotta che ricomincia intera, Penitenza
	# scoperta 1,2 s dopo il giuramento interrotto, Boia non scoperto per una pausa davanti a un ostacolo, balzo che finisce
	# in acqua, colpi con l'animazione giusta (ghoul che nuota, Sepolto aggrappato).
	var g := _g()
	var gh := _bersaglio_colpi("saltatore", 60.0)
	await _fotogrammi(2)
	gh.vita = 20
	gh.mosse = (gh.mosse as Array) + ["frenesia"]
	gh.call("_inizia_frenesia")
	gh.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	var frenesia_azzerata := gh.mossa != "frenesia" and int(gh.get("_salti_frenesia")) == 0
	# Balzo che finisce in acqua.
	gh.call("_cambia", Nemico.Stato.ATTACCO)
	gh.set("_in_balzo", true)
	gh.in_acqua = true
	gh.set("_t_stato", Nemico.BALZO_DURATA + Nemico.CARICA_BALZO + 0.1)
	gh.call("_balzo", g)
	var balzo_chiuso := not bool(gh.get("_in_balzo"))
	# Il ghoul che nuota colpisce con gli artigli.
	gh.set("_t_stato", 0.0)
	gh.call("_inizia_attacco", false, false)
	var artigli := gh.sprite.animazione in ["artigli", "colpo_parete"]
	gh.queue_free()
	var pe := _bersaglio_colpi("penitenza", 70.0)
	await _fotogrammi(2)
	pe.vita = 30
	pe.set("_giuramento", 1.0)
	pe.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	for i in 36:   # 0,6 s: il barcollare normale sarebbe già finito
		pe.call("_physics_process", 1.0 / 60.0)
	var scoperta := pe.stordito()
	pe.queue_free()
	var bo := _bersaglio_colpi("bestione", 70.0)
	await _fotogrammi(2)
	bo.call("_cambia", Nemico.Stato.INSEGUE)
	bo.set("_t_pausa", 1.0)   # fermo davanti a un compagno o a una cassa
	var non_scoperto := not bo.esposto()
	bo.queue_free()
	var se := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	se.aggrappato = true
	se.set("_lato_muro", 1)
	se.call("_inizia_attacco", false, false, false, "colpo")
	var carica := float(MosseNemici.mossa("scheletro", "colpo").get("carica", 0.0))
	se.set("_t_stato", carica + 0.02)
	se.call("_attacca", g)
	var parte := se.sprite.animazione == "colpo_parete" and se.sprite.in_corso
	se.queue_free()
	await _fotogrammi(3)
	_verifica("nemici: frenesia interrotta da capo, Penitenza scoperta, Boia non scoperto per un ostacolo, balzo in acqua, colpi animati",
			frenesia_azzerata and scoperta and non_scoperto and balzo_chiuso and artigli and parte,
			"frenesia %s, penitenza %s, boia %s, balzo %s, artigli %s, parete %s" % [frenesia_azzerata, scoperta, non_scoperto,
			balzo_chiuso, artigli, parte])


func _prova_lunga_portata() -> void:
	# Revisione 62 (02 C-11): il boss che "colpisce più lontano" si ferma più lontano: il suo colpo deve arrivare a chi gioca.
	var abitudini: Dictionary = Memoria.abitudini.duplicate()
	Memoria.abitudini["rotolate"] = 1000.0
	var b := _bersaglio_colpi("penitenza", 200.0)
	await _fotogrammi(2)
	var forma := (b.get("_forma_colpo") as CollisionShape2D).shape as RectangleShape2D
	var arriva := forma.size.x * 1.1 + Giocatore.SPAZIO * 0.5   # centro a 0,6 della forma, più mezza forma, più mezzo corpo
	var ferma := float(b.get("_dati")["portata"]) - 6.0
	_verifica("boss: con la lunga portata il colpo arriva dove il boss si ferma", b.contromisura == "lunga_portata" and arriva >= ferma,
			"contromisura %s, arriva %.1f, si ferma a %.1f" % [b.contromisura, arriva, ferma])
	b.queue_free()
	Memoria.abitudini = abitudini
	await _fotogrammi(2)


func _prova_memoria_62() -> void:
	# Revisione 62, memoria (02 C-04, C-05, C-06, C-08): un colpo parato non è "riuscito"; contro il bot invincibile non si
	# scrive niente; una vendetta non butta fuori una nemesi forte; la leggenda conta le nemesi messe a riposo.
	var vera := Memoria.stato()
	var dispositivo := [Dispositivo.bot_attivo, Dispositivo.bot_invincibile]
	var n := _bersaglio_colpi("scheletro", 200.0)
	await _fotogrammi(2)
	n.tattica = "dritto"
	var prima: Array = (Memoria.tattiche.get("scheletro", {}) as Dictionary).get("dritto", [0, 0])
	n.set("_colpo_dato", true)
	n.set("_mancato", true)   # arrivato, ma chi gioca ha parato
	n.call("_verifica_attacco")
	var dopo: Array = Memoria.tattiche["scheletro"]["dritto"]
	var parato_non_conta := int(dopo[0]) == int(prima[0]) + 1 and int(dopo[1]) == int(prima[1])
	Dispositivo.bot_attivo = true
	Dispositivo.bot_invincibile = true
	Memoria.esito_tattica("scheletro", "dritto", true)
	var invincibile_non_conta: bool = Memoria.tattiche["scheletro"]["dritto"] == dopo
	Dispositivo.bot_attivo = dispositivo[0]
	Dispositivo.bot_invincibile = dispositivo[1]
	# Tre nemesi forti: trenta nemici normali battuti non ne buttano fuori nessuna.
	Memoria.nemesi = []
	for i in Memoria.MAX_NEMESI:
		Memoria.nemesi.append({"id": "forte_%d" % i, "tipo": "scheletro", "nome": "Forte %d" % i, "potere": 3, "titolo": "",
				"esito": "vittoria", "sconfitte": 0})
	for i in 30:
		Memoria.nemico_sconfitto(n, "spada")
	var restano := Memoria.nemesi.size() == Memoria.MAX_NEMESI and Memoria.nemesi.all(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("forte_"))
	var l0 := Memoria.leggenda()
	Memoria.cronaca.append({"nome": "A", "fine": "riposa per sempre"})
	Memoria.cronaca.append({"nome": "B", "fine": "riposa per sempre"})
	var leggenda_sale := Memoria.leggenda() == mini(3, l0 + 1)
	n.queue_free()
	Memoria.ripristina_stato(vera)
	_verifica("memoria: colpo parato non riuscito, bot invincibile non conta, vendette senza buttare fuori le forti, leggenda e nemesi a riposo",
			parato_non_conta and invincibile_non_conta and restano and leggenda_sale, "parato %s, invincibile %s, restano %s, leggenda %s" % [
			parato_non_conta, invincibile_non_conta, restano, leggenda_sale])


func _prova_mondo_62() -> void:
	# Revisione 62, mondo (05 C-08, C-09, C-10): il sogno del silenzio resta muto anche dopo una pausa; nel rifugio il
	# Dormiente non manda nemici; un nemico strano nasce sul pavimento, mai dentro la pietra o fuori dal mondo.
	var meteo_prima := Sogno.meteo
	Sogno.meteo = "silenzio"
	_principale.stanza.call("_meteo")
	Suoni.in_pausa(true)
	Suoni.in_pausa(false)
	var bus := AudioServer.get_bus_index(&"Musica")
	var muta := AudioServer.get_bus_volume_linear(bus) <= 0.011 * maxf(0.01, float(Impostazioni.leggi("audio/musica")))
	Sogno.meteo = meteo_prima
	Suoni.set("silenzio_del_sogno", false)
	Suoni.applica()
	_verifica("mondo: il sogno del silenzio resta muto anche dopo la pausa", muta, "volume %.3f" % AudioServer.get_bus_volume_linear(bus))
	# Nemici strani accanto al muro di sinistra della cripta: sempre su un pavimento dentro il mondo.
	var st: Stanza = _principale.stanza
	var g := _g()
	await _sposta(Vector2(40, 380))
	await _fotogrammi(10)
	seed(62)
	var sbagliati: Array = []
	var strani: Array = []
	var spazio := g.get_world_2d().direct_space_state
	for k in 6:
		var prima := get_tree().get_nodes_in_group("nemici").size()
		st.call("_nemico_strano")
		var tutti := get_tree().get_nodes_in_group("nemici")
		var n: Nemico = tutti[tutti.size() - 1] as Nemico
		if tutti.size() == prima or not n.has_meta("strano"):
			sbagliati.append("non nato")
			continue
		strani.append(n)
		var q := PhysicsPointQueryParameters2D.new()
		q.position = n.global_position + Vector2(0, -8)
		q.collision_mask = Effetti.S_MONDO
		var dentro := not spazio.intersect_point(q, 1).is_empty()
		var giu := PhysicsRayQueryParameters2D.create(n.global_position + Vector2(0, -4), n.global_position + Vector2(0, 40),
				Effetti.S_MONDO | Effetti.S_PIATTAFORME)
		var terra := not spazio.intersect_ray(giu).is_empty()
		if dentro or not terra or not st.estensione().has_point(n.global_position):
			sbagliati.append("%s dentro %s terra %s" % [Vector2i(n.global_position), dentro, terra])
	for n: Nemico in strani:
		n.queue_free()
	randomize()
	_verifica("mondo: il nemico strano del Dormiente nasce su un pavimento, mai nella pietra", sbagliati.is_empty(), str(sbagliati))
	# Rifugio: il Dormiente agitato non manda nessuno (nelle prove il Dormiente è spento: qui si accende per un attimo).
	_principale.vai_al_rifugio(false)
	await _fotogrammi(10)
	var rif: Stanza = _principale.stanza
	var giocati: float = Sogno._giocati
	Sogno._giocati = 3600.0 * 3.0
	rif.set("_t_strano", 0.0)
	var strani_prima := Rapporto.contatore("nemici_strani")
	Dispositivo.in_prova = false
	rif.call("_dormiente", 0.1)
	Dispositivo.in_prova = true
	Sogno._giocati = giocati
	_verifica("mondo: nel rifugio il Dormiente non manda nemici strani", Rapporto.contatore("nemici_strani") == strani_prima)
	_principale.set("in_rifugio", false)
	_principale.call("_al_primo_livello")
	await _fotogrammi(10)


func _prova_interfaccia_62() -> void:
	# Revisione 62, interfaccia (06 C-06, 07 C-03, 07 C-04, 07 C-07, 06 C-07).
	var d: Dialogo = _principale.dialogo
	var menu: Menu = _principale.menu
	# Pausa sopra un dialogo che aspetta chi gioca: il menu non si apre e il gioco resta fermo; chiuso il dialogo riparte.
	d.forza_attesa = true
	d.mostra([{"chi": "Voce sotto la pietra", "testo": "Aspetta.", "verso": "verso_voce"}])
	await _fotogrammi(4)
	_principale.call("_pausa_da_utente")
	await _fotogrammi(2)
	var menu_sopra := menu.aperto
	_principale.call("_riprendi")
	var ancora_fermo := get_tree().paused
	if menu.aperto:
		menu.chiudi()
	for k in 6:
		if d.in_corso():
			d.avanza()
		await _fotogrammi(2)
	d.forza_attesa = false
	await _fotogrammi(3)
	_verifica("interfaccia: niente menu di pausa sopra un dialogo, il gioco resta fermo finché si legge",
			not menu_sopra and ancora_fermo and not get_tree().paused, "menu %s, fermo %s, dopo %s" % [menu_sopra, ancora_fermo, get_tree().paused])
	# Riassegnazione: Esc annulla, un tasto del movimento non si prende, chiudendo il menu l'ascolto finisce.
	var eventi_prima := {}
	for az: String in Controlli.RIASSEGNABILI:
		eventi_prima[az] = InputMap.action_get_events(az).size()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	var tasto_a := InputEventKey.new()
	tasto_a.keycode = KEY_A
	tasto_a.physical_keycode = KEY_A
	tasto_a.pressed = true
	menu.call("_ascolta", "salta")
	menu.riassegna_in_ascolto(esc)
	var esc_preso := false
	var a_preso := false
	for e: InputEvent in InputMap.action_get_events("salta"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
			esc_preso = true
	menu.call("_ascolta", "salta")
	menu.riassegna_in_ascolto(tasto_a)
	for e: InputEvent in InputMap.action_get_events("salta"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_A:
			a_preso = true
	menu.apri()
	await _fotogrammi(2)
	menu.call("_ascolta", "attacca")
	menu.chiudi()
	await _fotogrammi(2)
	var ascolto_finito := String(menu.get("_ascolto")) == ""
	if esc_preso or a_preso:
		Controlli.ripristina_comandi()
	_verifica("interfaccia: riassegnando i tasti Esc annulla, il movimento non si prende, chiudendo il menu l'ascolto finisce",
			not esc_preso and not a_preso and ascolto_finito, "esc %s, A %s, ascolto finito %s" % [esc_preso, a_preso, ascolto_finito])
	# Grandezza dei testi: i dialoghi non si ingrandiscono una seconda volta (lo fa già tutta l'interfaccia).
	var testo_prima: float = Impostazioni.leggi("acc/testo")
	Impostazioni.scrivi("acc/testo", 1.5)
	d.call("_grandezze")
	var corpo := (d.get("_testo") as Label).get_theme_font_size("font_size")
	Impostazioni.scrivi("acc/testo", testo_prima)
	d.call("_grandezze")
	_verifica("interfaccia: con la grandezza dei testi al 150% i dialoghi non si ingrandiscono due volte", corpo == 25, "carattere %d" % corpo)
	# A schermo nero niente colpi; una morte durante un'altra transizione non si perde.
	await _sposta(Vector2(600, Stanza.PAVIMENTO))   # a terra: il segnale della morte arriva dopo la caduta
	var g := _g()
	var velo: ColorRect = _principale.get("_velo")
	var alfa := velo.color.a
	velo.color.a = 1.0
	var colpito_al_buio := g.subisci(1, g.global_position + Vector2(20, 0), 0.0)
	velo.color.a = alfa
	var sogno_prima: int = _principale.sogno
	_principale.set("_in_transizione", true)
	g.set("_t_protetto", 0.0)
	g.vita = 1
	var segnale := [false]
	g.morto.connect(func() -> void: segnale[0] = true)
	var preso := g.subisci(5, g.global_position + Vector2(20, 0), 0.0)
	for i in 400:   # il segnale della morte arriva dopo la caduta: si aspetta quello, ancora "in transizione"
		if segnale[0]:
			break
		await _fotogrammi(1)
	await _fotogrammi(5)
	var a_terra := g.stato == Giocatore.Stato.MORTO
	_principale.set("_in_transizione", false)
	await _fotogrammi(30)
	await _aspetta_transizione()
	await _fotogrammi(10)
	_verifica("interfaccia: a schermo nero niente colpi; una morte durante un cambio di stanza non si perde",
			not colpito_al_buio and _principale.sogno == sogno_prima + 1 and _g().stato != Giocatore.Stato.MORTO,
			"colpito al buio %s, preso %s, a terra %s, segnale %s, sogno %d -> %d" % [colpito_al_buio, preso, a_terra, segnale[0],
			sogno_prima, _principale.sogno])


func _prova_mosse_nemici() -> void:
	# Moveset del Sepolto (0.1.61, ROADMAP riga 10a, issue #16): scheda come dati, sblocchi, tetto, mosse nel gioco.
	var scheda := MosseNemici.di("scheletro")
	var mosse: Dictionary = scheda.get("mosse", {})
	var base := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("base", false))
	var firme := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("firma", false))
	_verifica("mosse: la scheda del Sepolto si legge, con mosse di base, una firma e un tetto",
			base.has("colpo") and base.has("schivata") and base.has("parata") and firme.size() == 1 and int(scheda.get("tetto", 0)) >= 1,
			"base %s, firma %s" % [base, firme])
	# Ogni mossa ha la sua animazione nei due fogli; i tempi dei colpi stanno dentro l'animazione (non la tagliano).
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["scheletro", "scheletro_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"]) + float(m.get("carica", 0.0))
				if not (float(t[1]) < float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	_verifica("mosse: ogni mossa ha la sua animazione nei fogli", mancano.is_empty(), str(mancano))
	_verifica("mosse: i tempi dei colpi stanno nell'animazione", tempi_storti.is_empty(), str(tempi_storti))
	# Sblocchi crescendo e tetto.
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var nuovo := MosseNemici.attive("scheletro", 0, 1, [], caso)
	var liv2 := MosseNemici.attive("scheletro", 2, 1, [], caso)
	var ond3 := MosseNemici.attive("scheletro", 0, 3, [], caso)
	var tutto := MosseNemici.attive("scheletro", 9, 4, ["combo"], caso)
	var nemesi := MosseNemici.attive("scheletro", 0, 1, ["combo"], caso)
	var tetto := int(scheda.get("tetto", 0))
	_verifica("mosse: un Sepolto nuovo sa solo le mosse di base", nuovo.size() == base.size(), str(nuovo))
	_verifica("mosse: crescendo (veterano, ondata, capacità della nemesi) se ne sbloccano altre",
			liv2.has("fendente") and ond3.has("rotolata") and nemesi.has("stoccata"), "%s / %s / %s" % [liv2, ond3, nemesi])
	_verifica("mosse: mai più del tetto e la mossa firma resta", tutto.size() == base.size() + tetto and tutto.has(firme[0]), str(tutto))
	var conti := {"mossa:rotolata": [10, 9], "mossa:fendente": [10, 1]}
	var scelte := {}
	for i in 200:
		var m := MosseNemici.preferita(["fendente", "rotolata"], conti, caso)
		scelte[m] = int(scelte.get(m, 0)) + 1
	var migliori := MosseNemici.attive("scheletro", 9, 4, [], caso, conti)
	_verifica("mosse: sceglie quelle che hanno funzionato (con un po' di esplorazione)",
			int(scelte.get("rotolata", 0)) > 150 and int(scelte.get("fendente", 0)) > 5 and migliori.has("rotolata") and not migliori.has("fendente"),
			"%s, attive %s" % [scelte, migliori])

	# Nel gioco: un Sepolto che sa tutto davanti a chi gioca.
	var memoria := Memoria.stato()
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		n.remove_from_group("nemici")
		n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	s.mosse = base + ["fendente", "rotolata", "stoccata"]
	# Fendente: nelle combinazioni si alterna al colpo, con la sua animazione e i suoi tempi.
	s.mossa = "colpo"
	s.call("_inizia_attacco", false, false, true)
	var primo := [s.mossa, s.sprite.animazione, s.tempi_attacco()]
	s.call("_inizia_attacco", false, false, true)
	_verifica("mosse: il fendente si alterna al colpo nelle combinazioni, con animazione e tempi suoi",
			primo[0] == "fendente" and primo[1] == "attacco2" and s.mossa == "colpo"
			and absf(float(primo[2][0]) - float(MosseNemici.tempi("scheletro", "fendente")[0]) * Nemico.COMBO_VELOCE) < 0.001,
			"%s poi %s" % [primo, s.mossa])
	# Schivata: balzo indietro con la sua animazione.
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.call("_schiva_indietro", 150.0, -110.0, 0.3)
	_verifica("mosse: la schivata ha la sua animazione", s.sprite.animazione == "schiva", s.sprite.animazione)
	s.queue_free()
	await _fotogrammi(2)
	# Rotolata: passa attraverso chi gioca, non si lascia colpire, si rialza alle sue spalle già girato.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	s = _bersaglio_colpi("scheletro", 30.0)
	s.mosse = base + ["rotolata"]
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.call("_inizia_rotolata")
	await _fotogrammi(6)
	var attraversabile := not s.solido()
	var schivato := not s.subisci(1, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	for i in 40:
		await _fotogrammi(1)
		if not s.rotola():
			break
	await _fotogrammi(1)
	var dietro := s.global_position.x < g.global_position.x - 4.0
	var girato := s.verso == 1
	_verifica("mosse: la rotolata passa attraverso chi gioca senza farsi colpire e si rialza alle spalle, girata",
			attraversabile and schivato and dietro and girato and s.vita == s.get("_vita_massima"),
			"attraversabile %s, schivato %s, x %.0f contro %.0f, verso %d" % [attraversabile, schivato, s.global_position.x, g.global_position.x, s.verso])
	s.queue_free()
	await _fotogrammi(2)
	# Stoccata (firma): segnale, affondo lungo, danno 2, portata di pericolo più lunga; la memoria la conta.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	s = _bersaglio_colpi("scheletro", 95.0)
	s.mosse = base + ["stoccata"]
	await _fotogrammi(2)
	var segnali := Rapporto.contatore("segnali_stoccata")
	var prove_prima := int(((Memoria.tattiche.get("scheletro", {}) as Dictionary).get("mossa:stoccata", [0, 0]))[0])
	var x0 := s.global_position.x
	var vita0 := g.vita
	s.set_physics_process(true)
	s.call("_inizia_attacco", false, false, false, "stoccata")
	var portata := s.portata_pericolo()
	var posa_ferma := s.sprite.animazione == "stoccata" and not s.sprite.in_corso
	for i in 90:
		await _fotogrammi(1)
		if s.stato != Nemico.Stato.ATTACCO:
			break
	var prove_dopo := int(((Memoria.tattiche.get("scheletro", {}) as Dictionary).get("mossa:stoccata", [0, 0]))[0])
	_verifica("mosse: la stoccata si annuncia, affonda, colpisce forte da lontano e la memoria la conta",
			Rapporto.contatore("segnali_stoccata") == segnali + 1 and posa_ferma and x0 - s.global_position.x > 20.0
			and vita0 - g.vita == 2 and portata > 100.0 and prove_dopo == prove_prima + 1,
			"segnale %d, avanzato %.0f px, danno %d, portata %.0f, prove %d -> %d" % [Rapporto.contatore("segnali_stoccata") - segnali,
			x0 - s.global_position.x, vita0 - g.vita, portata, prove_prima, prove_dopo])
	s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)
	await _prova_mosse_bestione(g)
	await _prova_mosse_mago(g)
	await _prova_mosse_arciere(g)
	await _prova_mosse_saltatore(g)
	await _prova_difficile_ma_giusto()
	await _prova_mosse_in_partita(g)
	await _prova_creature(g)
	await _prova_figure_composte(g)
	await _prova_gigante(g)
	await _prova_arpia(g)
	await _prova_taglio(g)
	await _prova_atmosfera_zone(g)
	await _prova_figure_13(g)
	await _prova_suoni_14()
	await _prova_ambiente_arma(g)
	await _prova_marea(g)
	await _prova_colpi_in_stato(g)
	await _prova_nemici_acqua_parete(g)
	g = _g()   # la prova dei bordi ricomincia la stanza: il personaggio è nuovo
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)   # compilazione 139: i nemici della stanza nuova uccidevano chi gioca nelle prove dopo
	await _prova_proiettili(g)
	await _prova_misure_proiettili(g)
	await _prova_tiri_con_arma(g)
	await _prova_scritte_brevi(g)
	await _prova_npc_vivi(g)
	await _prova_forward_plus(g)
	await _prova_ui_viva(g)
	await _prova_routine_nemici(g)
	await _prova_occhio()
	g = _g()   # compilazione 138: un ghoul della stanza ha ucciso chi gioca durante l'occhio, la stanza è ricominciata
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	await _prova_profondita(g)
	await _prova_sfondo_3d(g)
	await _prova_mondo_vivo(g)
	await _prova_luce_acqua(g)
	await _prova_hdr(g)
	await _prova_fluidita(g)
	await _prova_schermo_veloce(g)
	await _prova_eventi(g)
	await _prova_finti(g)
	await _prova_arena(g)
	await _prova_aiuto(g)
	await _prova_quaderni()
	await _prova_gruppo(g)
	await _prova_osservatori(g)
	await _prova_nemesi_profonde(g)
	await _prova_impara(g)
	await _prova_crescita(g)
	await _prova_abilita(g)
	await _prova_abilita_effetti(g)
	await _prova_mosse_speciali()
	await _prova_giu_salto_direzione()
	await _prova_mimic_si_accuccia()
	await _prova_combattimento_62()
	await _prova_nemici_62()
	await _prova_lunga_portata()
	await _prova_memoria_62()
	await _prova_mondo_62()
	await _prova_interfaccia_62()
	g = _g()   # la morte durante un cambio di stanza fa una stanza nuova: il personaggio è nuovo
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)   # come nella stanza di prima: i nemici della stanza nuova non disturbano i controlli
	await _prova_effetti_armi(_g())
	await _prova_oggetti(_g())
	await _prova_stati(_g())
	await _prova_penitenza(_g())
	await _prova_segreti(_g())
	await _prova_sogno()
	await _prova_dialoghi(_g())
	await _prova_forze(_g())
	await _prova_modo_colpo(_g())
	await _prova_boss(_g())
	await _prova_boss_segreto()
	await _prova_npc()
	await _prova_finali()
	await _prova_riposo()
	await _prova_rifugio()
	await _prova_rifugio_riparato()
	await _prova_rifugio_completo()   # riga 62c
	await _prova_ospiti()
	await _prova_scelte()
	await _prova_racconto()
	await _prova_notti()
	await _prova_luoghi()
	await _prova_48a()
	await _prova_attrazione_tutto()
	await _prova_48d()
	await _prova_avvio()
	await _prova_schermate()
	await _prova_menu_pulito()
	await _prova_bot_giocatore()
	await _prova_consigli()
	await _prova_comandi_e_traguardi()
	await _prova_rifiniture()
	await _prova_bot_fermato_bene()
	await _prova_materiali()
	await _prova_percorso()
	await _prova_elementi_nei_livelli()
	await _prova_guardia()
	await _prova_ronda_senza_incastri()
	await _prova_incastro_alterno()
	Memoria.ripristina_stato(memoria)
	await _fotogrammi(2)


func _prova_mosse_bestione(g: Giocatore) -> void:
	# Bestione, il Boia (0.1.62, ROADMAP riga 10b): ascia e scudo, carica di spalla, colpo di scudo, mazzata a terra.
	var scheda := MosseNemici.di("bestione")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["bestione", "bestione_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"]) + float(m.get("carica", 0.0))
				if not (float(t[1]) < float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var tutte := MosseNemici.attive("bestione", 9, 4, ["furia"], caso)
	var base := MosseNemici.attive("bestione", 0, 1, [], caso)
	_verifica("bestione: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("bestione: di base colpo, parata e carica; crescendo colpo di scudo e mazzata (tetto 3)",
			base.size() == 3 and base.has("carica") and tutte.has("colpo_scudo") and tutte.has("mazzata")
			and tutte.size() <= base.size() + int(scheda.get("tetto", 0)), "%s / %s" % [base, tutte])
	# Carica di spalla: prima raspa il terreno (il segnale), poi corre.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var b := _bersaglio_colpi("bestione", 150.0)
	await _fotogrammi(2)
	b.set_physics_process(true)
	b.call("_cambia", Nemico.Stato.INSEGUE)
	b.tattica = "carica"
	b.set("_t_tattica", 1.0)
	b.set("_t_ricarica", 0.0)
	var vista_prep := false
	var raspa := false
	var partita := false
	var corre_prima := false
	for i in 60:
		await _fotogrammi(1)
		if float(b.get("_t_prep_carica")) > 0.0:
			vista_prep = true
			raspa = raspa or b.sprite.animazione == "raspa"
			corre_prima = corre_prima or bool(b.get("_carica"))
		if bool(b.get("_carica")):
			partita = true
			break
	await _fotogrammi(3)
	var f0 := b.sprite.fotogramma
	await _fotogrammi(8)
	var animata := b.sprite.animazione == "carica" and b.sprite.in_corso and b.sprite.fotogramma != f0
	_verifica("bestione: prima della carica raspa il terreno, poi parte di spalla e la corsa si anima",
			vista_prep and raspa and partita and not corre_prima and animata,
			"preparazione %s (raspa %s), carica %s, animazione %s in corso %s" % [vista_prep, raspa, partita, b.sprite.animazione, animata])
	b.queue_free()
	await _fotogrammi(2)
	# Mazzata: l'onda prende chi sta a terra entro il raggio, non chi salta.
	for in_aria in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		b = _bersaglio_colpi("bestione", 120.0)
		b.mosse = b.mosse + ["mazzata"]
		await _fotogrammi(2)
		var vita0 := g.vita
		var onde := Rapporto.contatore("onde_mazzata")
		b.set_physics_process(true)
		b.call("_inizia_attacco", false, false, false, "mazzata")
		var tempi := b.tempi_attacco()
		for i in 120:
			await _fotogrammi(1)
			if in_aria and float(b.get("_t_stato")) >= float(tempi[1]) - 0.06 and g.is_on_floor():
				g.velocity.y = -330.0
			if b.stato != Nemico.Stato.ATTACCO:
				break
		if in_aria:
			_verifica("bestione: chi salta evita l'onda della mazzata", g.vita == vita0 and Rapporto.contatore("onde_mazzata") == onde + 1,
					"vita %d -> %d" % [vita0, g.vita])
		else:
			_verifica("bestione: l'onda della mazzata colpisce chi resta a terra lontano dall'ascia", vita0 - g.vita == 2,
					"vita %d -> %d a 120 px" % [vita0, g.vita])
		b.queue_free()
		await _fotogrammi(20)
	# Colpo di scudo: da vicino, respinge lontano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	b = _bersaglio_colpi("bestione", 34.0)
	b.mosse = b.mosse + ["colpo_scudo"]
	await _fotogrammi(2)
	var x0 := g.global_position.x
	var vita1 := g.vita
	b.set_physics_process(true)
	b.call("_inizia_attacco", false, false, false, "colpo_scudo")
	for i in 50:
		await _fotogrammi(1)
	_verifica("bestione: il colpo di scudo ferisce poco e respinge lontano", vita1 - g.vita == 1 and x0 - g.global_position.x > 20.0,
			"vita %d -> %d, respinto di %.0f px" % [vita1, g.vita, x0 - g.global_position.x])
	b.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_mosse_mago(g: Giocatore) -> void:
	# Mago, l'Eremita (0.1.63, ROADMAP riga 10c): passo d'ombra, sfera che insegue, colonna di luce.
	var scheda := MosseNemici.di("mago")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["mago", "mago_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	var tutte := MosseNemici.attive("mago", 9, 4, ["furia"], caso)
	var base := MosseNemici.attive("mago", 0, 1, [], caso)
	_verifica("mago: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("mago: di base sfera e raffica; crescendo passo d'ombra, sfera che insegue e colonna (tetto 2, la firma resta)",
			base.size() == 2 and base.has("sfera") and base.has("raffica") and tutte.has("colonna")
			and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("mago", 2, 1, [], caso).has("passo_ombra")
			and MosseNemici.attive("mago", 3, 1, [], caso).has("sfera_cercante"), "%s / %s" % [base, tutte])
	# Passo d'ombra: andandogli addosso sparisce (intoccabile, senza corpo) e riappare lontano sullo stesso piano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var m := _bersaglio_colpi("mago", 50.0)
	m.mosse = m.mosse + ["passo_ombra"]
	await _fotogrammi(2)
	m.set_physics_process(true)
	m.call("_cambia", Nemico.Stato.FERMO)
	var sparito := false
	var intoccabile := false
	var senza_corpo := false
	for i in 90:
		await _fotogrammi(1)
		if bool(m.get("_ombra_sparito")) and not sparito:
			sparito = true
			intoccabile = not m.subisci(1, g.global_position, 50.0, "mischia")
			senza_corpo = not m.solido() and not m.bersagliabile()
		if sparito and not m.in_ombra():
			break
	var dist := absf(m.global_position.x - g.global_position.x)
	_verifica("mago: col passo d'ombra sparisce quando gli vai addosso e riappare lontano, intoccabile nel mezzo",
			sparito and intoccabile and senza_corpo and not m.in_ombra() and dist >= 90.0 and absf(m.global_position.y - g.global_position.y) < 40.0
			and m.sprite.visible and m.sprite.modulate.a > 0.99 and m.stato == Nemico.Stato.FERMO,
			"sparito %s, intoccabile %s, senza corpo %s, ora a %.0f px, stato %s" % [sparito, intoccabile, senza_corpo, dist, Nemico.Stato.keys()[m.stato]])
	m.queue_free()
	await _fotogrammi(2)
	# Sfera che insegue: vira verso chi gioca, colpisce chi resta fermo, si spezza con un colpo.
	var sfera := Proiettile.new()
	sfera.tipo = "sfera"
	sfera.position = g.global_position + Vector2(-120.0, -60.0)
	sfera.velocita = Vector2(0.0, -95.0)
	sfera.cerca = g
	sfera.virata = 2.2
	sfera.durata = 4.0
	sfera.autore = null
	_principale.stanza.add_child(sfera)
	var verso_te := (g.global_position + Vector2(0, -22) - sfera.global_position).angle()
	var scarto0 := absf(angle_difference(sfera.velocita.angle(), verso_te))
	await _fotogrammi(30)
	var scarto1 := absf(angle_difference(sfera.velocita.angle(), (g.global_position + Vector2(0, -22) - sfera.global_position).angle()))
	var spezzata := is_instance_valid(sfera) and sfera.subisci(1, g.global_position, 0.0)
	await _fotogrammi(2)
	_verifica("mago: la sfera che insegue vira verso chi gioca e si spezza con un colpo",
			scarto1 < scarto0 - 0.6 and spezzata and not is_instance_valid(sfera), "scarto %.2f -> %.2f rad" % [scarto0, scarto1])
	g.vita = Giocatore.VITA_MASSIMA
	m = _bersaglio_colpi("mago", 150.0)
	m.mosse = m.mosse + ["sfera_cercante"]
	await _fotogrammi(2)
	var vita0 := g.vita
	m.call("_lancia_cercante", g)
	var nata: Proiettile = m.get("_cercante")
	var dalla_testa := nata.global_position.distance_to(m.global_position + Vector2(0.0, -Nemico.TESTA["mago"]))
	_verifica("mago: la sfera che insegue nasce davanti al bastone, non sulla testa del mago", dalla_testa > 20.0,
			"a %.0f px dalla testa" % dalla_testa)
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	_verifica("mago: la sfera che insegue colpisce chi resta fermo", vita0 - g.vita == 1, "vita %d -> %d" % [vita0, g.vita])
	m.queue_free()
	await _fotogrammi(40)
	# Colonna di luce: il segno segue, si ferma, la colonna colpisce chi resta sopra; chi esce di lato si salva.
	for esce in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		m = _bersaglio_colpi("mago", 150.0)
		m.mosse = m.mosse + ["colonna"]
		await _fotogrammi(2)
		var prove_prima := int(((Memoria.tattiche.get("mago", {}) as Dictionary).get("mossa:colonna", [0, 0]))[0])
		var vita1 := g.vita
		m.mossa = "colonna"
		m.call("_cambia", Nemico.Stato.LANCIA)
		m.call("_inizia_colonna", g)
		m.set_physics_process(true)
		var tempi := MosseNemici.tempi("mago", "colonna")
		var segno_visto := false
		var fissata := false
		var segno: Node2D = m.get("_segno")
		if not esce:
			# Revisione 0.1.63: il sigillo era un filo di un pixel nascosto dai piedi. Metà davanti sopra chi gioca, bordo spesso.
			var davanti := segno.get_node_or_null("Davanti") as Node2D
			var spesso := false
			for figlio in segno.get_children():
				spesso = spesso or (figlio is Line2D and (figlio as Line2D).width >= 2.0)
			_verifica("mago: il sigillo della colonna ha il bordo spesso e la metà davanti sopra i piedi di chi gioca",
					davanti != null and not davanti.z_as_relative and davanti.z_index > g.z_index and spesso,
					"davanti %s, spesso %s" % [davanti != null, spesso])
		for i in 150:
			await _fotogrammi(1)
			segno_visto = segno_visto or is_instance_valid(m.get("_segno"))
			fissata = fissata or m.colonna_fissata
			if esce and m.colonna_fissata and float(m.get("_t_stato")) > float(tempi[1]) - 0.4 and absf(g.global_position.x - m.colonna_punto.x) < 30.0:
				g.position.x -= 70.0
			if m.stato != Nemico.Stato.LANCIA:
				break
		var prove_dopo := int(((Memoria.tattiche.get("mago", {}) as Dictionary).get("mossa:colonna", [0, 0]))[0])
		if esce:
			_verifica("mago: chi esce dal segno della colonna non è colpito", g.vita == vita1 and fissata,
					"vita %d -> %d, fissata %s" % [vita1, g.vita, fissata])
		else:
			_verifica("mago: la colonna di luce si annuncia col segno a terra e colpisce forte chi resta sopra",
					segno_visto and fissata and vita1 - g.vita == 2 and prove_dopo == prove_prima + 1
					and not is_instance_valid(m.get("_segno")) and m.colonna_punto == Vector2.INF,
					"segno %s, fissata %s, danno %d, prove %d -> %d" % [segno_visto, fissata, vita1 - g.vita, prove_prima, prove_dopo])
		m.queue_free()
		await _fotogrammi(40)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_mosse_arciere(g: Giocatore) -> void:
	# Arciere, il Balestriere (0.1.63, ROADMAP riga 10d): salto indietro tirando, chiodi a terra, tiro mirato.
	var scheda := MosseNemici.di("arciere")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["arciere", "arciere_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 13
	var tutte := MosseNemici.attive("arciere", 9, 4, ["rinforzi"], caso)
	var base := MosseNemici.attive("arciere", 0, 1, [], caso)
	_verifica("arciere: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("arciere: di base dardo e doppio; crescendo salto indietro, chiodi e tiro mirato (tetto 2, la firma resta)",
			base.size() == 2 and base.has("dardo") and base.has("doppio") and tutte.has("mira")
			and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("arciere", 2, 1, [], caso).has("salto_indietro")
			and MosseNemici.attive("arciere", 3, 1, [], caso).has("chiodi"), "%s / %s" % [base, tutte])
	# Revisione 0.1.64: il dardo del balestriere era lungo più di un metro (il foglio delle balestre murate) e sembrava un'ascia.
	var prova_dardo := Proiettile.new()
	prova_dardo.tipo = "freccia"
	prova_dardo.autore = g   # un autore qualsiasi: è il dardo a mano, non quello delle balestre murate
	prova_dardo.velocita = Vector2(-100, 0)
	_principale.stanza.add_child(prova_dardo)
	var lungo := 0.0
	for f in prova_dardo.get_children():
		if f is SpriteAnimato:
			lungo = (f as SpriteAnimato).dimensione().x * absf((f as SpriteAnimato).scale.x / (f as SpriteAnimato).scala_base.x)
	prova_dardo.queue_free()
	_verifica("arciere: il dardo in volo è lungo come un dardo (circa 40 cm), non più di un metro", lungo > 6.0 and lungo < 0.6 * Stanza.PIXEL_PER_METRO,
			"%.1f px" % lungo)
	# Salto indietro tirando: gli vai addosso, balza via e il dardo parte mentre è in aria.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var a := _bersaglio_colpi("arciere", 50.0)
	a.mosse = a.mosse + ["salto_indietro"]
	await _fotogrammi(2)
	var x0 := a.global_position.x
	var dardi := Rapporto.contatore("dardi_in_volo")
	a.set_physics_process(true)
	a.call("_cambia", Nemico.Stato.FERMO)
	var in_aria_al_tiro := false
	var salto_visto := false
	for i in 90:
		await _fotogrammi(1)
		salto_visto = salto_visto or (a.mossa == "salto_indietro" and a.stato == Nemico.Stato.LANCIA)
		if Rapporto.contatore("dardi_in_volo") > dardi and not in_aria_al_tiro:
			in_aria_al_tiro = not a.is_on_floor()
			break
	for i in 40:
		await _fotogrammi(1)
	_verifica("arciere: col salto indietro balza via da chi gli va addosso e tira in volo",
			salto_visto and in_aria_al_tiro and a.global_position.x - x0 > 30.0,
			"salto %s, tiro in aria %s, arretrato di %.0f px" % [salto_visto, in_aria_al_tiro, a.global_position.x - x0])
	a.queue_free()
	await _fotogrammi(20)
	# Chiodi a terra: compaiono davanti a lui, pungono chi ci sta sopra, per il bot sono una trappola.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	a = _bersaglio_colpi("arciere", 120.0)
	a.mosse = a.mosse + ["chiodi"]
	await _fotogrammi(2)
	var vita0 := g.vita
	a.mossa = "chiodi"
	a.set("_lanciato", false)
	a.call("_cambia", Nemico.Stato.LANCIA)
	a.set_physics_process(true)
	var chiodi: Node2D = null
	for i in 80:
		await _fotogrammi(1)
		for t: Node in get_tree().get_nodes_in_group("trappole"):
			if t is Nemico.Chiodi:
				chiodi = t
		if chiodi != null:
			break
	var trappola_vera := chiodi != null and not bool(chiodi.call("sicura_per", 0.5)) and not bool(chiodi.call("attraversabile", 0.0, 1, 100.0))
	if chiodi != null:
		g.position = chiodi.global_position
		g.velocity = Vector2.ZERO
		for i in 20:
			await _fotogrammi(1)
	var davanti := chiodi != null and (chiodi.global_position.x - a.global_position.x) * a.verso > 20.0
	_verifica("arciere: i chiodi cadono davanti a lui, pungono chi ci sta sopra e per il bot sono una trappola",
			chiodi != null and davanti and trappola_vera and vita0 - g.vita == 1,
			"chiodi %s, davanti %s, trappola %s, vita %d -> %d" % [chiodi != null, davanti, trappola_vera, vita0, g.vita])
	# Issue #17: il colpo dei chiodi nel rapporto è "chiodi", non una trappola qualsiasi né un colpo da vicino.
	var modo_chiodi := ""
	for ev: Dictionary in Rapporto._eventi:
		if ev.get("tipo", "") == "colpito":
			modo_chiodi = String(ev.get("modo", ""))
	_verifica("arciere: nel rapporto il colpo dei chiodi si chiama chiodi", modo_chiodi == "chiodi", "ultimo colpo: %s" % modo_chiodi)
	# Issue #17: dalla balconata i chiodi cadono giù, sul pavimento di chi gioca (prima solo sullo stesso piano: mai visti).
	a.global_position = Vector2(2622, 352)
	g.global_position = Vector2(2520, Stanza.PAVIMENTO)
	a.verso = -1
	var giu: Vector2 = a.call("_punto_chiodi", g)
	_verifica("arciere: dalla balconata i chiodi cadono sul pavimento di chi gioca", giu != Vector2.INF
			and absf(giu.y - Stanza.PAVIMENTO) < 6.0 and absf(giu.x - g.global_position.x) < 30.0, str(giu))
	a.queue_free()
	g.position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(320)   # i chiodi finiscono e spariscono
	# Tiro mirato: il filo segue, si ferma; chi resta fermo è colpito forte, chi salta lo evita.
	for salta in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		a = _bersaglio_colpi("arciere", 180.0)
		a.mosse = a.mosse + ["mira"]
		await _fotogrammi(2)
		var vita1 := g.vita
		a.mossa = "mira"
		a.call("_cambia", Nemico.Stato.LANCIA)
		a.call("_inizia_mira", g)
		a.set_physics_process(true)
		var tempi := MosseNemici.tempi("arciere", "mira")
		var filo := false
		var fissata := false
		for i in 120:
			await _fotogrammi(1)
			filo = filo or is_instance_valid(a.get("_linea_mira"))
			fissata = fissata or a.mira_fissata
			if salta and a.mira_fissata and float(a.get("_t_stato")) >= float(tempi[1]) - 0.12 and g.is_on_floor():
				g.velocity.y = -330.0
			if a.stato != Nemico.Stato.LANCIA and i > 30:
				break
		for i in 40:
			await _fotogrammi(1)
		if salta:
			_verifica("arciere: chi salta quando il filo si ferma evita il dardo mirato", g.vita == vita1 and fissata,
					"vita %d -> %d" % [vita1, g.vita])
		else:
			_verifica("arciere: il tiro mirato si annuncia col filo, si ferma e colpisce forte chi resta fermo",
					filo and fissata and vita1 - g.vita == 2 and not is_instance_valid(a.get("_linea_mira")),
					"filo %s, fissata %s, danno %d" % [filo, fissata, vita1 - g.vita])
		a.queue_free()
		await _fotogrammi(20)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_difficile_ma_giusto() -> void:
	# Controllo da capo (#19): su tutta la scheda delle mosse, ogni colpo che fa danno si vede arrivare (preparazione di
	# almeno 0,18 s contando la posa caricata) e lascia il nemico scoperto dopo (almeno 0,12 s); i colpi forti (danno 2 o
	# più) si annunciano per almeno 0,35 s. Per i tiri lo scoperto conta dal lancio.
	const TIRI_MOSSE := ["piume", "chiodi", "sfera_cercante", "mira", "colonna", "dardo", "doppio", "sfera", "raffica"]
	var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mosse_nemici.json"))
	var ingiuste: Array = []
	var contate := 0
	for tipo: String in (dati as Dictionary):
		var scheda: Variant = dati[tipo]
		if not scheda is Dictionary or not (scheda as Dictionary).has("mosse"):
			continue
		for nome: String in scheda["mosse"]:
			var m: Dictionary = scheda["mosse"][nome]
			var t: Array = m.get("tempi", [])
			if t.size() < 3 or int(m.get("danno", 0)) <= 0:
				continue
			contate += 1
			var segnale := float(t[1]) + float(m.get("carica", 0.0)) + float(m.get("preparazione", 0.0)) + float(m.get("segue", 0.0))
			var scoperto := float(t[0]) - (float(t[1]) if nome in TIRI_MOSSE else float(t[2]))
			if segnale < 0.18 or scoperto < 0.12 or (int(m.get("danno", 0)) >= 2 and segnale < 0.35):
				ingiuste.append("%s/%s segnale %.2f scoperto %.2f" % [tipo, nome, segnale, scoperto])
	_verifica("difficile ma giusto: ogni colpo della scheda si vede arrivare e lascia scoperti (%d mosse)" % contate,
			contate >= 20 and ingiuste.is_empty(), str(ingiuste))
	# #17-#19: ogni mossa si sblocca per la via normale (veterano fino al livello 7 o ondate 1-4, senza capacità di nemesi).
	var irraggiungibili: Array = []
	var caso := RandomNumberGenerator.new()
	for tipo: String in ["scheletro", "bestione", "mago", "arciere", "saltatore"]:
		var mosse: Dictionary = MosseNemici.di(tipo).get("mosse", {})
		for nome: String in mosse:
			var vista := false
			for livello in range(0, 8):
				for ondata in range(1, 5):
					for semente in 6:
						caso.seed = semente
						if MosseNemici.attive(tipo, livello, ondata, [], caso).has(nome):
							vista = true
			if not vista:
				irraggiungibili.append("%s/%s" % [tipo, nome])
	_verifica("mosse: ognuna si sblocca in una partita normale (veterani fino al livello 7, ondate 1-4)", irraggiungibili.is_empty(),
			str(irraggiungibili))


func _prova_mosse_in_partita(g: Giocatore) -> void:
	# Issue #19: ogni mossa che un nemico sa fare deve comparire nel gioco vero, scelta dal suo cervello e non chiamata a
	# mano. Un nemico che conosce solo le mosse di base più quella da provare combatte chi gioca, che ogni 2,5 s si sposta
	# a una distanza a caso sullo stesso pavimento, a volte addosso attaccando (come chi gioca davvero); la mossa deve
	# partire entro 60 s.
	var caso := RandomNumberGenerator.new()
	caso.seed = 19
	var casse := {}   # i nemici spingono le casse: alla fine si rimettono dov'erano (le prove dopo le danno per ferme)
	for c: Node in get_tree().get_nodes_in_group("casse"):
		casse[c] = (c as Node2D).global_position
	var mai: Array = []
	var provate := 0
	for tipo: String in ["scheletro", "bestione", "mago", "arciere", "saltatore"]:
		var mosse: Dictionary = MosseNemici.di(tipo).get("mosse", {})
		var base: Array = []
		for nome: String in mosse:
			if bool((mosse[nome] as Dictionary).get("base", false)):
				base.append(nome)
		for nome: String in mosse:
			if base.has(nome):
				continue
			provate += 1
			await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
			var n := _bersaglio_colpi(tipo, 140.0)
			await _fotogrammi(2)
			n.mosse = base + [nome]
			n.stato = Nemico.Stato.INSEGUE
			n.set_physics_process(true)
			var conto := Rapporto.contatore("mossa_" + nome)
			var vista := false
			var stati := {}
			var addosso := false
			for f in 3600:
				g.vita = Giocatore.VITA_MASSIMA
				if is_instance_valid(n):
					stati[n.stato] = int(stati.get(n.stato, 0)) + 1
					n.vita = maxi(n.vita, 50)   # chi gioca attacca ma il nemico non deve morire prima di aver provato tutto
				if f % 150 == 149 and is_instance_valid(n):
					# Prova completa della 0.1.129: lo scheletro era salito su una cassa e da lassù aspettava (chi gioca è sotto
					# di lui) senza mai poter rotolare. La prova vuole la scelta del cervello sul pavimento: lo si rimette giù.
					if n.global_position.y < Stanza.PAVIMENTO - 8.0 and n.tipo not in Nemico.VOLANTI and n.is_on_floor():
						n.global_position = Vector2(clampf(g.global_position.x + (120.0 if g.global_position.x < 740.0 else -120.0), 380.0,
								1100.0), Stanza.PAVIMENTO)
					# Come chi gioca: a volte resta a distanza, a volte va addosso e attacca.
					addosso = caso.randf() < 0.5
					var lato := -1.0 if caso.randf() < 0.5 else 1.0
					var d := caso.randf_range(36.0, 50.0) if addosso else caso.randf_range(30.0, 230.0)
					var x := clampf(n.global_position.x + lato * d, 380.0, 1100.0)
					g.position = Vector2(x, Stanza.PAVIMENTO)
					g.velocity = Vector2.ZERO
					g.verso = 1 if n.global_position.x > x else -1
				if addosso and f % 30 == 0:
					Input.action_press("attacca")
				elif f % 30 == 2:
					Input.action_release("attacca")
				await _fotogrammi(1)
				if Rapporto.contatore("mossa_" + nome) > conto:
					vista = true
					break
				if not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO:
					break
			Input.action_release("attacca")
			if not vista:
				mai.append("%s:%s" % [tipo, nome])
				print("MOSSA MAI VISTA %s:%s stato=%s pos=%s chi gioca=%s mosse=%s stati=%s" % [tipo, nome, n.stato if is_instance_valid(n) else -1,
						n.global_position if is_instance_valid(n) else Vector2.ZERO, g.global_position, n.mosse if is_instance_valid(n) else [], stati])
			if is_instance_valid(n):
				n.queue_free()
			await _fotogrammi(10)
	for c: Node in casse:
		if is_instance_valid(c):
			(c as RigidBody2D).linear_velocity = Vector2.ZERO
			(c as Node2D).global_position = casse[c]
	await _fotogrammi(5)
	g.vita = Giocatore.VITA_MASSIMA
	_verifica("issue #19: ogni mossa dei nemici parte da sola nel gioco vero (scelta dal cervello, chi gioca si muove)",
			mai.is_empty() and provate >= 14, "mai viste: %s su %d" % [mai, provate])


func _prova_mosse_saltatore(g: Giocatore) -> void:
	# Saltatore, il Ghoul (0.1.65, ROADMAP riga 10e): artigliata, tana sotto terra, frenesia.
	var scheda := MosseNemici.di("saltatore")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["saltatore", "saltatore_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) <= float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 14
	var tutte := MosseNemici.attive("saltatore", 9, 4, ["pelle_dura"], caso)
	var base := MosseNemici.attive("saltatore", 0, 1, [], caso)
	_verifica("ghoul: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("ghoul: di base balzo e saltello; crescendo artigliata, tana e frenesia (tetto 2, la firma resta)",
			base.size() == 2 and tutte.has("frenesia") and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("saltatore", 2, 1, [], caso).has("artigliata")
			and MosseNemici.attive("saltatore", 3, 1, [], caso).has("tana"), "%s / %s" % [base, tutte])
	# Artigliata: da vicino due artigli di fila.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("saltatore", 26.0)
	s.mosse = s.mosse + ["artigliata"]
	await _fotogrammi(2)
	var vita0 := g.vita
	var secondi := Rapporto.contatore("secondi_artigli")
	s.set_physics_process(true)
	s.call("_inizia_attacco", false, false, false, "artigliata")
	var protezione_tolta := false
	for i in 60:
		await _fotogrammi(1)
		if g.vita < vita0 and not protezione_tolta:
			protezione_tolta = true
			g.set("_t_protetto", 0.0)   # dopo un colpo chi gioca è protetto 0,9 s: qui si prova che il secondo artiglio arriva
			g.position.x -= 10.0         # e che col suo passo avanti prende chi arretra
	_verifica("ghoul: l'artigliata colpisce due volte di fila da vicino (il secondo artiglio con un passo avanti)", vita0 - g.vita == 2 and Rapporto.contatore("secondi_artigli") == secondi + 1,
			"vita %d -> %d, secondi artigli %d" % [vita0, g.vita, Rapporto.contatore("secondi_artigli") - secondi])
	s.queue_free()
	await _fotogrammi(20)
	# Tana: sparisce sotto terra (intoccabile, senza corpo), la terra arriva sotto chi gioca, trema ed esce; chi si sposta si salva.
	for scappa in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		s = _bersaglio_colpi("saltatore", 150.0)
		s.mosse = s.mosse + ["tana"]
		await _fotogrammi(2)
		var vita1 := g.vita
		var x0 := s.global_position.x
		s.set_physics_process(true)
		s.call("_inizia_tana")
		var sotto := false
		var intoccabile := false
		var tumulo := false
		var avvicinato := 0.0
		var avvisato := false
		for i in 200:
			await _fotogrammi(1)
			if s.sotto_terra() and not sotto:
				sotto = true
				intoccabile = not s.subisci(1, g.global_position, 50.0, "mischia") and not s.solido() and not s.bersagliabile()
			tumulo = tumulo or is_instance_valid(s.get("_tumulo"))
			if s.sotto_terra():
				avvicinato = maxf(avvicinato, x0 - s.global_position.x)
			if s.tana_punto != Vector2.INF and not avvisato:
				avvisato = true
				if scappa:
					g.position.x -= 70.0
			if avvisato and s.tana_punto == Vector2.INF:
				break
		for i in 20:
			await _fotogrammi(1)
		if scappa:
			_verifica("ghoul: chi si sposta quando la terra trema non è colpito dalla tana", g.vita == vita1 and avvisato, "vita %d -> %d" % [vita1, g.vita])
		else:
			_verifica("ghoul: la tana lo porta sotto terra (intoccabile), la terra arriva sotto chi gioca, trema ed esce mordendo",
					sotto and intoccabile and tumulo and avvicinato > 100.0 and avvisato and vita1 - g.vita == 2 and s.sprite.visible,
					"sotto %s, intoccabile %s, terra %s, avvicinato %.0f px, avviso %s, danno %d" % [sotto, intoccabile, tumulo, avvicinato, avvisato, vita1 - g.vita])
		s.queue_free()
		await _fotogrammi(20)
	# Frenesia: ulula (segnale), poi tre balzi di fila.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	s = _bersaglio_colpi("saltatore", 110.0)
	s.mosse = s.mosse + ["frenesia"]
	await _fotogrammi(2)
	var balzi := Rapporto.contatore("balzi_saltatore")
	s.set_physics_process(true)
	s.call("_inizia_frenesia")
	var ululato := false
	for i in 240:
		await _fotogrammi(1)
		ululato = ululato or s.sprite.animazione == "ulula"
		if s.mossa != "frenesia" and i > 40:
			break
	_verifica("ghoul: la frenesia comincia con l'ululato e fa tre balzi di fila", ululato and Rapporto.contatore("balzi_saltatore") - balzi == 3,
			"ululato %s, balzi %d" % [ululato, Rapporto.contatore("balzi_saltatore") - balzi])
	s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_colpi() -> void:
	# Colpi che si sentono (0.1.43): colpo caricato, parata a tempo, deviazione, stordimento, esecuzione, barcollare.
	var memoria := Memoria.stato()
	var aspetto := Equipaggiamento.stato()
	var regia_prima: Variant = Impostazioni.leggi("gioco/regia")
	Impostazioni.scrivi("gioco/regia", true)
	# I danni si contano da uno stato neutro: forza, abilità, migliorie e maestria salvate sul computer li cambiavano
	# (prova che falliva girando da sola). Alla fine si rimette tutto com'era.
	var crescita_prima := Crescita.stato()
	Crescita.ripristina_stato({}, false)
	Memoria.battuti_per_tipo = {}
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		n.remove_from_group("nemici")
		n.queue_free()   # nessuno in mezzo: un nemico alla volta
	Equipaggiamento.indossa("arma", "spada_viandante")
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var spada: Array = Armi.colpi("spada", "mano_vuota")
	# 1. Un tocco di Attacca: il colpo di sempre, con gli stessi tempi, e nessuna carica.
	var attacchi := Rapporto.contatore("attacchi")
	Input.action_press("attacca")
	var in_attacco := 0
	var carica_vista := false
	for i in 60:
		await _fotogrammi(1)
		if i == 1:
			Input.action_release("attacca")
		if g.stato == Giocatore.Stato.ATTACCO:
			in_attacco += 1
		carica_vista = carica_vista or g.stato == Giocatore.Stato.CARICA
		if i > 3 and g.stato == Giocatore.Stato.NORMALE:
			break
	_verifica("colpi: un tocco di Attacca = colpo normale con gli stessi tempi, niente carica",
			not carica_vista and absf(in_attacco / 60.0 - float(spada[0]["t"])) <= 2.0 / 60.0 and Rapporto.contatore("attacchi") == attacchi + 1,
			"%d fotogrammi (%.2f s attesi)" % [in_attacco, float(spada[0]["t"])])
	await _fotogrammi(20)
	# 2. Tenendo premuto: CARICA, la carica sale fino a 1 nel tempo della spada, la luce cresce; lasciando parte il colpo pesante.
	var piene := Rapporto.contatore("cariche_piene")
	var caricati := Rapporto.contatore("colpi_caricati")
	var ritmi_piena := int(Controlli.ritmi_chiesti.get("carica_piena", 0))
	Input.action_press("attacca")
	var fotogramma_carica := -1
	var fotogramma_piena := -1
	var luce_inizio := 0.0
	var luce_piena := 0.0
	for i in 90:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA and fotogramma_carica < 0:
			fotogramma_carica = i
		if fotogramma_carica >= 0 and i == fotogramma_carica + 1 and is_instance_valid(g.get("_luce_carica")):
			luce_inizio = (g.get("_luce_carica") as PointLight2D).energy
		if g.carica_colpo() >= 1.0 and fotogramma_piena < 0:
			fotogramma_piena = i
			await _fotogrammi(1)
			if is_instance_valid(g.get("_luce_carica")):
				luce_piena = (g.get("_luce_carica") as PointLight2D).energy
			break
	var tempo_piena := (fotogramma_piena + 1) / 60.0
	_verifica("colpi: tenendo premuto si carica e la carica è piena nel tempo della spada, con la luce che cresce",
			fotogramma_carica > 0 and absf(tempo_piena - Armi.tempo_carica("spada")) <= 3.0 / 60.0 and luce_piena > luce_inizio
			and Rapporto.contatore("cariche_piene") == piene + 1 and int(Controlli.ritmi_chiesti.get("carica_piena", 0)) == ritmi_piena + 1,
			"in carica dal fotogramma %d, piena a %.2f s, luce %.2f -> %.2f" % [fotogramma_carica, tempo_piena, luce_inizio, luce_piena])
	var bersaglio := _bersaglio_colpi("scheletro", 32.0)
	var vita_bersaglio := bersaglio.vita
	await _fotogrammi(2)
	Input.action_release("attacca")
	await _fotogrammi(2)
	var pesante := g.colpo_attuale()
	var luce_spenta := not is_instance_valid(g.get("_luce_carica"))
	await _fotogrammi(20)
	_verifica("colpi: il colpo pesante rompe, fa un danno in più e stordisce; la luce si spegne",
			bool(pesante.get("caricato", false)) and bool(pesante.get("rompe", false)) and int(pesante.get("d", 0)) == int(spada[-1]["d"]) + 1
			and Rapporto.contatore("colpi_caricati") == caricati + 1 and luce_spenta
			and bersaglio.vita == vita_bersaglio - int(spada[-1]["d"]) - 1 and bersaglio.stordito(),
			"colpo %s, vita %d -> %d" % [str(pesante), vita_bersaglio, bersaglio.vita])
	bersaglio.queue_free()
	await _fotogrammi(30)
	# Lasciando sotto il 60% non parte niente.
	Input.action_press("attacca")
	for i in 60:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA:
			break
	g.set("_t_carica_colpo", 0.05)
	attacchi = Rapporto.contatore("attacchi")
	caricati = Rapporto.contatore("colpi_caricati")
	Input.action_release("attacca")
	await _fotogrammi(3)
	_verifica("colpi: lasciando la carica sotto il 60% non parte nessun colpo", g.stato == Giocatore.Stato.NORMALE
			and Rapporto.contatore("attacchi") == attacchi and Rapporto.contatore("colpi_caricati") == caricati
			and not is_instance_valid(g.get("_luce_carica")), Giocatore.Stato.keys()[g.stato])
	await _fotogrammi(20)
	# 3. Un colpo caricato rompe la parata di uno scheletro e lo lascia stordito, con le stelle.
	Input.action_press("attacca")
	for i in 90:
		await _fotogrammi(1)
		if g.carica_colpo() >= 1.0:
			break
	var parante := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	parante.set("_t_parata", 0.4)
	var rotte := Rapporto.contatore("guardie_rotte")
	Input.action_release("attacca")
	await _fotogrammi(20)
	var stelle := parante.get("_stelle") as Stordimento
	_verifica("colpi: il colpo caricato rompe la parata e lascia stordito (stelle visibili)",
			Rapporto.contatore("guardie_rotte") == rotte + 1 and parante.stordito() and stelle != null and stelle.visible
			and stelle.position.y < -36.0 and stelle.position.y > -56.0,
			"stordito %s, stelle %s" % [parante.stordito(), str(stelle.position) if stelle != null else "-"])
	parante.queue_free()
	await _fotogrammi(30)
	# 4. Colpiti mentre si carica: la carica si annulla.
	Input.action_press("attacca")
	for i in 60:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA:
			break
	g.set("_t_protetto", 0.0)
	g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 100.0)
	await _fotogrammi(2)
	_verifica("colpi: colpiti in carica la carica si annulla e la luce sparisce", g.stato == Giocatore.Stato.COLPITO
			and not is_instance_valid(g.get("_luce_carica")) and g.carica_colpo() == 0.0, Giocatore.Stato.keys()[g.stato])
	Input.action_release("attacca")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(70)
	# 5. Parata a tempo con lo scudo: guardia aperta per 1,6 s. In ritardo: parata normale, nessuno stordito.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	var perfette := Rapporto.contatore("parate_perfette")
	var assalitore := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(1)
	g.call("_inizia_parata")
	var passato := g.subisci(1, assalitore.global_position + Vector2(0, -20), 100.0, assalitore)
	var subito_stordito := assalitore.stordito()
	var libero := g.stato == Giocatore.Stato.NORMALE   # guardia aperta: si può colpire subito
	g.global_position.x -= 120.0   # lontano: finito lo stordimento non deve trovarlo addosso
	assalitore.set_physics_process(true)
	await _fotogrammi(84)
	var ancora := assalitore.stordito()
	await _fotogrammi(18)
	var finito := not assalitore.stordito()
	_verifica("colpi: parata perfetta = nemico stordito per circa 1,6 s, e chi gioca è subito libero di colpire", not passato
			and subito_stordito and libero and ancora and finito and Rapporto.contatore("parate_perfette") == perfette + 1,
			"subito %s, a 1,4 s %s, a 1,7 s finito %s" % [subito_stordito, ancora, finito])
	assalitore.queue_free()
	await _fotogrammi(30)
	var tardivo := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(1)
	g.call("_inizia_parata")
	g.set("_t_stato", 0.2)
	var passato_tardi := g.subisci(1, tardivo.global_position + Vector2(0, -20), 100.0, tardivo)
	_verifica("colpi: parata in ritardo = parata normale, chi colpisce barcolla ma non è stordito", not passato_tardi
			and not tardivo.stordito() and tardivo.stato == Nemico.Stato.COLPITO and Rapporto.contatore("parate_perfette") == perfette + 1)
	g.call("_inizia_parata")
	g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 150.0, null)   # una sfera parata a tempo
	_verifica("colpi: una sfera parata a tempo non stordisce nessuno", Rapporto.contatore("parate_perfette") == perfette + 2
			and not tardivo.stordito())
	tardivo.queue_free()
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _fotogrammi(40)
	# 6. Deviazione: il colpo arriva mentre il suo sta per partire: niente danno a chi gioca, nemico stordito.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	var deviazioni := Rapporto.contatore("deviazioni")
	var duellante := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	var tempi := duellante.tempi_attacco()
	duellante.stato = Nemico.Stato.ATTACCO
	duellante.set("_t_stato", float(tempi[1]) - 0.14)
	duellante.set("_colpo_dato", false)
	var vita_duellante := duellante.vita
	duellante.set_physics_process(true)
	await _tocca("attacca")
	await _fotogrammi(16)
	_verifica("colpi: deviazione = il suo colpo non arriva, il nemico è stordito, il tuo colpo fa danno",
			Rapporto.contatore("deviazioni") == deviazioni + 1 and g.vita == Giocatore.VITA_MASSIMA and duellante.stordito()
			and duellante.vita == vita_duellante - 1, "vita %d, stordito %s, deviazioni +%d" % [g.vita, duellante.stordito(),
			Rapporto.contatore("deviazioni") - deviazioni])
	duellante.queue_free()
	await _fotogrammi(30)
	var presto := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	presto.stato = Nemico.Stato.ATTACCO
	presto.set("_t_stato", 0.05)
	presto.set("_colpo_dato", false)
	var imminente_presto := presto.colpo_imminente()
	await _tocca("attacca")
	await _fotogrammi(16)
	_verifica("colpi: fuori dalla finestra niente deviazione", not imminente_presto and Rapporto.contatore("deviazioni") == deviazioni + 1
			and not presto.stordito())
	presto.queue_free()
	await _fotogrammi(30)
	# 7. Esecuzione: stordito e allo stremo muore sul colpo; sopra la soglia +1 danno; non stordito colpo normale.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	var condannato := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	condannato.vita = condannato.soglia_esecuzione()
	condannato.apri_guardia(5.0)
	g.vita = Giocatore.VITA_MASSIMA - 1
	var esecuzioni := Rapporto.contatore("esecuzioni")
	var primi_piani := Rapporto.contatore("regia_primi_piani")
	var ceneri_prima := stanza.get_children().filter(func(c: Node) -> bool:
			return c is CPUParticles2D and (c as CPUParticles2D).emission_shape == CPUParticles2D.EMISSION_SHAPE_RECTANGLE).size()
	var rosse: bool = int(condannato.get("_stelle_come")) == 2
	await _tocca("attacca")
	await _fotogrammi(10)
	var ceneri := stanza.get_children().filter(func(c: Node) -> bool:
			return c is CPUParticles2D and (c as CPUParticles2D).emission_shape == CPUParticles2D.EMISSION_SHAPE_RECTANGLE).size()
	_verifica("colpi: esecuzione = muore sul colpo, cenere, primo piano, +1 vita a chi gioca", condannato.stato == Nemico.Stato.MORTO
			and Rapporto.contatore("esecuzioni") == esecuzioni + 1 and g.vita == Giocatore.VITA_MASSIMA and ceneri > ceneri_prima
			and Rapporto.contatore("regia_primi_piani") == primi_piani + 1 and rosse and condannato.soglia_esecuzione() == 2
			and g.intoccabile() and float(g.get("_t_protetto")) <= 0.0,
			"stato %s, vita %d, ceneri %d -> %d, stelle rosse %s" % [Nemico.Stato.keys()[condannato.stato], g.vita, ceneri_prima, ceneri, rosse])
	await _fotogrammi(30)
	var robusto := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	robusto.apri_guardia(5.0)
	var su_storditi := Rapporto.contatore("colpi_su_storditi")
	await _tocca("attacca")
	await _fotogrammi(10)
	_verifica("colpi: stordito sopra la soglia = un danno in più, non muore, resta stordito con le stelle rosse",
			robusto.vita == 4 - 2 and robusto.stato != Nemico.Stato.MORTO and robusto.stordito() and Rapporto.contatore("colpi_su_storditi") == su_storditi + 1
			and int(robusto.get("_stelle_come")) == 2 and Rapporto.contatore("esecuzioni") == esecuzioni + 1, "vita %d" % robusto.vita)
	robusto.queue_free()
	await _fotogrammi(30)
	var sveglio := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	sveglio.vita = sveglio.soglia_esecuzione()
	await _tocca("attacca")
	await _fotogrammi(10)
	_verifica("colpi: non stordito sotto la soglia = colpo normale", sveglio.vita == 1 and sveglio.stato != Nemico.Stato.MORTO
			and Rapporto.contatore("esecuzioni") == esecuzioni + 1)
	sveglio.queue_free()
	await _fotogrammi(30)
	# 8. Barcollare secondo l'arma: pugnale, spada, spadone.
	var esiti := {}
	for famiglia: String in ["pugnale", "spada", "spadone"]:
		var colpito := _bersaglio_colpi("scheletro", -60.0)   # fra i barili (432, 461) e chi gioca, lontano dalla cassa (770)
		await _fotogrammi(2)
		colpito.vita = 99
		var x0 := colpito.global_position.x
		colpito.subisci(1, colpito.global_position + Vector2(30.0, -20.0), 150.0, "mischia", {"famiglia": famiglia})
		colpito.set_physics_process(true)
		var fotogrammi := 0
		for i in 60:
			if colpito.stato != Nemico.Stato.COLPITO:
				break
			await _fotogrammi(1)
			fotogrammi += 1
		esiti[famiglia] = [fotogrammi / 60.0, absf(colpito.global_position.x - x0)]
		colpito.queue_free()
		await _fotogrammi(4)
	_verifica("colpi: si barcolla 0,18 / 0,3 / 0,5 s con pugnale, spada, spadone, e il pesante sposta di più",
			absf(float(esiti["pugnale"][0]) - 0.18) <= 0.04 and absf(float(esiti["spada"][0]) - 0.3) <= 0.04
			and absf(float(esiti["spadone"][0]) - 0.5) <= 0.04 and float(esiti["spadone"][1]) > float(esiti["spada"][1])
			and float(esiti["spada"][1]) > float(esiti["pugnale"][1]), str(esiti))
	# 9. Il pipistrello non si stordisce; il bestione stordito si ferisce anche da davanti.
	var pipistrello := _bersaglio_colpi("pipistrello", 60.0)
	await _fotogrammi(1)
	pipistrello.apri_guardia(1.6)
	_verifica("colpi: il pipistrello non si stordisce", not pipistrello.stordito() and float(pipistrello.get("_t_stordito")) == 0.0)
	pipistrello.queue_free()
	var bestione := _bersaglio_colpi("bestione", 60.0)
	await _fotogrammi(1)
	var davanti := bestione.global_position + Vector2(-30.0, -20.0)
	var parato := not bestione.subisci(1, davanti, 100.0, "mischia", {"famiglia": "spada"})
	bestione.apri_guardia(2.0)
	var vita_b := bestione.vita
	var ferito := bestione.subisci(1, davanti, 100.0, "mischia", {"famiglia": "spada"})
	_verifica("colpi: il bestione para da davanti, ma stordito si ferisce (con un danno in più)", parato and bestione.esposto() and ferito
			and bestione.vita == vita_b - 2, "vita %d -> %d" % [vita_b, bestione.vita])
	bestione.queue_free()
	await _fotogrammi(10)
	# 9 bis. Uno stordito resta dov'è anche accanto a una cassa o a un forziere (prima scivolava via di lato con le
	# stelle in testa, e il colpo caricato non lo raggiungeva).
	var fermo := _bersaglio_colpi("scheletro", 120.0)
	var mobile := RigidBody2D.new()   # una cassa finta, senza forma: conta solo il posto
	mobile.freeze = true
	mobile.position = fermo.position + Vector2(6.0, 0.0)
	mobile.add_to_group("casse")
	_principale.stanza.add_child(mobile)
	fermo.set_physics_process(true)
	await _fotogrammi(3)
	fermo.apri_guardia(2.0)
	var x_fermo := fermo.global_position.x
	await _fotogrammi(45)
	_verifica("colpi: un nemico stordito non scivola via da casse e forzieri", fermo.stordito()
			and absf(fermo.global_position.x - x_fermo) < 1.0, "spostato di %.1f px" % absf(fermo.global_position.x - x_fermo))
	fermo.queue_free()
	mobile.queue_free()
	await _fotogrammi(4)
	# 10. Stato pulito.
	Equipaggiamento.ripristina_stato(aspetto)
	Impostazioni.scrivi("gioco/regia", regia_prima)
	Memoria.ripristina_stato(memoria)
	Crescita.ripristina_stato(crescita_prima)
	_rilascia_tutto()
	_verifica("colpi: tutto rimesso com'era (aspetto, memoria, velocità del gioco)", Equipaggiamento.stato() == aspetto
			and Memoria.stato() == memoria and is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(Effetti.fattore_regia, 1.0))
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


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


func _secondi_sul_posto_lento(n: Nemico, fotogrammi: int) -> float:
	# Come la partita del bot: cammina ma in un secondo non si è spostato di 3 px (anche girandosi avanti e indietro).
	var storia: Array = []
	var di_fila := 0
	var massimo := 0
	for i in fotogrammi:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			break
		storia.append(n.global_position.x)
		if storia.size() > 60:
			storia.pop_front()
		var cammina := n.sprite.animazione == "cammina" and absf(n.velocity.x) > 5.0
		if cammina and storia.size() == 60 and absf(float(storia[0]) - n.global_position.x) < 3.0:
			di_fila += 1
			massimo = maxi(massimo, di_fila)
		else:
			di_fila = 0
	return massimo / 60.0


func _secondi_sul_posto(n: Nemico, fotogrammi: int) -> float:
	# Quanto tempo, al massimo di fila, il nemico ha l'animazione di camminata senza spostarsi.
	var di_fila := 0
	var massimo := 0
	var prima := n.global_position
	for i in fotogrammi:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			break
		var cammina := n.sprite.animazione == "cammina" and absf(n.velocity.x) > 5.0
		if cammina and n.global_position.distance_to(prima) < 0.2:
			di_fila += 1
			massimo = maxi(massimo, di_fila)
		else:
			di_fila = 0
		prima = n.global_position
	return massimo / 60.0


func _prova_sul_posto(stanza: Stanza) -> void:
	var tutti: Array = get_tree().get_nodes_in_group("nemici")
	for n: Nemico in tutti:
		n.tregua(true)
	var g := _g()
	g.global_position = Vector2(700, Stanza.PAVIMENTO)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	# Saltatore attaccato a chi gioca con la tattica "zig": prima ci camminava contro all'infinito.
	var saltatore: Nemico = null
	var scheletri: Array = []
	for n: Nemico in tutti:
		if n.tipo == "saltatore" and saltatore == null:
			saltatore = n
		if n.tipo == "scheletro" and n.global_position.y < 500.0:
			scheletri.append(n)
	saltatore.tregua(false)
	saltatore.global_position = Vector2(724, Stanza.PAVIMENTO)
	saltatore.velocity = Vector2.ZERO
	saltatore.tattica = "zig"
	saltatore._t_tattica = 0.0
	var fermo_saltatore := await _secondi_sul_posto(saltatore, 180)
	_verifica("da giocatore: il saltatore vicino non cammina sul posto", fermo_saltatore < 0.5, "%.2f s" % fermo_saltatore)
	saltatore.tregua(true)
	saltatore.global_position = Vector2(2048, 312)
	# Due scheletri in fila: quello dietro non spinge sul posto quello davanti.
	if scheletri.size() >= 2:
		var davanti: Nemico = scheletri[0]
		var dietro: Nemico = scheletri[1]
		davanti.tregua(false)
		dietro.tregua(false)
		davanti.global_position = Vector2(740, Stanza.PAVIMENTO)
		davanti.set_physics_process(false)   # fermo, col suo corpo
		dietro.global_position = Vector2(800, Stanza.PAVIMENTO)
		dietro.dorme = false
		dietro.stato = Nemico.Stato.INSEGUE
		dietro.tattica = "finta"
		var fermo_dietro := await _secondi_sul_posto(dietro, 180)
		_verifica("da giocatore: un nemico dietro un compagno non cammina sul posto", fermo_dietro < 0.5,
				"%.2f s" % fermo_dietro)
		davanti.set_physics_process(true)
	# Ronda chiusa in pochi pixel (prova completa della 0.1.58, issue #12): saltatore fra il bordo della balconata e il
	# mago fermo. Prima si girava avanti e indietro camminando sul posto per 1,5 s e più.
	var mago_b: Nemico = null
	for n: Nemico in tutti:
		if n.tipo == "mago" and mago_b == null:
			mago_b = n
	if mago_b != null:
		g.global_position = Vector2(2700, Stanza.PAVIMENTO)
		mago_b.global_position = Vector2(623, 290)
		mago_b.set_physics_process(false)
		saltatore.tregua(false)
		saltatore.global_position = Vector2(594, 290)
		saltatore.velocity = Vector2.ZERO
		saltatore.dorme = false
		saltatore.stato = Nemico.Stato.PATTUGLIA
		var fermo_ronda := await _secondi_sul_posto_lento(saltatore, 300)
		_verifica("da giocatore: una ronda chiusa fra un bordo e un compagno non cammina sul posto", fermo_ronda < 1.0,
				"%.2f s, stato %s" % [fermo_ronda, Nemico.Stato.keys()[saltatore.stato]])
		mago_b.set_physics_process(true)
		saltatore.tregua(true)
	# Contro una cassa o un compagno non trema: niente camminata/fermo alternati a ogni fotogramma.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var cassa: RigidBody2D = null
	for c: Node in get_tree().get_nodes_in_group("casse"):
		if (c as Node2D).global_position.y > 400.0 and (c as Node2D).global_position.x < 1200.0:
			cassa = c
	var sch: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "scheletro" and sch == null:
			sch = n
	_g().global_position = Vector2(cassa.global_position.x + 60.0, Stanza.PAVIMENTO)
	sch.tregua(false)
	sch.dorme = false
	sch.stato = Nemico.Stato.INSEGUE
	sch.tattica = "diretto"
	sch.global_position = Vector2(cassa.global_position.x - 60.0, Stanza.PAVIMENTO)
	var cambi := 0
	var prima_anim := sch.sprite.animazione
	var prima_giro := sch.sprite.flip_h
	for i in 180:
		await _fotogrammi(1)
		if not is_instance_valid(sch):
			break
		var a := sch.sprite.animazione
		if (a == "cammina" and prima_anim == "fermo") or (a == "fermo" and prima_anim == "cammina") or sch.sprite.flip_h != prima_giro:
			cambi += 1
		prima_anim = a
		prima_giro = sch.sprite.flip_h
	_verifica("da giocatore: contro una cassa il nemico non trema", cambi <= 6, "%d cambi in 3 s" % cambi)
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


func _prova_compenetrazioni() -> void:
	# Personaggio, nemici e barili non si attraversano; il rotolo sì; l'arma si disegna sopra al corpo.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	var scheletro: Nemico = null
	var altri: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.tipo == "scheletro" and nemico.stato != Nemico.Stato.DORME and scheletro == null and nemico.global_position.y < 500:
			scheletro = nemico
		else:
			altri.append(nemico)
	for n: Nemico in altri:
		n.tregua(true)
	scheletro.global_position = Vector2(900, Stanza.PAVIMENTO)
	scheletro.set_physics_process(false)   # fermo, ma col suo corpo
	await _sposta(Vector2(880, Stanza.PAVIMENTO), 1)
	var g := _g()
	Input.action_press("destra")
	await _fotogrammi(40)
	Input.action_release("destra")
	var distanza := absf(scheletro.global_position.x - g.global_position.x)
	_verifica("compenetrazioni: il personaggio non entra nel nemico", distanza >= Giocatore.SPAZIO + scheletro.mezza_larghezza() - 1.5, "distanza %.1f" % distanza)
	await _scatta("contro_il_nemico")
	await _sposta(Vector2(scheletro.global_position.x - 40.0, Stanza.PAVIMENTO), 1)
	await _tocca("rotola")
	await _fotogrammi(40)
	_verifica("compenetrazioni: col rotolo gli si passa attraverso", _g().global_position.x > scheletro.global_position.x + 10.0,
			"%.0f contro %.0f" % [_g().global_position.x, scheletro.global_position.x])
	# Due nemici nello stesso punto si separano.
	var secondo := altri.filter(func(n: Nemico) -> bool: return n.tipo == "scheletro")[0] as Nemico
	secondo.tregua(false)
	secondo.stato = Nemico.Stato.FERMO
	secondo.set_physics_process(true)
	scheletro.set_physics_process(true)
	await _sposta(Vector2(1040, Stanza.PAVIMENTO), 1)   # dalla parte senza barili (inseguendo lo sfonderebbe)
	secondo.global_position = scheletro.global_position + Vector2(2, 0)
	await _fotogrammi(20)
	var fra_loro := absf(secondo.global_position.x - scheletro.global_position.x)
	_verifica("compenetrazioni: due nemici non stanno uno dentro l'altro", fra_loro >= scheletro.mezza_larghezza() * 2.0 - 2.0, "%.1f" % fra_loro)
	secondo.tregua(true)
	scheletro.set_physics_process(false)
	# Barile solido: non si attraversa; un nemico che ci finisce contro lo sfonda.
	# Il barile a terra più vicino a 812 ancora intero (inseguendo, uno scheletro può averlo già sfondato).
	var barile: Rompibile = null
	for b: Node in get_tree().get_nodes_in_group("rompibili"):
		var r := b as Rompibile
		if r.vita > 0 and absf(r.global_position.y - Stanza.PAVIMENTO) < 2.0 and r.global_position.x < 1200.0 \
				and (barile == null or absf(r.global_position.x - 812.0) < absf(barile.global_position.x - 812.0)):
			barile = r
	var bx := barile.global_position.x
	scheletro.set_physics_process(false)   # intanto lo scheletro non si muove (lo sfonderebbe lui)
	scheletro.global_position = Vector2(bx + 120.0, Stanza.PAVIMENTO)
	await _sposta(Vector2(bx - 30.0, Stanza.PAVIMENTO), 1)
	Input.action_press("destra")
	await _fotogrammi(40)
	Input.action_release("destra")
	_verifica("compenetrazioni: il barile non si attraversa", is_instance_valid(barile) and _g().global_position.x < barile.global_position.x - 12.0,
			"%.0f" % _g().global_position.x)
	await _sposta(Vector2(bx - 70.0, Stanza.PAVIMENTO), 1)
	scheletro.global_position = Vector2(bx + 30.0, Stanza.PAVIMENTO)
	scheletro.stato = Nemico.Stato.INSEGUE
	scheletro.set_physics_process(true)
	for i in 240:
		await _fotogrammi(1)
		if not is_instance_valid(barile) or barile.vita <= 0:
			break
	_verifica("compenetrazioni: il nemico sfonda il barile sulla sua strada", not is_instance_valid(barile) or barile.vita <= 0)
	# L'arma in mano si disegna sopra al corpo (anche nelle normali).
	var figura := _g().sprite as FiguraViva
	var pezzi: Dictionary = figura.get("_pezzi")
	var arma_ok := false
	for nome: String in pezzi:
		if figura.pezzo_sopra(nome):
			var coppia: Array = pezzi[nome]
			arma_ok = (coppia[0] as MeshInstance3D).get_surface_override_material(0).render_priority == FiguraViva.PRIORITA_SOPRA \
					and (coppia[1] as MeshInstance3D).get_surface_override_material(0).render_priority == FiguraViva.PRIORITA_SOPRA
			break
	_verifica("compenetrazioni: l'arma si disegna sopra a testa e busto", arma_ok and not figura.pezzo_sopra("Viandante__Giubba"))
	_principale.ricomincia_stanza()
	await _fotogrammi(30)


func _prova_dispositivo() -> void:
	# Riconoscimento del dispositivo: livello consigliato, nome del processore, dati del plugin, energia.
	var d := Dispositivo
	_verifica("dispositivo: poca memoria = qualità bassa", d.consiglia_da({"ram_mb": 2048, "core": 8})[0] == "bassa"
			and d.consiglia_da({"poca_memoria": true, "ram_mb": 8000, "core": 8})[0] == "bassa")
	_verifica("dispositivo: grafica potente e memoria = alta", d.consiglia_da({"gpu": "Adreno (TM) 740", "ram_mb": 12000, "core": 8})[0] == "alta"
			and d.consiglia_da({"gpu": "Mali-G57", "ram_mb": 6000, "core": 8, "classe_prestazioni": 33})[0] == "alta")
	_verifica("dispositivo: fascia media = media", d.consiglia_da({"gpu": "Mali-G57", "ram_mb": 4000, "core": 8})[0] == "media")
	_verifica("dispositivo: nome commerciale del processore", d.nome_processore({"soc_modello": "SM8550", "soc_produttore": "QTI"}) == "Snapdragon 8 Gen 2 (SM8550)"
			and d.nome_processore({"soc_modello": "MT6985", "soc_produttore": "Mediatek"}) == "Mediatek MT6985",
			d.nome_processore({"soc_modello": "SM8550", "soc_produttore": "QTI"}))
	# Dati come li darebbe il plugin sulla Odin.
	var salvate: Dictionary = d.info.duplicate(true)
	var prima := [d.livello_consigliato, d.motivo_consiglio]
	d.call("_unisci_info", JSON.stringify({"produttore": "AYN", "modello": "Odin2 Portal", "android": "13", "sdk": 33,
			"soc_modello": "SM8550", "soc_produttore": "QTI", "core": 8, "ram_mb": 7680, "ram_libera_mb": 3100,
			"classe_prestazioni": 0, "spazio_libero_mb": 90000, "spazio_totale_mb": 120000, "giroscopio": true,
			"vibrazione": true, "vibrazione_dosabile": true, "frequenza_max_mhz": 3187}))
	_verifica("dispositivo: i dati del plugin riempiono memoria e processore", int(d.info["ram_mb"]) == 7680
			and String(d.info["processore"]).begins_with("Snapdragon 8 Gen 2") and d.info["modello"] == "Ayn Odin2 Portal"
			and d.info["versione_sistema"] == "Android 13", str(d.info))
	_principale.menu.call("_testi_informativi")
	var testo: String = _principale.menu.testo_info("dispositivo")
	_verifica("dispositivo: il menu dice cosa ha riconosciuto", testo.contains("Snapdragon 8 Gen 2") and testo.contains("7.5 GB")
			and testo.contains("3.19 GHz") and testo.contains("giroscopio"), testo)
	# Risparmio energetico: in automatico un livello in meno e 30 FPS; la modalità "prestazioni" vince.
	Impostazioni.scrivi("grafica/qualita", "auto")
	Impostazioni.scrivi("grafica/limite_fps", 0)
	d.livello_consigliato = "alta"
	d.aggiorna_energia(0, 1)
	d.applica()
	var normale := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(1, 1)
	var risparmio := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(1, 2)
	var prestazioni := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(0, 3)
	var batteria := [d.livello, d.fps_obiettivo]
	_verifica("dispositivo: risparmio energetico = un livello in meno e 30 FPS", normale == ["alta", 60] and risparmio == ["media", 30]
			and prestazioni == ["alta", 60] and batteria == ["media", 30], "%s %s %s %s" % [normale, risparmio, prestazioni, batteria])
	d.aggiorna_energia(-1, 0)
	d.info = salvate
	d.applica()
	d.livello_consigliato = prima[0]
	d.motivo_consiglio = prima[1]
	Impostazioni.ripristina()


func _prova_bottino() -> void:
	# Bottino secondo l'arma, pozioni che si sommano, forzieri a caso, mimic.
	var caso := RandomNumberGenerator.new()
	caso.seed = 99
	var deboli := 0
	for i in 200:
		deboli += Bottino.per_nemico("scheletro", 0, false, "magia", caso).size()
	_verifica("bottino: i nemici deboli non lasciano niente", deboli == 0 and not Bottino.forte("arciere", 1, false)
			and Bottino.forte("mago", 0, false) and Bottino.forte("scheletro", 2, false) and Bottino.forte("scheletro", 0, true))
	var conta := {}
	for arma: String in ["magia", "dardi", "frecce", "mischia"]:
		var c := {"mana": 0, "dardi": 0, "frecce": 0, "salute": 0, "stamina": 0, "velocita": 0}
		for i in 300:
			for v: Dictionary in Bottino.per_nemico("mago", 0, false, arma, caso):
				var chiave: String = v["tipo"] if v["cosa"] == "pozione" else v["cosa"]
				c[chiave] = int(c[chiave]) + 1
		conta[arma] = c
	_verifica("bottino: battuto con la magia lascia pozioni di mana", int(conta["magia"]["mana"]) > 180 and int(conta["magia"]["dardi"]) == 0,
			str(conta["magia"]))
	_verifica("bottino: con la balestra dardi, con l'arco frecce", int(conta["dardi"]["dardi"]) > 180 and int(conta["frecce"]["frecce"]) > 180
			and int(conta["dardi"]["frecce"]) == 0 and int(conta["frecce"]["mana"]) == 0, "%s %s" % [conta["dardi"], conta["frecce"]])
	_verifica("bottino: sempre possibili salute e stamina, più di rado velocità", int(conta["mischia"]["mana"]) == 0
			and int(conta["mischia"]["salute"]) > int(conta["mischia"]["velocita"]) and int(conta["mischia"]["stamina"]) > 30
			and int(conta["mischia"]["velocita"]) > 10, str(conta["mischia"]))
	var mimic_ok := true
	for i in 100:
		var l := Bottino.per_nemico("mimic", 0, false, "mischia", caso)
		if l.filter(func(v: Dictionary) -> bool: return v["cosa"] == "pozione" and v["taglia"] != "piccola").size() < 2:
			mimic_ok = false
	_verifica("bottino: il mimic lascia sempre almeno due pozioni medie o grandi", mimic_ok)
	var taglie := {"piccola": 0, "media": 0, "grande": 0}
	for i in 600:
		taglie[Bottino.taglia_a_caso(0, caso)] += 1
	_verifica("bottino: pozioni piccole, medie e grandi (le grandi rare)", int(taglie["piccola"]) > int(taglie["media"])
			and int(taglie["media"]) > int(taglie["grande"]) and int(taglie["grande"]) > 0, str(taglie))

	# Pozioni: effetto di qualche secondo che si somma.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.bevi("velocita", "piccola")
	var prima: Dictionary = (g.effetti["velocita"] as Dictionary).duplicate()
	g.bevi("velocita", "media")
	var dopo: Dictionary = g.effetti["velocita"]
	_verifica("pozioni: due insieme si sommano (più forte e più lunga)", float(dopo["forza"]) == float(prima["forza"]) + 2.0
			and float(dopo["tempo"]) > float(prima["tempo"]) + 5.0 and is_equal_approx(g.moltiplicatore_velocita(), 1.3),
			"%s -> %s" % [str(prima), str(dopo)])
	Input.action_press("destra")
	await _fotogrammi(40)
	var corsa := g.velocity.x
	Input.action_release("destra")
	_verifica("pozioni: con la velocità si corre più forte", corsa > Giocatore.VELOCITA * 1.2, "%.0f" % corsa)
	_verifica("pozioni: in alto si vede l'effetto in corso", _principale.hud.pozioni_visibili() >= 1)
	g.vita = 3
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	g.bevi("salute", "media")
	g.stamina = 10.0
	g.bevi("stamina", "piccola")
	g.energia = 0.0
	g.bevi("mana", "piccola")
	await _fotogrammi(190)
	_verifica("pozioni: salute, stamina e mana tornano nel tempo", g.vita >= 5 and g.stamina > 60.0
			and g.energia > Giocatore.RICARICA_ENERGIA * 2.5 + 20.0, "vita %d stamina %.0f energia %.0f" % [g.vita, g.stamina, g.energia])
	await _fotogrammi(60 * 12)
	_verifica("pozioni: finito il tempo l'effetto sparisce", g.effetti.is_empty() and is_equal_approx(g.moltiplicatore_velocita(), 1.0),
			str(g.effetti))
	# Raccolta passandoci sopra (dopo il volo d'uscita).
	var r := Raccoglibile.new()
	r.cosa = "pozione"
	r.tipo_pozione = "stamina"
	r.taglia = "grande"
	r.lancio = Vector2(20, -160)
	r.position = g.position + Vector2(0, -20)
	stanza.add_child(r)
	await _fotogrammi(90)
	_verifica("pozioni: si raccolgono passandoci sopra", not is_instance_valid(r) and g.effetti.has("stamina")
			and float(g.effetti["stamina"]["forza"]) == 3.0, str(g.effetti))

	# Forziere a caso (non mimic): oggetti a caso, pozioni che saltano fuori e restano.
	var cripta := stanza.meccanismi["forziere_cripta"] as Forziere
	cripta.mimic = false
	cripta.interagisci(g)
	await _fotogrammi(110)
	var uscite := cripta.pozioni_uscite.filter(func(x: Node) -> bool: return is_instance_valid(x))
	_verifica("forzieri: oggetti a caso, almeno una pozione, niente storia", cripta.aperto and cripta.contenuto.has("pozioni")
			and not cripta.contenuto.has("frammento") and uscite.size() == (cripta.contenuto["pozioni"] as Array).size(), str(cripta.contenuto))
	_verifica("forzieri: le pozioni escono e cadono a terra, e restano", uscite.all(func(x: Raccoglibile) -> bool:
			return x.permanente and x.lancio == Vector2.ZERO), str(uscite.map(func(x: Raccoglibile) -> String: return "%s %s %s" % [x.global_position, x.lancio, x.permanente])))
	var diversi := {}
	for i in 30:
		diversi[JSON.stringify(Bottino.per_forziere(false, caso))] = true
	_verifica("forzieri: il contenuto cambia ogni volta", diversi.size() > 15, "%d diversi" % diversi.size())

	# Mimic: aperto si sveglia, morde, battuto lascia pozioni migliori; non diventa una nemesi.
	var galleria := stanza.meccanismi["forziere_galleria"] as Forziere
	galleria.mimic = true
	await _sposta(galleria.global_position + Vector2(-40, 0), 1)
	g = _g()
	galleria.interagisci(g)
	await _fotogrammi(40)
	var mimic: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mimic":
			mimic = n
	_verifica("mimic: il forziere si sveglia e diventa un nemico", mimic != null and not galleria.visible
			and galleria.contenuto.get("mimic", false) and not galleria.puo_interagire())
	await _scatta("mimic_sveglio")
	if mimic != null:
		await _fotogrammi(60)
		var vita := g.vita
		for i in 240:
			await _fotogrammi(1)
			if g.vita < vita:
				break
		_verifica("mimic: salta addosso e morde", g.vita < vita and Rapporto.contatore("balzi_saltatore") > 0, "vita %d -> %d" % [vita, g.vita])
		var nemesi_prima := Memoria.nemesi.size()
		Memoria.nemico_ha_ucciso(mimic)
		_verifica("mimic: non diventa una nemesi", Memoria.nemesi.size() == nemesi_prima)
		for i in 10:
			if mimic.stato == Nemico.Stato.MORTO:
				break
			mimic.subisci(3, mimic.global_position + Vector2(-20, 0), 50.0, "mischia", {"famiglia": "spada"})
			await _fotogrammi(10)
		var lasciate := mimic.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v["cosa"] == "pozione" and v["taglia"] != "piccola")
		_verifica("mimic: battuto lascia pozioni migliori", mimic.stato == Nemico.Stato.MORTO and lasciate.size() >= 2,
				str(mimic.bottino_lasciato))
		await _fotogrammi(40)
		await _scatta("mimic_bottino")
	# Un nemico forte battuto con i dardi: quello che lascia esce davvero nella stanza.
	var mago: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mago" and (n as Nemico).stato != Nemico.Stato.MORTO:
			mago = n
	if mago != null:
		var prima_r := get_tree().get_nodes_in_group("raccoglibili").size()
		var seme := 1
		for prova_seme in range(1, 60):   # un seme con cui lascia qualcosa: la prova guarda che esca davvero
			var r_prova := RandomNumberGenerator.new()
			r_prova.seed = prova_seme
			if not Bottino.per_nemico("mago", int(mago.get("_forza")), false, "dardi", r_prova).is_empty():
				seme = prova_seme
				break
		(mago.get("_caso") as RandomNumberGenerator).seed = seme
		mago.stato = Nemico.Stato.FERMO
		mago.subisci(99, mago.global_position + Vector2(-30, 0), 50.0, "tiro", {"munizione": "dardi"})
		await _fotogrammi(80)
		var fuori := mago.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v["cosa"] in ["pozione", "dardi", "frecce"]).size()
		_verifica("bottino: il nemico forte lascia gli oggetti nella stanza", not mago.bottino_lasciato.is_empty() and mago.bottino_lasciato.all(func(v: Dictionary) -> bool:
				return v["cosa"] != "pozione" or v["tipo"] != "mana")
				and get_tree().get_nodes_in_group("raccoglibili").size() >= prima_r + fuori, str(mago.bottino_lasciato))
	_principale.ricomincia_stanza()
	await _fotogrammi(30)


func _prova_sotterraneo() -> void:
	# Muro crepato, pozzo, arrampicata con la stamina, acqua con il respiro, assi di legno.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var muro := stanza.meccanismi["muro_ripiano"] as Struttura
	await _sposta(Vector2(216, Stanza.PAVIMENTO), -1)
	for i in 8:
		if not muro.integra:
			break
		await _tocca("attacca")
		await _fotogrammi(24)
	await _fotogrammi(4)
	_verifica("sotterraneo: il muro crepato si rompe a colpi", not muro.integra and stanza.condizione("rotto:muro_ripiano"))
	# Nella stanzetta e giù per il pozzo.
	Input.action_press("sinistra")
	for i in 240:
		await _fotogrammi(1)
		if _g().global_position.x < 124.0:
			Input.action_release("sinistra")   # sopra il buco si lascia: tenendo verso la parete ci si aggrapperebbe
		if _g().global_position.y > Stanza.SOTTO:
			break
	Input.action_release("sinistra")
	for i in 120:
		await _fotogrammi(1)
		if _g().is_on_floor() and _g().global_position.y > Stanza.SOTTO:
			break
	g = _g()
	_verifica("sotterraneo: giù per il pozzo fino in fondo", absf(g.global_position.y - Stanza.PAVIMENTO_SOTTO) < 3.0, str(g.global_position.round()))
	await _fotogrammi(20)
	_verifica("sotterraneo: la telecamera mostra il sotterraneo", stanza.sotto_terra and g.camera.limit_bottom == Stanza.FONDO_SOTTO)
	await _scatta("sotterraneo_fondo_pozzo")
	# Arrampicata sulla parete est del pozzo: salto verso la parete e si resta aggrappati.
	await _sposta(Vector2(134, Stanza.PAVIMENTO_SOTTO), 1)
	await _fotogrammi(20)
	Input.action_press("destra")
	Input.action_press("salta")   # salto pieno: la parete comincia sopra la testa
	for i in 40:
		await _fotogrammi(1)
		if _g().stato == Giocatore.Stato.ARRAMPICATA:
			break
	Input.action_release("salta")
	Input.action_release("destra")
	g = _g()
	_verifica("arrampicata: ci si aggrappa saltando verso la parete", g.stato == Giocatore.Stato.ARRAMPICATA, Giocatore.Stato.keys()[g.stato])
	_verifica("arrampicata: mani e piedi toccano la parete, non ci entrano", is_equal_approx(g.sprite.position.x, -Giocatore.SCOSTA_DAL_MURO),
			"%.1f" % g.sprite.position.x)
	var prima := g.stamina
	await _fotogrammi(60)
	var appeso := prima - g.stamina
	Input.action_press("su")
	await _fotogrammi(60)
	Input.action_release("su")
	var salito := prima - g.stamina - appeso
	_verifica("arrampicata: restare appesi stanca, salire stanca di più", appeso > 4.0 and salito > appeso * 1.5,
			"appeso %.1f salito %.1f" % [appeso, salito])
	await _scatta("arrampicata")
	g.stamina = 3.0
	await _fotogrammi(40)
	_verifica("arrampicata: senza stamina si cade", g.stato != Giocatore.Stato.ARRAMPICATA and g.get("_esausto"))
	for i in 200:
		await _fotogrammi(1)
		if _g().is_on_floor():
			break
	await _fotogrammi(90)
	_verifica("arrampicata: a terra la stamina torna", _g().stamina > 50.0 and not _g().get("_esausto"), "%.0f" % _g().stamina)
	# Acqua: dentro si nuota, sotto la superficie il respiro cala, a zero si perde vita.
	g = _g()
	g.global_position = Vector2(620, 1090)
	g.velocity = Vector2.ZERO
	await _fotogrammi(4)
	_verifica("acqua: dentro si nuota", g.stato == Giocatore.Stato.NUOTO and g.in_acqua)
	Input.action_press("giu")
	await _fotogrammi(60)
	Input.action_release("giu")
	_verifica("acqua: sott'acqua il respiro cala", g.sott_acqua and g.respiro < Giocatore.RESPIRO_MASSIMO - 5.0, "%.0f" % g.respiro)
	# Revisione 62 (09 C-11): la barra del respiro si guarda qui, sott'acqua col respiro calato (dopo, a galla, era già piena
	# e il controllo passava comunque). Solo il respiro: la stamina dell'arrampicata può essere ancora in vista.
	var barre: Object = _principale.hud.get("_barre")
	_verifica("hud: barre di stamina e respiro (sott'acqua si vede il respiro)", barre != null and bool(barre.call("visibile", "respiro")),
			"respiro %.0f" % g.respiro)
	await _scatta("sott_acqua")
	var vita := g.vita
	g.respiro = 0.5
	Input.action_press("giu")
	await _fotogrammi(120)
	Input.action_release("giu")
	_verifica("acqua: senza respiro si perde vita", g.vita < vita, "vita %d -> %d" % [vita, g.vita])
	g.vita = Giocatore.VITA_MASSIMA
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	Impostazioni.scrivi("acc/respiro_infinito", true)
	g.respiro = 60.0
	Input.action_press("giu")
	await _fotogrammi(60)
	Input.action_release("giu")
	_verifica("accessibilità: respiro infinito", is_equal_approx(g.respiro, 60.0), "%.1f" % g.respiro)
	Impostazioni.scrivi("acc/respiro_infinito", false)
	for i in 300:
		await _fotogrammi(1)
		if not _g().sott_acqua:
			break
	await _fotogrammi(100)
	_verifica("acqua: a galla il respiro torna", not _g().sott_acqua and _g().respiro > 90.0, "%.0f" % _g().respiro)
	# A galla senza comandi si resta con la testa fuori, sempre (0.1.53: prima si restava 4 px sotto e si annegava piano).
	var sotto_volte := 0
	for i in 120:
		await _fotogrammi(1)
		if _g().sott_acqua:
			sotto_volte += 1
	_verifica("acqua: a galla la testa resta fuori", sotto_volte == 0 and _g().in_acqua, "sotto %d fotogrammi su 120" % sotto_volte)
	# Tornati al pieno, le barre spariscono (prima la stamina restava appena sotto il pieno e la barra non spariva).
	for parte: float in [0.99, 0.997]:
		_g().stamina = Giocatore.STAMINA_MASSIMA * parte
		await _fotogrammi(2)
	_g().stamina = Giocatore.STAMINA_MASSIMA
	_g().respiro = Giocatore.RESPIRO_MASSIMO
	await _fotogrammi(30)   # dalla 0.1.50 le barre svaniscono in 0,25 s invece di sparire di colpo
	_verifica("hud: al pieno le barre spariscono", not _principale.hud.fiato_visibile())
	# Assi di legno: si rompono e sotto c'è la fossa.
	g = _g()
	g.global_position = Vector2(316, Stanza.PAVIMENTO_SOTTO - 2)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	await _tieni("destra", 2)
	var assi := stanza.meccanismi["assi"] as Struttura
	for i in 6:
		if not assi.integra:
			break
		await _tocca("attacca")
		await _fotogrammi(24)
	_verifica("sotterraneo: le assi di legno si rompono", not assi.integra)
	Impostazioni.ripristina()
	_principale.ricomincia_stanza()
	await _fotogrammi(30)



func _prova_creature(g: Giocatore) -> void:
	# Creature non umane dai modelli 3D (0.1.66, ROADMAP riga 11a, fase 15.6): granchio, pesce abissale, medusa.
	var mancano: Array = []
	var attese := {"granchio": ["fermo", "cammina", "attacco", "colpito", "morte"],
		"pesce_abissale": ["nuota", "scatto", "slancio", "morso", "colpito", "morte"], "medusa": ["nuota", "punge", "colpito", "morte"]}
	for foglio: String in attese:
		for nome in [foglio, foglio + "_x2"]:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
			if d == null:
				mancano.append(nome)
				continue
			for anim: String in attese[foglio]:
				var a: Dictionary = (d as Dictionary).get("animazioni", {}).get(anim, {})
				if a.is_empty() or (a.get("frame", []) as Array).size() < 1:
					mancano.append("%s:%s" % [nome, anim])
	for f in ["granchio.glb", "pesce_esox.glb", "LICENZA.txt"]:
		if not FileAccess.file_exists("res://sorgenti3d/creature/" + f):
			mancano.append(f)
	var licenza := FileAccess.get_file_as_string("res://sorgenti3d/creature/LICENZA.txt")
	_verifica("creature: fogli con le loro animazioni, modelli CC0 con la licenza", mancano.is_empty() and licenza.contains("CC0"), str(mancano))
	var vasca: Rect2 = Stanza.ACQUE[0]["rett"]
	# Le creature vere della vasca si tolgono: si prova una alla volta.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo in Nemico.ACQUATICI:
			n.remove_from_group("nemici")
			n.queue_free()
	await _fotogrammi(2)
	# Pesce: vede chi nuota, si ferma (la lanterna lampeggia), poi scatta e morde; non esce mai dall'acqua.
	await _sposta(Vector2(625, 1170), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var pesce := _bersaglio_colpi("pesce", 150.0)
	pesce.global_position = Vector2(780, 1205)
	pesce.set("_casa", pesce.global_position)
	pesce.set_physics_process(true)
	var vita0 := g.vita
	var segnale := false
	var segnale_prima := false
	var fuori := 0
	Input.action_press("giu")
	for i in 300:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if pesce.call("assalto_imminente") and String(pesce.get("_assalto")) == "mira":
			segnale = true
		if g.vita < vita0 and not segnale_prima:
			segnale_prima = segnale
		if not vasca.has_point(pesce.global_position):
			fuori += 1
		if g.vita < vita0 and i > 120:
			break
	Input.action_release("giu")
	_verifica("creature: il pesce abissale vede chi nuota, si annuncia con la lanterna e poi morde", g.stato != Giocatore.Stato.MORTO
			and vita0 - g.vita >= 1 and segnale_prima, "vita %d -> %d, segnale prima del morso %s, stato %s" % [vita0, g.vita, segnale_prima, g.stato])
	# Fuori dall'acqua chi gioca non lo interessa; colpito a morte sale a galla e resta nell'acqua.
	await _sposta(Vector2(500, Stanza.PAVIMENTO_SOTTO), 1)
	await _fotogrammi(90)
	var calmo: bool = not pesce.call("assalto_imminente")
	pesce.subisci(10, pesce.global_position + Vector2(-20, 0), 0.0, "tiro")
	var y_colpito := pesce.global_position.y
	var y_morto := pesce.global_position.y
	for i in 320:
		await _fotogrammi(1)
		if not is_instance_valid(pesce):
			break
		y_morto = pesce.global_position.y
		if not vasca.has_point(pesce.global_position):
			fuori += 1
	_verifica("creature: il pesce lascia stare chi è a riva, non esce mai dall'acqua, morto sale a galla", calmo and fuori == 0
			and (y_morto < vasca.position.y + 20.0 or y_morto < y_colpito - 40.0), "calmo %s, fotogrammi fuori %d, y morto %.0f -> %.0f (superficie %.0f)" % [calmo, fuori,
			y_colpito, y_morto, vasca.position.y])
	if is_instance_valid(pesce):
		pesce.queue_free()
	# Medusa: va alla deriva, punge chi la tocca e poi riposa; non è un corpo solido.
	await _sposta(Vector2(625, 1170), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var medusa := _bersaglio_colpi("medusa", 0.0)
	medusa.global_position = Vector2(628, 1160)
	medusa.set("_casa", medusa.global_position)
	medusa.set_physics_process(true)
	vita0 = g.vita
	var punture := Rapporto.contatore("punture_medusa")
	fuori = 0
	for i in 120:
		# Chi resta accanto alla medusa (sotto i tentacoli) viene punto dopo l'avviso; chi si allontana no (vedi sotto).
		g.global_position = medusa.global_position + Vector2(0, 30)
		g.velocity = Vector2.ZERO
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if not vasca.has_point(medusa.global_position):
			fuori += 1
	_verifica("creature: la medusa punge chi la tocca (una volta per volta), non è solida e resta nell'acqua",
			vita0 - g.vita >= 1 and Rapporto.contatore("punture_medusa") > punture and not medusa.solido() and fuori == 0,
			"vita %d -> %d, punture %d, solida %s, fuori %d" % [vita0, g.vita, Rapporto.contatore("punture_medusa") - punture, medusa.solido(), fuori])
	# Chi si allontana durante l'avviso rosso non viene punto.
	await _fotogrammi(90)
	g.vita = Giocatore.VITA_MASSIMA
	var vita_via := g.vita
	medusa.set("_t_riposo", 0.0)
	g.global_position = medusa.global_position + Vector2(0, 30)
	var avvisata := false
	for i in 60:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if medusa.call("avviso_medusa") and not avvisata:
			avvisata = true
			g.global_position = medusa.global_position + Vector2(-110, 30)
		if avvisata:
			g.global_position.x = medusa.global_position.x - 110.0
			g.velocity = Vector2.ZERO
	_verifica("creature: chi si allontana quando la medusa si accende di rosso non viene punto", avvisata and g.vita == vita_via,
			"avviso %s, vita %d -> %d" % [avvisata, vita_via, g.vita])
	medusa.queue_free()
	# Granchio: cammina verso chi gioca, chiude le chele, si ferisce e muore.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var granchio := _bersaglio_colpi("granchio", 110.0)
	await _fotogrammi(1)
	granchio.tattica = "diretto"   # con "attesa" aspetta che chi gioca si scopra: qui chi gioca sta fermo
	granchio.set_physics_process(true)
	vita0 = g.vita
	var attacco := false
	var avvicinato := false
	for i in 360:
		await _fotogrammi(1)
		if granchio.stato == Nemico.Stato.ATTACCO:
			attacco = true
		if absf(granchio.global_position.x - g.global_position.x) < 60.0:
			avvicinato = true
		if attacco and g.vita < vita0:
			break
	var morto := granchio.subisci(20, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(2)
	_verifica("creature: il granchio si avvicina, chiude le chele e muore ai colpi", avvicinato and attacco and vita0 - g.vita >= 1
			and granchio.stato == Nemico.Stato.MORTO, "avvicinato %s, attacco %s, vita %d -> %d, stato %s (%s)" % [avvicinato, attacco, vita0,
			g.vita, granchio.stato, morto])
	granchio.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)



func _prova_modo_colpo(g: Giocatore) -> void:
	# Issue #20: chiodi che pungono durante una rotolata (colpo evitato), poi un colpo di mischia: il secondo colpo deve
	# risultare "mischia" nel rapporto, non "chiodi".
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var n := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	g.set_meta("modo_colpo", "chiodi")
	g.set("_t_protetto", 1.0)   # intoccabile come in una rotolata
	var evitato := not g.subisci(1, g.global_position, 100.0, null)
	g.set("_t_protetto", 0.0)
	var prima: int = (Rapporto.get("_eventi") as Array).size()
	var preso := g.subisci(1, n.global_position, 100.0, n)
	var modo := ""
	var eventi: Array = Rapporto.get("_eventi")
	for i in range(eventi.size() - 1, prima - 1, -1):
		if (eventi[i] as Dictionary).get("tipo", "") == "colpito":
			modo = String((eventi[i] as Dictionary).get("modo", ""))
			break
	_verifica("issue #20: dopo dei chiodi evitati il colpo seguente resta di mischia nel rapporto",
			evitato and preso and modo == "mischia" and not g.has_meta("modo_colpo"), "evitato %s, preso %s, modo %s" % [evitato, preso, modo])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_gigante(g: Giocatore) -> void:
	# Gigante (0.1.70, riga 11c): fatto col manichino Quaternius ingrandito, pugno annunciato dal cremisi, schianto con l'onda.
	var scheda := MosseNemici.di("gigante")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["gigante", "gigante_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome in ["fermo", "cammina", "giro", "colpito", "morte"]:
			if not anims.has(nome):
				mancano.append("%s:%s" % [foglio, nome])
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
			if not (float(t[1]) <= float(t[2]) and float(t[2]) <= float(t[0]) and absf(dur - float(t[0])) < 0.15):
				tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	_verifica("gigante: fogli con tutte le animazioni e tempi delle mosse dentro le animazioni",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	var stanze := 0
	for st: Dictionary in Livello.carica("cripta_prova").get("stanze", []):
		for n: Array in st.get("nemici", []):
			if n[0] == "gigante":
				stanze += 1
	_verifica("gigante: c'è una stanza col gigante nel livello di prova", stanze >= 1, str(stanze))
	# Pugno: prima si accende di cremisi (il segnale), poi colpisce forte.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var n := _bersaglio_colpi("gigante", 56.0)
	await _fotogrammi(2)
	g.set("_t_protetto", 0.0)
	var vita0 := g.vita
	n.set_physics_process(true)
	n.call("_inizia_attacco", false, false, false, "colpo")
	var acceso := false
	for i in 80:
		await _fotogrammi(1)
		if g.vita == vita0 and bool(n.get("_contorno_rosso")):
			acceso = true
		if g.vita < vita0:
			break
	_verifica("gigante: il pugno si accende di cremisi prima di colpire e toglie 2 di vita", acceso and vita0 - g.vita == 2,
			"cremisi %s, vita %d -> %d" % [acceso, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(60)
	# Schianto: l'onda prende chi resta a terra, non chi salta.
	for salta in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		g.set("_t_protetto", 0.0)
		n = _bersaglio_colpi("gigante", 130.0)
		await _fotogrammi(2)
		vita0 = g.vita
		n.set_physics_process(true)
		n.call("_inizia_attacco", false, false, false, "mazzata")
		var tempi: Array = MosseNemici.mossa("gigante", "mazzata")["tempi"]
		var saltato := false
		for i in 110:
			await _fotogrammi(1)
			if salta and not saltato and float(n.get("_t_stato")) >= float(tempi[1]) - 0.05:
				saltato = true
				Input.action_press("salta")
		Input.action_release("salta")
		await _fotogrammi(40)
		if salta:
			_verifica("gigante: chi salta lo schianto non è colpito", g.vita == vita0, "vita %d -> %d" % [vita0, g.vita])
		else:
			_verifica("gigante: lo schianto colpisce chi resta a terra", g.vita < vita0, "vita %d -> %d" % [vita0, g.vita])
		n.queue_free()
		await _fotogrammi(30)
	# Muore ai colpi (vita alta: ne servono molti).
	n = _bersaglio_colpi("gigante", 60.0)
	await _fotogrammi(2)
	var vita_g := n.vita
	n.subisci(int(vita_g) + 2, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(2)
	_verifica("gigante: vita alta e muore ai colpi", vita_g >= 12 and n.stato == Nemico.Stato.MORTO, "vita %d, stato %s" % [vita_g, n.stato])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _arpia_sopra(g: Giocatore, dorme: bool = false) -> Nemico:
	var n := Nemico.new()
	n.tipo = "arpia"
	n.evocato = true
	n.dorme = dorme
	n.position = g.global_position + Vector2(84.0, -114.0)
	n.verso = -1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	return n


func _prova_arpia(g: Giocatore) -> void:
	# Arpia (0.1.71, riga 11d): corpo d'uccello Mesh2Motion e testa umana; grido col segnale cremisi, poi picchiata su una
	# linea fissata; risale piano (scoperta); artigli da vicino, piume e doppia picchiata quando cresce.
	var scheda := MosseNemici.di("arpia")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["arpia", "arpia_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome in ["dorme", "risveglio", "vola", "colpito", "morte"]:
			if not anims.has(nome):
				mancano.append("%s:%s" % [foglio, nome])
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var tm: Array = m.get("tempi", [])
			if tm.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(tm[1]) <= float(tm[2]) and float(tm[2]) <= float(tm[0]) and absf(dur - float(tm[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, tm])
	var firme := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("firma", false))
	_verifica("arpia: fogli con tutte le animazioni, tempi dentro le animazioni, una firma",
			mancano.is_empty() and tempi_storti.is_empty() and firme.size() == 1, "%s %s %s" % [mancano, tempi_storti, firme])
	var stanze := 0
	for st: Dictionary in Livello.carica("cripta_prova").get("stanze", []):
		for e: Array in st.get("nemici", []):
			if e[0] == "arpia":
				stanze += 1
	_verifica("arpia: c'è una stanza con l'arpia nel livello di prova", stanze >= 1, str(stanze))
	# Picchiata su chi resta fermo: prima il grido (occhi accesi) per almeno mezzo secondo, poi scende e toglie 2 di vita.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	var n := _arpia_sopra(g)
	await _fotogrammi(2)
	n.tattica = "picchiata"
	var vita0 := g.vita
	var grido := 0
	var occhi := false
	var picchiata := false
	for i in 480:
		await _fotogrammi(1)
		if n.strido_in_corso():
			grido += 1
			var luce: PointLight2D = n.get("_luce_strido")
			if luce != null and luce.energy > 0.5:
				occhi = true
		if n.in_picchiata():
			picchiata = true
		if g.vita < vita0:
			break
	_verifica("arpia: grida con gli occhi accesi prima della picchiata, che toglie 2 di vita",
			grido >= 30 and occhi and picchiata and vita0 - g.vita == 2, "grido %d fotogrammi, occhi %s, picchiata %s, vita %d -> %d" % [grido, occhi, picchiata, vita0, g.vita])
	# Dopo la picchiata risale piano: resta bassa e lenta per un po' (il momento di colpirla).
	var lenta := 0
	for i in 60:
		await _fotogrammi(1)
		if n.get("_fase_volo") == "risale" and n.velocity.length() <= Nemico.ARPIA_RISALITA + 1.0:
			lenta += 1
	_verifica("arpia: dopo la picchiata risale piano", lenta >= 30, "%d fotogrammi lenti" % lenta)
	n.queue_free()
	await _fotogrammi(30)
	# La linea si fissa alla fine del grido: chi si sposta quando parte non viene preso (la picchiata non insegue).
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.tattica = "picchiata"
	vita0 = g.vita
	var spostato := false
	for i in 480:
		await _fotogrammi(1)
		if n.in_picchiata() and not spostato:
			spostato = true
			g.position.x -= 140.0
			g.velocity = Vector2.ZERO
		if spostato and n.get("_fase_volo") == "risale":
			break
	_verifica("arpia: la picchiata non insegue chi si sposta quando parte", spostato and g.vita == vita0,
			"spostato %s, vita %d -> %d" % [spostato, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Artigli: chi le sta sotto viene graffiato, dopo il cremisi.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.position = g.global_position + Vector2(10.0, -40.0)
	n.set("_t_ricarica", 0.0)
	n.set("_fase_volo", "giro")
	vita0 = g.vita
	var artigli := false
	for i in 90:
		n.position = g.global_position + Vector2(10.0, -40.0)
		await _fotogrammi(1)
		if n.mossa == "artigli" and n.stato == Nemico.Stato.ATTACCO:
			artigli = true
		if g.vita < vita0:
			break
	_verifica("arpia: graffia con gli artigli chi le sta sotto", artigli and vita0 - g.vita == 1, "artigli %s, vita %d -> %d" % [artigli, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Piume (cresciuta): un ventaglio di tre piume verso chi gioca.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.mosse.append("piume")
	vita0 = g.vita
	n.call("_inizia_piume")
	var piume := 0
	for i in 120:
		await _fotogrammi(1)
		var ora := 0
		for p: Node in get_tree().get_nodes_in_group("sfere"):
			if (p as Proiettile).tipo == "piuma":
				ora += 1
		piume = maxi(piume, ora)
		if g.vita < vita0:
			break
	_verifica("arpia: le piume partono a ventaglio e feriscono", piume == 3 and g.vita < vita0, "piume %d, vita %d -> %d" % [piume, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Doppia (la firma): mancata la prima picchiata, grida ancora e riparte senza risalire.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.mosse.append("doppia")
	n.tattica = "picchiata"
	var prima := false
	var doppia := false
	for i in 600:
		await _fotogrammi(1)
		if n.in_picchiata() and n.mossa == "picchiata" and not prima:
			prima = true
			g.position.x -= 140.0
			g.velocity = Vector2.ZERO
		if prima and n.strido_in_corso() and n.mossa == "doppia":
			doppia = true
			break
		if prima and n.get("_fase_volo") == "risale":
			break
	_verifica("arpia: mancata la picchiata, grida ancora e ripete (doppia)", prima and doppia, "prima %s, doppia %s" % [prima, doppia])
	n.queue_free()
	await _fotogrammi(30)
	# Appollaiata: dorme, si sveglia vedendo chi gioca, prende il volo; muore ai colpi e cade.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	n = _arpia_sopra(g, true)
	var dormiva := n.stato == Nemico.Stato.DORME   # subito: vedendo chi gioca si sveglia in pochi fotogrammi
	var in_volo := false
	for i in 180:
		await _fotogrammi(1)
		if n.stato == Nemico.Stato.INSEGUE:
			in_volo = true
			break
	_verifica("arpia: dorme appollaiata e prende il volo quando ti vede", dormiva and in_volo, "dormiva %s, in volo %s" % [dormiva, in_volo])
	var y0 := n.global_position.y
	n.subisci(n.vita + 2, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(40)
	_verifica("arpia: muore ai colpi e cade", n.stato == Nemico.Stato.MORTO and n.global_position.y > y0 + 10.0,
			"stato %s, y %.0f -> %.0f" % [n.stato, y0, n.global_position.y])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_taglio(g: Giocatore) -> void:
	# Riga 12a: i nemici hanno la luce di taglio (un filo freddo sui bordi alti, senza luci), che segue fotogramma e verso.
	var n := _bersaglio_colpi("scheletro", 60.0)
	await _fotogrammi(3)
	n.set_physics_process(true)
	n.sprite.riproduci("cammina", true)
	n.sprite.flip_h = true
	await _fotogrammi(12)
	var t := n.sprite.get_node_or_null("Taglio") as Sprite2D
	var uguale := t != null and t.region_rect == n.sprite.region_rect and t.offset == n.sprite.offset \
			and t.flip_h == n.sprite.flip_h and t.texture == n.sprite.texture
	var senza_luci := t != null and t.material is ShaderMaterial \
			and String((t.material as ShaderMaterial).shader.code).contains("unshaded")
	_verifica("luce di taglio: i nemici hanno il filo chiaro che segue fotogramma e verso, senza luci", uguale and senza_luci,
			"taglio %s, uguale %s, senza luci %s" % [t != null, uguale, senza_luci])
	n.queue_free()
	await _fotogrammi(5)


func _prova_atmosfera_zone(g: Giocatore) -> void:
	# Riga 12b: una tinta d'accento per zona nella nebbia, cenere che cade, corvi che volano via quando ti avvicini.
	var st: Stanza = _principale.stanza
	# Controllo da capo (#23/#24): nei livelli la tinta viene dal tema (cuore della cripta, rifugio, spedizioni).
	var temi_ok := true
	for nome: String in ["cripta_cuore", "spedizione_pozzo", "cripta_prova"]:
		var finto := Stanza.new()
		finto.livello = {"tema": String(Livello.carica(nome).get("tema", ""))}
		var z := finto.zona_di(Vector2.ZERO)
		temi_ok = temi_ok and Stanza.COLORI_ZONA.has(z) and (z != "cripta" or nome == "cripta_prova")
		finto.free()
	_verifica("atmosfera: ogni livello ha la tinta del suo tema (#23/#24)", temi_ok)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var cripta := st.zona_tinta
	await _sposta(Vector2(1700, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var galleria := st.zona_tinta
	var colore: Color = ((st._nebbie[0] as ColorRect).material as ShaderMaterial).get_shader_parameter("colore")
	await _fotogrammi(120)
	colore = ((st._nebbie[0] as ColorRect).material as ShaderMaterial).get_shader_parameter("colore")
	_verifica("atmosfera: la nebbia prende la tinta della zona (cripta blu, galleria brace)",
			cripta == "cripta" and galleria == "galleria" and colore.r > colore.b,
			"%s -> %s, colore %s" % [cripta, galleria, colore])
	var cenere := st.get_node_or_null("Cenere") as GPUParticles2D   # riga 58: sulla scheda video
	_verifica("atmosfera: cade la cenere", cenere != null and cenere.amount > 0 and cenere.emitting, str(cenere != null))
	var corvi := get_tree().get_nodes_in_group("corvi")
	var c := Corvo.new()
	c.position = g.global_position + Vector2(200.0, 0.0)
	st.add_child(c)
	await _fotogrammi(5)
	var posato := not c.in_volo
	c.global_position = g.global_position + Vector2(60.0, 0.0)
	await _fotogrammi(10)
	_verifica("atmosfera: ci sono corvi posati e volano via quando ti avvicini", corvi.size() >= 1 and posato and c.in_volo,
			"corvi %d, posato %s, in volo %s" % [corvi.size(), posato, c.in_volo])
	await _fotogrammi(10)


func _prova_figure_13(g: Giocatore) -> void:
	# Riga 13: i nemici morti si dissolvono in cenere; dopo la rinascita si è in ginocchio e ci si alza al primo comando.
	var n := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(2)
	n.set_physics_process(true)
	n.subisci(n.vita + 3, g.global_position, 80.0, "mischia", {"famiglia": "spada"})
	var scuro := false
	var sparito := false
	var senza_filo := false
	for i in 300:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			sparito = true
			break
		if n.sprite.self_modulate.r < 0.6:
			scuro = true
		var filo := n.sprite.get_node_or_null("Taglio") as CanvasItem
		if i == 40:
			senza_filo = filo == null or filo.modulate.a < 0.05
	_verifica("figure: il nemico morto si scurisce e si dissolve in cenere", scuro and sparito, "scuro %s, sparito %s" % [scuro, sparito])
	_verifica("figure: steso a terra il nemico non ha più il filo chiaro della luce di taglio (riga 48)", senza_filo)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	g.inginocchia(2.0)
	await _fotogrammi(10)
	var in_ginocchio := g.sprite.animazione == "inginocchio"
	await _tieni("destra", 6)
	await _fotogrammi(4)
	_verifica("figure: in ginocchio dopo la rinascita, ci si alza al primo comando", in_ginocchio and g.in_ginocchio <= 0.0
			and g.sprite.animazione != "inginocchio", "in ginocchio %s, poi %s" % [in_ginocchio, g.sprite.animazione])
	_rilascia_tutto()
	await _fotogrammi(10)


func _prova_suoni_14() -> void:
	# Riga 14: suoni veri con le varianti (Kenney, CC0), battito e musica ovattata quando si è quasi morti, tamburo, musica
	# come dati per zona.
	var colpo: AudioStream = Suoni.call("_flusso", "colpo")
	var passo: AudioStream = Suoni.call("_flusso", "passo")
	var varianti := colpo is AudioStreamRandomizer and (colpo as AudioStreamRandomizer).streams_count >= 5 \
			and passo is AudioStreamRandomizer
	_verifica("suoni: colpi e passi veri, ogni volta una variante diversa", varianti,
			"colpo %s, passo %s" % [colpo, passo])
	_verifica("suoni: battito e tamburo esistono e hanno la didascalia", Suoni.ha_suono("battito") and Suoni.ha_suono("tamburo")
			and Suoni.DIDASCALIE.has("battito") and Suoni.DIDASCALIE.has("tamburo"))
	var bus := AudioServer.get_bus_index("Musica")
	var g := _g()
	g.vita = 1   # come in partita: è la stanza a vedere che la vita è poca
	await _fotogrammi(80)
	var ovattata := AudioServer.is_bus_effect_enabled(bus, 0)
	var battiti := Suoni.ultimi.count("battito")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(30)
	_verifica("suoni: quasi morti il cuore batte e la musica si fa lontana", ovattata and battiti >= 1
			and not AudioServer.is_bus_effect_enabled(bus, 0), "ovattata %s, battiti %d" % [ovattata, battiti])
	var zone: Dictionary = Suoni.musica_dati().get("zone", {})
	_verifica("suoni: la musica è descritta come dati per zona", zone.has("cripta") and zone.has("sotto")
			and (zone["sotto"] as Dictionary).has("strati"), str(zone.keys()))
	# Controllo da capo (riga 14): anche per livello e per boss. Il livello cambia il tono; un boss lo abbassa ancora, mette
	# la lotta piena e prima fa un silenzio.
	var tono_base := Suoni.tono_voluto()
	Suoni.imposta_livello("cripta_cuore")
	var tono_livello := Suoni.tono_voluto()
	var silenzi := Rapporto.contatore("silenzi_prima_del_boss")
	Suoni.imposta_boss(true)
	Suoni.imposta_tensione(0)
	var tono_boss := Suoni.tono_voluto()
	var lotta := Suoni.tensione == 2
	for i in 30:
		Suoni.call("_process", 0.1)
	var strato_boss := float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS])
	await _fotogrammi(20)
	var zitta: bool = (Suoni.get("_musica") as AudioStreamPlayer).volume_db < -20.0
	Suoni.imposta_boss(false)
	Suoni.imposta_livello("")
	await _fotogrammi(150)
	var tornata: bool = (Suoni.get("_musica") as AudioStreamPlayer).volume_db > -1.0
	for i in 60:
		Suoni.call("_process", 0.1)
	_verifica("suoni: coi boss entra lo strato del boss (coro, colpi, campana), poi se ne va",
			strato_boss > 0.9 and float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS]) < 0.1
			and String((Suoni.musica_dati().get("boss", {}) as Dictionary).get("strato", "")) == "musica_boss",
			"strato %.2f, dopo %.2f" % [strato_boss, float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS])])
	_verifica("suoni: tono per livello e per boss, lotta piena e un silenzio prima del boss (riga 14)", tono_livello < tono_base
			and tono_boss < tono_livello and lotta and zitta and tornata and Rapporto.contatore("silenzi_prima_del_boss") == silenzi + 1,
			"toni %.2f %.2f %.2f, lotta %s, silenzio %s, tornata %s" % [tono_base, tono_livello, tono_boss, lotta, zitta, tornata])


func _prova_ambiente_arma(g: Giocatore) -> void:
	# Riga 15: un nemico appena colpito che finisce sugli spuntoni prende un critico; un fendente spegne una torcia e al buio
	# i nemici vedono meno; la torcia si riaccende da sola.
	var st: Stanza = _principale.stanza
	var n := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(2)
	var vita0 := n.vita
	n.subisci(1, g.global_position, 10.0, "mischia", {"famiglia": "spada"})
	var spinto := n.spinto_da_chi_gioca()
	var prima := Rapporto.contatore("critici_ambiente")
	Spuntoni.ferisci(n, n.global_position, {}, 100.0, "spuntoni")
	_verifica("ambiente: un nemico appena colpito spinto sugli spuntoni prende un critico", spinto
			and Rapporto.contatore("critici_ambiente") == prima + 1 and vita0 - n.vita >= 4,
			"spinto %s, critici %d -> %d, vita %d -> %d" % [spinto, prima, Rapporto.contatore("critici_ambiente"), vita0, n.vita])
	n.queue_free()
	await _fotogrammi(5)
	# Revisione 62 (10 C-03): una torcia lontana dalle altre (spenta lei, attorno è buio davvero); nemico e chi gioca accanto
	# a lei; la vista si misura con la torcia accesa e spenta e deve calare (prima "<=" era vero per forza).
	var torcia: Dictionary = {}
	for t: Dictionary in st.get("_torce"):
		if not t.has("dove") or float(t.get("spenta", 0.0)) > 0.0:
			continue
		var sola := true
		for altra: Dictionary in st.get("_torce"):
			if altra != t and altra.has("dove") and (altra["dove"] as Vector2).distance_to(t["dove"]) < Stanza.LUCE_TORCIA + 80.0:
				sola = false
		if sola:
			torcia = t
			break
	var dove: Vector2 = torcia.get("dove", Vector2.ZERO)
	var luce_prima := st.illuminato(dove)
	var n2 := _bersaglio_colpi("scheletro", 40.0)
	await _fotogrammi(2)
	var pos_g := g.global_position
	var punto_n := dove + Vector2(-30, 40)
	var punto_g := dove + Vector2(30, 40)
	n2.global_position = punto_n
	g.global_position = punto_g   # solo per la misura, nello stesso fotogramma: poi torna dov'era
	var vista_luce: float = n2.call("_vista_efficace", g)
	var spente := st.spegni_torce_vicino(dove, 5.0)
	var buio := not st.illuminato(punto_n) and not st.illuminato(punto_g)
	var vista_buio: float = n2.call("_vista_efficace", g)
	g.global_position = pos_g
	g.velocity = Vector2.ZERO
	if not torcia.is_empty():
		torcia["spenta"] = 0.05
	await _fotogrammi(10)
	_verifica("ambiente: una torcia si spegne, al buio i nemici vedono meno, poi si riaccende", not torcia.is_empty() and luce_prima
			and spente == 1 and buio and float(torcia["spenta"]) <= 0.0 and vista_buio < vista_luce,
			"torcia %s, luce %s, spente %d, buio %s, vista %.0f -> %.0f" % [dove, luce_prima, spente, buio, vista_luce, vista_buio])
	n2.queue_free()
	await _fotogrammi(5)


func _prova_marea(g: Giocatore) -> void:
	# Riga 16: l'acqua sale e scende a fasi (con l'avviso prima), sotto il pavimento resta nel pozzo e sopra allaga la
	# stanza; la grata è aperta solo con l'acqua bassa; la stanza "cisterna" del livello di prova ha marea e sacca d'aria.
	var st: Stanza = _principale.stanza
	var m := Marea.new()
	m.dati = {"nome": "prova", "stanza": Rect2(2300, 300, 400, 300), "pozzo": [2450, 2550], "pavimento": 480.0, "fondo": 560.0,
			"basso": 540.0, "alto": 420.0, "tempi": [0.3, 0.4, 0.6, 0.4, 0.6], "danno": 0.0,
			"grate": [{"dove": Vector2(2500, 560), "alto": 60.0}]}
	st.add_child(m)
	var fasi: Array = []
	m.cambiata.connect(func(f: String) -> void: fasi.append(f))
	var largo_basso := (m.acqua["rett"] as Rect2).size.x
	var piu_alto := 9999.0
	var largo_alto := 0.0
	var grata_chiusa := false
	for i in 200:
		await _fotogrammi(1)
		piu_alto = minf(piu_alto, float(m.acqua["superficie"]))
		largo_alto = maxf(largo_alto, (m.acqua["rett"] as Rect2).size.x)
		if m.fase == "alta" and not (m.get("_grate")[0] as Porta).aperta:
			grata_chiusa = true
	_verifica("marea: bassa, avviso, sale, alta, scende; nel pozzo da bassa, tutta la stanza da alta; grata chiusa con l'acqua alta",
			fasi.slice(0, 4) == ["avviso", "sale", "alta", "scende"] and piu_alto <= 421.0 and is_equal_approx(largo_basso, 100.0)
			and is_equal_approx(largo_alto, 400.0) and grata_chiusa, "fasi %s, alto %.0f, largo %.0f -> %.0f, grata %s"
			% [fasi, piu_alto, largo_basso, largo_alto, grata_chiusa])
	m.queue_free()
	var def := Livello.carica("cripta_prova")
	var trovata := false
	for seme in range(1, 60):
		var l := Livello.costruisci(def, seme)
		if not (l.get("maree", []) as Array).is_empty() and not (l.get("sacche", []) as Array).is_empty():
			trovata = Livello.controlla(l).is_empty()
			break
	_verifica("marea: la cisterna del livello di prova ha marea e sacca d'aria, senza difetti", trovata)
	# Revisione 62 (10 C-17): nella sacca d'aria il fiato torna anche sott'acqua; appena fuori, sott'acqua, cala. Misurato con
	# la funzione del giocatore, nello stesso fotogramma (la stanza di prova finge per un attimo di avere una sacca).
	var livello_prima: Dictionary = st.livello
	var sacca := Rect2(560, 1060, 80, 60)
	var pos_prima := g.global_position
	var sott_prima := g.sott_acqua
	st.livello = {"sacche": [sacca], "acque": Stanza.ACQUE}
	g.sott_acqua = true
	g.global_position = sacca.get_center() + Vector2(0, 36)
	g.respiro = 40.0
	g.call("_aggiorna_fiato", 0.5)
	var nella_sacca := g.respiro
	g.global_position = sacca.get_center() + Vector2(200, 36)
	g.respiro = 40.0
	g.call("_aggiorna_fiato", 0.5)
	var fuori_sacca := g.respiro
	st.livello = livello_prima
	g.global_position = pos_prima
	g.sott_acqua = sott_prima
	g.respiro = Giocatore.RESPIRO_MASSIMO
	_verifica("marea: nella sacca d'aria il fiato torna, fuori sott'acqua cala", nella_sacca > 40.0 and fuori_sacca < 40.0,
			"nella sacca %.1f, fuori %.1f (da 40)" % [nella_sacca, fuori_sacca])
	await _fotogrammi(5)


func _prova_forze(g: Giocatore) -> void:
	# Riga 17: una corrente sposta chi gioca; tenendo "àncora" quasi non lo sposta e consuma stamina; il tasto a schermo
	# compare solo dentro una forza.
	var st: Stanza = _principale.stanza
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	await _fotogrammi(10)
	var fermi: Array = []   # un nemico accanto (lo scheletro a x 640) fermava la spinta e falsava il confronto
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).global_position.distance_to(g.global_position) < 260.0 and not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermi.append(n)
	st.forze_extra = [{"tipo": "corrente", "rett": Rect2(300, 300, 600, 220), "verso": Vector2(1, 0), "forza": 600.0}]
	var x0 := g.global_position.x
	await _fotogrammi(40)
	var spinto := g.global_position.x - x0
	var dentro := g.in_forza
	var tasto_ancora: TouchScreenButton = ((_principale.hud.get("_pulsanti") as Dictionary).get("ancora", {}) as Dictionary).get("nodo")
	var tasto_dentro := tasto_ancora != null and tasto_ancora.visible   # revisione 62 (10 C-17)
	g.global_position.x = 600.0
	g.velocity = Vector2.ZERO
	g.stamina = Giocatore.STAMINA_MASSIMA
	await _fotogrammi(2)
	Input.action_press("ancora")
	x0 = g.global_position.x
	await _fotogrammi(40)
	var con_ancora := g.global_position.x - x0
	var stamina := g.stamina
	Input.action_release("ancora")
	st.forze_extra = []
	await _fotogrammi(10)
	_verifica("forze: la corrente spinge, con l'àncora quasi niente e cala la stamina", dentro and spinto > 20.0
			and absf(con_ancora) < spinto * 0.35 and stamina < Giocatore.STAMINA_MASSIMA,
			"spinto %.0f, con l'àncora %.0f, stamina %.0f" % [spinto, con_ancora, stamina])
	var tasto_fuori := tasto_ancora != null and not tasto_ancora.visible
	_verifica("forze: fuori dalle forze niente àncora", not g.in_forza)
	_verifica("forze: il tasto «Àncora» a schermo c'è solo dentro una forza", tasto_dentro and tasto_fuori,
			"dentro %s, fuori nascosto %s" % [tasto_dentro, tasto_fuori])
	# Revisione 62 (10 C-17): la trazione tira verso il suo centro, da una parte e dall'altra.
	var tirati := []
	for centro_x: float in [900.0, 300.0]:
		g.global_position = Vector2(600, Stanza.PAVIMENTO - 1.0)
		g.velocity = Vector2.ZERO
		g.set("_v_forza", Vector2.ZERO)   # la spinta di prima ha la sua inerzia: ogni caso parte da fermo
		await _fotogrammi(4)
		st.forze_extra = [{"tipo": "trazione", "rett": Rect2(300, 300, 600, 220), "centro": Vector2(centro_x, Stanza.PAVIMENTO - 20.0),
				"forza": 600.0}]
		var xt := g.global_position.x
		await _fotogrammi(30)
		tirati.append(g.global_position.x - xt)
		st.forze_extra = []
		await _fotogrammi(4)
	_verifica("forze: la trazione tira chi gioca verso il suo centro", float(tirati[0]) > 15.0 and float(tirati[1]) < -15.0,
			"verso destra %.0f, verso sinistra %.0f" % [tirati[0], tirati[1]])
	g.stamina = Giocatore.STAMINA_MASSIMA
	for n: Variant in fermi:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _prova_figure_composte(g: Giocatore) -> void:
	# Figure a più pezzi (0.1.68, ROADMAP riga 11b): il kraken (tentacoli da sotto il pavimento) e l'idra (tre teste).
	var mancano: Array = []
	var attese := {"tentacolo": ["fermo", "sferza", "schianto", "punta", "colpito", "morte"],
		"collo_idra": ["fermo", "morso", "affondo", "colpito", "morte"], "corpo_idra": ["base"]}
	for foglio: String in attese:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		if d == null:
			mancano.append(foglio)
			continue
		for anim: String in attese[foglio]:
			if not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
				mancano.append("%s:%s" % [foglio, anim])
	var licenza := FileAccess.get_file_as_string("res://sorgenti3d/creature/LICENZA.txt")
	_verifica("figure a più pezzi: fogli del tentacolo, del collo e del corpo dell'idra, modello CC0 con la licenza",
			mancano.is_empty() and FileAccess.file_exists("res://sorgenti3d/creature/tentacolo.glb") and licenza.contains("tentacolo"), str(mancano))
	var livello: Dictionary = Livello.carica("cripta_prova")
	var nomi_stanze: Array = (livello.get("stanze", []) as Array).map(func(st: Dictionary) -> String: return String(st["nome"]))
	_verifica("figure a più pezzi: il livello di prova ha la voragine del kraken e la tana dell'idra",
			nomi_stanze.has("voragine") and nomi_stanze.has("tana_idra"), str(nomi_stanze))
	# Idra: tre teste, il corpo non si colpisce finché ne ha una; una testa tagliata ricresce una volta; tutte = morta.
	await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var idra := _bersaglio_colpi("idra", 230.0)
	idra.set_physics_process(true)
	await _fotogrammi(10)
	var teste_all_inizio: int = idra.pezzi_vivi()
	var invulnerabile := not idra.bersagliabile()
	# Chi si avvicina viene morso.
	var vita0 := g.vita
	g.global_position.x = idra.global_position.x - 70.0
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	var morso := g.vita < vita0
	g.global_position.x = idra.global_position.x - 240.0
	g.vita = Giocatore.VITA_MASSIMA
	var testa: Nemico = idra.pezzi_figura[0]
	testa.subisci(10, testa.global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(4)
	var dopo_taglio: int = idra.pezzi_vivi()
	var ricresciute := Rapporto.contatore("teste_ricresciute")
	for i in int(Nemico.RICRESCITA_IDRA * 60.0) + 60:
		await _fotogrammi(1)
	var ricresciuta: bool = idra.pezzi_vivi() == 3 and Rapporto.contatore("teste_ricresciute") == ricresciute + 1
	_verifica("idra: tre teste, corpo invulnerabile, morde chi si avvicina, una testa tagliata ricresce",
			teste_all_inizio == 3 and invulnerabile and morso and dopo_taglio == 2 and ricresciuta,
			"teste %d, invulnerabile %s, morso %s, dopo il taglio %d, ricresciuta %s" % [teste_all_inizio, invulnerabile, morso, dopo_taglio, ricresciuta])
	for n: Variant in idra.pezzi_figura:
		if is_instance_valid(n):
			(n as Nemico).subisci(10, (n as Nemico).global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	for i in 30:
		await _fotogrammi(1)
	_verifica("idra: tagliate tutte le teste insieme, muore", is_instance_valid(idra) and idra.stato == Nemico.Stato.MORTO,
			"stato %s" % (idra.stato if is_instance_valid(idra) else -1))
	await _fotogrammi(200)
	# Kraken: tre tentacoli dal pavimento, invisibile e invulnerabile lui; sferzano chi passa; tagliati tutti, muore.
	await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var kraken := _bersaglio_colpi("kraken", 240.0)
	kraken.set_physics_process(true)
	await _fotogrammi(10)
	var tentacoli: int = kraken.pezzi_vivi()
	# Nascosto nel buco non si vede e non si colpisce; chi sta sopra il buco non lo fa uscire.
	var centrale: Nemico = kraken.pezzi_figura[1]
	g.global_position.x = centrale.global_position.x + 4.0
	await _fotogrammi(40)
	var non_esce_sotto: bool = not centrale.sprite.visible and not centrale.subisci(1, centrale.global_position, 0.0, "mischia")
	g.global_position.x = kraken.global_position.x - 240.0
	await _fotogrammi(10)
	vita0 = g.vita
	g.global_position.x = kraken.global_position.x - 60.0
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	var sferzato := g.vita < vita0
	var uscito: bool = centrale.sprite.visible
	for n: Variant in kraken.pezzi_figura:
		if is_instance_valid(n):
			(n as Nemico).emergi()
			await _fotogrammi(2)
			(n as Nemico).subisci(10, (n as Nemico).global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	for i in 30:
		await _fotogrammi(1)
	_verifica("kraken: tre tentacoli, nascosto e invulnerabile, sferza chi passa, muore coi tentacoli",
			tentacoli == 3 and not kraken.sprite.visible and sferzato and kraken.stato == Nemico.Stato.MORTO,
			"tentacoli %d, visibile %s, sferzato %s, stato %s" % [tentacoli, kraken.sprite.visible, sferzato, kraken.stato])
	_verifica("kraken: il tentacolo resta nel buco (e non si colpisce) se chi gioca ci sta sopra, esce quando arriva accanto",
			non_esce_sotto and uscito, "non esce da sotto %s, uscito %s" % [non_esce_sotto, uscito])
	await _fotogrammi(200)
	g.vita = Giocatore.VITA_MASSIMA


func _prova_colpi_in_stato(g: Giocatore) -> void:
	# Riga 18a (fase 15.4): si colpisce nuotando e aggrappati alla parete, senza lasciare lo stato.
	var mancano: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/figure/protagonista.json"))
	var nomi: Array = []
	for a: Dictionary in (d as Dictionary).get("animazioni", []):
		nomi.append(a["nome"])
	for n in ["colpo_nuoto", "colpo_parete"]:
		if not nomi.has(n):
			mancano.append(n)
	var lettore: AnimationPlayer = g.sprite.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if lettore == null:
		mancano.append("lettore delle animazioni del manichino")   # revisione 62 (10 C-12): prima il controllo si saltava
	for c in ["KK_Colpo_Nuoto", "KK_Colpo_Parete"]:
		if lettore != null and not lettore.has_animation(c):
			mancano.append(c)
	_verifica("colpi in stato: animazioni del colpo nuotando e aggrappati nel manichino", mancano.is_empty(), str(mancano))
	# Nuotando: un nemico davanti nell'acqua prende il colpo e chi gioca resta a nuotare.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.set("respiro", Giocatore.RESPIRO_MASSIMO)
	var bersaglio := _bersaglio_colpi("pesce", 34.0)
	bersaglio.global_position = g.global_position + Vector2(34.0, -14.0)
	await _fotogrammi(2)
	var vita0 := bersaglio.vita
	await _tieni("attacca", 2)
	var restato := true
	for i in 40:
		await _fotogrammi(1)
		if i == 6:
			await _scatta("colpo_nuoto")
		if g.stato != Giocatore.Stato.NUOTO:
			restato = false
	_verifica("colpi in stato: nuotando si colpisce chi è davanti e si resta a nuotare", bersaglio.vita < vita0 and restato
			and not g.colpo_in_stato(), "vita %d -> %d, stato %s" % [vita0, bersaglio.vita, Giocatore.Stato.keys()[g.stato]])
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	# Aggrappati: sulla parete del pozzo un nemico accanto, verso fuori, prende il colpo; si resta sulla parete e
	# la stamina cala di più del solo restare appesi.
	var muro: Dictionary = Stanza.SCALABILI[1]
	var r: Rect2 = muro["rett"]
	var lato := int(muro["lato"])
	await _sposta(Vector2(r.position.x + (r.size.x * 0.5) - lato * 9.0, r.position.y + 260.0), lato)
	g.set("stamina", Giocatore.STAMINA_MASSIMA)
	g.call("_inizia_arrampicata")
	await _fotogrammi(20)
	var su_parete := g.aggrappato()
	var bat := _bersaglio_colpi("scheletro", -lato * 40.0)
	bat.global_position = g.global_position + Vector2(-lato * 40.0, 10.0)
	await _fotogrammi(2)
	var vita_b := bat.vita
	var stamina0 := g.stamina
	await _tieni("attacca", 2)
	var aggrappato := true
	for i in 40:
		await _fotogrammi(1)
		if i == 8:
			await _scatta("colpo_parete")
		if not g.aggrappato():
			aggrappato = false
	_verifica("colpi in stato: aggrappati si colpisce verso fuori, si resta sulla parete e costa stamina", su_parete and aggrappato
			and bat.vita < vita_b and stamina0 - g.stamina >= Giocatore.STAMINA_COLPO_PARETE,
			"sulla parete %s/%s, vita %d -> %d, stamina %.0f -> %.0f" % [su_parete, aggrappato, vita_b, bat.vita, stamina0, g.stamina])
	if is_instance_valid(bat):
		bat.queue_free()
	g.call("_stacca", false)
	await _fotogrammi(30)


func _prova_nemici_acqua_parete(g: Giocatore) -> void:
	# Riga 18b (fase 15.4, issue #16): il Sepolto insegue chi nuota e chi si arrampica, e lo colpisce da lì.
	var mancano: Array = []
	for foglio in ["scheletro", "saltatore"]:
		for nome in [foglio, foglio + "_x2"]:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
			for anim in ["nuota", "arrampica", "colpo_parete"]:
				if d == null or not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
					mancano.append("%s:%s" % [nome, anim])
	_verifica("nemici in acqua e sulla parete: fogli del Sepolto e del ghoul con nuoto, scalata e colpo dalla parete",
			mancano.is_empty(), str(mancano))
	# In acqua: chi gioca nuota fermo, il Sepolto entra, nuota verso di lui e lo colpisce.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("scheletro", 110.0)
	s.global_position = g.global_position + Vector2(110.0, -10.0)
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	var vita0 := g.vita
	var nuoto_visto := false
	var in_acqua_sempre := true
	var d0 := absf(s.global_position.x - g.global_position.x)
	var d_min := d0
	for i in 360:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if not is_instance_valid(s):
			break
		if i > 10 and not s.in_acqua:
			in_acqua_sempre = false
		if s.sprite.animazione == "nuota":
			if not nuoto_visto:
				await _fotogrammi(20)
				await _scatta("sepolto_nuota")
			nuoto_visto = true
		d_min = minf(d_min, absf(s.global_position.x - g.global_position.x))
		if g.vita < vita0:
			break
	_verifica("nemici in acqua: il Sepolto nuota verso chi nuota e lo colpisce in acqua", nuoto_visto and in_acqua_sempre
			and d_min < d0 - 30.0 and g.vita < vita0, "nuota %s, sempre in acqua %s, distanza %.0f -> %.0f, vita %d -> %d" % [
			nuoto_visto, in_acqua_sempre, d0, d_min, vita0, g.vita])
	if is_instance_valid(s):
		s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	# Sulla parete: chi gioca è aggrappato in alto sul pozzo; il Sepolto va alla parete, ci salta, sale e colpisce.
	var muro: Dictionary = Stanza.SCALABILI[1]
	var r: Rect2 = muro["rett"]
	var lato := int(muro["lato"])
	await _sposta(Vector2(r.get_center().x - lato * 9.0, r.position.y + 300.0), lato)
	g.set("stamina", Giocatore.STAMINA_MASSIMA)
	g.call("_inizia_arrampicata")
	await _fotogrammi(10)
	var s2 := _bersaglio_colpi("scheletro", 0.0)
	s2.global_position = Vector2(r.get_center().x - lato * 30.0, Stanza.PAVIMENTO_SOTTO)
	await _fotogrammi(2)
	s2.set_physics_process(true)
	s2.call("_cambia", Nemico.Stato.INSEGUE)
	var y0 := s2.global_position.y
	var salito := false
	var colpo_parete := false
	vita0 = g.vita
	for i in 600:
		await _fotogrammi(1)
		g.set("stamina", Giocatore.STAMINA_MASSIMA)
		if not g.aggrappato():
			g.call("_inizia_arrampicata")
		if not is_instance_valid(s2):
			break
		if s2.aggrappato and s2.global_position.y < y0 - 60.0:
			if not salito:
				await _scatta("sepolto_scala")
			salito = true
		if s2.sprite.animazione == "colpo_parete":
			if not colpo_parete:
				await _fotogrammi(5)
				await _scatta("sepolto_colpo_parete")
			colpo_parete = true
		if salito and g.vita < vita0:
			break
	_verifica("nemici sulla parete: il Sepolto si arrampica dietro a chi gioca e lo colpisce dalla parete", salito and colpo_parete
			and g.vita < vita0, "salito %s, colpo dalla parete %s, vita %d -> %d" % [salito, colpo_parete, vita0, g.vita])
	if is_instance_valid(s2):
		s2.queue_free()
	g.call("_stacca", false)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(30)
	await _prova_bordi_nemici()
	await _prova_fuori_dal_mondo()


func _prova_fuori_dal_mondo() -> void:
	# Controllo dei rapporti (Pixel 0.1.133): 1) i rinforzi chiamati accanto a un muro sottile nascono dalla parte di chi li
	# chiama, su un pavimento (prima a 30 px fissi, anche oltre la parete est del sotterraneo, larga 44 px, dove c'è il
	# vuoto); 2) un nemico che finisce sotto il fondo della stanza torna dove stava in piedi e il rapporto lo conta.
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	var s := _bersaglio_colpi("saltatore", 0.0)
	s.global_position = Vector2(1290.0, Stanza.PAVIMENTO_SOTTO)   # camera est del sotterraneo, contro la parete est
	await _fotogrammi(2)
	var dietro := s.posto_vicino(Vector2(30.0, -4.0), false)   # verso la parete: oltre c'è il vuoto
	var davanti := s.posto_vicino(Vector2(-30.0, -4.0), false)
	_verifica("i rinforzi nascono dalla parte giusta del muro, su un pavimento",
			dietro.x < 1300.0 and absf(dietro.y - (Stanza.PAVIMENTO_SOTTO - 4.0)) < 2.0
			and absf(davanti.x - 1260.0) < 1.0 and absf(davanti.y - (Stanza.PAVIMENTO_SOTTO - 4.0)) < 2.0,
			"verso la parete %s, verso la stanza %s" % [dietro, davanti])
	s.queue_free()
	var c := _bersaglio_colpi("scheletro", 0.0)
	c.global_position = Vector2(1500.0, Stanza.PAVIMENTO)
	await _fotogrammi(1)
	c.set_physics_process(true)
	await _fotogrammi(20)   # in piedi sul pavimento della galleria
	var prima := Rapporto.contatore("nemici_fuori_dal_mondo")
	c.global_position = Vector2(1500.0, Stanza.FONDO_SOTTO + 400.0)   # sotto il fondo, dove non c'è più niente
	await _fotogrammi(3)
	var tornato := is_instance_valid(c) and c.global_position.y <= Stanza.PAVIMENTO + 1.0 and absf(c.global_position.x - 1500.0) < 40.0
	_verifica("un nemico caduto fuori dal mondo torna dove stava in piedi, e il rapporto lo dice",
			tornato and Rapporto.contatore("nemici_fuori_dal_mondo") == prima + 1,
			"posizione %s, conteggio %d -> %d" % [c.global_position if is_instance_valid(c) else Vector2.INF, prima,
			Rapporto.contatore("nemici_fuori_dal_mondo")])
	if is_instance_valid(c):
		c.queue_free()
	for n: Node in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _blocco_di_prova(st: Stanza, x: float, largo: float, alto: float) -> StaticBody2D:
	# Un blocco di pietra solo fisico (senza disegno), appoggiato sul pavimento della cripta.
	var blocco := StaticBody2D.new()
	blocco.collision_layer = Effetti.S_MONDO
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = Vector2(largo, alto)
	forma.shape = rett
	blocco.add_child(forma)
	blocco.position = Vector2(x + largo * 0.5, Stanza.PAVIMENTO - alto * 0.5)
	st.add_child(blocco)
	return blocco


func _prova_bordi_nemici() -> void:
	# Controllo da capo (riga 18): i nemici che scalano si aggrappano ai bordi. 1) Chi gioca sta su un gradino alto 70 px:
	# il Sepolto ci arriva sotto, salta, afferra il bordo e si issa. 2) Un salto corto verso un muro di 110 px: afferra il
	# bordo in aria. 3) Colpito mentre si issa, cade.
	# Niente stanza nuova (le prove dopo usano questa): i nemici si fermano per la prova e poi tornano com'erano.
	var st: Stanza = _principale.stanza
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	var gradino := _blocco_di_prova(st, 700.0, 120.0, 70.0)
	await _fotogrammi(2)
	var g := _g()
	g.global_position = Vector2(770, Stanza.PAVIMENTO - 70.0)
	g.velocity = Vector2.ZERO
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)
	var s := _bersaglio_colpi("scheletro", -170.0)
	s.global_position = Vector2(560, Stanza.PAVIMENTO)
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.set("_ultimo_visto", g.global_position)   # l'ha visto salire sul gradino
	s.set("_ha_ricordo", true)
	var presi := Rapporto.contatore("bordi_presi_dai_nemici")
	var salti := Rapporto.contatore("salti_verso_un_bordo")
	var sopra := false
	var foto := false
	for i in 400:
		await _fotogrammi(1)
		g.global_position = Vector2(770, Stanza.PAVIMENTO - 70.0)   # chi gioca resta sul gradino
		g.velocity = Vector2.ZERO
		g.vita = Giocatore.VITA_MASSIMA
		if s.issata_in_corso() and not foto:
			foto = true
			await _fotogrammi(6)
			await _scatta("sepolto_issata")
		if s.is_on_floor() and s.global_position.y < Stanza.PAVIMENTO - 60.0 and not s.issata_in_corso():
			sopra = true
			break
	_verifica("nemici e bordi: il Sepolto salta verso il gradino di chi gioca, afferra il bordo e ci sale",
			sopra and Rapporto.contatore("salti_verso_un_bordo") > salti and Rapporto.contatore("bordi_presi_dai_nemici") > presi,
			"sopra %s, salti +%d, prese +%d, a %s" % [sopra, Rapporto.contatore("salti_verso_un_bordo") - salti,
			Rapporto.contatore("bordi_presi_dai_nemici") - presi, str(s.global_position.round())])
	s.queue_free()
	gradino.queue_free()
	await _fotogrammi(4)
	# 2) Salto corto contro un muro alto 110: in aria afferra il bordo.
	var muro := _blocco_di_prova(st, 700.0, 120.0, 110.0)
	g.global_position = Vector2(500, Stanza.PAVIMENTO)
	await _fotogrammi(4)
	var s2 := _bersaglio_colpi("scheletro", 0.0)
	s2.global_position = Vector2(700.0 - 8.0, Stanza.PAVIMENTO)
	s2.verso = 1
	await _fotogrammi(2)
	s2.set_physics_process(true)
	s2.call("_cambia", Nemico.Stato.INSEGUE)
	s2.set("_ultimo_visto", Vector2(800, Stanza.PAVIMENTO - 110.0))
	s2.set("_ha_ricordo", true)
	s2.velocity = Vector2(50.0, -390.0)
	var preso := false
	var colpito_cade := false
	for i in 90:
		await _fotogrammi(1)
		g.global_position = Vector2(800, Stanza.PAVIMENTO - 110.0)
		g.velocity = Vector2.ZERO
		if s2.issata_in_corso():
			preso = true
			# 3) Colpito mentre si issa: lascia il bordo e cade.
			s2.subisci(1, s2.global_position + Vector2(-20, -20), 100.0, "mischia", {"devia": true})   # devia: niente parata
			await _fotogrammi(30)
			colpito_cade = not s2.issata_in_corso() and s2.global_position.y > Stanza.PAVIMENTO - 20.0
			break
	_verifica("nemici e bordi: un salto corto afferra il bordo in aria; colpito mentre si issa, cade", preso and colpito_cade,
			"preso %s, colpito e caduto %s, a %s" % [preso, colpito_cade, str(s2.global_position.round())])
	if is_instance_valid(s2):
		s2.queue_free()
	muro.queue_free()
	await _fotogrammi(2)
	# 4) Salito, deve anche saper scendere: sul gradino con chi gioca sotto, scende e lo insegue (prima restava lassù per
	# sempre e la sua ondata non finiva più).
	var gradino2 := _blocco_di_prova(st, 700.0, 120.0, 70.0)
	await _fotogrammi(2)
	var s3 := _bersaglio_colpi("scheletro", 0.0)
	s3.global_position = Vector2(780.0, Stanza.PAVIMENTO - 70.0)
	s3.verso = -1
	await _fotogrammi(2)
	s3.set_physics_process(true)
	s3.call("_cambia", Nemico.Stato.INSEGUE)
	var sceso := false
	for i in 300:
		await _fotogrammi(1)
		g.global_position = Vector2(560, Stanza.PAVIMENTO)
		g.velocity = Vector2.ZERO
		g.vita = Giocatore.VITA_MASSIMA
		s3.set("_ultimo_visto", g.global_position)
		s3.set("_ha_ricordo", true)
		if s3.is_on_floor() and s3.global_position.y > Stanza.PAVIMENTO - 4.0:
			sceso = true
			break
	_verifica("nemici e bordi: salito su un gradino, inseguendo chi sta sotto ne scende", sceso, str(s3.global_position.round()))
	s3.queue_free()
	gradino2.queue_free()
	await _fotogrammi(2)
	for n: Variant in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	g.vita = Giocatore.VITA_MASSIMA


func _misura_tiro(colpo: Proiettile) -> Vector2:
	# Ingombro disegnato di un tiro (sprite e poligoni figli diretti, non scie né particelle), in metri.
	var r := Vector2.ZERO
	for f in colpo.get_children():
		var q := Vector2.ZERO
		if f is SpriteAnimato:
			var sp := f as SpriteAnimato
			q = Vector2(sp.dimensione()) * Vector2(absf(sp.scale.x / sp.scala_base.x), absf(sp.scale.y / sp.scala_base.y))
		elif f is Polygon2D:
			var pts := (f as Polygon2D).polygon
			var b := Rect2(pts[0], Vector2.ZERO)
			for pt in pts:
				b = b.expand(pt)
			q = b.size * (f as Polygon2D).scale.abs()
		r = r.max(q)
	return r / Stanza.PIXEL_PER_METRO


func _prova_npc_vivi(g: Giocatore) -> void:
	# Riga 59 (issue #25 punto 11): gli NPC non sono statuine. Si guarda solo ciò che si vede: posa, scala, verso,
	# posizione e scritta sopra la testa.
	var npc := get_tree().get_first_node_in_group("npc") as Npc
	_verifica("npc vivi: la Velata è nella cripta, viva", npc != null and npc.vita != null)
	if npc == null or npc.vita == null:
		return
	var v := npc.vita
	var quaderno_vero: Dictionary = Npc.quaderno().duplicate(true)
	var crescita_vera := Crescita.stato()
	var vita_vera := g.vita
	Crescita.ripristina_stato({})
	Memoria.quaderni[Npc.ID] = {"visite": 1}
	var testi: Dictionary = Dialogo.testi().get("frasi_npc", {})
	var vt: Dictionary = testi.get("velata", {})
	var lontano := npc.global_position + Vector2(-320, -4)
	g.position = lontano
	g.velocity = Vector2.ZERO
	g.vita = g.vita_massima()
	# Sveglia e tranquilla (nel giro breve il sogno è lungo e la routine può averla messa a dormire: una sola posa).
	v.stato = "attesa"
	v._t_stato = 10.0
	v._t_paura = 0.0
	await _fotogrammi(20)
	# 1. Da sola cambia nel tempo: fotogrammi e respiro.
	var fotogrammi := {}
	var scala_min := 99.0
	var scala_max := -99.0
	for i in 180:
		await _fotogrammi(1)
		fotogrammi[npc.sprite.fotogramma] = true
		scala_min = minf(scala_min, npc.sprite.scale.y / npc.sprite.scala_base.y)
		scala_max = maxf(scala_max, npc.sprite.scale.y / npc.sprite.scala_base.y)
	_verifica("npc vivi: la Velata da sola respira e si muove", fotogrammi.size() >= 4 and scala_max - scala_min > 0.02,
			"fotogrammi diversi %d, respiro %.3f" % [fotogrammi.size(), scala_max - scala_min])
	# 2. Routine (accelerata): cambia attività, resta vicina al suo posto.
	v.velocita_routine = 40.0
	var attivita := {}
	var animazioni := {}
	var piu_lontano := 0.0
	for i in 600:
		await _fotogrammi(1)
		attivita[v.stato] = true
		animazioni[npc.sprite.animazione] = true
		piu_lontano = maxf(piu_lontano, absf(npc.position.x - v.casa.x))
	v.velocita_routine = 1.0
	_verifica("npc vivi: routine (cambia attività e posa) senza allontanarsi dal suo posto",
			attivita.size() >= 3 and animazioni.size() >= 3 and piu_lontano <= Npc.Vita.LONTANO_DA_CASA + 1.0,
			"attività %s, animazioni %s, lontano %.0f px" % [attivita.keys(), animazioni.keys(), piu_lontano])
	# 3. Chi arriva: si gira verso di lui e lo saluta (la prima volta).
	v._ultimo_saluto = -1000.0
	var saluti0 := v.saluti
	g.position = npc.global_position + Vector2(60, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(15)
	var verso_destra := not npc.sprite.flip_h
	var saluto := v.testo_visibile()
	await _scatta("npc_vivi_saluto")
	g.position = npc.global_position + Vector2(-40, -4)   # la terrazza finisce 60 px a sinistra della Velata
	g.velocity = Vector2.ZERO
	await _fotogrammi(8)
	var verso_sinistra := npc.sprite.flip_h
	# Controllo da capo (Vincenzo, 01/12): accanto alla Velata la spada si abbassa (posa "calmo") e la sua frase sta
	# sullo strato dell'interfaccia (leggibile anche vicino alla torcia), sopra la sua testa sullo schermo.
	# Revisione 62 (10 C-12): i nemici svegli lì vicino si tolgono per un momento dal gruppo (prima, con uno che inseguiva,
	# il controllo passava senza guardare la posa).
	var tolti: Array = []
	for e: Node in get_tree().get_nodes_in_group("nemici"):
		var n := e as Nemico
		if n != null and n.stato not in [Nemico.Stato.DORME, Nemico.Stato.MORTO] \
				and n.global_position.distance_to(g.global_position) < maxf(Giocatore.CALMO_NEMICI, Giocatore.CALMO_SVEGLI) + 40.0:
			n.remove_from_group("nemici")
			tolti.append(n)
	for i in 30:   # la posa si decide ogni quarto di secondo
		await _fotogrammi(1)
		if g.calmo:
			break
	await _fotogrammi(2)
	var calma: bool = g.calmo and g.sprite.animazione == "calmo" and g.sprite.ha("calmo")
	for n: Variant in tolti:
		if is_instance_valid(n):
			(n as Node).add_to_group("nemici")
	_verifica("npc vivi: accanto alla Velata la spada si abbassa (posa calmo), non resta puntata contro di lei", calma,
			"calmo %s animazione %s, nemici tolti %d" % [g.calmo, g.sprite.animazione, tolti.size()])
	var testa_schermo := v.frase_su_schermo() if _principale.has_method("schermo_da_mondo") else true
	_verifica("npc vivi: la frase della Velata sta sullo strato dell'interfaccia, non nel mondo", testa_schermo)
	_verifica("npc vivi: si gira verso chi arriva e lo saluta con una frase", verso_destra and verso_sinistra
			and v.saluti == saluti0 + 1 and (vt.get("saluti", []) as Array).has(saluto),
			"destra %s sinistra %s saluti %d scritta «%s»" % [verso_destra, verso_sinistra, v.saluti - saluti0, saluto])
	g.position = npc.global_position + Vector2(60, -4)
	g.velocity = Vector2.ZERO
	# 4. Restando vicino, una frase d'ambiente entro una finestra di tempo (prima frase fra 4 e 8 s).
	var frasi0 := v.frasi_dette
	var attesa := 0
	while v.frasi_dette == frasi0 and attesa < 60 * 12:
		await _fotogrammi(10)
		attesa += 10
	await _fotogrammi(20)   # la scritta compare in un quarto di secondo
	var comuni: Array = vt.get("comuni", [])
	_verifica("npc vivi: vicino dice una frase d'ambiente breve, presto ma non subito",
			v.frasi_dette > frasi0 and attesa >= 60 * 3 and comuni.has(v.testo_visibile()) and v.testo_visibile().length() <= 45,
			"dopo %.1f s: «%s»" % [attesa / 60.0, v.testo_visibile()])
	# 5. Chi arriva armato e ferito: passo indietro, niente saluto.
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	v._ultimo_saluto = -1000.0
	saluti0 = v.saluti
	var passi0 := v.passi_indietro
	g.vita = 1
	npc.position.x = v.casa.x   # dopo la routine può essere a uno dei suoi posti
	var x0 := npc.position.x
	var libero := v._pavimento(x0 - Npc.Vita.PASSO_INDIETRO)
	g.position = npc.global_position + Vector2(50, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(40)
	var spostata := npc.position.x - x0
	_verifica("npc vivi: davanti a chi è armato e ferito fa un passo indietro", g.famiglia_arma() != "mani_nude"
			and v.passi_indietro == passi0 + 1 and v.saluti == saluti0 and (spostata <= -10.0 if libero else absf(spostata) > 2.0),
			"arma %s, spostata %.1f px (spazio dietro %s)" % [g.famiglia_arma(), spostata, libero])
	# 6. Tradita: fredda (niente saluto, si scosta) e frasi fredde.
	g.vita = g.vita_massima()
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	npc.position.x = v.casa.x
	Npc.quaderno()["tradito"] = true
	v._ultimo_saluto = -1000.0
	saluti0 = v.saluti
	passi0 = v.passi_indietro
	g.position = npc.global_position + Vector2(50, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(30)
	v._t_frase = 0.0
	await _fotogrammi(20)
	await _scatta("npc_vivi_fredda")
	_verifica("npc vivi: tradita non saluta, si scosta e parla fredda", v.saluti == saluti0 and v.passi_indietro == passi0 + 1
			and (vt.get("fredde", []) as Array).has(v.testo_visibile()), "saluti %d passi %d «%s»" % [v.saluti - saluti0,
			v.passi_indietro - passi0, v.testo_visibile()])
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	npc.position.x = v.casa.x
	# 7. Ospite del rifugio: chi sta male resta seduto e chino; chi sta bene no.
	var o := Ospite.new()
	o.id = "cantore"
	o.nel_rifugio = true
	o.position = npc.position + Vector2(0, 0)
	_principale.stanza.add_child(o)
	await _fotogrammi(5)
	var medie := []
	for umore: int in [80, 10]:
		Ospiti.stato("cantore")["umore"] = umore
		o.vita.stato = "attesa"
		o.vita._t_stato = 100.0
		await _fotogrammi(60)
		medie.append([o.sprite.animazione, o.sprite.fotogramma, absf(o.sprite.rotation)])
	_verifica("npc vivi: l'ospite triste resta seduto e chino", medie[1][1] < medie[0][1] and medie[1][2] > medie[0][2] + 0.05,
			"contento %s, triste %s" % [medie[0], medie[1]])
	o.queue_free()
	# 8. Il viandante ferito (una sola posa nel foglio): respira e si stringe la ferita.
	var w := Viandante.new()
	w.position = npc.position
	_principale.stanza.add_child(w)
	await _fotogrammi(5)
	var rot := []
	for i in 120:
		await _fotogrammi(1)
		rot.append(w.sprite.rotation)
	_verifica("npc vivi: il viandante ferito non è una statua", (rot.max() as float) - (rot.min() as float) > 0.03,
			"oscillazione %.3f rad" % [(rot.max() as float) - (rot.min() as float)])
	w.queue_free()
	Memoria.quaderni[Npc.ID] = quaderno_vero
	Crescita.ripristina_stato(crescita_vera)
	g.vita = vita_vera
	await _fotogrammi(2)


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


func _prova_mondo_vivo(g: Giocatore) -> void:
	# Riga 58 (issue #25 punto 10): niente di fermo nel mondo. Drappi, edera, gabbie e lampadari si muovono col vento;
	# topi che zampettano e scappano da chi gioca; gocce dai soffitti; vita lontana negli sfondi; particelle d'ambiente
	# sulla scheda video.
	var st: Stanza = _principale.stanza
	var mossi := get_tree().get_nodes_in_group("mossi_dal_vento")
	var col_vento := mossi.filter(func(n: Node) -> bool: return (n as CanvasItem).material is ShaderMaterial \
			and ((n as CanvasItem).material as ShaderMaterial).shader.code.contains("VERTEX.x +="))
	_verifica("mondo vivo: drappi, edera, gabbie e lampadari mossi dal vento", mossi.size() >= 6 and col_vento.size() == mossi.size(),
			"%d mossi" % mossi.size())
	var topi := get_tree().get_nodes_in_group("topi")
	var topo: Topo = null
	for t: Node in topi:
		if st.is_ancestor_of(t):
			topo = t
			break
	var scappa := false
	if topo != null:
		var x0 := topo.position.x
		await _fotogrammi(60)
		var si_muove: bool = absf(topo.position.x - x0) > 0.5 or float(topo.get("_pausa")) > 0.0
		g.global_position = topo.global_position + Vector2(-40.0, 0.0)
		await _fotogrammi(10)
		scappa = topo.in_fuga and si_muove
	_verifica("mondo vivo: ci sono topi e scappano quando arrivi", topi.size() >= 2 and scappa, "%d topi" % topi.size())
	var gocce := get_tree().get_nodes_in_group("gocce")
	_verifica("mondo vivo: gocce che cadono dai soffitti (scheda video)", gocce.size() >= 3
			and gocce.all(func(n: Node) -> bool: return n is GPUParticles2D and (n as GPUParticles2D).emitting), "%d" % gocce.size())
	var lontana := get_tree().get_nodes_in_group("vita_lontana").size()
	var lanterne := 0
	if is_instance_valid(st.sfondo_3d):
		lanterne = (st.sfondo_3d.get("_lanterne") as Array).size()
	_verifica("mondo vivo: vita lontana negli sfondi (corvi negli strati 2D o lanterne nella sala 3D)", lontana >= 2 or lanterne >= 2,
			"%d corvi, %d lanterne" % [lontana, lanterne])
	var cenere := st.get_node_or_null("Cenere")
	_verifica("mondo vivo: cenere e pulviscolo sulla scheda video", cenere is GPUParticles2D and st.get("_pulviscolo") is GPUParticles2D, "")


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


func _prova_scritte_brevi(_g_: Giocatore) -> void:
	# Riga 52 (issue #25): le scritte a comparsa sui nemici sono una riga breve; i dettagli si leggono nel bestiario.
	var rec := {"id": "prova52", "nome": "Ossa", "titolo": "lo Sfregiato", "tipo": "scheletro", "esito": "sconfitta",
			"incontri": 0, "lezione": "aspetta", "arma_nemica": "spada", "capacita": ["parata", "combo"], "potere": 2,
			"vittorie": 1, "sconfitte": 1}
	Memoria.nemesi.append(rec)
	var testo := Memoria.incontro(rec)
	var bestiario: String = _principale.menu.call("testo_bestiario")
	Memoria.nemesi.erase(rec)
	_verifica("scritte: l'incontro con una nemesi è una riga breve (nome, frase, cosa ha imparato in poche parole)",
			not testo.contains("\n") and testo.length() <= 90 and testo.contains("colpisce due volte"), "%d: %s" % [testo.length(), testo])
	_verifica("scritte: i dettagli della nemesi restano nel bestiario", bestiario.contains("Ha imparato a parare")
			and bestiario.contains("difende meglio da: spada"), bestiario.right(200))
	var piu_lunga := 0
	for tipo: String in Memoria.FRASI["vittoria"]:
		for esito: String in ["vittoria", "sconfitta"]:
			for f: String in Memoria.FRASI[esito].get(tipo, []):
				piu_lunga = maxi(piu_lunga, f.length())
	_verifica("scritte: le frasi delle nemesi sono corte (al massimo 36 lettere)", piu_lunga <= 36, str(piu_lunga))
	# Il caso peggiore: il nome più lungo, il titolo più lungo, la frase più lunga e l'"imparato" più lungo in una riga.
	var nome_max := 0
	for a: String in Memoria.NOMI_A:
		for b: String in Memoria.NOMI_B:
			nome_max = maxi(nome_max, ("%s %s" % [a, b]).length())
	var titolo_max := 0
	for t: String in Memoria.TITOLI_VINCITORE + Memoria.TITOLI_VINTO:
		titolo_max = maxi(titolo_max, t.length())
	var imparato_max := 0
	for v: String in Memoria.IMPARATO_BREVE.values():
		imparato_max = maxi(imparato_max, v.length())
	var peggiore := nome_max + 3 + piu_lunga + 4 + imparato_max
	_verifica("scritte: anche col nome più lungo la scritta della nemesi resta corta (al massimo 85 lettere)", peggiore <= 85, str(peggiore))
	var sussurri: Array = Dialogo.testi().get("sussurri", [])
	_verifica("scritte: a ogni sogno nuovo un sussurro diverso del Dormiente (più storia)", sussurri.size() >= 30
			and sussurri.all(func(x: String) -> bool: return x.length() <= 70), str(sussurri.size()))


func _prova_tiri_con_arma(g: Giocatore) -> void:
	# Riga 51 (issue #25): si tira solo con l'arma giusta in mano; il tasto Arma cambia l'arma; l'HUD mostra solo il suo tiro;
	# con l'arco la sinistra non tiene lo scudo; forzieri e barili danno solo le munizioni dell'arma in mano.
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")
	var mano_prima: String = Equipaggiamento.indossati.get("mano_sinistra", "")
	var hud = _principale.hud
	var attesi := {"spada_viandante": "", "spadone": "", "pugnale": "", "bipenne": "ascia", "mani_nude": "", "ascia": "ascia",
			"bastone": "magia", "bacchetta": "magia", "balestra": "dardi", "arco": "frecce"}
	var sbagliati: Array = []
	for id: String in attesi:
		Equipaggiamento.indossa("arma", id)
		hud.call("_su_armi")
		var testo := String(hud.testo_armi())
		var tira_visibile: bool = ((hud.get("_pulsanti") as Dictionary)["tira"]["nodo"] as TouchScreenButton).visible
		var ok: bool = g.arma_distanza == attesi[id] and (attesi[id] != "" or not g.puo_tirare()) \
				and (testo.contains("[") == (attesi[id] != "")) and tira_visibile == (attesi[id] != "")
		if not ok:
			sbagliati.append("%s -> %s (%s)" % [id, g.arma_distanza, testo])
	_verifica("tiri: solo con l'arma giusta in mano (bastone e bacchetta magia, balestra dardi, arco frecce, ascia l'ascia)",
			sbagliati.is_empty(), str(sbagliati))
	# Controllo da capo (riga 51): si tira davvero, col tasto. Con la balestra parte un dardo, con la spada niente.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var partiti := {}
	for id: String in ["balestra", "spada_viandante"]:
		Equipaggiamento.indossa("arma", id)
		g.munizioni["dardi"] = 6
		g.energia = Giocatore.ENERGIA_MASSIMA
		for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
			t.queue_free()
		await _fotogrammi(2)
		_rilascia_tutto()
		await _tocca("tira")
		var visti := 0
		for i in 40:
			await _fotogrammi(1)
			visti = maxi(visti, get_tree().get_nodes_in_group("tiri_eroe").size())
		partiti[id] = visti
	_verifica("tiri: col tasto Tira la balestra tira un dardo, la spada niente", partiti["balestra"] >= 1 and partiti["spada_viandante"] == 0,
			str(partiti))
	Equipaggiamento.indossa("arma", "spada_viandante")
	var prima: String = Equipaggiamento.indossati["arma"]
	g.cambia_arma()
	var piccoli: Array = []
	for fam: String in Armi.FAMIGLIE:
		hud.call("_scrivi_tasto", "cambia_arma", Armi.NOMI_TASTO[fam])
		var scritta := ((hud.get("_pulsanti") as Dictionary)["cambia_arma"]["nodo"] as TouchScreenButton).get_child(0) as Label
		if scritta.get_theme_font_size("font_size") < 26:
			piccoli.append("%s %d" % [Armi.NOMI_TASTO[fam], scritta.get_theme_font_size("font_size")])
	_verifica("tiri: ogni arma ha un nome corto sul tasto Arma, leggibile (carattere almeno 26)", piccoli.is_empty(), str(piccoli))
	hud.call("_su_armi")
	_verifica("tiri: il tasto Arma cambia l'arma in mano", Equipaggiamento.indossati["arma"] != prima
			and g.armi_a_disposizione().has(Equipaggiamento.indossati["arma"]), "%s -> %s" % [prima, Equipaggiamento.indossati["arma"]])
	g.arma_distanza = "frecce"
	_verifica("tiri: chi sceglie le frecce impugna l'arco", Equipaggiamento.indossati["arma"] == "arco")
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	var scudo_con_arco := Equipaggiamento.mano_sinistra()
	Equipaggiamento.indossa("arma", "spada_viandante")
	_verifica("tiri: con l'arco in mano lo scudo resta riposto", scudo_con_arco == "mano_vuota"
			and Equipaggiamento.mano_sinistra() == "scudo_tondo", scudo_con_arco)
	var caso := RandomNumberGenerator.new()
	caso.seed = 51
	var munizioni_sbagliate := 0
	for i in 200:
		for voce: Dictionary in Bottino.per_forziere(i % 2 == 0, caso, "dardi"):
			if voce["cosa"] == "frecce":
				munizioni_sbagliate += 1
		for voce: Dictionary in Bottino.per_forziere(false, caso, ""):
			if voce["cosa"] in ["dardi", "frecce"]:
				munizioni_sbagliate += 1
	_verifica("tiri: i forzieri danno solo le munizioni dell'arma in mano", munizioni_sbagliate == 0, str(munizioni_sbagliate))
	Equipaggiamento.indossa("arma", arma_prima)
	Equipaggiamento.indossa("mano_sinistra", mano_prima)
	hud.call("_su_armi")


func _prova_misure_proiettili(g: Giocatore) -> void:
	# Riga 50 (issue #25: "sembrano missili lanciati da un carro armato"): ogni tiro a misura vera rispetto a chi gioca
	# (alto 1,8 m = 45 px). [tipo, autore, pesante, cerca, carica, lunghezza minima e massima in metri, spessore massimo].
	var casi := [["freccia_eroe", null, false, false, 0.0, 0.65, 0.85, 0.2], ["dardo", null, false, false, 0.0, 0.32, 0.48, 0.2],
			["freccia", g, false, false, 0.0, 0.32, 0.48, 0.2], ["freccia", g, true, false, 0.0, 0.32, 0.48, 0.3],
			["freccia", null, false, false, 0.0, 0.32, 0.48, 0.2], ["ascia_eroe", null, false, false, 0.0, 0.15, 0.55, 0.55],
			["magia_eroe", null, false, false, 0.0, 0.15, 0.45, 0.45], ["magia_eroe", null, false, false, 30.0, 0.15, 0.7, 0.7],
			["sfera", g, false, false, 0.0, 0.15, 0.45, 0.45], ["sfera", g, false, true, 0.0, 0.15, 0.6, 0.6],
			["piuma", g, false, false, 0.0, 0.2, 0.5, 0.2]]
	var storte: Array = []
	var viste: Array = []
	for c: Array in casi:
		var colpo := Proiettile.new()
		colpo.tipo = c[0]
		colpo.autore = c[1]
		colpo.pesante = c[2]
		if c[3]:
			colpo.cerca = g
		colpo.raggio_esplosione = c[4]
		colpo.velocita = Vector2(-100, 0)
		colpo.position = g.position + Vector2(0, -400)
		_principale.stanza.add_child(colpo)
		var m := _misura_tiro(colpo)
		colpo.queue_free()
		var nome := "%s%s%s" % [c[0], " pesante" if c[2] else (" cercante" if c[3] else ""), " carica" if c[4] > 0.0 else ""]
		viste.append("%s %.2fx%.2f" % [nome, m.x, m.y])
		if maxf(m.x, m.y) < float(c[5]) or maxf(m.x, m.y) > float(c[6]) or minf(m.x, m.y) > float(c[7]):
			storte.append(viste[-1])
	_verifica("tiri a misura vera rispetto a chi gioca (freccia 70-80 cm, dardi 35-45 cm, sottili; sfere, ascia e piuma piccole)",
			storte.is_empty(), "storte %s; tutte %s" % [storte, viste])


func _prova_proiettili(g: Giocatore) -> void:
	# Riga 19 (fase 15.7): l'ascia da lancio colpisce e torna in mano; il dardo rimbalza sui muri e passa fra le sbarre
	# delle grate; nuotando si tira senza smettere di nuotare.
	var st: Stanza = _principale.stanza
	var mancano: Array = []
	for nome in ["ascia_lancio", "ascia_lancio_x2"]:
		if not FileAccess.file_exists("res://arte/sprite/%s.png" % nome):
			mancano.append(nome)
	_verifica("proiettili: foglio dell'ascia in volo", mancano.is_empty(), str(mancano))
	# Ascia: parte, colpisce, e mentre vola non se ne tira un'altra; poi torna in mano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")   # riga 51: si rimette l'arma in mano
	g.arma_distanza = "ascia"
	g.ascia_in_volo = false
	var bersaglio := _bersaglio_colpi("scheletro", 110.0)
	await _fotogrammi(3)
	var vita0 := bersaglio.vita
	await _tieni("tira", 2)
	var in_volo := false
	var bloccata := false
	var tornata := false
	for i in 300:
		await _fotogrammi(1)
		if g.ascia_in_volo:
			in_volo = true
			if not g.puo_tirare():
				bloccata = true
		elif in_volo:
			tornata = true
			break
	_verifica("proiettili: l'ascia colpisce, non se ne tira un'altra finché vola, poi torna in mano", in_volo and bloccata
			and tornata and is_instance_valid(bersaglio) and bersaglio.vita < vita0 and g.puo_tirare("ascia"),
			"in volo %s, bloccata %s, tornata %s, vita %d -> %d" % [in_volo, bloccata, tornata, vita0,
			bersaglio.vita if is_instance_valid(bersaglio) else -1])
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	Equipaggiamento.indossa("arma", arma_prima)
	# Dardo che rimbalza: lanciato contro un muro torna indietro invece di spegnersi.
	var rimbalzi0 := Rapporto.contatore("rimbalzi_tiri")
	var d := Proiettile.new()
	d.tipo = "dardo"
	d.rimbalzi = 1
	d.gravita = 0.0
	d.autore = g
	d.velocita = Vector2(380, 0)
	d.position = Vector2(2050, 440)   # contro lo zoccolo della torre (blocco da x 2112, y 384-480)
	st.add_child(d)
	var tornato := false
	for i in 40:
		await _fotogrammi(1)
		if is_instance_valid(d) and d.velocita.x < 0.0:
			tornato = true
			break
	_verifica("proiettili: il dardo rimbalza sul muro", tornato and Rapporto.contatore("rimbalzi_tiri") > rimbalzi0,
			"tornato %s, rimbalzi %d" % [tornato, Rapporto.contatore("rimbalzi_tiri") - rimbalzi0])
	# Piccolo: passa fra le sbarre di una grata chiusa; una freccia invece si ferma.
	var grata: Porta = null
	for m: Variant in st.meccanismi.values():
		if m is Porta and (m as Porta).foglio != "" and not (m as Porta).aperta:
			grata = m
			break
	if grata == null:
		_verifica("proiettili: una grata chiusa per la prova", false, "nessuna grata chiusa")
	else:
		var y := grata.global_position.y - grata.misura.y * 0.5
		var piccolo := Proiettile.new()
		piccolo.tipo = "dardo"
		piccolo.piccolo = true
		piccolo.gravita = 0.0
		piccolo.autore = g
		piccolo.velocita = Vector2(300, 0)
		piccolo.position = Vector2(grata.global_position.x - 40.0, y)
		var freccia := Proiettile.new()
		freccia.tipo = "freccia_eroe"
		freccia.gravita = 0.0
		freccia.autore = g
		freccia.velocita = Vector2(300, 0)
		freccia.position = Vector2(grata.global_position.x - 40.0, y + 6.0)
		st.add_child(piccolo)
		st.add_child(freccia)
		var oltre := false
		var freccia_oltre := false
		for i in 30:
			await _fotogrammi(1)
			if is_instance_valid(piccolo) and piccolo.global_position.x > grata.global_position.x + 14.0:
				oltre = true
			if is_instance_valid(freccia) and freccia.global_position.x > grata.global_position.x + 14.0:
				freccia_oltre = true
		_verifica("proiettili: il dardo passa fra le sbarre della grata, la freccia no", oltre and not freccia_oltre,
				"dardo oltre %s, freccia oltre %s (grata %s)" % [oltre, freccia_oltre, grata.nome])
	# Nuotando si tira e si resta a nuotare.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.set("respiro", Giocatore.RESPIRO_MASSIMO)
	g.arma_distanza = "magia"
	g.energia = Giocatore.ENERGIA_MASSIMA
	var tiri0 := Rapporto.contatore("tiri_nuoto")
	await _fotogrammi(30)   # la pausa fra due tiri (0,4 s) e l'ingresso in acqua
	await _tieni("tira", 2)
	await _fotogrammi(3)
	var partito := Rapporto.contatore("tiri_nuoto") > tiri0
	_verifica("proiettili: nuotando si tira e si resta a nuotare", partito and g.stato == Giocatore.Stato.NUOTO,
			"tiro partito %s, stato %s" % [partito, Giocatore.Stato.keys()[g.stato]])
	Equipaggiamento.indossa("arma", arma_prima)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_eventi(g: Giocatore) -> void:
	# Riga 20 (fase 15.8): terremoto annunciato (polvere e ombre a terra) prima dei sassi; faro che passa e illumina;
	# ponte che si annuncia e poi beccheggia portando chi ci sta sopra.
	var st: Stanza = _principale.stanza
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var t := st.aggiungi_evento({"tipo": "terremoto", "rett": Rect2(560, Stanza.PAVIMENTO - 220, 80, 200), "ogni": [60, 60],
			"detriti": 1, "avviso": 1.2})
	await _fotogrammi(2)
	t.scuoti_ora()
	await _fotogrammi(2)
	var punti: Array = t.punti_di_caduta()
	if not punti.is_empty():
		g.global_position = punti[0] as Vector2   # proprio sull'ombra
	var avviso_f := 0
	var vita0 := g.vita
	for i in 180:
		await _fotogrammi(1)
		if t.in_avviso():
			avviso_f += 1
		if g.vita < vita0:
			break
	_verifica("eventi: il terremoto si annuncia per più di un secondo, poi il sasso cade dove c'era l'ombra e ferisce",
			avviso_f >= 60 and g.vita < vita0, "avviso %d fotogrammi, vita %d -> %d" % [avviso_f, vita0, g.vita])
	# Controllo da capo (riga 20): il masso grande resta a terra come maceria (prima tutto spariva dopo 4 s); a colpi si rompe.
	g.global_position = Vector2(480, Stanza.PAVIMENTO)
	for i in 120:
		await _fotogrammi(1)
		if not t.macerie().is_empty():
			break
	await _fotogrammi(60 * 6)
	var rimaste: Array = t.macerie()
	var rotta := false
	if not rimaste.is_empty():
		var m := rimaste[0] as Rompibile
		m.subisci(1, m.global_position + Vector2(-20, 0), 0.0)
		m.subisci(1, m.global_position + Vector2(-20, 0), 0.0)
		await _fotogrammi(3)
		rotta = not is_instance_valid(m)
	_verifica("eventi: il soffitto crollato resta come maceria e si rompe a colpi", rimaste.size() == 1 and rotta,
			"macerie %d, rotta %s" % [rimaste.size(), rotta])
	st.eventi.erase(t)
	t.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	# Faro: un punto sotto il fascio è a volte illuminato e a volte no.
	var f := st.aggiungi_evento({"tipo": "faro", "centro": Vector2(600, Stanza.PAVIMENTO - 220), "raggio": 320, "periodo": 3.0,
			"apertura": 0.2, "ampiezza": 0.9})
	var punto := Vector2(720, Stanza.PAVIMENTO - 20)
	var acceso := 0
	var spento := 0
	for i in 200:
		await _fotogrammi(1)
		if f.illumina(punto):
			acceso += 1
		else:
			spento += 1
	_verifica("eventi: il fascio del faro passa e illumina a tratti", acceso > 5 and spento > 5 and (acceso < 200),
			"acceso %d, spento %d" % [acceso, spento])
	st.eventi.erase(f)
	f.queue_free()
	# Ponte che beccheggia: chi ci sta sopra resta sopra e si muove con lui; prima scricchiola (avviso).
	var p := st.aggiungi_evento({"tipo": "beccheggio", "ponte": [540.0, Stanza.PAVIMENTO - 70.0, 120.0], "ampiezza": 8.0,
			"inclina": 6.0, "periodo": 0.6, "avviso": 0.4, "durata": 1.8})
	await _fotogrammi(2)
	g.global_position = Vector2(600, Stanza.PAVIMENTO - 72.0)
	g.velocity = Vector2.ZERO
	var avviso_visto := false
	var onda_dopo_avviso := false
	var y_min := INF
	var y_max := -INF
	var caduto := false
	for i in 220:
		await _fotogrammi(1)
		if p.in_avviso_onda():
			avviso_visto = true
		if p.in_onda():
			onda_dopo_avviso = onda_dopo_avviso or avviso_visto
			y_min = minf(y_min, p.ponte.position.y)
			y_max = maxf(y_max, p.ponte.position.y)
		if g.global_position.y > Stanza.PAVIMENTO - 20.0:
			caduto = true
	_verifica("eventi: il ponte scricchiola, poi beccheggia e chi è sopra resta sopra", onda_dopo_avviso and y_max - y_min > 5.0
			and not caduto, "avviso poi onda %s, escursione %.1f, caduto %s" % [onda_dopo_avviso, y_max - y_min, caduto])
	st.eventi.erase(p)
	p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_finti(g: Giocatore) -> void:
	# Riga 21 (fase 15.9): riflessi nell'acqua legati alla grafica; piattaforma finta che non regge, figura finta che
	# svanisce, pietra veggente che rivela per qualche secondo.
	var st: Stanza = _principale.stanza
	var acqua: Node = null
	for a: Node in get_tree().get_nodes_in_group("acque"):
		if st.is_ancestor_of(a) and not bool(a.get("pericolo")):
			acqua = a
			break
	var prima: Variant = Impostazioni.leggi("grafica/riflessi")
	Impostazioni.scrivi("grafica/riflessi", 1)
	Dispositivo.applica()
	await _fotogrammi(2)
	var acceso: bool = acqua != null and bool(acqua.call("riflessi"))
	Impostazioni.scrivi("grafica/riflessi", 0)
	Dispositivo.applica()
	await _fotogrammi(2)
	var spento: bool = acqua != null and not bool(acqua.call("riflessi"))
	Impostazioni.scrivi("grafica/riflessi", prima)
	Dispositivo.applica()
	_verifica("finti: i riflessi nell'acqua si accendono e si spengono con la grafica", acceso and spento,
			"acqua %s, acceso %s, spento %s" % [acqua != null, acceso, spento])
	# Piattaforma finta: chi ci salta sopra la attraversa.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var finta := st.aggiungi_finto("piattaforma", Rect2(560, Stanza.PAVIMENTO - 80, 96, 8))
	g.global_position = Vector2(608, Stanza.PAVIMENTO - 120)
	g.velocity = Vector2.ZERO
	await _fotogrammi(60)
	var attraversata := g.global_position.y > Stanza.PAVIMENTO - 10.0
	# Pietra veggente: guardandola i finti si rivelano, poi tornano come prima; la pietra si ricarica.
	var pietra := st.aggiungi_veggente(Vector2(660, Stanza.PAVIMENTO))
	await _fotogrammi(2)
	var poteva := pietra.puo_interagire()
	pietra.interagisci(g)
	await _fotogrammi(2)
	var rivelata := finta.rivelato()
	var scarica := not pietra.puo_interagire()
	for i in int((Veggente.RIVELA + 0.5) * 60):
		await _fotogrammi(1)
	var tornata := not finta.rivelato()
	_verifica("finti: la piattaforma finta non regge; la pietra veggente la rivela per qualche secondo e poi si ricarica",
			attraversata and poteva and rivelata and scarica and tornata, "attraversata %s, rivelata %s, scarica %s, tornata %s" % [
			attraversata, rivelata, scarica, tornata])
	# Figura finta: avvicinandosi svanisce.
	var figura := st.aggiungi_finto("figura", Rect2(Vector2(700, Stanza.PAVIMENTO), Vector2(-1, 0)))
	await _fotogrammi(5)
	var vista := figura.visible
	g.global_position = Vector2(680, Stanza.PAVIMENTO)
	await _fotogrammi(60)
	_verifica("finti: la figura finta svanisce quando ci si avvicina", vista and not figura.visible, "vista %s, ancora visibile %s" % [
			vista, figura.visible])
	# Revisione 62 (10 C-17): il muro finto si attraversa camminando e, mentre ci si è dentro, si vede appena.
	var fermi_muro: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).global_position.distance_to(Vector2(700, Stanza.PAVIMENTO)) < 300.0 and not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermi_muro.append(n)
	await _sposta(Vector2(640, Stanza.PAVIMENTO), 1)
	var muro := st.aggiungi_finto("muro", Rect2(690, Stanza.PAVIMENTO - 96, 32, 96))
	await _fotogrammi(3)
	var alfa_min := 1.0
	Input.action_press("destra")
	for i in 90:
		await _fotogrammi(1)
		alfa_min = minf(alfa_min, muro.modulate.a)
		if g.global_position.x > 760.0:
			break
	Input.action_release("destra")
	var passato := g.global_position.x > 730.0
	for n: Variant in fermi_muro:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	_verifica("finti: il muro finto si attraversa e dentro si vede appena", passato and alfa_min < 0.6,
			"x %.0f, trasparenza minima %.2f" % [g.global_position.x, alfa_min])
	muro.queue_free()
	for n: Node in [finta, pietra, figura]:
		if is_instance_valid(n):
			n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_arena(g: Giocatore) -> void:
	# Riga 22 (fase 15.10): entrando le porte si chiudono; due ondate (la seconda arriva quando cade l'ultimo della prima);
	# la parete avanza mentre si combatte; vinta l'ultima le porte si riaprono. Poi: porte chiuse da un custode.
	var st: Stanza = _principale.stanza
	var def: Dictionary = Livello.carica("cripta_prova")
	def["traccia"] = ["ingresso", "arena", "uscita"]
	var liv := Livello.costruisci(def, 3)
	var nel_livello: bool = (liv.get("arene", []) as Array).size() == 1 and ((liv["arene"][0] as Dictionary)["rett"] as Rect2).size.x > 0.0
	_verifica("arena: la stanza arena del livello porta porte, ondate e parete nel mondo", nel_livello)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var a := st.aggiungi_arena({"rett": Rect2(420, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[400.0, float(Stanza.PAVIMENTO), 70.0],
			[840.0, float(Stanza.PAVIMENTO), 70.0]], "ondate": [[["scheletro", 760.0, float(Stanza.PAVIMENTO)]],
			[["scheletro", 790.0, float(Stanza.PAVIMENTO)]]], "evocati": true,
			"stringe": {"lato": 1, "x": 830.0, "fino": 700.0, "velocita": 40.0}})   # 790: dietro la parete quando arriva
	await _fotogrammi(10)
	var aperte_prima := not a.porte_chiuse()
	g.global_position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var chiuse := a.porte_chiuse() and a.stato == "chiusa" and a.ondata == 1
	var largo0 := a.larghezza_libera()
	await _fotogrammi(90)
	var stretta := a.larghezza_libera() < largo0 - 20.0
	await _scatta("arena_chiusa")
	var gx := g.global_position.x
	g.global_position.x = 440.0
	await _fotogrammi(20)
	await _scatta("arena_porta")
	g.global_position.x = gx
	# Prima ondata battuta: arriva la seconda.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			(n as Nemico).subisci(99, (n as Nemico).global_position + Vector2(10, 0), 0.0, "tiro")
	var seconda := false
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.ondata == 2:
			seconda = true
			break
	await _fotogrammi(10)
	# Revisione 62 (grave 5): la seconda ondata nasce sempre nella parte libera, mai dietro o dentro la parete che avanza.
	var dietro: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena") and (n as Nemico).global_position.x > float(a.get("_muro_x")) - 16.0:
			dietro.append((n as Nemico).global_position.x)
	_verifica("arena: la seconda ondata nasce davanti alla parete che avanza", seconda and dietro.is_empty(),
			"parete a %.0f, nemici dietro %s" % [float(a.get("_muro_x")), dietro])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			(n as Nemico).subisci(99, (n as Nemico).global_position + Vector2(10, 0), 0.0, "tiro")
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato == "finita":
			break
	await _fotogrammi(60)
	_verifica("arena: entrando le porte si chiudono, la parete avanza, due ondate, poi le porte si riaprono", aperte_prima and chiuse
			and stretta and seconda and a.stato == "finita" and not a.porte_chiuse(),
			"aperte prima %s, chiuse %s, stretta %s (%.0f -> %.0f), seconda %s, stato %s" % [aperte_prima, chiuse, stretta, largo0,
			a.larghezza_libera(), seconda, a.stato])
	# 62e: finita l'arena, dove stava la parete si passa (prima restava solida davanti alla porta: chiusi dentro).
	for i in 300:
		if a.get("_muro") == null:
			break
		await _fotogrammi(1)
	var raggio := PhysicsRayQueryParameters2D.create(Vector2(790, Stanza.PAVIMENTO - 30), Vector2(870, Stanza.PAVIMENTO - 30),
			Effetti.S_MONDO)
	var urto := g.get_world_2d().direct_space_state.intersect_ray(raggio)
	_verifica("arena: vinta, la parete che stringeva non chiude più l'uscita", urto.is_empty(), str(urto.get("collider", "")))
	# Porte chiuse dal custode: battuto lui si aprono, anche se l'altro è vivo.
	g.global_position = Vector2(300, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var c := st.aggiungi_arena({"rett": Rect2(420, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[400.0, float(Stanza.PAVIMENTO), 70.0]],
			"ondate": [[["scheletro", 760.0, float(Stanza.PAVIMENTO)], ["scheletro", 700.0, float(Stanza.PAVIMENTO)]]], "evocati": true,
			"custode": true})
	await _fotogrammi(10)
	g.global_position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var chiusa_c := c.porte_chiuse()
	var custode: Nemico = c.get("_custode")
	if custode != null:
		custode.subisci(99, custode.global_position + Vector2(10, 0), 0.0, "tiro")
	await _fotogrammi(90)
	_verifica("arena: battuto il custode le porte si aprono", chiusa_c and not c.porte_chiuse(), "chiusa %s, poi chiusa %s" % [
			chiusa_c, c.porte_chiuse()])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			n.queue_free()
	for nodo: Node in [a, c]:
		nodo.queue_free()
	for p: Node in get_tree().get_nodes_in_group("porte"):
		if String(p.get("nome")).begins_with("arena_"):
			p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_aiuto(g: Giocatore) -> void:
	# Riga 23 (fase 5.4): la modalità che aiuta toglie il 20% dei danni, +2% a ogni morte, al massimo l'80%; la batteria
	# bassa senza caricatore fa risparmiare come il risparmio energetico (la modalità "prestazioni" vince).
	var curva := is_equal_approx(Memoria.aiuto_per(0), 0.2) and is_equal_approx(Memoria.aiuto_per(10), 0.4) \
			and is_equal_approx(Memoria.aiuto_per(100), 0.8)
	var prima: Variant = Impostazioni.leggi("acc/aiuto")
	var morti0 := Memoria.morti_con_aiuto
	Impostazioni.scrivi("acc/aiuto", true)
	Memoria.morti_con_aiuto = 0
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_resto_danni", 0.0)
	g.set("_t_protetto", 0.0)
	var tolti := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.set("_t_giustizia", 0.0)
		g.subisci(1, g.global_position + Vector2(20, 0), 0.0, null)
		tolti += v - g.vita
		g.vita = Giocatore.VITA_MASSIMA
	Impostazioni.scrivi("acc/aiuto", prima)
	Memoria.morti_con_aiuto = morti0
	_verifica("aiuto: la modalità che aiuta toglie il 20% dei danni e cresce con le morti fino all'80%", curva and tolti == 8,
			"curva %s, 10 colpi da 1 tolgono %d" % [curva, tolti])
	var e := Dispositivo.energia_da(0, 1, 10, false) == 1 and Dispositivo.energia_da(0, 1, 10, true) == 0 \
			and Dispositivo.energia_da(0, 1, 60, false) == 0 and Dispositivo.energia_da(0, 2, 5, false) == 0 \
			and Dispositivo.energia_da(1, 1, 90, true) == 1 and Dispositivo.energia_da(0, 0, -1, false) == 0
	_verifica("aiuto: batteria bassa senza caricatore = risparmio, la modalità prestazioni vince", e)


func _prova_quaderni() -> void:
	# Riga 24 (fase 6.1): le regole si scrivono per situazione e cambiano la scelta; la storia resta; tutto torna dopo
	# un salvataggio (stato e ripristino). Su una memoria di prova (quella vera si rimette com'era).
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.abitudini = {"rotolate": 20.0}   # chi gioca rotola spesso
	var quando := Memoria.situazione()
	for i in 4:
		Memoria.esito_tattica("prova_q", "mossa:alfa", false)
		Memoria.esito_tattica("prova_q", "mossa:beta", true)
	var conti: Dictionary = Memoria.tattiche.get("prova_q", {})
	var regola_letta := int(Memoria.regola("prova_q", quando, "mossa:beta")[1]) == 4
	var caso := RandomNumberGenerator.new()
	var scelte := {"alfa": 0, "beta": 0}
	for i in 200:
		caso.seed = i
		scelte[MosseNemici.preferita(["alfa", "beta"], conti, caso, "prova_q")] += 1
	# In un'altra situazione la regola non vale: si torna ai conti di sempre (qui uguali per le due mosse? no: anche lì beta).
	Memoria.racconta("prova_q", {"esito": "battuto da chi gioca"})
	var storia := (Memoria.quaderno("prova_q")["storia"] as Array).size() == 1 and int(Memoria.quaderno("prova_q")["incontri"]) == 1
	var righe := Memoria.regole_lette("prova_q")
	var in_parole := Memoria.regola_in_parole("prova_q")
	Memoria.battuti_per_tipo["prova_q"] = 3
	var nel_bestiario := (_principale.menu as Menu).testo_bestiario().contains(in_parole)
	_verifica("quaderni: il bestiario dice a parole la regola che funziona meglio (riga 24)", in_parole.contains("rotoli spesso")
			and in_parole.contains("«beta»") and nel_bestiario, in_parole)
	Sogno.riassunto("Sepolto")
	var quaderno_sogno := (Memoria.quaderno("sogno")["storia"] as Array).size() >= 1 \
			and String((Memoria.quaderno("sogno")["storia"] as Array).back().get("caduto_per", "")) == "Sepolto"
	_verifica("quaderni: anche il Sogno ha il suo quaderno (sogni finiti e chi li ha chiusi)", quaderno_sogno)
	var salvato := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.ripristina_stato(salvato)
	var tornato := int(Memoria.regola("prova_q", quando, "mossa:beta")[0]) == 4
	Memoria.ripristina_stato(vera)
	_verifica("quaderni: la regola scritta per la situazione si rilegge e fa scegliere la mossa che riesce; storia e regole restano",
			quando == "rotolate" and regola_letta and scelte["beta"] > scelte["alfa"] * 3 and storia and righe.size() == 2 and tornato,
			"situazione %s, scelte %s, righe %s, tornato %s" % [quando, scelte, righe, tornato])


func _prova_osservatori(g: Giocatore) -> void:
	# Controllo da capo (riga 25): un debole che ti vede corre ad avvisare un compagno lontano che non sa niente; il
	# compagno si sveglia solo quando l'altro arriva e grida.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var vedetta := _bersaglio_colpi("scheletro", 140.0)
	var lontano := _bersaglio_colpi("scheletro", 140.0 + Nemico.RICHIAMO + 160.0)
	vedetta.evocato = false
	await _fotogrammi(3)
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	var rng := RandomNumberGenerator.new()
	for semente in 200:
		rng.seed = semente
		if rng.randf() < Nemico.OSSERVATORE_PROB:
			break
	rng.state = rng.state   # (stesso seme ritrovato sotto)
	var scelto := RandomNumberGenerator.new()
	scelto.seed = rng.seed
	vedetta.set("_caso", scelto)
	vedetta.call("_forse_osservatore")
	var parte: bool = vedetta.sta_dando_allarme() and vedetta.get("_da_avvisare") == lontano
	var sveglio_subito := bool(lontano.get("_allertato"))
	vedetta.set_physics_process(true)
	vedetta.call("_cambia", Nemico.Stato.INSEGUE)
	var avvisato := false
	for i in 300:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if bool(lontano.get("_allertato")):
			avvisato = true
			break
	for n: Node in [vedetta, lontano]:
		if is_instance_valid(n):
			n.queue_free()
	_verifica("gruppo: la vedetta corre ad avvisare un compagno lontano, che si sveglia solo quando arriva (riga 25)",
			parte and not sveglio_subito and avvisato, "parte %s, sveglio subito %s, avvisato %s" % [parte, sveglio_subito, avvisato])


func _prova_gruppo(g: Giocatore) -> void:
	# Riga 25 (fase 6.2): il mago cura un compagno ferito; un debole ferito e solo scappa e torna chiamando gli altri;
	# chi è stato abbandonato non risponde al richiamo di chi l'ha lasciato.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var mago := _bersaglio_colpi("mago", 220.0)
	var ferito := _bersaglio_colpi("scheletro", 160.0)
	await _fotogrammi(3)
	ferito.vita = 1
	mago.set_physics_process(true)
	mago.call("_cambia", Nemico.Stato.FERMO)
	var curato := false
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if mago.mossa == "cura" and i % 20 == 10:
			await _scatta("mago_cura")
		if ferito.vita > 1:
			curato = true
			break
	_verifica("gruppo: il mago cura il compagno ferito", curato, "vita del ferito %d" % ferito.vita)
	for n: Nemico in [mago, ferito]:
		n.queue_free()
	await _fotogrammi(3)
	# Fuga: solo, ferito, scappa; poi chiama un compagno che dormiva lontano.
	var debole := _bersaglio_colpi("scheletro", 60.0)
	var lontano := _bersaglio_colpi("scheletro", 380.0)
	await _fotogrammi(3)
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	debole.evocato = false   # gli evocati non scappano
	debole.vita = 2
	debole.set_physics_process(true)
	debole.call("_cambia", Nemico.Stato.INSEGUE)
	debole.subisci(1, g.global_position, 0.0, "tiro")
	var scappa := debole.in_fuga()
	var x0 := debole.global_position.x
	var richiamato := false
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if lontano.stato == Nemico.Stato.INSEGUE:
			richiamato = true
			break
	var allontanato := absf(debole.global_position.x - g.global_position.x) > absf(x0 - g.global_position.x) + 20.0
	_verifica("gruppo: il debole ferito e solo scappa, poi torna chiamando gli altri", scappa and allontanato and richiamato,
			"scappa %s, allontanato %s, richiamato %s" % [scappa, allontanato, richiamato])
	# Rivalità: chi è stato abbandonato non risponde.
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	lontano.abbandonato_da.append(debole.get_instance_id())
	debole.call("_chiama_compagni", g)
	_verifica("gruppo: chi è stato abbandonato non risponde al richiamo di chi l'ha lasciato", lontano.stato == Nemico.Stato.PATTUGLIA)
	for n: Nemico in [debole, lontano]:
		if is_instance_valid(n):
			n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _scatta_verso(nome: String, punto: Vector2) -> void:
	# Foto di un punto lontano da chi gioca (solo con --schermate: la telecamera si sposta e torna).
	if _cartella == "" or DisplayServer.get_name() == "headless":
		return
	var g := _g()
	g.camera.position.x = punto.x - g.global_position.x
	g.camera.reset_smoothing()
	await _fotogrammi(3)
	await _scatta(nome)
	g.camera.position.x = 0.0
	g.camera.reset_smoothing()


func _nemico_libero(tipo: String, dove: Vector2, verso: int) -> Nemico:
	# Un nemico vero (col suo cervello), sveglio e di ronda, che non ha ancora visto chi gioca.
	var n := Nemico.new()
	n.tipo = tipo
	n.evocato = true   # niente esperienza né bottino: è solo un controllo
	n.position = dove
	n.verso = verso
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	return n


func _prova_routine_nemici(g: Giocatore) -> void:
	# Riga 58 (issue #25): finché non vedono chi gioca i nemici fanno la loro vita. Si guarda cosa fanno, non come decidono:
	# due Sepolti vicini si fermano uno di fronte all'altro e uno alla volta mostrano la nuvoletta; il ghoul va alle ossa
	# della cripta e ci resta accucciato; appena vedono chi gioca lasciano tutto e gli vanno addosso.
	await _sposta(Vector2(200, Stanza.PAVIMENTO), -1)
	var parlano0 := Rapporto.contatore("nemici_parlano")
	var a := _nemico_libero("scheletro", Vector2(800, Stanza.PAVIMENTO), 1)
	var b := _nemico_libero("scheletro", Vector2(852, Stanza.PAVIMENTO), -1)
	var fermi := 0
	var nuvolette := {}
	var xa := a.global_position.x
	var xb := b.global_position.x
	for i in 420:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		var dx := b.global_position.x - a.global_position.x
		var di_fronte := absf(dx) < 80.0 and (a.verso > 0) == (dx > 0.0) and (b.verso > 0) == (dx < 0.0) \
				and a.sprite.flip_h == (a.verso < 0) and b.sprite.flip_h == (b.verso < 0)
		var immobili := absf(a.global_position.x - xa) < 1.0 and absf(b.global_position.x - xb) < 1.0
		fermi = fermi + 1 if di_fronte and immobili else 0
		xa = a.global_position.x
		xb = b.global_position.x
		for n: Nemico in [a, b]:
			for f: Node in n.get_children():
				if f is Nemico.Fumetto and (f as Node2D).modulate.a > 0.5:
					if nuvolette.size() == 1 and not nuvolette.has(n.get_instance_id()):
						await _scatta_verso("routine_parlano", a.global_position)   # la seconda battuta
					nuvolette[n.get_instance_id()] = true
		if fermi > 120 and nuvolette.size() == 2:
			break
	_verifica("routine: due Sepolti vicini si fermano uno di fronte all'altro e parlano a turno (nuvoletta su tutti e due)",
			fermi > 120 and nuvolette.size() == 2 and Rapporto.contatore("nemici_parlano") > parlano0,
			"fermi di fronte %d fotogrammi, nuvolette su %d, stati %s/%s" % [fermi, nuvolette.size(), a.stato, b.stato])
	# Chi gioca entra in vista: smettono subito e lo inseguono.
	await _sposta(Vector2(a.global_position.x - 70.0, Stanza.PAVIMENTO), 1)
	var reagito := false
	for i in 60:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO] and a.routine == "" and b.routine == "":
			reagito = true
			break
	var nuvoletta_rimasta := false
	for n: Nemico in [a, b]:
		for f: Node in n.get_children():
			nuvoletta_rimasta = nuvoletta_rimasta or (f is Nemico.Fumetto and not f.is_queued_for_deletion())
	_verifica("routine: visto chi gioca, il Sepolto smette di parlare e lo insegue", reagito and not nuvoletta_rimasta,
			"stato %s, routine %s/%s" % [a.stato, a.routine, b.routine])
	for n: Nemico in [a, b]:
		n.queue_free()
	await _fotogrammi(3)
	# Il ghoul e le ossa della cripta (arredo "ossa" vero, non messo dalla prova).
	var ossa: Node2D = null
	for o: Node in get_tree().get_nodes_in_group("ossa"):
		if absf((o as Node2D).global_position.y - Stanza.PAVIMENTO) < 2.0 and (o as Node2D).global_position.x < 1200.0:
			ossa = o
	_verifica("routine: le ossa della cripta sono segnate per il ghoul", ossa != null)
	if ossa == null:
		return
	await _sposta(Vector2(ossa.global_position.x + 560.0, Stanza.PAVIMENTO), 1)
	var mangiano0 := Rapporto.contatore("nemici_mangiano")
	var gh := _nemico_libero("saltatore", ossa.global_position + Vector2(60, 0), -1)
	var accucciato := 0
	var xg := gh.global_position.x
	for i in 480:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		var sopra := absf(gh.global_position.x - ossa.global_position.x) < 20.0
		accucciato = accucciato + 1 if sopra and gh.sprite.animazione == "scava" and absf(gh.global_position.x - xg) < 1.0 else 0
		xg = gh.global_position.x
		if accucciato == 100:
			await _scatta_verso("routine_mangia", gh.global_position)
		if accucciato > 120:
			break
	_verifica("routine: il ghoul va alle ossa e ci resta accucciato a mangiare", accucciato > 120
			and Rapporto.contatore("nemici_mangiano") > mangiano0,
			"accucciato %d fotogrammi, x %d (ossa %d), animazione %s" % [accucciato, gh.global_position.x, ossa.global_position.x, gh.sprite.animazione])
	await _sposta(Vector2(gh.global_position.x + 70.0, Stanza.PAVIMENTO), -1)
	reagito = false
	for i in 60:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if gh.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO] and gh.routine == "":
			reagito = true
			break
	_verifica("routine: visto chi gioca, il ghoul lascia le ossa e lo attacca", reagito, "stato %s" % gh.stato)
	gh.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_nemesi_profonde(g: Giocatore) -> void:
	# Riga 26 (fase 6.3): tre vittorie = capobanda (più vita, più grande, colpisce più forte); battuta con un tiro la nemesi
	# torna con l'occhio ferito (cicatrice visibile, para a volte i tiri); la leggenda sale con le imprese.
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	var s := _bersaglio_colpi("scheletro", 80.0)
	await _fotogrammi(2)
	for i in 3:
		Memoria.nemico_ha_ucciso(s)
		s.nemesi = Memoria.nemesi_per("scheletro")[0]
	var rec: Dictionary = Memoria.nemesi_per("scheletro")[0]
	var capo := String(rec.get("grado", "")) == "capobanda"
	s.queue_free()
	# Battuta con un tiro: ferita all'occhio.
	var s2 := _bersaglio_colpi("scheletro", 80.0)
	s2.nemesi = rec.duplicate()
	await _fotogrammi(2)
	s2.subisci(99, g.global_position, 0.0, "tiro")
	await _fotogrammi(2)
	rec = Memoria.nemesi_per("scheletro")[0] if not Memoria.nemesi_per("scheletro").is_empty() else {}
	var occhio := (rec.get("ferite", []) as Array).has("occhio")
	# Torna: più vita di una nemesi uguale senza grado, cicatrice sul volto.
	var senza := rec.duplicate()
	senza.erase("grado")
	senza["ferite"] = []
	var s3 := _nemesi_di_prova(rec.duplicate(), 80.0)
	var normale := _nemesi_di_prova(senza, 120.0)
	await _fotogrammi(3)
	await _scatta("capobanda")
	var piu_vita := s3.vita >= normale.vita + 4
	var segno := s3.get_node_or_null("Cicatrice_occhio") != null
	var parati := 0
	for i in 40:
		if not s3.subisci(0, g.global_position, 0.0, "tiro"):
			parati += 1
		s3.set("_t_protetto", 0.0)
		s3.call("_cambia", Nemico.Stato.INSEGUE)
	var leggenda0 := Memoria.leggenda()
	Memoria.esecuzioni_totali = 30
	var leggenda1 := Memoria.leggenda()
	for n: Node in [s3, normale]:
		n.queue_free()
	# Controllo da capo (riga 26, "evita il fuoco se l'hai bruciato"): battuta spingendola sugli spuntoni, torna e lì il
	# colpo non è più critico (un normale ne prende 3).
	var s4 := _nemesi_di_prova(rec.duplicate(), 80.0)
	await _fotogrammi(2)
	s4.vita = 50
	s4.critico_ambiente(3, s4.global_position, "spuntoni")
	s4.set("_t_protetto", 0.0)
	s4.vita = 1
	s4.critico_ambiente(3, s4.global_position, "spuntoni")
	await _fotogrammi(2)
	var rec4: Dictionary = Memoria.nemesi_per("scheletro")[0] if not Memoria.nemesi_per("scheletro").is_empty() else {}
	var evita := String(rec4.get("evita", "")) == "spuntoni"
	var s5 := _nemesi_di_prova(rec4.duplicate(), 120.0)
	await _fotogrammi(2)
	var vita5 := s5.vita
	var vendette := Rapporto.contatore("vendette_ambiente")
	s5.critico_ambiente(3, s5.global_position, "spuntoni")
	var non_ci_ricasca := s5.vita == vita5 - 1 and Rapporto.contatore("vendette_ambiente") == vendette + 1
	var detto := Memoria.dettagli_nemesi(rec4).contains("spuntoni")
	s5.queue_free()
	_verifica("nemesi profonde: battuta sugli spuntoni torna e non ci ricasca, e il bestiario lo dice (riga 26)",
			evita and non_ci_ricasca and detto, "evita %s, non ci ricasca %s (vita %d -> %d), detto %s" % [evita, non_ci_ricasca,
			vita5, s5.vita, detto])
	Memoria.ripristina_stato(vera)
	_verifica("nemesi profonde: tre vittorie fanno un capobanda, la ferita resta (cicatrice, para a volte i tiri), la leggenda sale",
			capo and occhio and piu_vita and segno and parati > 3 and parati < 30 and leggenda1 == leggenda0 + 1,
			"capobanda %s, occhio %s, più vita %s, cicatrice %s, parati %d su 40, leggenda %d -> %d" % [capo, occhio, piu_vita, segno,
			parati, leggenda0, leggenda1])


func _nemesi_di_prova(rec: Dictionary, dx: float) -> Nemico:
	# Come _bersaglio_colpi, ma con la nemesi già data prima che entri nella stanza (vita e aspetto si decidono in _ready).
	var n := Nemico.new()
	n.tipo = String(rec.get("tipo", "scheletro"))
	n.nemesi = rec
	n.evocato = true
	n.position = _g().global_position + Vector2(dx, 0.0)
	n.verso = -1 if dx > 0.0 else 1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	n.set_physics_process(false)
	return n


func _prova_impara(g: Giocatore) -> void:
	# Riga 27 (fase 6.4): maestria per tipo (soglie 10/30/80), colpi in più contro chi si conosce, lampo all'inizio dei
	# loro attacchi, abitudini lette senza numeri.
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	var m0 := Memoria.maestria("scheletro")
	Memoria.battuti_per_tipo = {"scheletro": 80}
	var m3 := Memoria.maestria("scheletro")
	Memoria.abitudini = {"rotolate": 14.0, "salti": 2.0}
	var lette := Memoria.abitudini_lette()
	var lampi0 := Rapporto.contatore("lampi_maestria")
	var s := _bersaglio_colpi("scheletro", 80.0)
	await _fotogrammi(2)
	s.call("_cambia", Nemico.Stato.ATTACCO)
	var lampo := Rapporto.contatore("lampi_maestria") > lampi0
	s.queue_free()
	# Revisione 62 (10 C-17): i colpi in più contro chi si conosce, misurati nel gioco (cinque colpi di spada senza maestria e
	# con la maestria piena: con la piena qualche punto in più, e il contatore lo dice).
	var aspetto_prima := Equipaggiamento.stato()
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var danni_maestria := []
	var maestria_conti := Rapporto.contatore("colpi_da_maestria")
	for battuti in [0, 80]:
		Memoria.battuti_per_tipo = {"scheletro": battuti}
		var bersaglio := _bersaglio_colpi("scheletro", 30.0)
		await _fotogrammi(3)
		bersaglio.vita = 40
		g.set("_resto_maestria", 0.0)
		var arrivati := 0
		for colpo in 5:
			bersaglio.apri_guardia(3.0)
			_rilascia_tutto()
			var vita_prima := bersaglio.vita
			await _tocca("attacca")
			await _fotogrammi(70)
			if bersaglio.vita < vita_prima:
				arrivati += 1
		# Danno medio per colpo arrivato: un colpo che manca il bersaglio non deve decidere l'esito.
		danni_maestria.append(snappedf(float(40 - bersaglio.vita) / maxf(1.0, float(arrivati)), 0.01))
		bersaglio.queue_free()
		await _fotogrammi(2)
	var piu_danno := float(danni_maestria[1]) > float(danni_maestria[0]) and float(danni_maestria[0]) > 0.0 \
			and Rapporto.contatore("colpi_da_maestria") > maestria_conti
	Equipaggiamento.ripristina_stato(aspetto_prima)
	_verifica("impara: contro chi conosci bene i colpi fanno di più", piu_danno, "danno medio per colpo senza / con maestria %s" % [danni_maestria])
	Memoria.ripristina_stato(vera)
	_verifica("impara: la maestria cresce coi nemici battuti, il loro attacco si vede prima, le abitudini si leggono senza numeri",
			m0 == 0 and m3 == 3 and lampo and lette.size() == 1 and String(lette[0]).begins_with("Rotoli spesso") and not String(lette[0]).contains("14"),
			"maestria %d -> %d, lampo %s, lette %s" % [m0, m3, lampo, lette])


func _prova_crescita(g: Giocatore) -> void:
	# Riga 28 (fase 7.1): l'essenza fa salire di livello e i punti cambiano le statistiche; morendo l'essenza non spesa resta
	# lì; ritrovata si riprende, oppure si libera il fantasma, che chiamato combatte e poi svanisce. La crescita di chi gioca
	# si rimette com'era alla fine.
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var l0 := Crescita.livello
	Crescita.raccogli_essenza(Crescita.costo_livello() + 3)
	var salito := Crescita.livello == l0 + 1 and Crescita.punti == 1 and Crescita.essenza == 3
	var v0 := Crescita.moltiplicatore_velocita()
	Crescita.assegna("agilita")
	var piu_veloce := Crescita.moltiplicatore_velocita() > v0 and Crescita.punti == 0
	# Revisione 62 (10 C-17): anche vita e mente, misurate su chi gioca (vita massima, costo della magia).
	var vita_max0 := g.vita_massima()
	var magia0 := g.costo_magia()
	Crescita.punti = 3
	Crescita.assegna("vita")
	Crescita.assegna("vita")
	Crescita.assegna("mente")
	var vita_su := g.vita_massima() == vita_max0 + 1
	var magia_giu := g.costo_magia() < magia0
	Crescita.punti = 0
	_verifica("crescita: due punti di vita danno un cuore in più, la mente fa costare meno la magia", vita_su and magia_giu,
			"vita massima %d -> %d, magia %.2f -> %.2f" % [vita_max0, g.vita_massima(), magia0, g.costo_magia()])
	# Morte: l'essenza resta dove si è morti, poi la si riprende.
	Crescita.morte(Vector2(500, Stanza.PAVIMENTO), 1, true)
	var resto_ok := int(Crescita.resto.get("quante", 0)) == 3 and Crescita.essenza == 0 and Crescita.morti_passate.size() == 1
	Crescita.riprendi_resto()
	var ripresa := Crescita.essenza == 3 and Crescita.resto.is_empty()
	# Libera il fantasma e chiamalo contro un nemico.
	Crescita.essenza = 40
	Crescita.morte(Vector2(500, Stanza.PAVIMENTO), 1, true)
	Crescita.libera_fantasma()
	var tenuto := Crescita.fantasma == 40
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var bersaglio := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(3)
	var vita0 := bersaglio.vita
	var chiamato := g.chiama_fantasma()
	var fantasma: Node = null
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if fantasma == null:
			fantasma = get_tree().get_first_node_in_group("fantasmi")
			if fantasma != null:
				var resto_foto := RestoEssenza.new()   # solo per la foto: la sagoma dell'essenza persa accanto
				resto_foto.quante = 5
				resto_foto.position = g.global_position + Vector2(-60, 0)
				_principale.stanza.add_child(resto_foto)
				var scheggia := Raccoglibile.new()
				scheggia.cosa = "essenza"
				scheggia.quante = 0
				scheggia.position = g.global_position + Vector2(-100, -2)
				_principale.stanza.add_child(scheggia)
				await _fotogrammi(20)
				await _scatta("fantasma")
				resto_foto.queue_free()
				scheggia.queue_free()
		if not is_instance_valid(bersaglio) or bersaglio.vita < vita0:
			break
	var colpisce := not is_instance_valid(bersaglio) or bersaglio.vita < vita0
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	for f: Node in get_tree().get_nodes_in_group("fantasmi"):
		f.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("crescita: l'essenza fa salire di livello, i punti contano, morendo resta lì, si riprende o diventa un fantasma che combatte",
			salito and piu_veloce and resto_ok and ripresa and tenuto and chiamato and fantasma != null and colpisce,
			"salito %s, più veloce %s, resto %s, ripresa %s, tenuto %s, chiamato %s, colpisce %s" % [salito, piu_veloce, resto_ok, ripresa,
			tenuto, chiamato, colpisce])


func _prova_abilita(g: Giocatore) -> void:
	# Riga 29 (fase 7.2): le abilità si sbloccano in ordine nel ramo e costano un punto; i rami si mescolano; l'arma si
	# evolve con l'uso (colpo finale, poi carica più rapida).
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	Crescita.punti = 3
	var fuori_ordine := not Crescita.sblocca("furia")           # prima va "portata"
	var primo := Crescita.sblocca("portata")
	var altro_ramo := Crescita.sblocca("faretra")
	var faretra := g.munizioni_massime("frecce") == int(Giocatore.MUNIZIONI_MASSIME["frecce"]) + 3
	var punti_ok := Crescita.punti == 1
	var colpi0 := (Armi.attuali()["colpi"] as Array).size()
	var fam := String(Armi.attuali()["famiglia"])
	var carica0 := Armi.tempo_carica(fam)
	Crescita.usi_armi[fam] = Crescita.EVOLUZIONE[0] - 1
	var nuova := Crescita.registra_uso(fam, true)
	var colpi1 := (Armi.attuali()["colpi"] as Array).size()
	Crescita.usi_armi[fam] = Crescita.EVOLUZIONE[1]
	var carica1 := Armi.tempo_carica(fam)
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("abilità: si sbloccano in ordine pagando un punto, i rami si mescolano, l'arma si evolve con l'uso",
			fuori_ordine and primo and altro_ramo and faretra and punti_ok and nuova == 1 and colpi1 == colpi0 + 1 and carica1 < carica0,
			"fuori ordine rifiutata %s, portata %s, faretra %s/%s, punti %s, evoluta %d, colpi %d -> %d, carica %.2f -> %.2f" % [
			fuori_ordine, primo, altro_ramo, faretra, punti_ok, nuova, colpi0, colpi1, carica0, carica1])


func _prova_abilita_effetti(g: Giocatore) -> void:
	# Controllo da capo (riga 29): ogni abilità si misura nel gioco (con e senza), non leggendo la tabella.
	var vera := Crescita.stato()
	var aspetto_prima := Equipaggiamento.stato()   # le frecce mettono l'arco in mano: alla fine si rimette tutto com'era
	var arma_prima: String = g.arma_distanza
	var esiti := {}
	# Rotolata lunga: più strada nella stessa rotolata.
	var strade := []
	for con in [false, true]:
		Crescita.abilita = ["rotolata_lunga"] if con else []
		# Prova completa della 0.1.130: a x 600 la rotolata finiva contro qualcosa lasciato dalle prove prima (57 contro 59
		# px): si rotola dove il pavimento è libero e verso il centro della sala.
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.set("_t_pausa_rotolata", 0.0)
		await _tocca("rotola")
		var v_max := 0.0
		for i in 20:
			await _fotogrammi(1)
			if g.stato == Giocatore.Stato.ROTOLATA:
				v_max = maxf(v_max, absf(g.velocity.x))
		strade.append(v_max)   # la spinta della rotolata (la strada fatta dipende da cosa c'è davanti)
	esiti["rotolata_lunga"] = strade[1] > strade[0] * 1.08
	# Scatto rapido: dopo la schivata si è pronti prima.
	var pause := []
	for con in [false, true]:
		Crescita.abilita = ["scatto_rapido"] if con else []
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.set("_t_pausa_schivata", 0.0)
		await _tocca("schiva")
		var f := 0
		for i in 120:
			await _fotogrammi(1)
			f += 1
			if g.stato == Giocatore.Stato.NORMALE and float(g.get("_t_pausa_schivata")) <= 0.0:
				break
		pause.append(f)
	esiti["scatto_rapido"] = pause[1] < pause[0]
	# Riserva: in un secondo torna più magia.
	var ricarica := []
	for con in [false, true]:
		Crescita.abilita = ["riserva"] if con else []
		g.energia = 0.0
		await _fotogrammi(30)
		ricarica.append(g.energia)
	esiti["riserva"] = ricarica[1] > ricarica[0] * 1.15
	# Sfera veloce: la magia vola più in fretta. Mira ferma: l'arco si carica prima.
	var velocita := []
	g.arma_distanza = "magia"
	for con in [false, true]:
		Crescita.abilita = ["sfera_veloce"] if con else []
		g.energia = Giocatore.ENERGIA_MASSIMA
		var prima_tiri: Array = get_tree().get_nodes_in_group("tiri_eroe")
		g.call("_spara")
		await _fotogrammi(2)
		var v := 0.0
		# revisione 62 (10 C-12): conta solo la sfera nuova (prima: contati dopo il queue_free, sempre vero; e i tiri vecchi
		# che spariscono intanto non devono nasconderla)
		var partito := false
		for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
			if not prima_tiri.has(t):
				partito = true
				v = maxf(v, (t as Proiettile).velocita.length())
			t.queue_free()
		velocita.append(v if partito else 0.0)
	esiti["sfera_veloce"] = velocita[1] > velocita[0] * 1.2
	g.arma_distanza = "frecce"
	var dati: Dictionary = Giocatore.ARMI_DISTANZA["frecce"]
	Crescita.abilita = []
	var carica0: float = g.call("_carica_arma", dati)
	Crescita.abilita = ["mira_ferma"]
	var carica1: float = g.call("_carica_arma", dati)
	esiti["mira_ferma"] = carica1 < carica0
	Equipaggiamento.ripristina_stato(aspetto_prima)
	Crescita.ripristina_stato(vera)
	var mancati: Array = esiti.keys().filter(func(k: String) -> bool: return not esiti[k])
	_verifica("abilità: rotolata lunga, scatto rapido, riserva, sfera veloce e mira ferma si sentono davvero nel gioco",
			mancati.is_empty(), "mancano %s (strade %s, pause %s, ricarica %s, velocità %s)" % [mancati, strade, pause, ricarica, velocita])


func _prova_effetti_armi(g: Giocatore) -> void:
	# Controllo da capo (riga 30): la lama dei sepolti fa sanguinare, il bastone dei sepolti avvelena (e rallenta),
	# l'esplosione della magia brucia; i danni arrivano nel tempo senza far barcollare il nemico.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var aspetto := Equipaggiamento.stato()
	var esiti := {}
	for coppia: Array in [["lama_sepolti", "sanguinamento"], ["bastone_sepolti", "veleno"]]:
		Equipaggiamento.indossa("arma", String(coppia[0]))
		var n := _bersaglio_colpi("scheletro", 30.0)
		n.set_physics_process(true)
		await _fotogrammi(3)
		n.vita = 20
		n.apri_guardia(3.0)   # stordito: non para né schiva il colpo che deve avvelenare (in compilazione a volte parava)
		var stato_prima := n.stato
		_rilascia_tutto()
		await _tocca("attacca")
		await _fotogrammi(25)
		var vita_dopo_colpo := n.vita
		var attivo := n.effetti_colpo.has(String(coppia[1]))
		var lento := n.lento_per_veleno() < 1.0
		await _fotogrammi(60 * 4)
		var tick := vita_dopo_colpo - n.vita
		esiti[coppia[1]] = attivo and tick >= 1 and (lento if coppia[1] == "veleno" else true)
		if not esiti[coppia[1]]:
			print("  %s: colpito %s (vita %d -> %d), attivo %s, danno nel tempo %d, lento %s, stato %d" % [coppia[1],
					vita_dopo_colpo < 20, 20, vita_dopo_colpo, attivo, tick, lento, stato_prima])
		n.queue_free()
		await _fotogrammi(2)
	Equipaggiamento.ripristina_stato(aspetto)
	var m := _bersaglio_colpi("scheletro", 90.0)
	await _fotogrammi(2)
	m.vita = 20
	Proiettile._esplodi(_principale.stanza, m.centro(), 1, 40.0, g, [])
	esiti["fuoco"] = m.effetti_colpo.has("fuoco")
	m.queue_free()
	var mancati: Array = esiti.keys().filter(func(k: String) -> bool: return not esiti[k])
	_verifica("armi: sanguinamento, veleno (che rallenta) e fuoco della magia fanno danno nel tempo (riga 30)", mancati.is_empty(),
			"mancano %s" % [mancati])


func _prova_oggetti(g: Giocatore) -> void:
	# Riga 30a (fase 7.3): all'inizio si ha poco; i forzieri danno armi e armature nuove (restano); le armature hanno
	# effetti (una corazza toglie il 20% dei danni e rallenta); la reliquia cambia le regole fino al sogno nuovo; il patto
	# toglie un cuore e dà +1 da vicino.
	var vera := Crescita.stato()
	var aspetto := Equipaggiamento.stato()
	Crescita.ripristina_stato({})
	var base := Crescita.sbloccato("spada_viandante") and not Crescita.sbloccato("spadone")
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var trovato := Crescita.trova_oggetto(caso)
	# Controllo da capo (riga 30): in tasca finché non arriva a un altare; morendo prima si perde.
	var in_tasca := trovato != "" and not Crescita.sbloccato(trovato) and Crescita.in_tasca.has(trovato)
	Rifugio.deposita()
	var resta := trovato != "" and Crescita.sbloccato(trovato) and Crescita.in_tasca.is_empty()
	var perso_trovato := Crescita.trova_oggetto(caso)
	Rifugio.perdi_zaino()
	var perso := perso_trovato != "" and not Crescita.sbloccato(perso_trovato) and Crescita.in_tasca.is_empty()
	_verifica("oggetti: il trovato resta in tasca, si salva a un altare e si perde morendo prima (riga 30)", in_tasca and resta and perso,
			"in tasca %s, resta %s, perso %s" % [in_tasca, resta, perso])
	Equipaggiamento.effetti_in_prova = true
	Equipaggiamento.indossa("busto", "corazza_cavaliere")
	var rid := Equipaggiamento.effetto("riduzione")
	var lento := g.moltiplicatore_velocita() < 1.0
	g.vita = g.vita_massima()
	g.set("_resto_danni", 0.0)
	var tolti := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.subisci(1, g.global_position + Vector2(20, 0), 0.0, null)
		tolti += v - g.vita
		g.vita = g.vita_massima()
	Equipaggiamento.effetti_in_prova = false
	Equipaggiamento.ripristina_stato(aspetto)
	Crescita.nuova_reliquia(caso)
	var con_reliquia := Crescita.reliquia != ""
	var v0 := g.vita_massima()
	var altare: Node = _principale.stanza.aggiungi_altare(g.global_position + Vector2(30, 0))
	await _fotogrammi(20)
	await _scatta("altare")
	altare.interagisci(g)
	var patto: bool = g.vita_massima() == v0 - 1 and Crescita.patti_sogno == 1 and not altare.puo_interagire()
	Crescita.nuovo_sogno()
	var sciolti := Crescita.reliquia == "" and Crescita.patti_sogno == 0 and g.vita_massima() == v0
	altare.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("oggetti: si trovano e restano, la corazza toglie il 20% dei danni e rallenta, reliquia e patto durano un sogno",
			base and resta and is_equal_approx(rid, 0.2) and lento and tolti == 8 and con_reliquia and patto and sciolti,
			"base %s, trovato %s, riduzione %.2f, lento %s, 10 colpi tolgono %d, reliquia %s, patto %s, sciolti %s" % [base, trovato, rid,
			lento, tolti, con_reliquia, patto, sciolti])


func _prova_stati(g: Giocatore) -> void:
	# Riga 31 (fase 15.3): rallentato, confuso (sinistra e destra scambiate), fermo, trascinato; una resistenza al fuoco
	# toglie la sua parte; il Giuramento fa rinascere una volta sola.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var v0 := g.moltiplicatore_velocita()
	g.applica_stato("rallentato", 1.0)
	var lento := g.moltiplicatore_velocita() < v0 * 0.7
	g.stati_effetto.clear()
	g.applica_stato("confuso", 1.5)
	await _fotogrammi(8)
	await _scatta("stato_confuso")
	var x0 := g.global_position.x
	await _tieni("destra", 30)
	var confuso := g.global_position.x < x0 - 10.0
	g.stati_effetto.clear()
	await _fotogrammi(5)
	g.applica_stato("fermo", 1.0)
	x0 = g.global_position.x
	await _tieni("destra", 30)
	var fermo := absf(g.global_position.x - x0) < 2.0
	g.stati_effetto.clear()
	await _fotogrammi(5)
	g.applica_stato("trascinato", 1.0, {"verso": Vector2.LEFT, "forza": 300.0})
	x0 = g.global_position.x
	await _fotogrammi(40)
	var trascinato := g.global_position.x < x0 - 10.0
	g.stati_effetto.clear()
	# Resistenza al fuoco: il cappello dell'eremita toglie il 20%.
	var aspetto := Equipaggiamento.stato()
	Equipaggiamento.effetti_in_prova = true
	Equipaggiamento.indossa("copricapo", "cappello_eremita")
	var res := g.resistenza("fuoco")
	# Controllo da capo (riga 31): il danno da fuoco vero (come la marea di fuoco) pesa davvero meno col cappello.
	var persi_con := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.ferita_ambiente(1, "fuoco")
		persi_con += v - g.vita
		g.vita = g.vita_massima()
	Equipaggiamento.effetti_in_prova = false
	Equipaggiamento.ripristina_stato(aspetto)
	g.set("_resto_danni", 0.0)
	var persi_senza := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.ferita_ambiente(1, "fuoco")
		persi_senza += v - g.vita
		g.vita = g.vita_massima()
	g.set("_resto_danni", 0.0)
	g.set("_t_protetto", 0.0)
	# Giuramento: la prima morte non arriva, la seconda sì (la vita si rimette subito).
	var vera := Crescita.stato()
	Crescita.reliquia = "giuramento"
	g.set("_rinascita_usata", false)
	g.vita = 1
	g.set("_t_protetto", 0.0)
	g.subisci(5, g.global_position + Vector2(20, 0), 0.0, null)
	var rinato := g.stato != Giocatore.Stato.MORTO and g.vita > 0
	var una_volta := bool(g.get("_rinascita_usata"))
	var seconda_no: bool = not g.call("_rinasci_se_puoi")   # la seconda morte del sogno arriva davvero
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("stati: rallentato, confuso, fermo e trascinato funzionano; la resistenza al fuoco toglie la sua parte; il Giuramento fa rinascere",
			lento and confuso and fermo and trascinato and is_equal_approx(res, 0.8) and rinato and una_volta and seconda_no
			and persi_con < persi_senza, "lento %s, confuso %s, fermo %s, trascinato %s, resistenza %.2f, fuoco %d contro %d, rinato %s, seconda %s"
			% [lento, confuso, fermo, trascinato, res, persi_con, persi_senza, rinato, seconda_no])
	g.set("_rinascita_usata", false)


func _prova_penitenza(g: Giocatore) -> void:
	# Riga 32 (fase 8.1): dopo l'ultima ondata arriva La Penitenza (barra in basso); a metà vita si inginocchia e si cura;
	# colpita si interrompe e resta scoperta; battuta la barra sparisce.
	var st: Stanza = _principale.stanza
	var mancano: Array = []
	for nome in ["penitenza", "penitenza_x2"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
		for anim in ["fermo", "cammina", "attacco", "stoccata", "mazzata", "inginocchio", "risveglio", "colpito", "morte"]:
			if d == null or not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
				mancano.append("%s:%s" % [nome, anim])
	_verifica("penitenza: foglio del cavaliere con tutte le sue animazioni", mancano.is_empty(), str(mancano))
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p := st.chiama_penitenza()
	await _fotogrammi(10)
	await _scatta("penitenza_arriva")
	var hud: Node = _principale.hud
	var barra := String(hud.get("boss_nome")) == "La Penitenza" and is_equal_approx(float(hud.get("boss_vita")), 1.0)
	p.set_physics_process(false)
	p.subisci(p.vita - p._vita_massima / 2, g.global_position, 0.0, "tiro")
	await _fotogrammi(3)
	p.set_physics_process(true)
	await _fotogrammi(40)
	var vita_prima := p.vita
	var giura := float(p.get("_giuramento")) > 0.0
	await _scatta("penitenza_giuramento")
	await _fotogrammi(40)
	var si_cura := p.vita > vita_prima
	p.subisci(1, g.global_position, 0.0, "tiro")
	var interrotta := float(p.get("_giuramento")) <= 0.0 and p.stordito()
	p.subisci(99, g.global_position, 0.0, "tiro")
	await _fotogrammi(5)
	var nascosta := float(hud.get("boss_vita")) < 0.0
	_verifica("penitenza: barra in basso, giuramento a metà vita che cura, colpita si interrompe, battuta la barra sparisce",
			barra and giura and si_cura and interrotta and nascosta, "barra %s, giuramento %s, si cura %s, interrotta %s, nascosta %s" % [
			barra, giura, si_cura, interrotta, nascosta])
	if is_instance_valid(p):
		p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_segreti(g: Giocatore) -> void:
	# Riga 33 (fase 8.2): il frammento di sigillo accende la sua porta; la mappa si disegna esplorando; una sfida a tempo
	# fallisce se il tempo finisce e premia se vinta; nella sfida con l'arco la spada non ferisce.
	var st: Stanza = _principale.stanza
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var porta := Segreto.new()
	porta.tipo = "porta"
	porta.position = g.global_position + Vector2(200, 0)
	porta.sigilli_richiesti = ["sigillo_cripta"]   # riga 38: la porta della cripta ne vuole tre; qui se ne prova uno
	st.add_child(porta)
	var fr := Segreto.new()
	fr.tipo = "frammento"
	fr.position = g.global_position + Vector2(40, 0)
	st.add_child(fr)
	await _fotogrammi(2)
	var spenta := not porta.accesa()
	fr.interagisci(g)
	await _fotogrammi(2)
	var accesa := porta.accesa() and Crescita.sigilli.has("sigillo_cripta")
	porta.queue_free()
	var nuova := Crescita.esplora(Vector2(5000, 5000))
	var gia := not Crescita.esplora(Vector2(5010, 5010))
	var vista := Crescita.vista(Vector2(5100, 5000))
	# Sfida a tempo persa.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var a := st.aggiungi_arena({"rett": Rect2(200, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[180.0, float(Stanza.PAVIMENTO), 60.0]],
			"ondate": [[["scheletro", 520.0, float(Stanza.PAVIMENTO)]]], "evocati": true, "su_richiesta": true, "regola": "tempo", "tempo": 1.0})
	var lapide := Segreto.new()
	lapide.tipo = "lapide"
	lapide.arena = a
	lapide.position = g.global_position + Vector2(20, 0)
	st.add_child(lapide)
	await _fotogrammi(10)
	var aspetta := a.stato == "attesa"
	lapide.interagisci(g)
	for i in 160:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato == "finita":
			break
	var persa := a.esito == "fallita" and not a.porte_chiuse()
	# Sfida con l'arco vinta: la spada non ferisce, le frecce sì; vinta dà un forziere d'oro.
	var b := st.aggiungi_arena({"rett": Rect2(200, Stanza.PAVIMENTO - 200, 400, 200), "porte": [], "ondate": [[["scheletro", 520.0,
			float(Stanza.PAVIMENTO)]]], "evocati": true, "su_richiesta": true, "regola": "arco"})
	await _fotogrammi(5)
	b.comincia()
	await _fotogrammi(5)
	var bersaglio: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("solo_arco"):
			bersaglio = n
	var spada_no := bersaglio != null and not bersaglio.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	if bersaglio != null:
		bersaglio.subisci(99, g.global_position, 0.0, "tiro", {"munizione": "frecce"})
	var forzieri0 := st.meccanismi.size()
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if b.stato == "finita":
			break
	var vinta := b.esito == "vinta" and st.meccanismi.size() > forzieri0
	for nodo: Node in [a, b, lapide]:
		nodo.queue_free()
	for p: Node in get_tree().get_nodes_in_group("porte"):
		if String(p.get("nome")).begins_with("arena_"):
			p.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("segreti: il frammento accende la porta del sigillo, la mappa si disegna, la sfida persa riapre le porte, quella vinta premia",
			spenta and accesa and nuova and gia and vista and aspetta and persa and spada_no and vinta,
			"porta %s->%s, mappa %s/%s/%s, attesa %s, persa %s, spada respinta %s, vinta %s" % [spenta, accesa, nuova, gia, vista, aspetta,
			persa, spada_no, vinta])
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_sogno() -> void:
	# Riga 34 (fase 8.3): il meteo cambia coi sogni (nelle prove sereno), il Dormiente si agita col tempo, le statistiche di
	# fine sogno dicono chi ti ha preso, il diario resta.
	# Revisione 62 (10 C-06): il meteo si prende da Sogno.comincia fuori dalle prove (prima la prova copiava la formula e
	# non chiamava mai il gioco), per 40 sogni: almeno 4 meteo diversi, tutti fra quelli del gioco, e uguali a meteo_del_sogno.
	var sereno_in_prova := Sogno.meteo == "sereno"
	var meteo := {}
	var dentro := true
	Dispositivo.in_prova = false
	var bot_prima := Dispositivo.bot_attivo
	Dispositivo.bot_attivo = false
	for n in range(1, 41):
		Sogno.comincia(n)
		meteo[Sogno.meteo] = true
		dentro = dentro and Sogno.METEO.has(Sogno.meteo) and Sogno.meteo == Sogno.meteo_del_sogno(n)
	Dispositivo.bot_attivo = bot_prima
	Dispositivo.in_prova = true
	Sogno.comincia(_principale.sogno)
	sereno_in_prova = sereno_in_prova and Sogno.meteo == "sereno"
	var vari := meteo.size() >= 4 and dentro
	var ag := Sogno.agitazione(0.0) == 0 and Sogno.agitazione(Sogno.MINUTI_PER_AGITAZIONE * 60.0 + 1.0) == 1 \
			and Sogno.agitazione(9999.0) == 3
	var testo := Sogno.riassunto("il Sepolto")
	# Foto: la pioggia di sangue (solo per guardarla; poi di nuovo sereno).
	var luci_prima := {}
	for cm: Node in _principale.stanza.get_children():
		if cm is CanvasModulate:
			luci_prima[cm] = (cm as CanvasModulate).color
	Sogno.meteo = "sangue"
	_principale.stanza.call("_meteo")
	await _fotogrammi(60)
	await _scatta("meteo_sangue")
	var pioggia: Node = _principale.stanza.giocatore.camera.get_node_or_null("Pioggia")
	if pioggia != null:
		pioggia.queue_free()
	for cm: CanvasModulate in luci_prima:
		cm.color = luci_prima[cm]
	Sogno.meteo = "sereno"
	# Revisione 62 (10 C-06): il diario si scrive con Crescita.scrivi_diario (fuori dalla prova) e si rilegge dal file.
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	Dispositivo.in_prova = false
	Crescita.scrivi_diario("Prova del diario.")
	Dispositivo.in_prova = true
	Crescita.ripristina_stato({}, false)   # in memoria vuoto: quello che conta è il file
	Crescita._caricata = false
	Crescita.carica()
	var resta: bool = Crescita.diario.size() == 1 and String(Crescita.diario[0]).contains("Prova del diario.")
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("sogno: meteo diversi fra i sogni (sereno nelle prove), il Dormiente si agita col tempo, le statistiche e il diario",
			vari and sereno_in_prova and ag and testo.contains("Caduto per mano di: il Sepolto") and resta, "meteo %s, testo %s" % [meteo.keys(), testo])
	# Revisione 62 (01 C-09): l'orologio del sogno non conta la pausa e non riparte con una stanza nuova dello stesso sogno.
	Sogno.comincia(_principale.sogno)
	await _fotogrammi(60)
	var giocato := Sogno.secondi()
	get_tree().paused = true
	await get_tree().create_timer(1.5, true).timeout
	get_tree().paused = false
	var in_pausa := Sogno.secondi() - giocato
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	var dopo_la_stanza := Sogno.secondi()
	_verifica("sogno: l'orologio conta solo il tempo giocato e non riparte con una stanza nuova dello stesso sogno",
			giocato > 0.7 and in_pausa < 0.2 and dopo_la_stanza >= giocato, "giocato %.2f, in pausa +%.2f, dopo la stanza %.2f" % [
			giocato, in_pausa, dopo_la_stanza])


func _prova_dialoghi(g: Giocatore) -> void:
	# Riga 35: testi della storia, riquadro dei dialoghi (testo che scorre, pausa, tocchi), introduzione, incisioni.
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	_verifica("dialoghi: il riquadro esiste", d != null)
	if d == null:
		return
	var pagine := Dialogo.pagine_introduzione()
	var righe := Dialogo.dialogo("primo_risveglio")
	var complete := righe.size() >= 2
	for r: Variant in righe:
		complete = complete and r is Dictionary and String(r.get("chi", "")) != "" and String(r.get("testo", "")) != "" \
				and Suoni.ha_suono(String(r.get("verso", "")))
	var nomina := " ".join(pagine).contains("Dormiente") and " ".join(pagine).contains("Non Narrato")
	_verifica("dialoghi: introduzione (almeno 5 pagine, nomina il Dormiente e il Non Narrato) e primo risveglio con chi, testo e verso",
			pagine.size() >= 5 and nomina and complete and Suoni.ha_suono("pagina") and Suoni.ha_suono("verso_incisione"),
			"pagine %d, righe %d" % [pagine.size(), righe.size()])
	g.position = Vector2(400, 400)
	await _fotogrammi(10)
	# Col bot e nelle prove le righe vanno da sole, senza fermare il gioco.
	var prima := d.righe_mostrate
	d.mostra(righe)
	await _fotogrammi(2)
	var non_ferma := d.in_corso() and not get_tree().paused
	var attesa := 0
	while d.in_corso() and attesa < 900:
		await _fotogrammi(1)
		attesa += 1
	_verifica("dialoghi: nelle prove le righe vanno avanti da sole senza fermare il gioco",
			non_ferma and not d.in_corso() and d.righe_mostrate - prima == righe.size(), "fotogrammi %d" % attesa)
	# Con chi gioca: gioco fermo, il testo scorre, un tocco finisce la riga, il secondo passa alla prossima.
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	d.forza_attesa = true
	d.mostra([{"chi": "Voce sotto la pietra", "testo": "Le ossa di questa cripta ricordano chi le ha battute.", "verso": "verso_voce"},
			Dialogo.riga_incisione("Chi scende senza luce torna senza nome.")])
	await _fotogrammi(6)
	var fermo := get_tree().paused and d.pause_messe > 0
	var parziale := d.testo_visibile().length()
	var scorre := parziale > 0 and not d.riga_completa()
	await _scatta("dialogo")
	d.avanza()
	var completa := d.riga_completa() and d.testo_visibile() == "Le ossa di questa cripta ricordano chi le ha battute."
	await _fotogrammi(4)
	var ancora: bool = d.riga_attuale().get("chi", "") == "Voce sotto la pietra"
	d.avanza()
	await _fotogrammi(2)
	var incisione := String(d.riga_attuale().get("chi", "")) == "Incisione"
	Impostazioni.scrivi("gioco/velocita_testo", 3.0)
	await _fotogrammi(2)
	var istantanea := d.riga_completa()
	d.avanza()
	await _fotogrammi(3)
	var ripreso := not d.in_corso() and not get_tree().paused
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	_verifica("dialoghi: gioco fermo, testo che scorre, primo tocco = riga intera, secondo = prossima, velocità massima = subito, poi il gioco riparte",
			fermo and scorre and completa and ancora and incisione and istantanea and ripreso,
			"fermo %s, scorre %s (%d), completa %s, ancora %s, incisione %s, istantanea %s, ripreso %s" % [fermo, scorre, parziale,
			completa, ancora, incisione, istantanea, ripreso])
	# Revisione 62 (grave 8): un tocco vero sullo schermo (che il motore manda anche come clic simulato) passa una riga sola.
	Impostazioni.scrivi("gioco/velocita_testo", 3.0)
	d.mostra([{"chi": "Uno", "testo": "Prima riga.", "verso": "verso_voce"}, {"chi": "Due", "testo": "Seconda riga.", "verso": "verso_voce"},
			{"chi": "Tre", "testo": "Terza riga.", "verso": "verso_voce"}])
	await _fotogrammi(6)
	var tocco := InputEventScreenTouch.new()
	tocco.index = 0
	tocco.position = Vector2(get_viewport().get_visible_rect().size) * 0.5
	tocco.pressed = true
	Input.parse_input_event(tocco)
	var clic := InputEventMouseButton.new()   # sul telefono il motore manda lo stesso tocco anche come clic simulato
	clic.device = InputEvent.DEVICE_ID_EMULATION
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.position = tocco.position
	clic.pressed = true
	Input.parse_input_event(clic)
	await _fotogrammi(2)
	var lasciato := tocco.duplicate() as InputEventScreenTouch
	lasciato.pressed = false
	Input.parse_input_event(lasciato)
	var clic_su := clic.duplicate() as InputEventMouseButton
	clic_su.pressed = false
	Input.parse_input_event(clic_su)
	await _fotogrammi(4)
	var dopo_un_tocco := String(d.riga_attuale().get("chi", ""))
	while d.in_corso():
		d.avanza()
		await _fotogrammi(2)
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	_verifica("dialoghi: un tocco sullo schermo passa una riga sola (non due)", dopo_un_tocco == "Due", "dopo un tocco: %s" % dopo_un_tocco)
	# Introduzione: pagine sul nero, una dopo l'altra.
	d.forza_attesa = false
	var p0 := d.pagine_mostrate
	d.introduzione()
	await _fotogrammi(50)
	await _scatta("introduzione")
	attesa = 0
	while d.in_corso() and attesa < 1200:
		await _fotogrammi(1)
		attesa += 1
	_verifica("dialoghi: l'introduzione mostra tutte le pagine e poi si chiude", d.pagine_mostrate - p0 == pagine.size() and not d.in_corso(),
			"pagine %d di %d" % [d.pagine_mostrate - p0, pagine.size()])
	# Le lapidi con un indizio si leggono nel riquadro.
	var lapide := Segreto.new()
	lapide.tipo = "lapide"
	lapide.testo = "Prova."
	lapide.position = g.position
	g.get_parent().add_child(lapide)
	await _fotogrammi(2)
	var r0 := d.righe_mostrate
	lapide.interagisci(g)
	await _fotogrammi(2)
	var letta := d.righe_mostrate == r0 + 1 and String(d.riga_attuale().get("chi", "")) == "Incisione"
	while d.in_corso():
		await _fotogrammi(1)
	lapide.queue_free()
	_verifica("dialoghi: una lapide con un indizio si legge nel riquadro", letta)


func _prova_elementi_nei_livelli() -> void:
	# Controllo da capo (02/12/2026): ciò che prima esisteva solo nella stanza di prova è un dato dei livelli. Il livello
	# "cripta_cuore" riusa le stanze di cripta_prova e ha arena, stanza di riposo (altare, Velata, lapide) e mid boss in
	# fondo (la Penitenza chiude le porte finché è viva); l'essenza persa e la mappa valgono anche nei livelli.
	var def := Livello.carica("cripta_cuore")
	var traccia: Array = def.get("traccia", [])
	var difetti: Array = []
	var fuori: Array = []
	var l := {}
	for seme in range(1, 21):
		var x := Livello.costruisci(def, seme)
		difetti.append_array(Livello.controlla(x))
		if x.is_empty() or x["stanze"].map(func(st: Dictionary) -> String: return st["tipo"]) != traccia:
			fuori.append(seme)
		elif l.is_empty():
			l = x
	_verifica("livelli come dati: il cuore della cripta riusa le stanze e rispetta la traccia (arena, riposo, mid boss)",
			traccia.has("mid_boss") and traccia.has("arena") and traccia.has("riposo") and fuori.is_empty() and difetti.is_empty(),
			"fuori %s, difetti %s" % [fuori, difetti.slice(0, 4)])
	var cose := {}
	for e: Dictionary in l.get("elementi", []):
		cose[String(e["cosa"])] = true
	var custodi := (l.get("arene", []) as Array).filter(func(a: Dictionary) -> bool: return bool(a.get("custode", false)))
	_verifica("livelli come dati: altare, Velata, lapide e scorciatoia arrivano nel mondo; il mid boss ha la sua arena", cose.has("riposo")
			and cose.has("npc") and cose.has("lapide") and cose.has("scorciatoia") and custodi.size() == 1, "%s, custodi %d" % [cose.keys(),
			custodi.size()])
	# Essenza persa in una stanza del livello: dopo il rimescolamento si ritrova nella stessa stanza.
	var crescita := Crescita.stato()
	var anticamera: Dictionary = (l["stanze"] as Array).filter(func(st: Dictionary) -> bool: return st["nome"] == "anticamera")[0]
	Crescita.essenza = 40
	Crescita.morte(Vector2.ZERO, 1, false, {"livello": "cripta_cuore", "stanza": "anticamera", "locale": Vector2(200, 432)})
	var altro := Livello.costruisci(def, 99)
	_principale.livello_attivo = altro
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	var st: Stanza = _principale.stanza
	var resti := st.find_children("*", "RestoEssenza", true, false)
	var dove_atteso := Vector2.INF
	for s2: Dictionary in altro["stanze"]:
		if s2["nome"] == "anticamera":
			dove_atteso = (s2["rett"] as Rect2).position + Vector2(200, 432)
	_verifica("livelli come dati: l'essenza persa resta nella stessa stanza anche quando le stanze si rimescolano",
			resti.size() == 1 and (resti[0] as Node2D).global_position.distance_to(dove_atteso) < 2.0,
			"resti %d, atteso %s" % [resti.size(), dove_atteso])
	_verifica("livelli come dati: nel livello ci sono l'altare di riposo, la Velata e la lapide",
			not st.find_children("*", "Riposo", true, false).is_empty() and not st.find_children("*", "Npc", true, false).is_empty()
			and not st.find_children("*", "Segreto", true, false).is_empty())
	# Mappa del livello: celle del suo luogo; la disposizione vecchia dello stesso livello si dimentica.
	var luogo := st.luogo_mappa()
	Crescita.esplora(Vector2(100, 100), "cripta_cuore@1")
	Crescita.esplora(Vector2(100, 100), luogo)
	_verifica("livelli come dati: la mappa si disegna anche nei livelli, una per disposizione", luogo.begins_with("cripta_cuore@")
			and not Crescita.celle_mappa(luogo).is_empty() and Crescita.celle_mappa("cripta_cuore@1").is_empty())
	# Il mid boss: entrati nella sua stanza le porte si chiudono e compare la Penitenza.
	var arena_boss: Arena = null
	for a: Node in st.get_tree().get_nodes_in_group("arene"):
		if (a as Arena).dati.get("custode", false):
			arena_boss = a
	var penitenza := false
	if arena_boss != null:
		await _sposta((arena_boss.dati["rett"] as Rect2).get_center() + Vector2(-200, 100))
		for i in 120:
			await _fotogrammi(1)
			for n: Node in st.get_tree().get_nodes_in_group("nemici"):
				if (n as Nemico).tipo == "penitenza":
					penitenza = true
			if penitenza:
				break
	_verifica("livelli come dati: nella stanza del mid boss le porte si chiudono e arriva la Penitenza",
			arena_boss != null and penitenza and arena_boss.porte_chiuse(), "arena %s penitenza %s" % [arena_boss != null, penitenza])
	Crescita.ripristina_stato(crescita)
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")


func _prova_incastro_alterno() -> void:
	# Prova completa della 0.1.128: uno scheletro in "attesa" alternava arretrare e frenare (camminata, posa da fermo,
	# camminata...) senza spostarsi e la regola anti-incastro si azzerava a ogni posa da fermo: 2 s sul posto.
	var n := Nemico.new()
	n.tipo = "scheletro"
	n.position = Vector2(400, Stanza.PAVIMENTO)
	n.set_physics_process(false)
	_principale.stanza.add_child(n)
	await _fotogrammi(2)
	var prima := Rapporto.contatore("nemici_incastrati")
	var fermato_a := -1
	for i in 90:
		n.sprite.riproduci("cammina" if i % 2 == 0 else "fermo")
		n.velocity.x = -17.0
		n.call("_controlla_incastro", 1.0 / 60.0)
		if Rapporto.contatore("nemici_incastrati") > prima:
			fermato_a = i
			break
	n.queue_free()
	_verifica("incastri: chi alterna camminata e posa da fermo senza spostarsi viene fermato entro un secondo",
			fermato_a >= 0 and fermato_a <= 60, "fermato al fotogramma %d" % fermato_a)


func _prova_ronda_senza_incastri() -> void:
	# Controllo da capo (prova completa 132b: 368 "incastri", quasi tutti ronde normali che si giravano a fine giro e
	# venivano fermate 1,5 s): una ronda libera per 15 s gira avanti e indietro senza contare incastri.
	var g := _g()
	var x_g := g.global_position
	var n := _bersaglio_colpi("granchio", 0.0)
	n.global_position = Vector2(1180, Stanza.PAVIMENTO_SOTTO)
	await _fotogrammi(2)
	n.set_physics_process(true)
	n.call("_cambia", Nemico.Stato.PATTUGLIA)
	var prima := Rapporto.contatore("nemici_incastrati")
	var x_min := n.global_position.x
	var x_max := n.global_position.x
	for i in 900:
		await _fotogrammi(1)
		g.global_position = Vector2(250, Stanza.PAVIMENTO)
		g.velocity = Vector2.ZERO
		x_min = minf(x_min, n.global_position.x)
		x_max = maxf(x_max, n.global_position.x)
	var incastri := Rapporto.contatore("nemici_incastrati") - prima
	_verifica("nemici: una ronda libera gira a fine giro senza contare incastri", incastri == 0 and x_max - x_min > 60.0,
			"incastri %d, ronda da %.0f a %.0f" % [incastri, x_min, x_max])
	n.queue_free()
	g.global_position = x_g
	await _fotogrammi(10)


func _prova_guardia() -> void:
	# Controllo da capo: il balestriere sulla balconata (36 px di ronda) camminava avanti e indietro e la regola
	# anti-incastro lo fermava di continuo (271 "incastri" su 400 in una partita). Ora sta di guardia, fermo nel mezzo.
	_principale.ricomincia_stanza()
	await _fotogrammi(5)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var arciere: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "arciere" and (n as Node2D).global_position.distance_to(Vector2(2622, 352)) < 120:
			arciere = n
	var incastri := Rapporto.contatore("nemici_incastrati")
	for i in 60 * 14:
		await _fotogrammi(1)
		if arciere != null and is_instance_valid(arciere) and arciere.get("_guardia") and absf(arciere.velocity.x) < 1.0 \
				and arciere.sprite.animazione == "fermo":
			break
	_verifica("guardia: il balestriere della balconata sta di guardia invece di camminare sul posto", arciere != null
			and bool(arciere.get("_guardia")) and Rapporto.contatore("nemici_incastrati") - incastri <= 3,
			"guardia %s, incastri nuovi %d" % [arciere.get("_guardia") if arciere != null else null,
			Rapporto.contatore("nemici_incastrati") - incastri])


func _prova_percorso() -> void:
	# Riga 36: livelli in fila, varco d'uscita, passaggio col nome del livello che porta con sé chi gioca, salvataggi
	# vecchi convertiti, ritorno al primo livello.
	var ultimo := Vector2i(Percorso.mondi().size() - 1, (Percorso.mondi()[-1]["livelli"] as Array).size() - 1)
	var l1 := Percorso.costruisci(0, 1, 7)
	_verifica("percorso: mondi fatti di livelli in fila, il primo è la stanza di prova, dopo l'ultimo il sogno finisce",
			bool(Percorso.livello(0, 0).get("stanza_di_prova", false)) and Percorso.prossimo(0, 0) == Vector2i(0, 1)
			and Percorso.prossimo(ultimo.x, ultimo.y) == Vector2i(-1, -1) and Percorso.costruisci(0, 0, 1).is_empty()
			and l1.has("inizio") and Percorso.nome(0, 1).contains("\n"), Percorso.nome(0, 1))
	# Un salvataggio della versione 1 (prima della riga 36) si converte invece di sparire.
	var vero := Partita.percorso
	var dati_veri := Partita.dati.duplicate(true)
	Partita.percorso = "user://prova_partita_v1.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("partita", "versione", 1)
	cfg.set_value("partita", "dati", {"sogno": 4, "ondata": 2, "completato": false, "vita": 3})
	Salvataggio.scrivi_cfg(cfg, Partita.percorso)
	Partita.carica()
	var convertito := Partita.esiste() and int(Partita.dati.get("sogno", 0)) == 4 and int(Partita.dati.get("livello", -1)) == 0 \
			and Partita.dati.has("mondo") and Partita.dati.has("seme")
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = dati_veri
	_verifica("percorso: un salvataggio della versione 1 si converte al formato nuovo", convertito)
	# Varco della stanza di prova: chiuso finché il sogno non si quieta, poi porta al livello dopo.
	var s: Stanza = _principale.stanza
	await _fotogrammi(3)
	var chiuso := s.uscita != null and not s.uscita.aperta
	s.sogno_completato = true
	await _fotogrammi(3)
	var aperto := s.uscita != null and s.uscita.aperta and s.uscita.puo_interagire()
	var g := _g()
	g.position = s.uscita.position + Vector2(50, -4)   # a destra: a sinistra c'è il pozzo
	g.velocity = Vector2.ZERO
	await _fotogrammi(30)
	await _scatta("varco")
	g.vita = 3
	g.munizioni["dardi"] = 7
	g.monete = 17   # revisione 62, grave 3 (scelta 1 di Vincenzo): monete, fiasche e pozioni in corso passano il varco
	g.fiasche = 1
	g.bevi("velocita", "grande")
	var passati: int = _principale.livelli_passati
	s.uscita.interagisci(g)
	var attesa := 0
	var nome_visto := false
	while _principale.livelli_passati == passati and attesa < 400:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	await _scatta("nome_del_livello")
	nome_visto = _principale._scritta_velo.text == Percorso.nome(0, 1)
	while _principale._in_transizione and attesa < 800:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(20)
	await _scatta("livello_dopo")
	var g2 := _g()
	var portato := g2 != g and g2.vita == 3 and int(g2.munizioni.get("dardi", 0)) == 7 and g2.monete == 17 and g2.fiasche == 1 \
			and g2.effetti.has("velocita")
	var nel_livello: bool = _principale.livello_attuale == 1 and not _principale.stanza.livello.is_empty()
	_verifica("percorso: il varco si apre a sogno quieto e porta al livello dopo col suo nome, chi gioca porta vita, munizioni, monete, fiasche e pozioni",
			chiuso and aperto and nome_visto and portato and nel_livello, "chiuso %s, aperto %s, nome %s, portato %s, livello %s" % [
			chiuso, aperto, nome_visto, portato, nel_livello])
	# Il salvataggio a metà mondo ricorda il livello raggiunto.
	var salvato := Partita.dati.duplicate(true)
	Partita.percorso = "user://prova_partita_livello.cfg"
	var ok := Partita.salva(_principale)
	var ricorda: bool = ok and int(Partita.dati.get("livello", 0)) == 1 and int(Partita.dati.get("seme", 0)) == _principale.seme_livello
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("percorso: il salvataggio ricorda il livello raggiunto e il suo seme", ricorda)
	# Dopo l'ultimo livello si torna al primo, un sogno più avanti.
	var sogno_prima: int = _principale.sogno
	var uscita2: Uscita = _principale.stanza.uscita
	var finito := false
	var livelli_visti: Array = [_principale.livello_attuale]
	for giro in (Percorso.mondi()[0]["livelli"] as Array).size():   # uno per livello rimasto, fino a tornare al primo
		uscita2 = _principale.stanza.uscita
		if uscita2 == null:
			break
		passati = _principale.livelli_passati
		uscita2.interagisci(_g())
		attesa = 0
		while (_principale.livelli_passati == passati or _principale._in_transizione) and attesa < 900:
			await _fotogrammi(1)
			attesa += 1
		livelli_visti.append(_principale.livello_attuale)
		if _principale.livello_attuale == 0:
			break
	finito = _principale.livello_attuale == 0 and _principale.stanza.livello.is_empty() and _principale.sogno == sogno_prima + 1
	_principale.sogno = sogno_prima
	_verifica("percorso: dopo l'ultimo livello il sogno ricomincia dalla stanza di prova", finito,
			"uscita %s, livelli %s" % [uscita2 != null, livelli_visti])
	_principale.call("_al_primo_livello")
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_boss(g: Giocatore) -> void:
	# Riga 37: boss come dati, sottotitolo (virtù fatta vizio), fasi, preparazione alle abitudini, alleati, ricompensa
	# e sigillo.
	var st: Stanza = _principale.stanza
	var dati_ok := Boss.e_boss("penitenza") and Boss.sottotitolo("penitenza") == "la Fede fatta Fanatismo" \
			and Boss.fase_per(1.0, [0.5]) == 1 and Boss.fase_per(0.5, [0.5]) == 2 and Boss.fase_per(0.2, [0.66, 0.33]) == 3
	_verifica("boss: voci nei dati, virtù fatta vizio, fasi per soglie di vita", dati_ok, Boss.sottotitolo("penitenza"))
	var abitudini_vere: Dictionary = Memoria.abitudini.duplicate()
	var crescita_vera := Crescita.stato()
	var memoria_boss := Memoria.stato()
	# Controllo da capo (alleanze): una nemesi che ti conosce, perché risponda alla chiamata del boss.
	var da_nemesi := _bersaglio_colpi("arciere", 300.0)
	await _fotogrammi(2)
	var id_prima: Array = Memoria.nemesi.map(func(r: Dictionary) -> String: return str(r.get("id", "")))
	Memoria.nemico_ha_ucciso(da_nemesi)
	da_nemesi.queue_free()
	# Nella prova completa le nemesi di prima possono essere già nella stanza (e non si sdoppiano): conta solo quella nuova
	# (la memoria si rimette com'era alla fine).
	Memoria.nemesi = Memoria.nemesi.filter(func(r: Dictionary) -> bool: return not id_prima.has(str(r.get("id", ""))))
	Memoria.abitudini["tiri"] = 100.0
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p := st.chiama_penitenza()
	await _fotogrammi(10)
	await _scatta("boss_preparato")
	var preparato := p.contromisura == "para_tiri"
	p.set_physics_process(false)
	var parate0 := Rapporto.contatore("parate_del_boss")
	for i in 30:
		p.vita = p._vita_massima
		p.subisci(1, g.global_position, 0.0, "tiro")
	p.vita = p._vita_massima
	await _fotogrammi(2)
	var parate := Rapporto.contatore("parate_del_boss") - parate0
	var evocati0 := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato:
			evocati0 += 1
	p.subisci(p.vita - p._vita_massima / 2, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(6)
	var evocati := -evocati0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato:
			evocati += 1
	await _scatta("boss_alleati")
	var alleata := false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).has_meta("alleata_del_boss") and not (n as Nemico).nemesi.is_empty():
			alleata = true
	_verifica("boss: nella seconda fase la nemesi più forte risponde alla sua chiamata (alleanza)", alleata)
	# Controllo da capo (riga 32): il riflesso. Chi tira (o non rotola né scatta) la trova che para; chi rotola, che schiva.
	_verifica("boss: nella seconda fase copia la difesa da chi gioca (riflesso del Non Narrato)", p.riflesso == "parata"
			and Nemico.RIFLESSI.get("rotolate", "") == "schivata" and p.sprite.ha("parata") and p.sprite.ha("schiva"), p.riflesso)
	_verifica("boss: si prepara alle tue abitudini (para parte dei tiri) e nella seconda fase chiama gli alleati",
			preparato and parate > 5 and parate < 25 and evocati == 2 and p.fase_boss == 2,
			"contromisura %s, parate %d su 30, alleati %d, fase %d" % [p.contromisura, parate, evocati, p.fase_boss])
	var pozioni0 := get_tree().get_nodes_in_group("raccoglibili").size()
	p.subisci(99, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(10)
	var grandi := p.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v.get("taglia", "") == "grande").size()
	var sigillo := Crescita.sigilli.has("penitenza")
	var lasciato := get_tree().get_nodes_in_group("raccoglibili").size() > pozioni0
	_verifica("boss: battuto lascia pozioni grandi ed essenza e spezza il suo sigillo", grandi >= 1 and sigillo and lasciato,
			"grandi %d, sigillo %s" % [grandi, sigillo])
	# Pulizia: alleati, pozioni ed essenza lasciati qui non devono toccare le prove dopo.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if ((n as Nemico).evocato or (n as Nemico).has_meta("alleata_del_boss")) and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	for r: Node in get_tree().get_nodes_in_group("raccoglibili"):
		if (r as Node2D).global_position.distance_to(p.global_position) < 300.0:
			r.queue_free()
	Memoria.ripristina_stato(memoria_boss)
	Memoria.abitudini = abitudini_vere
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _fotogrammi(4)
	# Controllo da capo (riga 14): un boss che sparisce senza morire (stanza nuova) spegne la barra e la musica del boss.
	var via := st.chiama_penitenza()
	await _fotogrammi(20)
	var hud_b := get_tree().get_first_node_in_group("hud")
	var accesa := float(hud_b.get("boss_vita")) >= 0.0
	via.remove_from_group("nemici")
	via.queue_free()
	await _fotogrammi(20)
	_verifica("boss: se sparisce senza morire la barra si spegne e la musica del boss finisce", accesa
			and float(hud_b.get("boss_vita")) < 0.0 and not Suoni.boss_attivo, "accesa %s, vita barra %.2f, musica del boss %s"
			% [accesa, float(hud_b.get("boss_vita")), Suoni.boss_attivo])


func _prova_boss_segreto() -> void:
	# Riga 38: tre frammenti coi loro indizi, la porta coi tre simboli, l'area segreta col Custode, il ritorno.
	var st: Stanza = _principale.stanza
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	st = _principale.stanza
	var frammenti := {}
	var indizi := 0
	var porta: Segreto = null
	for s: Node in get_tree().get_nodes_in_group("segreti"):
		var seg := s as Segreto
		match seg.tipo:
			"frammento":
				frammenti[seg.sigillo] = true
			"lapide":
				if seg.arena == null and seg.testo != "":
					indizi += 1
			"porta":
				porta = seg
	var tre := frammenti.size() == 3 and indizi >= 3 and porta != null
	var chiusa := porta != null and not porta.accesa() and porta.etichetta() == "Tocca"
	Crescita.prendi_sigillo("sigillo_cripta")
	Crescita.prendi_sigillo("sigillo_sotto")
	var due := porta != null and not porta.accesa() and porta.simboli_accesi() == 2
	Crescita.prendi_sigillo("sigillo_torre")
	var aperta := porta != null and porta.accesa() and porta.etichetta() == "Entra"
	_verifica("boss segreto: tre frammenti coi loro indizi, la porta si apre solo coi tre simboli",
			tre and chiusa and due and aperta, "frammenti %s, indizi %d, chiusa %s, due %s, aperta %s" % [frammenti.keys(), indizi, chiusa, due, aperta])
	if porta == null:
		Crescita.ripristina_stato(crescita_vera)
		return
	var g := _g()
	g.position = porta.global_position + Vector2(40, -4)
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(20)
	await _scatta("porta_dei_sigilli")
	porta.interagisci(g)
	var attesa := 0
	while not _principale.in_area_segreta and attesa < 400:
		await _fotogrammi(1)
		attesa += 1
	while _principale._in_transizione and attesa < 800:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	var custode: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "custode":
			custode = n
	var area_ok: bool = _principale.in_area_segreta and custode != null and _principale.stanza.uscita != null \
			and not _principale.stanza.uscita.aperta
	if custode != null:
		_g().position = custode.global_position + Vector2(-120, -4)
		_g().camera.reset_smoothing()
		await _fotogrammi(30)
		await _scatta("custode")
		custode.set_physics_process(false)
		for i in 12:
			if custode.stato == Nemico.Stato.MORTO:
				break
			custode.subisci(6, _g().global_position, 0.0, "mischia", {"rompe": true, "devia": true})
			await _fotogrammi(8)
	await _fotogrammi(20)
	var battuto := custode != null and custode.stato == Nemico.Stato.MORTO and Crescita.sigilli.has("custode")
	var riaperta: bool = _principale.stanza.uscita != null and _principale.stanza.uscita.aperta
	# Revisione 62 (grave 4): battuto, il Custode non si rialza: nell'area segreta non ci sono ondate. Gli alleati che ha
	# chiamato si tolgono, come se chi gioca li avesse battuti (con loro vivi l'ondata non partirebbe comunque).
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n != custode and (n as Nemico).stato != Nemico.Stato.MORTO:
			n.remove_from_group("nemici")
			n.queue_free()
	await _fotogrammi(360)
	var rialzati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and not (n as Nemico).evocato:
			rialzati.append((n as Nemico).tipo)
	_verifica("boss segreto: battuto, il Custode non si rialza (niente ondate nell'area segreta)", custode != null
			and rialzati.is_empty() and _principale.stanza.ondata == 1, "vivi %s, ondata %d" % [rialzati, _principale.stanza.ondata])
	# Controllo da capo (riga 38): la ricompensa leggendaria (solo dal Custode, mai dai forzieri) e la pagina segreta.
	var leggendaria := Crescita.sbloccato("lama_del_nome")
	# Revisione 62 (10 C-12): la pagina segreta si legge in cima al diario del menu (prima: has_method("apri"), sempre vero).
	var menu_p: Menu = _principale.menu
	menu_p.apri()
	menu_p.mostra_scheda("sogno")
	await _fotogrammi(3)
	var nel_diario := String(((menu_p.get("_info") as Dictionary)["diario"] as Label).text)
	menu_p.chiudi()
	get_tree().paused = false
	var pagina := Crescita.pagina_segreta != "" and nel_diario.begins_with(Crescita.pagina_segreta)
	var mai_nei_forzieri := true
	var caso_f := RandomNumberGenerator.new()
	var sbloccati_prima: Array = Crescita.sbloccati.duplicate()
	Crescita.sbloccati = Crescita.sbloccati.filter(func(x: String) -> bool: return x != "lama_del_nome")
	for i in 80:
		caso_f.seed = i
		if Crescita.trova_oggetto(caso_f) == "lama_del_nome":
			mai_nei_forzieri = false
	Crescita.sbloccati = sbloccati_prima
	_verifica("boss segreto: lascia la Lama del Nome (che i forzieri non danno) e la pagina segreta del diario",
			leggendaria and pagina and mai_nei_forzieri, "lama %s, pagina %s, mai nei forzieri %s" % [leggendaria, pagina, mai_nei_forzieri])
	_verifica("boss segreto: oltre la porta l'area segreta col Custode; battuto, spezza il suo sigillo e il varco si riapre",
			area_ok and battuto and riaperta, "area %s, battuto %s, riaperta %s" % [area_ok, battuto, riaperta])
	var tornato := false
	if riaperta:
		_principale.stanza.uscita.interagisci(_g())
		attesa = 0
		while (_principale.in_area_segreta or _principale._in_transizione) and attesa < 800:
			await _fotogrammi(1)
			attesa += 1
		await _fotogrammi(5)
		tornato = _principale.stanza.livello.is_empty() and absf(_g().global_position.x - porta_x()) < 80.0
	_verifica("boss segreto: il varco riporta davanti alla porta dei sigilli", tornato, str(_g().global_position))
	# Revisione 62 (scelta 7): il Custode una volta per sogno: la porta dorme fino al sogno dopo.
	var porta2: Segreto = null
	for s: Node in get_tree().get_nodes_in_group("segreti"):
		if (s as Segreto).tipo == "porta":
			porta2 = s
	var dorme_ora := porta2 != null and porta2.accesa() and porta2.dorme() and porta2.etichetta() == "Tocca"
	if porta2 != null:
		porta2.interagisci(_g())
	await _fotogrammi(5)
	var resta_fuori: bool = not _principale.in_area_segreta and not _principale._in_transizione
	_principale.sogno += 1
	var sveglia := porta2 != null and not porta2.dorme() and porta2.etichetta() == "Entra"
	_principale.sogno -= 1
	_verifica("boss segreto: battuto il Custode la porta dorme fino al sogno dopo", dorme_ora and resta_fuori and sveglia,
			"dorme %s, resta fuori %s, sveglia al sogno dopo %s" % [dorme_ora, resta_fuori, sveglia])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func porta_x() -> float:
	return 2030.0 + 40.0


func _prova_npc() -> void:
	# Riga 39: la Velata ricorda le visite (prezzi), vende, racconta delle nemesi, insegna una magia, dà una missione,
	# ricorda il tradimento e, salvata, aiuta contro il mid boss.
	var npc := get_tree().get_first_node_in_group("npc") as Npc
	_verifica("npc: la Velata è nella cripta", npc != null)
	if npc == null:
		return
	var memoria_vera := Memoria.stato()
	var crescita_vera := Crescita.stato()
	Memoria.quaderni.erase(Npc.ID)
	Crescita.ripristina_stato({})
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var g := _g()
	g.position = npc.global_position + Vector2(-30, -4)
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(20)
	await _scatta("velata")
	var p0 := Npc.prezzo(Npc.PREZZO_POZIONE)
	g.monete = 200
	d.prossime_scelte = [0]   # compra una pozione
	await npc.interagisci(g)
	var pagato := g.monete < 200 and g.monete >= 200 - p0 and g.effetti.has("salute")   # prezzo della prima visita (riga 42: in monete)
	for i in 5:
		d.prossime_scelte = [5]
		await npc.interagisci(g)
	var sconto := Npc.prezzo(Npc.PREZZO_POZIONE) < p0
	_verifica("npc: vende per monete e chi torna spesso paga meno", pagato and sconto and Npc.visite() == 6,
			"prezzo %d -> %d, visite %d" % [p0, Npc.prezzo(Npc.PREZZO_POZIONE), Npc.visite()])
	Memoria.nemesi = [{"id": "nprova", "tipo": "scheletro", "nome": "Osso Lento", "titolo": "il Paziente", "potere": 2, "vittorie": 3,
			"sconfitte": 0, "lezione": "aspetta che tu finisca di rotolare", "capacita": ["parata"]}]
	var voci := npc.voci()
	var info := npc.informazioni_nemesi()
	var magia := Crescita.prossima("mistico")
	d.prossime_scelte = [3]
	await npc.interagisci(g)
	var insegnata := not magia.is_empty() and Crescita.ha(String(magia[0]))
	_verifica("npc: voci sulle nemesi, informazioni sulla nemesi e una magia insegnata", voci.contains("Osso Lento")
			and info.contains("rotolare") and info.contains("parata") and insegnata, "%s | %s | magia %s" % [voci, info, insegnata])
	d.prossime_scelte = [4]   # accetta la missione
	await npc.interagisci(g)
	var accettata := String(Npc.quaderno().get("missione", "")) == "in_corso"
	Memoria.battuti_per_tipo["scheletro"] = int(Memoria.battuti_per_tipo.get("scheletro", 0)) + Npc.MISSIONE_SCHELETRI
	var essenza_prima := Crescita.essenza
	d.prossime_scelte = [5]
	await npc.interagisci(g)
	var compiuta := Npc.salvata() and Crescita.essenza == essenza_prima + 50
	# Revisione 62 (02 C-03): la missione compiuta è già sul disco (prima arrivava solo col prossimo nemico battuto).
	var su_disco := func(chiave: String) -> Variant:
		var cfg := ConfigFile.new()
		cfg.load(Salvataggio.file("memoria.cfg"))
		return ((cfg.get_value("memoria", "quaderni", {}) as Dictionary).get(Npc.ID, {}) as Dictionary).get(chiave, "")
	var missione_salvata := String(su_disco.call("missione")) == "compiuta"
	var st: Stanza = _principale.stanza
	g.position = Vector2(500, Stanza.PAVIMENTO)
	g.camera.reset_smoothing()
	await _fotogrammi(4)
	var boss := st.chiama_penitenza()
	var aiuti := Rapporto.contatore("aiuti_npc")
	await get_tree().create_timer(Stanza.AIUTO_VELATA + 0.5).timeout
	var aiutato := Rapporto.contatore("aiuti_npc") == aiuti + 1
	_verifica("npc: la missione si accetta e si compie, e la Velata salvata aiuta contro il mid boss", accettata and compiuta and aiutato,
			"accettata %s, compiuta %s, aiuto %s" % [accettata, compiuta, aiutato])
	if is_instance_valid(boss):
		boss.subisci(999, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(4)
	var prezzo_prima := Npc.prezzo(Npc.PREZZO_POZIONE)
	npc.subisci(1, g.global_position, 0.0)
	await _fotogrammi(4)
	while d.in_corso():
		await _fotogrammi(1)
	var tradita := Npc.tradita() and Npc.prezzo(Npc.PREZZO_POZIONE) == prezzo_prima * 2
	_verifica("npc: ricorda il tradimento (prezzi doppi)", tradita, "prezzo %d -> %d" % [prezzo_prima, Npc.prezzo(Npc.PREZZO_POZIONE)])
	var tradimento_salvato: bool = su_disco.call("tradito") is bool and su_disco.call("tradito")
	Npc.quaderno()["visite"] = 77
	Memoria.notification(NOTIFICATION_APPLICATION_PAUSED)   # il gioco va in secondo piano
	_verifica("npc: missione, tradimento e visite della Velata arrivano subito sul disco (anche andando in secondo piano)",
			missione_salvata and tradimento_salvato and int(su_disco.call("visite")) == 77, "missione %s tradimento %s visite %s" % [
			missione_salvata, tradimento_salvato, su_disco.call("visite")])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	Memoria.ripristina_stato(memoria_vera)
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_finali() -> void:
	# Riga 40: la soglia apre i finali coi sigilli (Il Sogno coi boss, Il Dormiente anche coi segreti), le pagine del
	# finale e i titoli di coda, il ciclo più duro, il colore del finale, il pacchetto per il cloud.
	var crescita_vera := Crescita.stato()
	var colori_veri: Array = Equipaggiamento.trovati.duplicate()
	Crescita.ripristina_stato({})
	var soglia := get_tree().get_first_node_in_group("soglie") as Soglia
	var nessuno := Finale.disponibili().is_empty()
	for s: String in Finale.sigilli_per(["mid", "boss"]):
		Crescita.prendi_sigillo(s)
	var solo_sogno := Finale.disponibili() == ["sogno"]
	for s: String in Finale.sigilli_per(["segreto"]):
		Crescita.prendi_sigillo(s)
	var tutti_e_due := Finale.disponibili() == ["sogno", "dormiente"]
	_verifica("finali: la soglia c'è; Il Sogno coi sigilli dei boss, Il Dormiente anche con quelli dei boss segreti",
			soglia != null and nessuno and solo_sogno and tutti_e_due and not Finale.pagine("dormiente").is_empty(),
			"sogno %s, dormiente %s" % [Finale.sigilli_per(["mid", "boss"]), Finale.sigilli_per(["segreto"])])
	if soglia != null:
		soglia.aggiorna()
		var g := _g()
		g.position = soglia.global_position + Vector2(-50, -4)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(20)
		await _scatta("soglia")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var p0 := d.pagine_mostrate
	await _principale.finale("dormiente", false)
	var pagine_ok := d.pagine_mostrate - p0 == Finale.pagine("dormiente").size()
	var ciclo := Crescita.ciclo == 1 and Crescita.finali.has("dormiente")
	var colore := Equipaggiamento.disponibile(Equipaggiamento.COLORE_FINALE)
	# Revisione 62 (10 C-12): un Sepolto nello stesso punto a ciclo 0 e a ciclo 1 (prima: la formula del gioco copiata, "o" più vita
	# per qualunque motivo).
	var vite := []
	var ciclo_vero := Crescita.ciclo
	for c in [0, ciclo_vero]:
		Crescita.ciclo = c
		var n := Nemico.new()
		n.tipo = "scheletro"
		n.position = Vector2(400, Stanza.PAVIMENTO)
		n.add_to_group("nemici")
		_principale.stanza.add_child(n)
		vite.append(n._vita_massima)
		n.remove_from_group("nemici")
		n.queue_free()
	Crescita.ciclo = ciclo_vero
	var vita_ciclo: bool = int(vite[1]) > int(vite[0])
	_verifica("finali: le pagine del finale e i titoli di coda, poi il ciclo dopo più duro e il colore del finale",
			pagine_ok and ciclo and colore and vita_ciclo, "pagine %s, ciclo %s, colore %s, vita %s" % [pagine_ok, ciclo, colore, vite])
	# Revisione 62 (scelta 4 di Vincenzo): dopo un finale la soglia si richiude; si riapre ribattendo i boss del ciclo.
	var chiusa_dopo := Finale.disponibili().is_empty()
	for s: String in Finale.sigilli_per(["mid", "boss"]):
		Crescita.prendi_sigillo(s)
	var riaperta := Finale.disponibili() == ["sogno"]
	_verifica("finali: dopo un finale la soglia si richiude finché non si ribattono i boss del ciclo", chiusa_dopo and riaperta,
			"chiusa %s, riaperta %s" % [chiusa_dopo, riaperta])
	var pac := Salvataggio.pacchetto()
	var testo := JSON.stringify(pac)
	var riletto: Variant = JSON.parse_string(testo)
	var cartella := "user://prova_cloud"
	var scritto := riletto is Dictionary and Salvataggio.da_pacchetto(riletto, cartella)
	var uguale := scritto and FileAccess.file_exists(cartella.path_join("crescita.cfg")) \
			and FileAccess.get_file_as_string(cartella.path_join("crescita.cfg")) == String((pac["file"] as Dictionary).get("crescita.cfg", ""))
	var rifiuta := not Salvataggio.da_pacchetto({"versione": 99, "file": {}}, cartella)
	_verifica("finali: il pacchetto per il cloud si scrive e si rilegge uguale (formato sconosciuto rifiutato)",
			(pac["file"] as Dictionary).size() >= 2 and uguale and rifiuta and not Salvataggio.invia_al_cloud(pac),
			"file " + str((pac["file"] as Dictionary).keys()))
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Equipaggiamento.trovati = colori_veri
	Equipaggiamento.call("_salva")
	await _fotogrammi(4)


func _prova_riposo() -> void:
	# Riga 41: la fiasca cura e si consuma (un colpo mentre si beve la fa perdere), l'altare del riposo la ricarica e
	# segna il punto da cui riprendere, la catena della torre si cala solo da sopra e poi resta: da sotto si sale.
	var crescita_vera := Crescita.stato()
	# Riga 46: dopo i finali il personaggio restava nel salone e un boia sveglio lo uccideva a metà di questa prova (il
	# cambio di stanza dopo la morte rompeva anche la prova del portale): si parte da una stanza nuova, nemici in tregua.
	while _principale._in_transizione:
		await _fotogrammi(1)
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var st: Stanza = _principale.stanza
	g.position = Vector2(470, Stanza.PAVIMENTO)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	g.fiasche = Giocatore.FIASCHE
	g.vita = 2
	var bevuta := g.bevi_fiasca()
	await _fotogrammi(60)
	var curato := bevuta and g.vita == mini(g.vita_massima(), 2 + Giocatore.FIASCA_CURA) and g.fiasche == Giocatore.FIASCHE - 1
	g.vita = 2
	g.bevi_fiasca()
	await _fotogrammi(5)
	g.subisci(1, g.global_position + Vector2(20, 0), 100.0)
	await _fotogrammi(60)
	var persa := g.vita < 2 + Giocatore.FIASCA_CURA - 1 and g.fiasche == Giocatore.FIASCHE - 2
	g.fiasche = 0
	g.vita = 2
	var vuota := not g.bevi_fiasca()
	_verifica("riposo: la fiasca cura e si consuma, un colpo mentre si beve la fa perdere, vuota non si beve", curato and persa and vuota,
			"curato %s, persa %s (vita %d), vuota %s" % [curato, persa, g.vita, vuota])
	await _fotogrammi(40)
	var altare := get_tree().get_first_node_in_group("riposi") as Riposo
	if altare != null:
		g.position = altare.global_position + Vector2(-26, -4)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(20)
		await _scatta("altare_del_riposo")
		altare.interagisci(g)
	await _fotogrammi(4)
	var ricaricato := altare != null and g.fiasche == Giocatore.FIASCHE and g.vita == g.vita_massima() \
			and _principale.punto_riposo is Vector2
	var salvato := Partita.dati.duplicate(true)
	var vero := Partita.percorso
	Partita.percorso = "user://prova_partita_riposo.cfg"
	Partita.salva(_principale)
	var ricorda: bool = (Partita.dati.get("riposo", []) as Array).size() == 2
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("riposo: l'altare rimette vita e fiasche e la partita ricorda da dove riprendere", ricaricato and ricorda)
	_principale.punto_riposo = null
	Crescita.ripristina_stato({})
	var catena: Scorciatoia = null
	for s: Node in get_tree().get_nodes_in_group("scorciatoie"):
		catena = s
	var da_sotto := catena != null and not catena.puo_interagire()   # chi gioca è giù: non si cala
	var nessuna_parete := st.zona_scalabile(Vector2(Stanza.CATENA_TORRE.x, 300.0)).is_empty()
	if catena != null:
		g.position = Stanza.CATENA_TORRE + Vector2(-14, -2)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(10)
	var da_sopra := catena != null and catena.puo_interagire()
	if catena != null:
		catena.interagisci(g)
	await _fotogrammi(10)
	await _scatta("catena_calata")
	var parete := not st.zona_scalabile(Vector2(Stanza.CATENA_TORRE.x, 300.0)).is_empty() and Scorciatoia.aperta("catena_torre")
	_verifica("riposo: la catena della torre si cala solo da sopra, poi da sotto ci si arrampica e resta aperta",
			da_sotto and nessuna_parete and da_sopra and parete, "da sotto %s, prima %s, da sopra %s, dopo %s" % [da_sotto, nessuna_parete, da_sopra, parete])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_rifugio() -> void:
	# Riga 42: le monete si raccolgono e si salvano; il rifugio ha altare, tavolo, leggio e portale (la Velata solo se
	# salvata); il portale riparte dal mondo scelto.
	var memoria_vera := Memoria.stato()
	var g := _g()
	g.monete = 0
	var m := Raccoglibile.new()
	m.cosa = "monete"
	m.quante = 4
	m.position = g.global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(40)
	var raccolte := g.monete == 4
	var salvato := Partita.dati.duplicate(true)
	var vero := Partita.percorso
	Partita.percorso = "user://prova_partita_rifugio.cfg"
	Partita.salva(_principale)
	var ricorda := int(Partita.dati.get("monete", -1)) == 4
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("rifugio: le monete si raccolgono e la partita le ricorda", raccolte and ricorda, "monete %d" % g.monete)
	Memoria.quaderno(Npc.ID)["missione"] = "compiuta"
	Memoria.quaderno(Npc.ID)["tradito"] = false
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var tipi := {}
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		tipi[(p as Postazione).tipo] = true
	var c_altare := get_tree().get_nodes_in_group("riposi").size() == 1
	var c_velata := get_tree().get_nodes_in_group("npc").size() == 1
	await _scatta("rifugio")
	var completo: bool = _principale.in_rifugio and tipi.has("tavolo") and tipi.has("leggio") and tipi.has("portale") and c_altare and c_velata \
			and not _principale.stanza.ondate_attive
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var leggio: Postazione = null
	var portale: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "leggio":
			leggio = p
		elif (p as Postazione).tipo == "portale":
			portale = p
	var r0 := d.righe_mostrate
	await leggio.interagisci(_g())
	var letto := d.righe_mostrate > r0
	# Controllo da capo (voce 42): il tavolo apre il menu della crescita.
	var tavolo: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "tavolo":
			tavolo = p
	var menu_r: Menu = _principale.menu
	var aperto_dal_tavolo := false
	if tavolo != null:
		await tavolo.interagisci(_g())
		for k in 3:
			await get_tree().process_frame
		aperto_dal_tavolo = menu_r.aperto
		if menu_r.aperto:
			menu_r.chiudi()
			_principale.get_tree().paused = false
		await _fotogrammi(3)
	_verifica("rifugio: il tavolo apre il menu della crescita (voce 42)", aperto_dal_tavolo)
	# Controllo da capo (riga 30): il mercante del rifugio vende per monete; senza monete non vende.
	var banco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "banco":
			banco = p
	var venduto := false
	var rifiutato := false
	if banco != null:
		var mat0 := Crescita.materiali
		_g().monete = 20
		d.prossime_scelte = [1]
		await banco.interagisci(_g())
		venduto = Crescita.materiali == mat0 + 3 and _g().monete == 12
		_g().monete = 2
		var fiasche0 := _g().fiasche
		d.prossime_scelte = [0]
		await banco.interagisci(_g())
		rifiutato = _g().monete == 2 and _g().fiasche == fiasche0
		Crescita.materiali = mat0
	_verifica("rifugio: il mercante vende per monete (tre materiali per 8), senza monete no (riga 30)", banco != null and venduto
			and rifiutato, "banco %s, venduto %s, rifiutato %s" % [banco != null, venduto, rifiutato])
	_verifica("rifugio: altare, tavolo, leggio, portale e la Velata salvata; niente ondate; il diario si legge",
			completo and letto, "postazioni %s, altare %s, velata %s" % [tipi.keys(), c_altare, c_velata])
	# Revisione 62 (05 C-03): l'altare del rifugio non lascia un punto da cui riprendere nei livelli.
	var altare_rifugio := get_tree().get_first_node_in_group("riposi") as Riposo
	await altare_rifugio.interagisci(_g())
	var nessun_punto: bool = _principale.get("punto_riposo") == null
	_principale.set("punto_riposo", Vector2(100, 432))   # come un altare di un livello prima del rifugio
	d.prossime_scelte = [0]
	await portale.interagisci(_g())
	var attesa := 0
	while (_principale.in_rifugio or _principale._in_transizione) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(5)
	var partito: bool = not _principale.in_rifugio and _principale.mondo_attuale == 0 and _principale.stanza.livello.is_empty()
	_verifica("rifugio: dal portale si riparte dal mondo scelto", partito)
	_verifica("rifugio: l'altare del rifugio non vale per i livelli e partendo dal portale non resta un punto di ripresa",
			nessun_punto and _principale.get("punto_riposo") == null, "dopo l'altare %s, dopo il portale %s" % [nessun_punto,
			_principale.get("punto_riposo")])
	Memoria.ripristina_stato(memoria_vera)
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_rifugio_riparato() -> void:
	# Riga 46a: il rifugio su due piani, le stanze crollate che si riparano coi materiali (e restano), lo zaino con pochi
	# posti (pieno non raccoglie; al sicuro all'altare, perso morendo), la veglia che vale un sogno.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 30})
	var def := Rifugio.definizione()
	var post: Array = (def["stanze"][0]["postazioni"] as Array).map(func(v: Array) -> String: return String(v[0]))
	var all_inizio := post.has("ripara:focolare") and post.has("ripara:scala") and not post.has("ripara:dispensa") \
			and (def["stanze"][0]["piattaforme"] as Array).is_empty() and not post.has("focolare")
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	await _scatta("rifugio_crollato")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var focolare: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "ripara:focolare":
			focolare = p
	var f0 := _g().fiasche_massime()
	d.prossime_scelte = [0]
	if focolare != null:
		await focolare.interagisci(_g())
	await _fotogrammi(10)
	var riparato := Rifugio.riparata("focolare") and Crescita.materiali == 24 and _g().fiasche_massime() == f0 + 1
	var acceso := false
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		acceso = acceso or (p as Postazione).tipo == "focolare"
	Rifugio.ripara("scala")
	var def2 := Rifugio.definizione()
	var post2: Array = (def2["stanze"][0]["postazioni"] as Array).map(func(v: Array) -> String: return String(v[0]))
	var scala := (def2["stanze"][0]["piattaforme"] as Array).size() == 4 and post2.has("ripara:dispensa") and post2.has("focolare") \
			and (def2["stanze"][0].get("scale", []) as Array).size() == 1   # riga 48: la scala ha la sua trave, non solo gradini
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	_g().global_position = Vector2(400, 216)
	await _fotogrammi(20)
	await _scatta("rifugio_piano_sopra")
	var sopra := _g().is_on_floor() and _g().global_position.y < 224.0
	_verifica("rifugio: le stanze crollate si riparano coi materiali e restano; il focolare dà una fiasca, la scala porta di sopra",
			all_inizio and riparato and acceso and scala and sopra, "inizio %s, focolare %s acceso %s, scala %s, sopra %s" % [all_inizio, riparato, acceso, scala, sopra])
	# Zaino.
	Crescita.zaino = 0
	var entrati := Rifugio.metti_nello_zaino(7)
	var m := Raccoglibile.new()
	m.cosa = "materiale"
	m.quante = 2
	m.position = _g().global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(30)
	var resta_a_terra := is_instance_valid(m) and Crescita.zaino == Rifugio.ZAINO_BASE
	if is_instance_valid(m):
		m.queue_free()
	var prima := Crescita.materiali
	var al_sicuro := Rifugio.deposita() == Rifugio.ZAINO_BASE and Crescita.materiali == prima + Rifugio.ZAINO_BASE and Crescita.zaino == 0
	Rifugio.metti_nello_zaino(3)
	var perso := Rifugio.perdi_zaino() == 3 and Crescita.zaino == 0 and Crescita.materiali == prima + Rifugio.ZAINO_BASE
	Rifugio.ripara("dispensa")
	var dispensa := Rifugio.capacita_zaino() == Rifugio.ZAINO_BASE + Rifugio.ZAINO_DISPENSA
	_verifica("rifugio: lo zaino ha pochi posti (pieno non raccoglie), si mette al sicuro all'altare, morendo si perde; la dispensa lo raddoppia",
			entrati == Rifugio.ZAINO_BASE and resta_a_terra and al_sicuro and perso and dispensa,
			"entrati %d, a terra %s, al sicuro %s, perso %s, dispensa %s" % [entrati, resta_a_terra, al_sicuro, perso, dispensa])
	# Veglia.
	Crescita.materiali = 5
	var d0 := Crescita.moltiplicatore_danno()
	var lama := Rifugio.scegli_veglia("lama") and Crescita.materiali == 3 and is_equal_approx(Crescita.moltiplicatore_danno(), d0 * 1.1)
	Crescita.nuovo_sogno()
	var sciolta := Crescita.veglia == "" and is_equal_approx(Crescita.moltiplicatore_danno(), d0)
	Rifugio.scegli_veglia("preghiera")
	var preghiera := Rifugio.fiasche_in_piu() == 2
	Crescita.materiali = 0
	var senza := not Rifugio.veglie_possibili().has("lama") and not Rifugio.scegli_veglia("lama")
	_verifica("rifugio: la veglia prima di partire vale un sogno (lama più forte, una fiasca in più), costa materiali",
			lama and sciolta and preghiera and senza, "lama %s, sciolta %s, preghiera %s, senza %s" % [lama, sciolta, preghiera, senza])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _rifugio_scena() -> Node:
	return _principale.stanza.get_node_or_null("RifugioScena")


func _prova_rifugio_completo() -> void:
	# Riga 62c (issue #35): il rifugio definitivo. Aspetto come i livelli (muro disegnato con finestre e raggi, focolare vero,
	# arredi veri, drappi nel vento); cambia con morti, scelte, boss battuti, ospiti e notti; postazioni in ogni caso
	# (mercante senza monete, fiasche piene, merce finita); ospiti con la loro giornata e frasi dell'ora e dei fatti;
	# tema e ambiente suoi; la frase della stanza di prima non lo segue.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 40, "riparate": ["focolare", "porta", "scala", "dispensa"],
			"ospiti": {"cantore": {"stato": "salvato", "umore": 70, "bisogno": "", "trascurata": 0},
				"lavandaia": {"stato": "salvato", "umore": 70, "bisogno": "", "trascurata": 0}}})
	get_tree().call_group("hud", "messaggio", "Una frase della stanza di prima", 4.0)
	Rifugio.ora_fissa = 19.0
	_principale.vai_al_rifugio()
	await _fotogrammi(30)
	var hud := get_tree().get_first_node_in_group("hud")
	var frase_tolta := float((hud.get("_messaggio") as Control).modulate.a) < 0.05
	# Aspetto.
	var grate := 0
	var vento := 0
	var nomi := {}
	for n: Node in _principale.stanza.find_children("*", "SpriteAnimato", true, false):
		var nome := str((n as SpriteAnimato)._nome)
		nomi[nome] = true
		if nome == "muro_grata":
			grate += 1
		if nome.begins_with("stendardo") and n.is_in_group("mossi_dal_vento"):
			vento += 1
	var raggi: int = (_principale.stanza.get("raggi") as Array).size()
	var fuoco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "focolare":
			fuoco = p
	var fiamme := fuoco != null and fuoco.find_children("*", "GPUParticles2D", false, false).size() >= 3 \
			and fuoco.get_node_or_null("Crepita") != null and (fuoco.get_node("Crepita") as AudioStreamPlayer2D).stream != null
	var arredi := ["tavolo_crescita", "banco_mercante", "leggio_libro", "focolare", "letto", "panca"].all(func(k: String) -> bool: return nomi.has(k))
	var scena := _rifugio_scena()
	var letti := get_tree().get_nodes_in_group("letti_rifugio")
	var rifatti := letti.filter(func(l: Node) -> bool: return str((l as SpriteAnimato)._nome) == "letto").size()
	await _scatta("rifugio_completo")
	_verifica("rifugio: muro disegnato con finestre e raggi, focolare acceso, arredi veri, drappi nel vento, letti rifatti per gli ospiti",
			grate >= 4 and raggi >= 3 and fiamme and arredi and vento >= 2 and letti.size() == 2 and rifatti == 2 and scena != null,
			"grate %d, raggi %d, fiamme %s, arredi %s, vento %d, letti %d (rifatti %d)" % [grate, raggi, fiamme, arredi, vento, letti.size(), rifatti])
	# Revisione 62c: si arriva lontano dal fuoco (prima dentro il focolare) e le alcove del muro sono buie.
	var lontano_dal_fuoco := true
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "focolare" and absf((p as Node2D).global_position.x - _g().global_position.x) < 50.0:
			lontano_dal_fuoco = false
	var alcove := get_tree().get_nodes_in_group("alcove_buie").size()
	_verifica("rifugio: si arriva lontano dal focolare e le alcove del muro sono buie", lontano_dal_fuoco and alcove >= 2,
			"lontano %s, alcove %d" % [lontano_dal_fuoco, alcove])
	_verifica("rifugio: la frase della stanza di prima non segue chi gioca", frase_tolta)
	var tacche := int(scena.get_node("Tacche").get_meta("quante")) if scena != null else -1
	var lumini0 := int(scena.get_node("Lumini").get_meta("accesi")) if scena != null else -1
	var ragnatele0 := int(scena.get_node("Ragnatele").get_meta("gradi")) if scena != null else -1
	# Cambia con chi gioca: crudeltà (crepe, meno lumini), pietà e sigilli (lumini e memorie), notti (ragnatele), chi se ne va.
	Crescita.crudelta = 12
	Crescita.misericordia = 9
	Crescita.sigilli = ["penitenza"]
	Crescita.notti = 20
	Ospiti.stato("lavandaia")["stato"] = "andato"
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	scena = _rifugio_scena()
	var crepe := scena != null and scena.get_node_or_null("Crepe") != null and int(scena.get_node("Crepe").get_meta("gradino")) == 3
	var lumini1 := int(scena.get_node("Lumini").get_meta("accesi")) if scena != null else -1
	var memorie := int(scena.get_node("Memorie").get_meta("quante")) if scena != null else -1
	var ragnatele1 := int(scena.get_node("Ragnatele").get_meta("gradi")) if scena != null else -1
	var freddo := false
	for l: Node in get_tree().get_nodes_in_group("letti_rifugio"):
		freddo = freddo or (String(l.get_meta("stato")) == "andato" and str((l as SpriteAnimato)._nome) == "letto_disfatto")
	await _scatta("rifugio_cambiato")
	_verifica("rifugio: cambia con morti, scelte, boss battuti, notti e ospiti andati (come l'occhio)",
			tacche == mini(Memoria.sogni, RifugioScena.TACCHE_MASSIME) and lumini0 == 0 and crepe and lumini1 == RifugioScena.LUMINI_MASSIMI - 3
			and memorie == 1 and ragnatele0 == 0 and ragnatele1 == 3 and freddo,
			"tacche %d/%d, lumini %d -> %d, crepe %s, memorie %d, ragnatele %d -> %d, letto freddo %s" % [tacche, Memoria.sogni, lumini0, lumini1,
			crepe, memorie, ragnatele0, ragnatele1, freddo])
	Ospiti.stato("lavandaia")["stato"] = "salvato"
	Crescita.crudelta = 0
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	# Postazioni in ogni caso: il mercante senza monete, con le fiasche piene, con la merce finita; ogni postazione si sente.
	var banco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "banco":
			banco = p
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var g := _g()
	Postazione._notte_vendite = -1   # banco pieno: le altre prove possono aver comprato in questa notte
	var suoni0 := Rapporto.contatore("suoni_postazioni")
	var rifiuti0 := Rapporto.contatore("mercante_rifiuta")
	g.monete = 0
	d.prossime_scelte = [1]
	await banco.interagisci(g)
	var senza_monete := Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 1 and Crescita.materiali == 40
	g.monete = 100
	g.fiasche = g.fiasche_massime()
	d.prossime_scelte = [0]
	await banco.interagisci(g)
	var piene := Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 2 and g.monete == 100
	for i in 3:
		d.prossime_scelte = [1]
		await banco.interagisci(g)
	d.prossime_scelte = [1]
	await banco.interagisci(g)
	var finita := Crescita.materiali == 49 and Postazione.scorta("materiali") == 0 and Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 3
	g.fiasche = 0
	for i in 2:
		d.prossime_scelte = [0]
		await banco.interagisci(g)
	d.prossime_scelte = [2]
	await banco.interagisci(g)
	for r: Node in get_tree().get_nodes_in_group("raccoglibili"):
		r.queue_free()
	var vuoto0 := Rapporto.contatore("mercante_vuoto")
	await banco.interagisci(g)
	var vuoto := Rapporto.contatore("mercante_vuoto") == vuoto0 + 1
	Crescita.notti += 1   # una notte dopo la merce torna
	var torna := Postazione.scorta("materiali") == 3 and Postazione.scorta("pozione") == 1
	var suonano := Rapporto.contatore("suoni_postazioni") > suoni0
	_verifica("rifugio: il mercante rifiuta senza monete e con le fiasche piene, la merce finisce e torna la notte dopo, le postazioni si sentono",
			senza_monete and piene and finita and vuoto and torna and suonano,
			"senza monete %s, piene %s, finita %s, vuoto %s, torna %s, suoni %s" % [senza_monete, piene, finita, vuoto, torna, suonano])
	# La giornata degli ospiti: alle 19 il Cantore siede al focolare, alle 23 dorme nel suo letto (ci va a piedi, dalle scale).
	var cantore: Ospite = null
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		if (o as Ospite).id == "cantore":
			cantore = o
	var sera := cantore != null and String(Rifugio.giornata_di("cantore")["luogo"]) == "focolare" and cantore.global_position.y > 400.0
	g.global_position = Vector2(40, 216)   # lontano dal percorso: chi gioca accanto lo ferma a guardare
	Rifugio.ora_fissa = 23.5
	if cantore != null:
		cantore.vita.velocita_routine = 16.0
	var arrivato := false
	for i in 600:
		await _fotogrammi(1)
		if cantore != null and cantore.global_position.distance_to(Rifugio.giornata_di("cantore")["dove"]) < 2.0 and cantore.vita.stato == "dorme":
			arrivato = true
			break
	var a_letto := arrivato and cantore.global_position.y < 230.0 and cantore.vita.viaggi >= 1
	# Revisione 62c: chi dorme sta sul materasso (prima per terra davanti al letto) e la notte si vede (penombra più fonda,
	# torce più basse; prima era uguale alla sera).
	var sul_materasso := false
	for l: Node in get_tree().get_nodes_in_group("letti_rifugio"):
		if cantore != null and String(l.get_meta("ospite", "")) == "cantore":
			var dy := (l as Node2D).global_position.y - cantore.global_position.y
			sul_materasso = dy >= 10.0 and dy <= 16.0 and absf((l as Node2D).global_position.x - cantore.global_position.x) < 20.0
	var st: Stanza = _principale.stanza
	var torce_notte: Array = []
	for t: Dictionary in st._torce:
		torce_notte.append(float(t["energia"]))
	var penombra := st.get_meta("penombra", null) as CanvasModulate
	var notte_vista: bool = RifugioScena.quanto_notte(st) > 0.9 and not torce_notte.is_empty() \
			and torce_notte.max() < Stanza.ENERGIA_TORCIA * 0.7 and penombra != null \
			and penombra.color.get_luminance() < (st.get_meta("penombra_sera") as Color).get_luminance() - 0.04
	_verifica("rifugio: di notte chi dorme sta sul materasso e la stanza si fa più buia e fredda",
			sul_materasso and notte_vista, "sul materasso %s, notte %.2f, torce %s" % [sul_materasso, RifugioScena.quanto_notte(st),
			str(torce_notte.slice(0, 2))])
	Rifugio.ultima_notte = {"tipo": "furto"}
	var fatti := Ospiti.frasi_dell_ora("cantore", Rifugio.fascia(), Rifugio.eventi())
	var di_notte := Ospiti.frasi_dell_ora("cantore", "notte", [])
	var parla := not fatti.is_empty() and (Ospiti.dati("cantore")["frasi"]["dopo_furto"] as Array).has(fatti[0]) \
			and (Ospiti.dati("cantore")["frasi"]["notte"] as Array).has(di_notte[0]) and Rifugio.fascia(23.5) == "notte" and Rifugio.fascia(19.0) == "sera"
	Rifugio.ultima_notte = {}
	await _scatta("rifugio_notte")
	_verifica("rifugio: ogni ospite ha la sua giornata (focolare la sera, a letto la notte, ci va dalle scale) e frasi dell'ora e dei fatti",
			sera and a_letto and parla, "sera %s, a letto %s, frasi %s" % [sera, a_letto, parla])
	# Il tema e l'ambiente del rifugio.
	for i in 30:
		Suoni.call("_process", 0.2)
	var tema := Suoni.nel_rifugio and float(Suoni.guadagni_musica()[Suoni.STRATO_RIFUGIO]) > 0.95 and float(Suoni.guadagni_ambiente()[2]) > 0.95
	Rifugio.ora_fissa = -1.0
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var fuori := not Suoni.nel_rifugio
	_verifica("rifugio: tema e ambiente suoi (fuoco, vento, gocce, voci lontane), e fuori si torna alla cripta", tema and fuori,
			"tema %s, fuori %s" % [tema, fuori])


func _prova_ospiti() -> void:
	# Riga 46b: le leggende da salvare nel sogno, ospiti del rifugio con bisogni e umore; contente danno un dono,
	# trascurate se ne vanno; l'epilogo di ognuna nel finale.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 20})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var trovati := {}
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		trovati[(o as Ospite).id] = o
	var nel_sogno := trovati.has("cantore") and trovati.has("lavandaia")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var cantore: Ospite = trovati.get("cantore")
	if cantore != null:
		_g().global_position = cantore.global_position + Vector2(-30, 0)
		await _fotogrammi(60)
		await _scatta("ospite_cantore")
		d.prossime_scelte = [0]
		await cantore.interagisci(_g())
	var lavandaia: Ospite = trovati.get("lavandaia")
	if lavandaia != null:
		_g().global_position = lavandaia.global_position + Vector2(-30, 0)
		await _fotogrammi(60)
		await _scatta("ospite_lavandaia")
		d.prossime_scelte = [2]   # "Resta qui": resta nel sogno
		await lavandaia.interagisci(_g())
	await _fotogrammi(60)
	var salvato := Ospiti.salvato("cantore") and not is_instance_valid(cantore) and Ospiti.da_incontrare("lavandaia") and is_instance_valid(lavandaia)
	_verifica("ospiti: nel sogno si parla con le leggende e si portano al rifugio (o si lasciano lì)", nel_sogno and salvato,
			"nel sogno %s, salvato %s" % [nel_sogno, salvato])
	# Rifugio: c'è, ha un bisogno, dandoglielo l'umore sale; contento, il dono.
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	Ospiti.nuovo_sogno(0, caso)
	var b := Ospiti.bisogno("cantore")
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var ospite: Ospite = null
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		if (o as Ospite).nel_rifugio:
			ospite = o
	await _scatta("ospite_rifugio")
	var g := _g()
	g.monete = 20
	Crescita.essenza = 20
	var u0 := int(Ospiti.stato("cantore")["umore"])
	d.prossime_scelte = [0]
	if ospite != null:
		await ospite.interagisci(g)
	var aiutato := b != "" and Ospiti.bisogno("cantore") == "" and int(Ospiti.stato("cantore")["umore"]) == u0 + Ospiti.AIUTO
	var dono := Ospiti.contento("cantore") and is_equal_approx(Ospiti.rallenta_agitazione(), 1.5) and Sogno.agitazione(Sogno.MINUTI_PER_AGITAZIONE * 60.0 * 1.2) == 0
	_verifica("ospiti: nel rifugio chiedono qualcosa; dandoglielo l'umore sale e, contenti, danno il loro dono",
			ospite != null and aiutato and dono, "ospite %s, bisogno %s, aiutato %s, dono %s" % [ospite != null, b, aiutato, dono])
	# Trascurato: a ogni sogno col bisogno lasciato lì e dopo i sogni agitati l'umore cala; a zero se ne va.
	var giri := 0
	while Ospiti.salvato("cantore") and giri < 20:
		Ospiti.nuovo_sogno(2, caso)
		giri += 1
	var andato := String(Ospiti.stato("cantore")["stato"]) == "andato" and giri > 3 and Crescita.momento_cupo
	Crescita.momento_cupo = false
	var pag := Finale.pagine("sogno")
	var epiloghi := Ospiti.epiloghi()
	var con_epiloghi := epiloghi.size() == 3 and pag.has(epiloghi[0]) and String(epiloghi[0]).contains("Cantore")
	_verifica("ospiti: trascurati se ne vanno per sempre; ognuno (e la Velata) ha il suo epilogo nel finale",
			andato and con_epiloghi, "andato %s dopo %d sogni, epiloghi %d" % [andato, giri, epiloghi.size()])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_scelte() -> void:
	# Riga 46c: scelte morali senza punti. Chi scappa si lascia andare o si finisce; il viandante si aiuta (lascia un
	# dono al rifugio), si ignora o si deruba (e i viandanti dopo hanno paura); la crudeltà cambia il risveglio, l'umore
	# degli ospiti e una pagina del finale.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	Memoria.quaderno("viandanti").clear()
	var g := _g()
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	# Chi scappa.
	var finito := _bersaglio_colpi("scheletro", 40.0)
	finito.set("_t_fuga", 1.0)
	finito.subisci(99, g.global_position, 0.0, "mischia", {})
	await _fotogrammi(5)
	var crudele := Crescita.crudelta == 1
	var lasciato := _bersaglio_colpi("scheletro", 80.0)
	lasciato.set("_t_fuga", 0.5)
	lasciato.call("_fuggi", g, 1.0)
	var pieta := Crescita.misericordia == 1
	for n: Nemico in [finito, lasciato]:
		if is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	_verifica("scelte: chi scappa ferito, finito è una crudeltà, lasciato andare una pietà", crudele and pieta,
			"crudelta %d, misericordia %d" % [Crescita.crudelta, Crescita.misericordia])
	# Il viandante aiutato.
	var v := Viandante.new()
	v.position = g.global_position + Vector2(30, 0)
	_principale.stanza.add_child(v)
	await _fotogrammi(5)
	await _scatta("viandante")
	g.fiasche = 2
	d.prossime_scelte = [0]
	await v.interagisci(g)
	var aiutato := g.fiasche == 1 and Crescita.dono_in_arrivo == Scelte.DONO_VIANDANTE and int(Scelte.quaderno_viandanti().get("aiutati", 0)) == 1
	# Il viandante derubato (due volte: poi i viandanti hanno paura).
	var monete0 := g.monete
	for i in 2:
		var v2 := Viandante.new()
		v2.position = g.global_position + Vector2(30, 0)
		_principale.stanza.add_child(v2)
		await _fotogrammi(2)
		d.prossime_scelte = [1]
		await v2.interagisci(g)
	var derubato := g.monete == monete0 + 2 * Scelte.MONETE_RUBATE and Crescita.crudelta == 5 and Scelte.viandanti_hanno_paura()
	var v3 := Viandante.new()
	v3.position = g.global_position + Vector2(30, 0)
	_principale.stanza.add_child(v3)
	await _fotogrammi(2)
	var scelte0 := d.scelte_fatte
	await v3.interagisci(g)
	var paura := d.scelte_fatte == scelte0 and Rapporto.contatore("viandanti_spaventati") >= 1
	_verifica("scelte: il viandante si aiuta con un sorso (dono in arrivo) o si deruba; i ladri li spaventano",
			aiutato and derubato and paura, "aiutato %s, derubato %s, paura %s" % [aiutato, derubato, paura])
	# Il segno: risveglio, finale, ospiti, dono al rifugio.
	var frase := Scelte.livello() == 2 and Scelte.frase_del_risveglio() != "" and Finale.pagine("sogno").has(Scelte.pagina_del_finale())
	Ospiti.salva_ospite("cantore")
	Scelte.crudele(1, "prova")
	var umore := int(Ospiti.stato("cantore")["umore"]) == Ospiti.UMORE_INIZIO + Scelte.UMORE_PER_CRUDELTA
	var mat0 := Crescita.materiali
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var dono := Crescita.materiali == mat0 + Scelte.DONO_VIANDANTE and Crescita.dono_in_arrivo == 0
	_verifica("scelte: la crudeltà cambia il risveglio, l'umore degli ospiti e il finale; il dono del viandante arriva al rifugio",
			frase and umore and dono, "frase %s, umore %s, dono %s" % [frase, umore, dono])
	Crescita.momento_cupo = false
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_racconto() -> void:
	# Riga 46d: i ricordi si trovano nel sogno e si rileggono al leggio; il diario racconta (e cambia con la crudeltà);
	# i momenti gravi si vedono a carboncino per qualche secondo.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var ricordi := get_tree().get_nodes_in_group("ricordi")
	var nella_stanza := Ricordo.tutti().filter(func(c: String) -> bool: return (Ricordo.dati(c).get("posto", []) as Array).size() == 2).size()
	var tutti := ricordi.size() == nella_stanza and ricordi.size() >= 3   # gli altri stanno nelle spedizioni (riga 47b)
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var r0 := d.righe_mostrate
	var primo: Ricordo = ricordi[0] if not ricordi.is_empty() else null
	var id_primo := primo.id if primo != null else ""
	if primo != null:
		_g().global_position = primo.global_position + Vector2(-24, 0)
		await _fotogrammi(60)
		await _scatta("ricordo")
		await primo.interagisci(_g())
	await _fotogrammi(50)
	var letto := d.righe_mostrate >= r0 + 3 and Crescita.ricordi.has(id_primo) and not is_instance_valid(primo)
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var leggio: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "leggio":
			leggio = p
	var r1 := d.righe_mostrate
	d.prossime_scelte = [1]
	if leggio != null:
		await leggio.interagisci(_g())
	var riletto := d.righe_mostrate >= r1 + 3
	_verifica("racconto: i ricordi si trovano nel sogno, si leggono e si rileggono al leggio del rifugio",
			tutti and letto and riletto, "tutti %s (%d), letto %s, riletto %s" % [tutti, ricordi.size(), letto, riletto])
	# Diario.
	var semplice := Crescita.voce_diario("Ho battuto un Sepolto.", 0) == "Ho battuto un Sepolto."
	Crescita.crudelta = 5
	var cupo := Crescita.voce_diario("Ho battuto un Sepolto.", 0).length() > "Ho battuto un Sepolto.".length() \
			and Crescita.voce_diario("Ho battuto un Sepolto.", 1) == "Ho battuto un Sepolto."
	_verifica("racconto: il diario cambia voce con la crudeltà (una pagina su tre)", semplice and cupo)
	# Carboncino.
	var mat0: Material = _principale._vista.material
	var fermo := get_tree().paused
	_principale.momento_cupo(2.4)
	await get_tree().create_timer(0.9).timeout
	await _scatta("carboncino")
	var valore: float = _principale.carboncino
	var acceso: bool = valore > 0.9 and float(_principale._materiale_vista.get_shader_parameter("carboncino")) > 0.9 \
			and (_principale._vista.material != null or DisplayServer.get_name() == "headless")
	await get_tree().create_timer(2.2).timeout
	var spento: bool = is_zero_approx(_principale.carboncino) and _principale._vista.material == mat0
	_verifica("racconto: un momento grave si vede a carboncino per qualche secondo, poi il mondo torna com'era",
			acceso and spento, "acceso %s (%s, in pausa %s), spento %s" % [acceso, valore, fermo, spento])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_notti() -> void:
	# Riga 47a: dall'altare si torna al rifugio senza morire (zaino a casa, monete tenute, una notte che passa); di notte
	# a volte qualcosa visita il rifugio (più spesso col passare delle notti, meno con la porta sbarrata e gli ospiti
	# contenti): materiali spariti o un ospite ferito.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var g := _g()
	var altare := get_tree().get_first_node_in_group("riposi") as Riposo
	g.monete = 9
	Crescita.zaino = 3
	var sogno0: int = _principale.sogno
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	d.prossime_scelte = [0]
	if altare != null:
		await altare.interagisci(g)
	var attesa := 0
	while (_principale._in_transizione or not _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	var tornato: bool = _principale.in_rifugio and _g().monete == 9 and Crescita.zaino == 0 and Crescita.materiali == 3 \
			and _principale.sogno == sogno0 + 1
	# Riposare (l'ultima scelta, quella del bot) non porta via.
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	altare = get_tree().get_first_node_in_group("riposi") as Riposo
	if altare != null:
		await altare.interagisci(_g())
	await _fotogrammi(30)
	var resta: bool = not _principale.in_rifugio
	_verifica("notti: dall'altare si torna al rifugio con lo zaino e le monete (e un sogno in più); riposare resta lì",
			tornato and resta, "tornato %s (monete %d, zaino %d, materiali %d), resta %s" % [tornato, _g().monete, Crescita.zaino, Crescita.materiali, resta])
	# Le notti e le visite.
	Crescita.ripristina_stato({"materiali": 10})
	var p0 := Rifugio.probabilita_visita()
	Crescita.notti = 20
	var p_tardi := Rifugio.probabilita_visita()
	Crescita.riparate = ["porta"]
	var p_porta := Rifugio.probabilita_visita()
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var furti := 0
	var notti0 := Crescita.notti
	for i in 30:
		var e := Rifugio.notte_passata(caso)
		if String(e["tipo"]) == "furto":
			furti += 1
	var crescono := p_tardi > p0 and p_porta < p_tardi and Crescita.notti == notti0 + 30 and furti > 0 and Crescita.materiali < 10
	Crescita.ripristina_stato({"riparate": [], "notti": 0})
	Ospiti.salva_ospite("cantore")
	var u0 := int(Ospiti.stato("cantore")["umore"])
	var ferito := false
	for i in 40:
		var e := Rifugio.notte_passata(caso)
		if String(e["tipo"]) == "incubi":
			ferito = int(Ospiti.stato("cantore")["umore"]) < u0
			break
	_verifica("notti: più notti passano più spesso il rifugio ha visite; la porta sbarrata protegge; furti e ospiti feriti",
			crescono and ferito, "p %.2f -> %.2f, con la porta %.2f, furti %d, ferito %s" % [p0, p_tardi, p_porta, furti, ferito])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_luoghi() -> void:
	# Riga 47b: la mappa dei sogni (strada principale e spedizioni), le spedizioni che compaiono col passare delle notti,
	# si consumano e si fanno più pericolose; dalla spedizione si torna al rifugio dall'uscita.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	var ids := func() -> Array: return Luoghi.disponibili().map(func(l: Dictionary) -> String: return String(l["id"]))
	var all_inizio: Array = ids.call()
	Crescita.notti = 5
	var dopo: Array = ids.call()
	var compaiono := all_inizio.has("mondo:0") and all_inizio.has("ossario") and not all_inizio.has("pozzo_secco") \
			and dopo.has("pozzo_secco") and dopo.has("cappella_muta") and String(all_inizio[0]) == "mondo:0"
	var buoni := true
	var difetti: Array = []
	for id: String in ["ossario", "pozzo_secco", "cappella_muta"]:
		var l := Luoghi.costruisci(id, 7)
		var dif: Array = Livello.controlla(l)
		if l.is_empty() or not dif.is_empty() or not l.has("uscita") or not bool(l.get("ritorno_al_rifugio", false)):
			buoni = false
			difetti.append([id, dif])
	_verifica("luoghi: la strada principale e le spedizioni compaiono col passare delle notti; ogni spedizione è un livello sano con l'uscita verso casa",
			compaiono and buoni, "prima %s, dopo %s, difetti %s" % [all_inizio, dopo, difetti])
	var forzieri := func(id: String) -> int: return (Luoghi.costruisci(id, 7)["forzieri"] as Array).size()
	var f0: int = forzieri.call("cappella_muta")
	var p0 := Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta"))
	Luoghi.visita("cappella_muta")
	Luoghi.visita("cappella_muta")
	var f2: int = forzieri.call("cappella_muta")
	Crescita.notti = 18
	var consumati := f2 < f0 and Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta")) > p0 and Luoghi.ondata_iniziale() == 3 \
			and Luoghi.descrivi(Luoghi.cerca("cappella_muta")).contains("già stato")
	_verifica("luoghi: le spedizioni si consumano (meno forzieri) e col tempo si fanno più pericolose", consumati,
			"forzieri %d -> %d, pericolo %d -> %d, ondata %d" % [f0, f2, p0, Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta")), Luoghi.ondata_iniziale()])
	# Controllo da capo (riga 47b): il pericolo vuol dire più nemici davvero; chi è da salvare può stare in una spedizione;
	# dopo tante notti il Dormiente parte già più agitato.
	Crescita.notti = 0
	var nemici_prima := (Luoghi.costruisci("cappella_muta", 7)["nemici"] as Array).size()
	Crescita.notti = 18
	var nemici_dopo := (Luoghi.costruisci("cappella_muta", 7)["nemici"] as Array).size()
	var con_ospite := false
	for e: Dictionary in Luoghi.costruisci("ossario", 7).get("elementi", []):
		con_ospite = con_ospite or String(e.get("cosa", "")) == "ospite"
	var agitato := Sogno.agitazione(0.0) >= 1
	Crescita.notti = 0
	var calmo := Sogno.agitazione(0.0) == 0
	_verifica("luoghi: col pericolo più nemici, una leggenda da salvare nella spedizione, il Dormiente più inquieto dopo tante notti",
			nemici_dopo > nemici_prima and con_ospite and agitato and calmo, "nemici %d -> %d, ospite %s, agitato %s, calmo %s" % [
			nemici_prima, nemici_dopo, con_ospite, agitato, calmo])
	# Mappa (foto), poi andata e ritorno.
	Crescita.ripristina_stato({"notti": 5})
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var mappa := MappaSogni.new()
	mappa.luoghi = Luoghi.disponibili()
	_principale.add_child(mappa)
	await _fotogrammi(10)
	await _scatta("mappa_sogni")
	var pulsanti := mappa.find_children("*", "Button", false, false).size()
	mappa.queue_free()
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var portale: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "portale":
			portale = p
	d.prossime_scelte = [1]   # il primo luogo dopo la strada: l'ossario
	if portale != null:
		await portale.interagisci(_g())
	var attesa := 0
	while (_principale._in_transizione or _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	var in_spedizione: bool = String(_principale.stanza.livello.get("spedizione", "")) == "ossario" and Luoghi.visite("ossario") == 1
	await _scatta("spedizione_ossario")
	# Revisione 62 (01 C-05): Continua a metà spedizione riporta lì, con gli stessi forzieri e senza contare un'altra visita.
	var forzieri_prima := (_principale.stanza.livello.get("forzieri", []) as Array).size()
	Partita.salva(_principale)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(_principale.titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var ripresa: bool = String(_principale.stanza.livello.get("spedizione", "")) == "ossario" and Luoghi.visite("ossario") == 1 \
			and (_principale.stanza.livello.get("forzieri", []) as Array).size() == forzieri_prima and not _principale.stanza.ondate_attive
	_verifica("luoghi: Continua a metà spedizione riprende la spedizione (stessi forzieri, niente ondate)", ripresa,
			"livello %s visite %d forzieri %d su %d ondate %s" % [_principale.stanza.livello.get("spedizione", ""), Luoghi.visite("ossario"),
			(_principale.stanza.livello.get("forzieri", []) as Array).size(), forzieri_prima, _principale.stanza.ondate_attive])
	var uscita: Uscita = _principale.stanza.uscita
	if uscita != null:
		uscita.interagisci(_g())
	attesa = 0
	while (_principale._in_transizione or not _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	var a_casa: bool = _principale.in_rifugio
	_verifica("luoghi: dalla mappa dei sogni si parte per una spedizione e dalla sua uscita si torna al rifugio",
			pulsanti == Luoghi.disponibili().size() + 1 and in_spedizione and a_casa,
			"pulsanti %d, in spedizione %s, a casa %s" % [pulsanti, in_spedizione, a_casa])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_48a() -> void:
	# Riga 48a: niente sfondi neri sotto l'HUD e sotto le scritte; il bottino entro 2 metri vola verso chi gioca (non se
	# non si può prendere); il bot invincibile non subisce danni (e chi gioca sì).
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var hud: Hud = _principale.hud
	var sb: StyleBox = hud.get("_messaggio").get_theme_stylebox("normal")
	var senza_fondo := not (hud.get("_velo") as CanvasItem).visible and not (sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.0)
	hud.messaggio("Una scritta senza sfondo nero", 2.0)
	await _fotogrammi(20)
	await _scatta("hud_senza_fondo")
	_verifica("hud: niente sfondo nero sotto l'angolo in alto e sotto le scritte a schermo", senza_fondo)
	var g := _g()
	g.monete = 0
	var vicino := Raccoglibile.new()
	vicino.cosa = "monete"
	vicino.quante = 2
	vicino.position = g.global_position + Vector2(40, -4)
	_principale.stanza.add_child(vicino)
	var lontano := Raccoglibile.new()
	lontano.cosa = "monete"
	lontano.quante = 3
	lontano.position = g.global_position + Vector2(-90, -4)
	_principale.stanza.add_child(lontano)
	g.munizioni["dardi"] = g.munizioni_massime("dardi")
	var pieni := Raccoglibile.new()
	pieni.cosa = "dardi"
	pieni.quante = 2
	pieni.position = g.global_position + Vector2(0, -40)
	_principale.stanza.add_child(pieni)
	await _fotogrammi(60)
	var attratte := g.monete == 2 and is_instance_valid(lontano) and is_instance_valid(pieni) and not pieni.attirato
	_verifica("bottino: entro 2 metri vola verso chi gioca, più lontano resta; munizioni già piene non lo seguono", attratte,
			"monete %d, lontano %s, pieni seguito %s" % [g.monete, is_instance_valid(lontano), pieni.attirato if is_instance_valid(pieni) else "?"])
	for r: Node in [lontano, pieni]:
		if is_instance_valid(r):
			r.queue_free()
	var v0 := g.vita
	Dispositivo.bot_attivo = true
	Dispositivo.bot_invincibile = true
	var preso := g.subisci(2, g.global_position + Vector2(20, 0), 100.0)
	g.ferita_ambiente(1, "annegamento")
	var intatto := not preso and g.vita == v0
	Dispositivo.bot_invincibile = false
	Dispositivo.bot_attivo = false
	await _fotogrammi(60)
	var colpito := g.subisci(1, g.global_position + Vector2(20, 0), 100.0) and g.vita < v0
	_verifica("bot: invincibile non subisce danni (solo il bot); chi gioca sì", intatto and colpito, "intatto %s, colpito %s" % [intatto, colpito])
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_attrazione_tutto() -> void:
	# Issue #29: tutto ciò che si raccoglie è attratto, anche ciò che non sparisce (pozioni dei forzieri, dardi del ripiano),
	# ma mai attraverso la pietra. Prima `permanente` escludeva l'attrazione: le pozioni dei forzieri restavano ferme.
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var st: Stanza = _principale.stanza
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var caso := RandomNumberGenerator.new()
	caso.seed = 29
	var voce := {"cosa": "pozione", "tipo": "salute", "taglia": "piccola"}
	var vicina: Raccoglibile = Bottino.lascia(st, g.global_position + Vector2(30, -18), [voce], true, caso)[0]
	var lontana: Raccoglibile = Bottino.lascia(st, g.global_position + Vector2(-170, -18), [voce], true, caso)[0]
	await _fotogrammi(90)
	var presa := not is_instance_valid(vicina) or bool(vicina.get("_preso"))
	lontana.set("_t", 500.0)   # molto oltre la durata del bottino che sparisce
	await _fotogrammi(30)
	_verifica("una pozione uscita da un forziere vola verso chi gioca e si raccoglie; una lontana resta a terra e non sparisce",
			presa and is_instance_valid(lontana) and not lontana.attirato and lontana.permanente,
			"presa %s, lontana %s" % [presa, is_instance_valid(lontana)])
	if is_instance_valid(lontana):
		lontana.queue_free()
	# Dardi del ripiano di legno: col ripiano intero chi gioca sotto non li attira (la pietra/il legno sta in mezzo); rotto
	# il ripiano cadono e gli volano incontro.
	var ripiano := st.meccanismi["ripiano_legno"] as Struttura
	var dardi: Raccoglibile = null
	for r: Node in st.get_children():
		if r is Raccoglibile and (r as Raccoglibile).cosa == "dardi" and (r as Raccoglibile).permanente:
			dardi = r
	g.munizioni["dardi"] = 0
	var sotto := Vector2(490, 1020)
	for i in 40:
		g.global_position = sotto   # in aria subito sotto il ripiano: entro 2 metri dai dardi, ma col legno in mezzo
		g.velocity = Vector2.ZERO
		await _fotogrammi(1)
	var fermi := dardi != null and is_instance_valid(dardi) and not dardi.attirato and absf(dardi.global_position.y - 960.0) < 2.0
	await _scatta("dardi_ripiano_intero")
	ripiano.call("_rompi")
	g.global_position = Vector2(525, Stanza.PAVIMENTO_SOTTO)
	g.velocity = Vector2.ZERO
	var foto := 0
	for i in 120:
		await _fotogrammi(1)
		if i % 6 == 0 and foto < 6 and is_instance_valid(dardi) and dardi.attirato:
			foto += 1
			await _scatta("dardi_in_volo_%d" % foto)
	_verifica("i dardi del ripiano non passano attraverso il ripiano intero; rotto, cadono e volano verso chi gioca",
			fermi and int(g.munizioni["dardi"]) == 4, "fermi %s, dardi presi %d" % [fermi, int(g.munizioni["dardi"])])
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_48d() -> void:
	# Riga 48d: mostri marini e atmosfera lovecraftiana. Occhi nel buio lontani da torce e pietra, che si chiudono
	# quando chi gioca si avvicina; tentacoli scuri in primo piano; sussurro col suo suono; nomi nuovi delle creature.
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var stanza: Stanza = _principale.stanza
	var occhi := get_tree().get_nodes_in_group("occhi_nel_buio")
	var al_posto := occhi.size() >= 3
	var inizio := _g().global_position
	for o: Node in occhi:
		var p := (o as Node2D).global_position
		for r: Rect2 in stanza.get("_rett_solidi"):
			if r.has_point(p):
				al_posto = false
		if stanza.illuminato(p):
			al_posto = false
	_verifica("occhi nel buio: almeno tre coppie, mai sulla pietra né alla luce delle torce", al_posto, "%d occhi" % occhi.size())
	var tentacoli := get_tree().get_nodes_in_group("tentacoli_sagoma")
	var stretti := tentacoli.size() >= 2
	for t: Node in tentacoli:
		var pol := (t as Polygon2D).polygon
		var alto := 0.0
		for q: Vector2 in pol:
			alto = maxf(alto, -q.y)
		stretti = stretti and alto < 140.0   # sul bordo basso: non coprono l'azione
	_verifica("tentacoli scuri in primo piano, bassi sul bordo", stretti, "%d tentacoli" % tentacoli.size())
	if not occhi.is_empty():
		var o := occhi[0] as OcchiNelBuio
		o.set("_t_chiusi", 0.0)
		var g := _g()
		g.global_position = o.global_position + Vector2(0, 400)   # lontano: si aprono
		await _fotogrammi(150)
		var aperti := o.aperti and o.apertura > 0.8
		g.global_position = o.global_position + Vector2(40, 10)
		await _fotogrammi(40)
		_verifica("occhi nel buio: si aprono al buio e si chiudono se chi gioca si avvicina", aperti and not o.aperti and o.apertura < 0.2,
				"aperti %s, poi %s %.2f" % [aperti, o.aperti, o.apertura])
	_verifica("sussurro: suono e didascalia", Suoni.ha_suono("sussurro") and Suoni.DIDASCALIE.has("sussurro"))
	_verifica("creature con nomi nuovi per chi gioca", Nemico.nome_tipo("granchio") == "Tessitrice" and Nemico.nome_tipo("medusa") == "Velo che punge")
	if DisplayServer.get_name() != "headless":
		# Revisione 0.1.107: sul formato del Pixel l'ultimo tasto della colonna del menu usciva dallo schermo.
		var menu: Menu = _principale.menu
		menu.apri()
		await _fotogrammi(10)
		var schermo := menu.get_viewport().get_visible_rect()
		var pannello := (menu.get("_pannello") as Control).get_global_rect()
		_verifica("menu: il pannello sta tutto nello schermo", schermo.encloses(pannello), "%s dentro %s" % [pannello, schermo])
		menu.chiudi()
		await _fotogrammi(5)
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("menu: pannello dentro lo schermo nel formato del Pixel")
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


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


func _prova_schermate() -> void:
	# Riga 43: la pagina "Mappa e diario" del menu: mappa, inventario (con la reliquia), bestiario (con le nemesi e le loro
	# ferite), diario.
	var memoria_vera := Memoria.stato()
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"reliquia": "dente_lupo", "sigilli": ["penitenza"], "diario": ["Sogno 1. Una pagina di prova."]})
	Memoria.battuti_per_tipo = {"scheletro": 12, "mago": 3}
	Memoria.nemesi = [{"id": "nprova2", "tipo": "scheletro", "nome": "Osso Lento", "titolo": "il Paziente", "potere": 2, "vittorie": 2,
			"sconfitte": 1, "lezione": "", "capacita": [], "ferite": ["occhio"]}]
	var menu: Menu = _principale.menu
	menu.apri()
	menu.mostra_scheda("sogno")
	await _fotogrammi(10)
	await _scatta("mappa_e_diario")
	var inv := menu.testo_inventario()
	var best := menu.testo_bestiario()
	var ok := menu.pagina_visibile("sogno") and inv.contains("Dente di lupo") and inv.contains("Sigilli: 1") \
			and best.contains("Sepolto") and best.contains("battuti: 12") and best.contains("Osso Lento") and best.contains("occhio")
	menu.mostra_scheda("gioco")
	menu.chiudi()
	_verifica("schermate: la pagina Mappa e diario ha mappa, inventario, bestiario (nemesi e ferite) e diario", ok, inv + " | " + best)
	Memoria.ripristina_stato(memoria_vera)
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _fotogrammi(4)


func _senza_scatto_di_colpo(regia: Node) -> void:
	for i in 240:
		if float(regia.get("_t_colpo")) <= 0.0 and not bool(regia.get("_pp_attivo")):   # niente colpo né primo piano in corso
			return
		await _fotogrammi(1)


func _prova_bot_giocatore() -> void:
	# 62e (issue #36): i pezzi nuovi del cervello del bot, su un bot nuovo non avviato. La partita intera (livelli,
	# rifugio, portale, persone, segreti) la controlla il bot stesso nella prova completa.
	var b := Bot.new()
	_principale.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	await _fotogrammi(2)
	var g := _g()
	var monete := g.monete
	var fiasche := g.fiasche
	g.monete = 0
	_verifica("62e: senza monete il bot dal mercante sceglie «Niente»", int(b.call("_scelta_dal_banco", g)) == Postazione.MERCE.size())
	g.monete = 999
	g.fiasche = 0
	var i := int(b.call("_scelta_dal_banco", g))
	var compra_bene := i >= 0 and i < Postazione.MERCE.size() and Postazione.scorta(String(Postazione.MERCE[i][2])) > 0
	_verifica("62e: con le monete compra una cosa che il banco ha ancora", compra_bene, "scelta %d" % i)
	g.fiasche = g.fiasche_massime()
	i = int(b.call("_scelta_dal_banco", g))
	_verifica("62e: a fiasche piene non compra una fiasca", i >= Postazione.MERCE.size() or String(Postazione.MERCE[i][2]) != "fiasca",
			"scelta %d" % i)
	g.monete = monete
	g.fiasche = fiasche
	# Ogni cosa interagibile della stanza ha un nome che il rapporto capisce (non il nome di classe di Godot).
	var sconosciuti: Array = []
	for n: Node in get_tree().get_nodes_in_group("interagibili"):
		var tipo := String(b.call("_tipo_interagibile", n))
		if tipo == n.get_class().to_lower():
			sconosciuti.append(n.name)
	_verifica("62e: il bot riconosce ogni cosa interagibile della stanza", sconosciuti.is_empty(), str(sconosciuti))
	# Il resoconto dei posti dice cosa c'era e non è stato toccato.
	b.set("_luoghi", {"posto": {"presenti": {"npc": 1, "ricordo": 2, "soglia": 1}, "usati": {"npc": 1}}})
	var r: Dictionary = b.call("_resoconto_luoghi")
	_verifica("62e: il rapporto elenca ciò che resta mai toccato (la soglia dei finali no)",
			(r["posto"]["mai_toccati"] as Array) == ["ricordo"], str(r))
	b.queue_free()
	await _fotogrammi(2)


func _prova_menu_pulito() -> void:
	# Riga 62d (issue #37): pausa con quattro voci, impostazioni senza voci tecniche, menu sviluppatore nascosto che si
	# apre con sette tocchi sulla versione o con le due levette, e si richiude solo da sé.
	var menu: Menu = _principale.menu
	var titolo: Titolo = _principale.titolo
	var svil_prima: bool = Impostazioni.leggi("gioco/sviluppatore")
	Impostazioni.scrivi("gioco/sviluppatore", false)
	menu.apri()
	await _fotogrammi(8)
	var voci_viste: Array = []
	for b: Button in (menu.get("_radice") as Node).find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			voci_viste.append(b.text)
	_verifica("menu pulito: in pausa solo Riprendi, Mappa e inventario, Impostazioni, Salva e torna al titolo",
			voci_viste == ["Riprendi", "Mappa e inventario", "Impostazioni", "Salva e torna al titolo"] and menu.vista == "radice",
			str(voci_viste))
	await _scatta("menu_pausa")
	# Mappa e inventario: quattro schede (mappa, crescita, inventario con l'equipaggiamento trovato, diario).
	(menu.voci["sogno"] as Button).pressed.emit()
	await _fotogrammi(16)
	await _scatta("menu_mappa")
	var schede_sogno: bool = menu.vista == "sogno" and menu.pagina_visibile("sogno")
	for nome: String in ["crescita", "inventario", "diario"]:
		(menu.get("_linguette_sogno")[nome] as Button).pressed.emit()
		await _fotogrammi(16)
		schede_sogno = schede_sogno and menu.pagina_visibile(nome) and menu.vista == "sogno"
		await _scatta("menu_" + nome)
	_verifica("menu pulito: Mappa e inventario in quattro schede (mappa, crescita, inventario, diario)", schede_sogno and menu.indietro())
	await _fotogrammi(2)
	# Le voci tecniche stanno nel pannello sviluppatore, le altre nella pagina della loro scheda.
	var tecniche := ["gioco/debug", "gioco/sviluppatore", "schermo/scala", "schermo/adatta", "schermo/modo", "schermo/vsync",
			"grafica/figure", "grafica/ombre_morbide", "grafica/atlante_ombre", "grafica/luci_doppie", "grafica/normali_figura",
			"grafica/toni", "grafica/primo_piano", "grafica/palette"]
	var fuori_posto: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		var attesa := "strumenti" if chiave in tecniche else Impostazioni.scheda_di(chiave)
		if menu.pagina_del_controllo(chiave) != attesa:
			fuori_posto.append("%s in %s" % [chiave, menu.pagina_del_controllo(chiave)])
	_verifica("menu pulito: ogni impostazione nella sua scheda, quelle tecniche nel menu sviluppatore", fuori_posto.is_empty(), str(fuori_posto))
	(menu.voci["impostazioni"] as Button).pressed.emit()
	await _fotogrammi(6)
	var di_servizio: Array = []
	for nome: String in ["gioco", "schermo", "grafica", "audio", "accessibilita"]:
		menu.mostra_scheda(nome)
		await _fotogrammi(2)
		if nome != "gioco":
			await _fotogrammi(14)   # la pagina entra sfumando
			await _scatta("menu_impostazioni_" + nome)
		for b: BaseButton in menu.find_children("*", "BaseButton", true, false):
			var testo := String(b.get("text")) if b.get("text") != null else ""
			if b.is_visible_in_tree() and (testo.contains("bot") or testo.contains("rapporto") or testo.contains("debug") or testo == "Aspetto e mosse"):
				di_servizio.append(testo)
	menu.mostra_scheda("gioco")
	await _fotogrammi(16)
	await _scatta("menu_impostazioni_gioco")
	_verifica("menu pulito: nelle impostazioni niente bot, rapporti, debug né aspetto", di_servizio.is_empty(), str(di_servizio))
	menu.mostra_scheda("licenze")
	var dalle_licenze := menu.indietro() and menu.vista == "impostazioni" and menu.scheda == "gioco"
	var alla_pausa := menu.indietro() and menu.vista == "radice"
	_verifica("menu pulito: Indietro torna su di un livello (licenze, impostazioni, pausa)", dalle_licenze and alla_pausa and not menu.indietro())
	# Sette tocchi sulla versione: sei non bastano.
	menu.mostra_scheda("gioco")
	for i in 6:
		menu.tasto_versione.pressed.emit()
	var sei_chiuso: bool = not Impostazioni.leggi("gioco/sviluppatore")
	menu.tasto_versione.pressed.emit()
	var sette_aperto: bool = Impostazioni.leggi("gioco/sviluppatore")
	menu.indietro()
	await _fotogrammi(4)
	var voce_svil: Button = menu.voci["sviluppatore"]
	_verifica("menu sviluppatore: si apre con sette tocchi sulla versione (sei non bastano) e compare in pausa",
			sei_chiuso and sette_aperto and voce_svil.is_visible_in_tree() and (menu.get("_segno_svil") as Label).is_visible_in_tree())
	voce_svil.pressed.emit()
	await _fotogrammi(8)
	var anteprima := menu.get("_anteprima") as Control
	var dentro := menu.vista == "sviluppatore" and menu.pagina_visibile("strumenti") and anteprima.is_visible_in_tree() \
			and menu.testo_info("dispositivo").contains("Processore")
	await _scatta("menu_sviluppatore")
	menu.mostra_scheda("aspetto")
	await _fotogrammi(6)
	dentro = dentro and menu.pagina_visibile("aspetto") and menu.tasti_prova.size() >= 20
	await _scatta("menu_sviluppatore_aspetto")
	_verifica("menu sviluppatore: strumenti, dispositivo, aspetto e mosse con l'anteprima", dentro)
	# Ripristinare le impostazioni non lo richiude; spegnere l'interruttore sì, e si torna alla pausa.
	Impostazioni.ripristina()
	var resta: bool = Impostazioni.leggi("gioco/sviluppatore")
	menu.mostra_scheda("strumenti")
	menu.scegli("gioco/sviluppatore", false)
	await _fotogrammi(4)
	_verifica("menu sviluppatore: resta aperto finché non lo si richiude da lì, poi si torna alla pausa",
			resta and not Impostazioni.leggi("gioco/sviluppatore") and menu.vista == "radice" and not voce_svil.is_visible_in_tree())
	menu.chiudi()
	# Col controller: le due levette insieme (azioni "ancora" e "fantasma").
	Input.action_press("fantasma")
	var ev := InputEventAction.new()
	ev.action = &"ancora"
	ev.pressed = true
	var da_controller := Menu.combinazione_segreta(ev) and bool(Impostazioni.leggi("gioco/sviluppatore"))
	Input.action_release("fantasma")
	var ev_sola := InputEventAction.new()
	ev_sola.action = &"ancora"
	ev_sola.pressed = true
	Impostazioni.scrivi("gioco/sviluppatore", false)
	var una_sola := not Menu.combinazione_segreta(ev_sola) and not bool(Impostazioni.leggi("gioco/sviluppatore"))
	_verifica("menu sviluppatore: col controller si apre con le due levette insieme (una sola no)", da_controller and una_sola)
	# Schermata iniziale: Continua, Nuovo sogno, Impostazioni (Esci sul computer); bot e sviluppatore solo se aperto.
	# Come Principale.mostra_titolo (senza mettere in pausa né lasciare la stanza): niente HUD e il velo della penombra.
	var hud_visibile: bool = _principale.hud.visible
	var velo := _principale.get("_velo") as ColorRect
	var velo_prima := velo.color.a
	_principale.hud.visible = false
	velo.color.a = 0.45
	titolo.mostra()
	await _fotogrammi(60)   # la colonna entra sfumando in 0,8 s
	var nascosti: bool = not (titolo.tasti["bot"] as Button).visible and not (titolo.tasti["sviluppatore"] as Button).visible
	await _scatta("titolo_pulito")
	_principale.hud.visible = hud_visibile
	velo.color.a = velo_prima
	Impostazioni.scrivi("gioco/sviluppatore", true)
	titolo.nascondi()
	titolo.mostra()
	await _fotogrammi(4)
	var compaiono: bool = (titolo.tasti["bot"] as Button).visible and (titolo.tasti["sviluppatore"] as Button).visible
	titolo.nascondi()
	_verifica("titolo pulito: bot e sviluppatore solo col menu sviluppatore aperto", nascosti and compaiono)
	Impostazioni.scrivi("gioco/sviluppatore", svil_prima)
	await _fotogrammi(2)


func _prova_consigli() -> void:
	# Riga 44: un consiglio alla volta, che sparisce quando la mossa è usata; spenti non compaiono; riaccesi ricominciano.
	var c := get_tree().get_first_node_in_group("consigli") as Consigli
	_verifica("consigli: ci sono", c != null)
	if c == null:
		return
	var imparate_vere: Array = c.imparate.duplicate()
	var contatori := {}
	for l: Array in Consigli.LEZIONI:
		for k: String in l[3]:
			contatori[k] = Rapporto.contatore(k)
			Rapporto._contatori[k] = 0
	c.ricomincia()
	c.attivo_in_prova = true
	await _fotogrammi(10)
	var primo := c.attuale() == "muovi"
	await _scatta("consiglio")
	c.impara("muovi")
	await _fotogrammi(3)
	var secondo := c.attuale() == "salta"
	Rapporto.conta("salti")
	await _fotogrammi(3)
	var terzo := c.attuale() == "attacca"
	Impostazioni.scrivi("gioco/consigli", false)
	await _fotogrammi(3)
	var spenti := c.attuale() == ""
	Impostazioni.scrivi("gioco/consigli", true)
	await _fotogrammi(3)
	var da_capo := not c.imparate.has("muovi") and c.attuale() == "muovi"   # le mosse già fatte (contatori) tornano imparate da sole
	_verifica("consigli: uno alla volta, spariscono quando la mossa è usata, spenti non compaiono, riaccesi ricominciano",
			primo and secondo and terzo and spenti and da_capo, "primo %s, secondo %s, terzo %s, spenti %s, da capo %s" % [primo, secondo, terzo, spenti, da_capo])
	# Controllo da capo: "tira" solo con un'arma da tiro in mano; i tasti scritti seguono la riassegnazione; il nuoto
	# solo in acqua.
	var g := _g()
	c.imparate = ["muovi", "salta", "attacca", "rotola", "scatta", "cambia_arma"]
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _fotogrammi(3)
	var niente_tira := c.attuale() != "tira"
	g.arma_distanza = "frecce"
	await _fotogrammi(3)
	var con_arco := c.attuale() == "tira"
	Equipaggiamento.indossa("arma", arma_prima if arma_prima != "" else "spada_viandante")
	_verifica("consigli: «tira» solo con un'arma da tiro in mano (riga 51)", niente_tira and con_arco,
			"con la spada %s, con l'arco %s" % [c.attuale() if not niente_tira else "-", con_arco])
	var touch_prima := Controlli.touch
	var pad_prima := Controlli.controller
	Controlli.touch = false
	Controlli.controller = ""
	var k := InputEventKey.new()
	k.physical_keycode = KEY_U
	Controlli.riassegna("salta", k)
	var riga_salto: Array = Consigli.LEZIONI.filter(func(l: Array) -> bool: return l[0] == "salta")[0]
	var col_tasto_nuovo := c.testo_di(riga_salto).begins_with("U ")
	Controlli.ripristina_comandi()
	var col_tasto_vecchio := not c.testo_di(riga_salto).begins_with("U ")
	Controlli.touch = touch_prima
	Controlli.controller = pad_prima
	_verifica("consigli: i tasti scritti seguono la riassegnazione (riga 45a)", col_tasto_nuovo and col_tasto_vecchio,
			c.testo_di(riga_salto))
	var nuota_fuori: bool = not c.call("_serve", "nuota", g)
	g.in_acqua = true
	var scatta_in_acqua: bool = c.call("_serve", "scatta", g)
	g.in_acqua = false
	_verifica("consigli: sott'acqua non si consiglia di scattare o rotolare", not scatta_in_acqua)
	_verifica("consigli: la lezione del nuoto compare solo in acqua", nuota_fuori and not g.in_acqua)
	# Revisione della 0.1.128: in basso il consiglio copriva il nome del boss. Con la barra accesa sale in alto.
	var hud_c := c.get_parent()
	hud_c.call("barra_boss", "Prova", 1.0)
	await _fotogrammi(2)
	var su := c.anchor_top < 0.5
	hud_c.call("barra_boss", "", -1.0)
	await _fotogrammi(2)
	_verifica("consigli: con la barra di un boss il consiglio non sta in basso sopra la barra", su and c.anchor_top > 0.8,
			"con boss %s, senza %.2f" % [su, c.anchor_top])
	c.attivo_in_prova = false
	for k2: String in contatori:
		Rapporto._contatori[k2] = contatori[k2]
	c.imparate = imparate_vere
	c.call("_salva")
	await _fotogrammi(4)


func _prova_comandi_e_traguardi() -> void:
	# Riga 45a: un'azione si riassegna (tastiera e controller, scambio col tasto già usato), i predefiniti tornano; le
	# licenze ci sono (Godot per forza); i traguardi si leggono da ciò che il gioco ricorda.
	var salto_prima := Controlli.tasto_di("salta", false)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_J   # J era di "attacca": si scambiano
	k.pressed = true
	var menu: Menu = _principale.menu
	menu.call("_ascolta", "salta")
	var preso := menu.riassegna_in_ascolto(k)
	var scambio := Controlli.tasto_di("salta", false) == "J" and Controlli.tasto_di("attacca", false) == salto_prima
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_Y
	b.pressed = true
	Controlli.riassegna("fiasca", b)
	var pulsante := Controlli.tasto_di("fiasca", true) == "Y" and Controlli.tasto_di("schiva", true) == "Back"
	Controlli.ripristina_comandi()
	var tornati := Controlli.tasto_di("salta", false) == salto_prima and Controlli.tasto_di("fiasca", true) == "Back"
	var su_libero := true
	for e: InputEvent in InputMap.action_get_events("fiasca"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_DPAD_UP:
			su_libero = false
	_verifica("comandi: si riassegnano (anche col controller, con lo scambio) e tornano ai predefiniti; la fiasca non è più sulla croce su",
			preso and scambio and pulsante and tornati and su_libero, "scambio %s, pulsante %s, tornati %s" % [scambio, pulsante, tornati])
	menu.apri()
	menu.mostra_scheda("licenze")
	await _fotogrammi(6)
	await _scatta("licenze")
	# Revisione 62 (10 C-05): "A and B or C" era sempre vero per C. La pagina si apre e mostra davvero il testo della licenza di Godot.
	var nella_pagina := false
	var pagina_licenze: Control = (menu.get("_pagine") as Dictionary).get("licenze")
	if pagina_licenze != null:
		for e: Node in pagina_licenze.find_children("*", "Label", true, false):
			if (e as Label).text.contains("Permission is hereby granted") and (e as Label).is_visible_in_tree():
				nella_pagina = true
	var licenze := menu.pagina_visibile("licenze") and nella_pagina
	menu.mostra_scheda("gioco")
	menu.chiudi()
	var memoria_vera := Memoria.stato()
	Memoria.battuti_per_tipo = {"scheletro": 120}
	var vale := Traguardi.vale("primo_sangue") and Traguardi.vale("cento_ossa") and not Traguardi.vale("il_nome")
	var nessuno_in_prova := Traguardi.controlla().is_empty()   # nelle prove non si segnano
	var stat := Traguardi.statistiche().contains("Nemici battuti: 120")
	Memoria.ripristina_stato(memoria_vera)
	_verifica("comandi: licenze e crediti nel gioco; traguardi dalla memoria (non segnati nelle prove) e statistiche",
			licenze and vale and nessuno_in_prova and stat, Traguardi.statistiche())


func _prova_bot_fermato_bene() -> void:
	# Revisione 62 (gravi 10, 12, 13): fermato durante un velo nero il bot aspetta che finisca e poi rimette la stanza di
	# prova e il titolo (prima non succedeva niente e la partita di chi gioca non si salvava più); riparando un bot
	# interrotto la crescita di chi gioca torna nel suo posto, non nel primo.
	var titolo: Titolo = _principale.titolo
	_principale.set("in_rifugio", true)
	_principale.set("_in_transizione", true)   # un velo nero in corso (cambio di stanza, morte)
	_principale.dopo_il_bot()
	await _fotogrammi(30)
	var aspetta := not titolo.visible
	_principale.set("_in_transizione", false)
	await _fotogrammi(60)
	var pulito: bool = titolo.visible and not _principale.in_rifugio and _principale.livello_attivo.is_empty()
	titolo.nascondi()
	get_tree().paused = false
	_principale.hud.visible = true
	_principale.hud.in_pausa(false)
	(_principale.get("_velo") as ColorRect).color.a = 0.0
	await _fotogrammi(10)
	_verifica("bot fermato durante un velo: aspetta, poi stanza di prova e titolo", aspetta and pulito,
			"aspetta %s, titolo e stanza di prova %s" % [aspetta, pulito])
	var crescita := Crescita.stato()
	var posto_prima := Salvataggio.posto()
	Salvataggio.cambia_posto(2)
	Crescita.percorso = Crescita.PERCORSO   # come all'avvio, prima che qualcuno abbia letto la crescita
	Crescita._caricata = false
	var stato_bot := {"crescita": Crescita.stato()}
	Crescita.percorso = Crescita.PERCORSO
	Crescita._caricata = false
	(stato_bot["crescita"] as Dictionary)["essenza"] = 555
	var impronta_primo := FileAccess.get_md5(Crescita.PERCORSO) if FileAccess.file_exists(Crescita.PERCORSO) else ""
	Bot._rimetti(stato_bot)
	var primo_intatto := (FileAccess.get_md5(Crescita.PERCORSO) if FileAccess.file_exists(Crescita.PERCORSO) else "") == impronta_primo
	var nel_posto := Crescita.percorso == Salvataggio.nel_posto("crescita.cfg", 2)
	var letto := ConfigFile.new()
	letto.load(Salvataggio.nel_posto("crescita.cfg", 2))
	var scritta := int((letto.get_value("crescita", "stato", {}) as Dictionary).get("essenza", 0)) == 555
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 2))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 2))
	Salvataggio.cambia_posto(posto_prima)
	Crescita.ripristina_stato(crescita)
	_verifica("bot interrotto col posto 2: riparando, la crescita torna nel posto 2 (il posto 1 non si tocca)", nel_posto
			and scritta and primo_intatto, "percorso %s, scritta %s, posto 1 intatto %s" % [Crescita.percorso, scritta, primo_intatto])


func _prova_posti_propri(posto_vero: int) -> void:
	# Revisione 62 (scelta 3): ogni posto ha la sua introduzione e il suo numero del sogno, e ciò che il posto nuovo non
	# ha trovato (armi, armature) torna quello di partenza. La memoria dei nemici resta una sola.
	var aspetto := Equipaggiamento.stato()
	var arma_trovata := ""
	for id: String in Equipaggiamento.oggetti_del_posto("arma"):
		if not Crescita.BASE_SBLOCCATI.has(id):
			arma_trovata = id
			break
	if not Crescita.sbloccati.has(arma_trovata):
		Crescita.sbloccati.append(arma_trovata)
	Crescita.ultimo_sogno = 9
	Crescita.introduzione_vista = true
	Crescita.salva()
	Equipaggiamento.indossa("arma", arma_trovata)
	var sogni_memoria := Memoria.sogni
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Salvataggio.cambia_posto(3)
	var arma_base := String(Equipaggiamento.indossati["arma"]) == String(Equipaggiamento.PREDEFINITO["arma"])
	var nuovo := Crescita.ultimo_sogno == 0 and not Crescita.introduzione_vista and Memoria.sogni == sogni_memoria
	# Il numero del sogno del posto 3 cresce col suo salvataggio e resta anche se la partita si cancella.
	var attiva := Partita.attiva
	Partita.attiva = true
	var sogno_vero: int = _principale.sogno
	_principale.sogno = 4
	Partita.salva(_principale)
	_principale.sogno = sogno_vero
	Partita.attiva = attiva
	Partita.cancella()
	Crescita._caricata = false
	Crescita.carica()
	var contato := Crescita.ultimo_sogno == 4
	Salvataggio.cambia_posto(posto_vero)
	var tornato := Crescita.ultimo_sogno == 9 and Crescita.introduzione_vista
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Equipaggiamento.ripristina_stato(aspetto)
	_verifica("posti di salvataggio: introduzione, numero del sogno e armi trovate sono del posto (scelta 3)",
			arma_trovata != "" and arma_base and nuovo and contato and tornato,
			"arma %s base %s nuovo %s contato %s tornato %s" % [arma_trovata, arma_base, nuovo, contato, tornato])


func _prova_rifiniture() -> void:
	# Riga 45b: tasti a schermo spostati e ingranditi (e rimessi), tre posti di salvataggio separati, l'inglese.
	var hud: Hud = _principale.hud
	var prima: Dictionary = hud.disposizione.duplicate(true)
	hud.ripristina_tasti()
	var c0 := hud.centro_tasto("salta")
	var r0 := hud.raggio_tasto("salta")
	hud.sposta_tasto("salta", Vector2(-60, -30))
	hud.scala_tasto("salta", 1.3)
	var spostato := hud.centro_tasto("salta").distance_to(c0) > 20.0 and hud.raggio_tasto("salta") > r0 * 1.2
	# Revisione 62 (grave 7): dal menu di pausa, come chi gioca: mentre si spostano i tasti il gioco resta fermo, e
	# "Fatto" riapre il menu sempre in pausa.
	var menu_p: Menu = _principale.menu
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	menu_p.call("_sposta_tasti")
	await _fotogrammi(4)
	await _scatta("tasti_in_modifica")
	var modo := hud.modifica and get_tree().paused and not menu_p.aperto
	var fatto: Button = null
	for b: Node in (hud.get("_pannello_modifica") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == "Fatto":
			fatto = b
	if fatto != null:
		fatto.pressed.emit()
	await _fotogrammi(4)
	var riaperto := fatto != null and not hud.modifica and menu_p.aperto and get_tree().paused
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	_verifica("rifiniture: spostando i tasti il gioco resta in pausa e \"Fatto\" riapre il menu in pausa", modo and riaperto
			and not get_tree().paused, "in modifica e fermo %s, riaperto in pausa %s" % [modo, riaperto])
	hud.ripristina_tasti()
	var rimesso := hud.centro_tasto("salta").distance_to(c0) < 1.0 and is_equal_approx(hud.raggio_tasto("salta"), r0)
	hud.disposizione = prima
	hud.call("_salva_disposizione")
	hud.call("_disponi")
	_verifica("rifiniture: i tasti a schermo si spostano e si ingrandiscono uno per uno, poi tornano al loro posto",
			spostato and modo and rimesso, "spostato %s, modo %s, rimesso %s" % [spostato, modo, rimesso])
	var posto_vero := Salvataggio.posto()
	var partita_vera := Partita.percorso
	var crescita_vera := Crescita.percorso
	var dati_crescita := Crescita.stato()
	var p2 := Salvataggio.nel_posto("partita.cfg", 2)
	var separati := Salvataggio.nel_posto("partita.cfg", 1) == Salvataggio.file("partita.cfg") and p2.ends_with("/posto_2/partita.cfg")
	_verifica("rifiniture: tre posti di salvataggio (il primo usa i file di sempre)", separati and Salvataggio.POSTI == 3, p2)
	# Controllo da capo (45b): cambiare posto davvero. Il posto 3 (vuoto) non prende i dati del posto 1, ciò che si
	# scrive nel 3 resta lì, e tornando al posto di prima ritornano i suoi dati intatti.
	Crescita.essenza = 321   # un valore riconoscibile nel posto di partenza (poi si rimette lo stato vero)
	Crescita.salva()
	var essenza_vera := Crescita.essenza
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Salvataggio.cambia_posto(3)
	var vuoto := Crescita.essenza == 0 and Crescita.percorso.ends_with("/posto_3/crescita.cfg")
	Crescita.essenza = 777
	Crescita.salva()
	Salvataggio.cambia_posto(posto_vero)
	var tornati := Crescita.essenza == essenza_vera
	Salvataggio.cambia_posto(3)
	var restato := Crescita.essenza == 777
	Salvataggio.cambia_posto(posto_vero)
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	_verifica("rifiniture: cambiando posto i dati di ogni posto restano i suoi (45b)", vuoto and tornati and restato
			and Crescita.essenza == essenza_vera, "vuoto %s tornati %s restato %s" % [vuoto, tornati, restato])
	await _prova_posti_propri(posto_vero)
	Partita.percorso = partita_vera
	Crescita.percorso = crescita_vera
	Crescita.ripristina_stato(dati_crescita)
	var it := tr("Riprendi")
	TranslationServer.set_locale("en")
	Lingua.carica()
	var en := tr("Riprendi")
	var menu: Menu = _principale.menu
	menu.apri()
	await _fotogrammi(4)
	await _scatta("menu_in_inglese")
	menu.chiudi()
	Lingua.applica()
	_verifica("rifiniture: le scritte cambiano lingua (inglese da dati/lingue/en.json), in italiano restano italiane", en == "Resume"
			and it == "Riprendi" and tr("Riprendi") == "Riprendi",
			"%s / %s" % [it, en])
	# Controllo da capo (riga 45b): ogni frase di dati/testi.json (dialoghi, pagine, ricordi, sussurri) ha l'inglese.
	var inglese: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/lingue/en.json"))
	var frasi: Array = []
	var da_vedere: Array = [JSON.parse_string(FileAccess.get_file_as_string("res://dati/testi.json"))]
	while not da_vedere.is_empty():
		var x: Variant = da_vedere.pop_back()
		if x is Dictionary:
			for k: String in (x as Dictionary):
				if not k.begins_with("_"):
					da_vedere.append(x[k])
		elif x is Array:
			da_vedere.append_array(x)
		elif x is String and " " in String(x) and not "%" in String(x):
			frasi.append(x)
	var senza: Array = frasi.filter(func(f: String) -> bool: return not inglese.has(f))
	_verifica("rifiniture: ogni frase dei testi (dialoghi, pagine, ricordi) ha la traduzione inglese", senza.is_empty(),
			"%d su %d senza: %s" % [senza.size(), frasi.size(), str(senza.slice(0, 3))])


func _prova_materiali() -> void:
	# Riga 30b: i materiali si raccolgono e migliorano l'arma (tre livelli), le magie crescono con l'uso, i boss lasciano
	# materiali secondo il grado.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var g := _g()
	var m := Raccoglibile.new()
	m.cosa = "materiale"
	m.quante = 3
	m.position = g.global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(40)
	var raccolti := Crescita.zaino == 3 and Crescita.materiali == 0 and Rifugio.deposita() == 3 and Crescita.materiali == 3   # riga 46a: prima nello zaino
	Crescita.materiali = 40
	var l1 := Crescita.migliora("spada") and Crescita.livello_miglioria("spada") == 1 and Crescita.materiali == 35
	Crescita.migliora("spada")
	Crescita.migliora("spada")
	var massimo := Crescita.livello_miglioria("spada") == 3 and not Crescita.migliora("spada") and is_equal_approx(Crescita.moltiplicatore_arma("spada"), 1.3)
	var costo0 := g.costo_magia()
	for i in Crescita.EVOLUZIONE_MAGIA[0]:
		Crescita.registra_uso("magia", true)
	var magia := Crescita.evoluzione("magia") == 1 and g.costo_magia() < costo0
	_verifica("materiali: si raccolgono, migliorano l'arma fino al terzo livello, le magie crescono con l'uso",
			raccolti and l1 and massimo and magia, "raccolti %s, l1 %s, massimo %s, magia %s" % [raccolti, l1, massimo, magia])
	Crescita.materiali = 0
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p: Nemico = _principale.stanza.chiama_penitenza()
	await _fotogrammi(5)
	p.subisci(999, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(10)
	var dal_boss := Crescita.materiali == int(Crescita.MATERIALI_BOSS["mid"])
	_verifica("materiali: un mid boss ne lascia secondo il suo grado", dal_boss, "materiali %d" % Crescita.materiali)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
