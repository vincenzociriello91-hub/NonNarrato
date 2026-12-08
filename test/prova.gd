extends "res://test/prove/android.gd"
# Prova automatica sul computer: fa giocare il bot (script/bot.gd, lo stesso che gira sul telefono)
# e aggiunge qualche controllo che ha senso solo qui.
#
#   godot --headless --fixed-fps 60 --path . -- --prova                (solo logica, veloce)
#   godot --fixed-fps 60 --path . -- --prova --schermate=/cartella     (con le schermate)
#   ... --solo-foto                                                    (solo qualche schermata)
#   ... --fasi=torre,enigma_cassa                                      (solo alcune fasi del bot, per correggere)
#
# Stampa "PROVA ok/FALLITA ..." per ogni controllo e chiude con "PROVA FINE falliti: N".

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--schermate="):
			_cartella = arg.trim_prefix("--schermate=")
	_principale = get_parent()
	_esegui.call_deferred()


# ------------------------------------------------------------------ aiuti

func _riga_finale() -> String:
	# La compilazione cerca "PROVA FINE falliti: 0": i saltati vengono dopo, sulla stessa riga.
	return "PROVA FINE falliti: %d, saltati: %d" % [_falliti, _saltati]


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


# Elenco unico delle prove (revisione 62, 09 P-01 e 10 P-01). PROVE = la catena dopo le mosse del Sepolto: [nome, breve];
# `--solo-mosse` lancia solo quelle brevi. Ognuna riceve chi gioca (o la stanza) preso al momento di partire, mai uno
# portato da una prova di prima. Una prova nuova = una riga qui (e una in PROVE_DOPO_IL_BOT se va nel giro intero).
const PROVE := [
	["_prova_mosse_bestione", false],
	["_prova_mosse_mago", false],
	["_prova_mosse_arciere", false],
	["_prova_mosse_saltatore", false],
	["_prova_difficile_ma_giusto", false],
	["_prova_mosse_in_partita", true],
	["_prova_creature", true],
	["_prova_figure_composte", false],
	["_prova_gigante", true],
	["_prova_arpia", true],
	["_prova_taglio", false],
	["_prova_atmosfera_zone", false],
	["_prova_figure_13", false],
	["_prova_suoni_14", false],
	["_prova_ambiente_arma", false],
	["_prova_marea", false],
	["_prova_colpi_in_stato", true],
	["_prova_nemici_acqua_parete", true],
	["_prova_bordi_nemici", false],
	["_prova_fuori_dal_mondo", false],
	["_prova_proiettili", true],
	["_prova_misure_proiettili", true],
	["_prova_tiri_con_arma", true],
	["_prova_scritte_brevi", true],
	["_prova_npc_vivi", true],
	["_prova_forward_plus", true],
	["_prova_ui_viva", true],
	["_prova_routine_nemici", true],
	["_prova_occhio", true],
	["_prova_profondita", true],
	["_prova_sfondo_3d", true],
	["_prova_mondo_vivo", true],
	["_prova_luce_acqua", true],
	["_prova_hdr", true],
	["_prova_fluidita", true],
	["_prova_schermo_veloce", true],
	["_prova_eventi", true],
	["_prova_finti", true],
	["_prova_arena", true],
	["_prova_aiuto", false],
	["_prova_quaderni", false],
	["_prova_gruppo", false],
	["_prova_osservatori", false],
	["_prova_nemesi_profonde", false],
	["_prova_impara", false],
	["_prova_crescita", false],
	["_prova_abilita", false],
	["_prova_abilita_effetti", false],
	["_prova_mosse_speciali", false],
	["_prova_giu_salto_direzione", false],
	["_prova_mimic_si_accuccia", false],
	["_prova_combattimento_62", false],
	["_prova_nemici_62", false],
	["_prova_lunga_portata", false],
	["_prova_memoria_62", false],
	["_prova_memoria_campi", false],
	["_prova_mondo_62", false],
	["_prova_interfaccia_62", false],
	["_prova_effetti_armi", false],
	["_prova_oggetti", false],
	["_prova_stati", false],
	["_prova_penitenza", false],
	["_prova_segreti", false],
	["_prova_sogno", false],
	["_prova_dialoghi", false],
	["_prova_forze", false],
	["_prova_modo_colpo", true],
	["_prova_boss", false],
	["_prova_boss_segreto", false],
	["_prova_npc", false],
	["_prova_finali", false],
	["_prova_riposo", false],
	["_prova_rifugio", false],
	["_prova_rifugio_riparato", false],
	["_prova_rifugio_completo", false],
	["_prova_ospiti", false],
	["_prova_scelte", false],
	["_prova_racconto", false],
	["_prova_notti", false],
	["_prova_luoghi", false],
	["_prova_48a", false],
	["_prova_attrazione_tutto", false],
	["_prova_48d", false],
	["_prova_avvio", false],
	["_prova_schermate", false],
	["_prova_menu_pulito", false],
	["_prova_bot_giocatore", false],
	["_prova_consigli", false],
	["_prova_comandi_e_traguardi", false],
	["_prova_rifiniture", false],
	["_prova_bot_fermato_bene", false],
	["_prova_materiali", false],
	["_prova_percorso", false],
	["_prova_elementi_nei_livelli", false],
	["_prova_guardia", false],
	["_prova_ronda_senza_incastri", false],
	["_prova_incastro_alterno", false],
	["_prova_contatori_armi", false],
	["_prova_chiudi_game_loop", false],
]

# Il giro intero dopo il bot, nell'ordine in cui girano.
const PROVE_DOPO_IL_BOT := [
	"_prova_lezione_fallita",
	"_prova_controlli_del_bot",
	"_prova_impostazioni_suoni_aggiornamenti",
	"_prova_dispositivo",
	"_prova_compenetrazioni",
	"_prova_da_giocatore",
	"_prova_hud",
	"_prova_avvio_bot",
	"_prova_livelli",
	"_prova_riscaldo",
	"_prova_trappole_bot",
	"_prova_ritirata_bot",
	"_prova_bot_ambiente",
	"_prova_bot_contro_tiratore",
	"_prova_navigatore_impara",
	"_prova_riparo_bot",
	"_prova_ombre",
	"_prova_movimenti",
	"_prova_atmosfera",
	"_prova_figure",
	"_prova_sensazioni",
	"_prova_colpi",
	"_prova_mosse_nemici",
	"_prova_catena",
	"_prova_disposizione",
	"_prova_interagibili_distanti",
	"_prova_proporzioni",
	"_prova_armonia",
	"_prova_quaternius",
	"_prova_titolo_e_salvataggi",
	"_prova_sotterraneo",
	"_prova_bottino",
	"_prova_armi_e_bestione",
	"_prova_nemesi_e_veterani",
	"_prova_meccanismi",
	"_prova_ondate",
]


func _chiama_prova(nome: String) -> void:
	if not has_method(nome):
		# Revisione 62 (09 C-09): un nome sbagliato diceva "falliti: 0" senza aver provato niente.
		_verifica("la prova %s esiste" % nome, false)
	elif get_method_argument_count(nome) > 0:
		var primo: Variant = _g()
		for m: Dictionary in get_method_list():
			if m["name"] == nome and String((m["args"] as Array)[0]["class_name"]) == "Stanza":
				primo = _principale.stanza   # _prova_sul_posto e simili vogliono la stanza
		await call(nome, primo)
	else:
		await call(nome)


func _prova_catena() -> void:
	await _gruppo_catena(false)


# Le prove di PROVE una dopo l'altra, sotto una sola copia della memoria. Se una ricomincia la stanza, i nemici della
# stanza nuova si rimettono in tregua (compilazioni 138 e 139: uccidevano chi gioca nelle prove dopo).
func _gruppo_catena(solo_brevi: bool) -> void:
	var memoria := Memoria.stato()
	for voce: Array in PROVE:
		if solo_brevi and not voce[1]:
			continue
		var g_prima := _g()
		await _chiama_prova(voce[0])
		if _g() != g_prima:
			for n: Node in get_tree().get_nodes_in_group("nemici"):
				(n as Nemico).tregua(true)
	Memoria.ripristina_stato(memoria)
	await _fotogrammi(2)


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
				await _chiama_prova(nome)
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
		await _gruppo_catena(true)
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
	for nome: String in PROVE_DOPO_IL_BOT:
		await _chiama_prova(nome)
	if bot.solo_fasi.is_empty() or bot.solo_fasi.has("prestazioni"):
		_verifica("il bot prova anche il limite FPS di chi gioca", bot.fasi.any(func(f: Dictionary) -> bool: return f["nome"] == "prestazioni_120fps"))
	print("PROVA bot: %d controlli, fasi %s" % [bot.controlli.size(), JSON.stringify(bot.fasi.map(func(f: Dictionary) -> String: return "%s %.0fs" % [f["nome"], f["secondi"]]))])
	_rimetti_da_parte(da_parte)
	_verifica("la memoria vera torna intera dopo i controlli", Memoria.stato() == memoria_vera)
	Impostazioni.ripristina()
	print(_riga_finale())
	get_tree().quit(1 if _falliti > 0 else 0)
