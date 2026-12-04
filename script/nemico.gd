class_name Nemico
extends "res://script/nemico/specie.gd"
# Nemici con un piccolo cervello: osservano, decidono, agiscono, verificano e ricordano.
#  - "scheletro": guerriero. Può partire addormentato, si risveglia se ti avvicini o se fai rumore,
#    pattuglia, ti insegue, ti cerca dove ti ha visto l'ultima volta e colpisce da vicino con un colpo
#    lento ma annunciato. Sceglie una tattica (diretto, attesa, affondo, finta) secondo quello che ha
#    funzionato contro di te finora, e a volte fa un balzo indietro quando attacchi.
#  - "mago": tiene le distanze e lancia sfere di luce (dritte, anticipate dove andrai, o a raffica).
#  - "arciere": tiene le distanze e tira dardi di balestra (dritti, anticipati, o due di fila).
#  - "pipistrello": dorme appeso, poi vola e scende in picchiata (dritto, girandoti alle spalle,
#    o aspettando che tu sia scoperto). Si colpisce mentre scende o risale, o da lontano.
#  - "bestione": lento e corazzato. Da davanti para i colpi di spada: si colpisce alle spalle,
#    dopo un suo colpo (quando è scoperto), con la magia o con le trappole. Colpisce forte e carica.
#  - "saltatore": piccolo e veloce, ti balza addosso (dritto, a zig-zag o dall'alto) e ti segue
#    saltando da una piattaforma all'altra.
#  - "granchio": dalla 0.1.107 una tessitrice a otto zampe (ragno di Mesh2Motion): si avvicina e morde chi le sta davanti.
#  - "pesce" (pesce abissale) e "medusa": vivono solo nell'acqua (ACQUATICI). Il pesce gira con la sua lanterna,
#    vede chi nuota, si ferma un attimo (la lanterna lampeggia) e scatta a mordere; la medusa pulsa, va alla deriva
#    e punge chi la tocca. Sott'acqua non si combatte ancora (ROADMAP riga 18): si colpiscono dalla riva coi tiri.
#  - "mimic": un forziere vivo. Sembra un forziere qualsiasi finché non lo apri; allora si sveglia e ti
#    salta addosso a morsi (si muove come il saltatore). Battuto, lascia pozioni migliori.
# Bottino (vedi Bottino): i deboli niente; i forti lasciano quello dell'arma con cui li hai finiti
# e a volte pozioni.
# Una nemesi (vedi Memoria) è lo stesso nemico, ma più forte, con un nome, un titolo e una frase;
# a ogni ritorno ha una capacità in più (parata, combo, rinforzi, pelle dura, furia) e resiste all'arma
# che l'ha battuta.
# Chi ha imparato che colpisci da lontano ("schiva_tiri") schiva i tuoi tiri.
# Insieme: chi ti vede chiama i compagni vicini; chi arriva secondo ti gira alle spalle; al massimo
# due (tre nelle ultime ondate) attaccano nello stesso momento. Lo scheletro può parare e concatenare
# due colpi, il bestione fino a tre. Riconoscono la tua arma preferita (Memoria.lezione_arma).
# Veterani: ogni nemico ha un posto nella stanza (id_posto) che accumula esperienza fra un sogno e
# l'altro (Memoria.veterani); il livello e l'ondata in corso lo rendono più forte.

# costruzione, cervello, fotogramma: la classe Nemico

const SENZA_NEMESI := ["mimic", "granchio", "pesce", "medusa", "tentacolo", "testa_idra", "kraken", "idra", "gigante", "arpia", "penitenza", "custode"]   # non diventano nemesi (le creature: per ora niente frasi né titoli)
const GRAVITA := 1200.0
var dorme := false
var livello := 0                 # livello da veterano (Memoria)
var rialzato := false            # torna in un'ondata: si rialza da terra
var _t_giro_visivo := 0.0         # mezzo giro in corso (vedi _aggiorna_giro)
var _giro_durata := 0.14
var _giro_da := 1
func _ready() -> void:
	_dati = (TIPI.get(tipo, TIPI["scheletro"]) as Dictionary).duplicate()
	_nascita = position
	var stanza_mia := get_parent() as Stanza
	if stanza_mia != null and tipo not in RADICATI and tipo not in CAPI:
		var fondo := stanza_mia.estensione().end.y
		if stanza_mia.livello.is_empty():
			fondo = maxf(fondo, Stanza.FONDO_SOTTO)   # la stanza di prova ha il sotterraneo sotto la telecamera della cripta
		_limite_basso = fondo + SOTTO_IL_FONDO
	_caso.seed = hash(Vector2i(position)) + int(Memoria.sogni) * 7919
	if not nemesi.is_empty():
		potere = int(nemesi.get("potere", 1))
		_dati["vita"] = int(_dati["vita"]) + potere
		if String(nemesi.get("grado", "")) == "capobanda":
			_dati["vita"] = int(_dati["vita"]) + 4   # riga 26: capobanda, un piccolo boss
			_dati["danno_extra"] = 1
		for ferita: String in nemesi.get("ferite", []):
			match ferita:
				"occhio":
					_dati["vista"] = float(_dati["vista"]) * 0.75   # vede meno da quel lato, ma i tiri li para meglio
				"braccio":
					_dati["corsa"] = float(_dati["corsa"]) * 0.95
		_dati["corsa"] = float(_dati["corsa"]) * (1.0 + 0.1 * potere)
		_dati["vista"] = float(_dati["vista"]) + 30.0 * potere
	# Veterano e ondata: un po' più di vita, velocità, vista e riflessi a ogni livello.
	if not evocato:
		livello = Memoria.livello_veterano(id_posto)
	_forza = livello + maxi(0, ondata - 1)
	_dati["vita"] = int(_dati["vita"]) + _forza / 2
	_dati["corsa"] = float(_dati["corsa"]) * (1.0 + 0.03 * _forza)
	_dati["vista"] = float(_dati["vista"]) + 8.0 * _forza
	capacita = (nemesi.get("capacita", []) as Array).duplicate()
	if livello >= 4 and not capacita.has("combo"):
		capacita.append("combo")
	if livello >= 7 and not capacita.has("parata"):
		capacita.append("parata")
	if livello >= 9 and not capacita.has("furia"):
		capacita.append("furia")
	if capacita.has("pelle_dura"):
		_dati["vita"] = int(_dati["vita"]) + 3
	mosse = MosseNemici.attive(tipo, livello, ondata, capacita, _caso, Memoria.tattiche.get(tipo, {}))
	for m: String in mosse:   # issue #17: quante volte una mossa nuova è stata sbloccata (per capire quelle mai viste)
		if not bool((MosseNemici.mossa(tipo, m)).get("base", false)):
			Rapporto.conta("sbloccata_" + m)
	if Crescita.ciclo > 0 and not evocato:
		# Riga 40: dopo un finale il sogno ricomincia più duro.
		_dati["vita"] = roundi(float(_dati["vita"]) * Finale.moltiplicatore_vita())
		_dati["corsa"] = float(_dati["corsa"]) * Finale.moltiplicatore_corsa()
	vita = _dati["vita"]
	_vita_massima = vita
	_casa = position
	collision_layer = Effetti.S_NEMICI
	collision_mask = Effetti.S_MONDO | Effetti.S_PIATTAFORME | Effetti.S_OGGETTI
	floor_snap_length = 4.0
	z_index = 5

	# Misure: corpo, zona in cui lo si colpisce, zona del suo colpo.
	var corpo := Vector2(14, 40)
	var bersaglio := Vector2(18, 40)
	var colpo := Vector2(34, 42)
	match tipo:
		"bestione":
			corpo = Vector2(22, 56)
			bersaglio = Vector2(26, 56)
			colpo = Vector2(48, 56)
		"saltatore":
			corpo = Vector2(12, 32)
			bersaglio = Vector2(16, 32)
			colpo = Vector2(30, 34)
		"pipistrello":
			corpo = Vector2(14, 12)
			bersaglio = Vector2(22, 18)
			colpo = Vector2(20, 16)
		"arpia":
			corpo = Vector2(22, 18)
			bersaglio = Vector2(40, 28)
			colpo = Vector2(34, 26)   # gli artigli sotto il corpo
		"mimic":
			corpo = Vector2(30, 24)
			bersaglio = Vector2(34, 28)
			colpo = Vector2(40, 30)
		"penitenza", "custode":
			corpo = Vector2(18, 52)
			bersaglio = Vector2(24, 54)
			colpo = Vector2(48, 44)
		"gigante":
			corpo = Vector2(28, 76)
			bersaglio = Vector2(34, 78)
			colpo = Vector2(62, 60)   # il pugno arriva lontano: SPAZIO 26 + 14 di chi gioca = 40 px dal centro, poi il braccio
		"granchio":
			corpo = Vector2(30, 18)
			bersaglio = Vector2(34, 22)
			colpo = Vector2(58, 22)   # chele larghe: arrivano a chi gli sta a contatto (SPAZIO 36 + 14 di chi gioca = 50 px dal centro)
		"pesce":
			corpo = Vector2(30, 16)
			bersaglio = Vector2(36, 22)
			colpo = Vector2(30, 18)
		"tentacolo":
			corpo = Vector2(16, 56)
			bersaglio = Vector2(22, 58)
			colpo = Vector2(70, 56)
		"testa_idra":
			corpo = Vector2(14, 60)
			bersaglio = Vector2(24, 60)
			colpo = Vector2(64, 50)
		"kraken", "idra":
			corpo = Vector2(16, 16)
			bersaglio = Vector2(60, 40)
			colpo = Vector2(4, 4)
		"medusa":
			corpo = Vector2(14, 18)
			bersaglio = Vector2(20, 26)
			colpo = Vector2(36, 44)   # i tentacoli tesi arrivano oltre la distanza a cui si scosta (24 px)
	_corpo = corpo
	var vola := tipo in VOLANTI or tipo in ACQUATICI
	if vola:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		collision_mask = Effetti.S_MONDO   # vola attraverso le piattaforme
	var centro := 0.0 if vola else -1.0  # chi vola ha la posizione al centro del corpo, gli altri ai piedi

	var rett := RectangleShape2D.new()
	rett.size = corpo
	var forma := CollisionShape2D.new()
	forma.shape = rett
	forma.position = Vector2(0, corpo.y * 0.5 * centro)
	add_child(forma)

	sprite = SpriteAnimato.new()
	sprite.carica(_dati["foglio"])
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	_applica_contorno()
	sprite.densita_cambiata.connect(_applica_contorno)
	if tipo not in CAPI:
		sprite.luce_di_taglio()   # riga 12a: filo freddo sui bordi alti, la sagoma e le lame si leggono anche al buio
	if tipo == "gigante":
		# Occhi sempre accesi: un filo di luce cremisi alla testa, così la sagoma si trova anche lontano dalle torce.
		var occhi := Effetti.luce(Color(0.95, 0.18, 0.2), 12.0, 0.5, 8.0)
		occhi.name = "Occhi"
		occhi.position = Vector2(0, -float(TESTA["gigante"]) + 4.0)
		add_child(occhi)
	Impostazioni.cambiata.connect(_su_impostazione)
	if Boss.e_boss(tipo):
		_prepara_boss()   # riga 37

	_bersaglio = Area2D.new()
	_bersaglio.collision_layer = Effetti.S_BERSAGLI
	_bersaglio.collision_mask = 0
	_bersaglio.monitoring = false
	_bersaglio.set_meta("bersaglio", self)
	var rett_b := RectangleShape2D.new()
	rett_b.size = bersaglio
	var forma_b := CollisionShape2D.new()
	forma_b.shape = rett_b
	forma_b.position = Vector2(0, bersaglio.y * 0.5 * centro)
	_centro_locale = forma_b.position
	_bersaglio.add_child(forma_b)
	add_child(_bersaglio)

	_colpo = Area2D.new()
	_colpo.collision_layer = Effetti.S_COLPI_NEMICI
	_colpo.collision_mask = Effetti.S_BERSAGLIO_GIOCATORE
	_colpo.monitorable = false
	var rett_c := RectangleShape2D.new()
	rett_c.size = colpo
	if contromisura == "lunga_portata":
		rett_c.size.x *= Boss.PORTATA_LUNGA   # revisione 62 (02 C-11): si ferma più lontano, il colpo deve arrivarci
	_forma_colpo = CollisionShape2D.new()
	_forma_colpo.shape = rett_c
	_forma_colpo.position = Vector2(0, 0) if vola else Vector2(colpo.x * 0.6, -colpo.y * 0.5)
	_colpo.add_child(_forma_colpo)
	add_child(_colpo)

	_ombra = Effetti.occlusore(self, Rect2(-5, -6, 10, 10) if vola else Rect2(-5, -corpo.y + 2.0, 10, corpo.y - 4.0), false)
	ombra = Ombra.aggiungi(self, null if vola else sprite, maxf(corpo.x + 10.0, 20.0))   # il pipistrello: solo la macchia
	if not nemesi.is_empty():
		_aspetto_nemesi()
	elif livello >= 5 and Dispositivo.profilo.get("luci_doppie", true):
		# Un veterano si riconosce dagli occhi accesi, più tenui di quelli di una nemesi.
		var occhi := Effetti.luce(Color(1.0, 0.6, 0.25), 18.0, 0.6, 12.0)
		occhi.position = Vector2(0, -2) if tipo in VOLANTI else Vector2(0, -34)
		add_child(occhi)

	if tipo in ACQUATICI:
		_prepara_acquatico()
	if tipo in RADICATI or tipo in CAPI:
		_prepara_figura()
	if dorme and sprite.ha("dorme"):
		stato = Stato.DORME
		sprite.riproduci("dorme")
		_bersaglio.monitorable = vola  # il pipistrello appeso si può colpire
		_ombra.visible = false
	elif rialzato and sprite.ha("risveglio"):
		stato = Stato.RISVEGLIO
		sprite.riproduci("risveglio", true)
		_bersaglio.monitorable = false
		_ombra.visible = false
	else:
		stato = Stato.PATTUGLIA
		sprite.riproduci("nuota" if tipo in ACQUATICI else ("base" if tipo == "idra" else ("fermo" if tipo in RADICATI or tipo in CAPI
				else ("vola" if vola else "cammina"))))
	_verso_mostrato = verso   # niente mezzo giro alla nascita


func _aspetto_nemesi() -> void:
	# Si riconosce subito: tinta di sangue se ti ha battuto, di cenere se torna per vendetta, occhi accesi.
	sprite.modulate = Color(0.8, 0.82, 1.0) if nemesi.get("cicatrice", false) else Color(1.0, 0.7, 0.62)
	if String(nemesi.get("grado", "")) == "capobanda":
		sprite.scale = sprite.scale * 1.15   # riga 26: più grande e più scuro
		sprite.modulate = sprite.modulate.darkened(0.15)
	for ferita: String in nemesi.get("ferite", []):
		_cicatrice(ferita)
	if Dispositivo.profilo.get("luci_doppie", true):
		var occhi := Effetti.luce(Color(1.0, 0.25, 0.2), 26.0, 0.9, 12.0)
		occhi.position = Vector2(0, -2) if tipo in VOLANTI else Vector2(0, -34)
		add_child(occhi)


func _cicatrice(ferita: String) -> void:
	# La ferita si vede: un segno chiaro (senza luci) sul volto, sul braccio o una bruciatura scura.
	var segno := Line2D.new()
	segno.width = 1.2
	segno.material = Catena.materiale()
	segno.z_index = 1
	match ferita:
		"occhio":
			segno.points = PackedVector2Array([Vector2(-3, -40), Vector2(3, -33)])
			segno.default_color = Color(0.85, 0.75, 0.72)
		"braccio":
			segno.points = PackedVector2Array([Vector2(4, -27), Vector2(9, -22)])
			segno.default_color = Color(0.85, 0.75, 0.72)
		_:
			segno.points = PackedVector2Array([Vector2(-5, -24), Vector2(-1, -18), Vector2(3, -24)])
			segno.default_color = Color(0.2, 0.12, 0.1)
			segno.width = 2.0
	segno.name = "Cicatrice_" + ferita
	add_child(segno)


# Controllo dei rapporti (Pixel 0.1.133): uno scheletro dell'ondata 2 è uscito dal mondo (caduto per sempre sotto la galleria)
# e l'ondata non poteva più finire. Chi nasce accanto a un altro nasce dalla parte giusta del muro e su un pavimento
# (posto_vicino); chi cade sotto il fondo della stanza torna dove stava in piedi l'ultima volta e il rapporto dice da dove.
var _limite_basso := INF
const SOTTO_IL_FONDO := 160.0


const GIRO_NEMICO := 0.14           # mezzo giro (il bestione ci mette il doppio)
func _physics_process(delta: float) -> void:
	_aggiorna_effetti_colpo(delta)
	if _t_stordito > 0.0:
		_t_stordito = maxf(0.0, _t_stordito - delta) if stato == Stato.COLPITO else 0.0
	_aggiorna_stelle()
	_t_stato += delta
	_t_tattica += delta
	_t_ricarica = maxf(0.0, _t_ricarica - delta)
	_t_pausa = maxf(0.0, _t_pausa - delta)
	_t_scoperto = maxf(0.0, _t_scoperto - delta)
	_t_salto_cassa = maxf(0.0, _t_salto_cassa - delta)
	_t_balzo = maxf(0.0, _t_balzo - delta)
	if _schivata_in_corso and _t_balzo <= 0.0:
		_schivata_in_corso = false
		Memoria.esito_tattica(tipo, "mossa:schivata", true)
	_t_firma = maxf(0.0, _t_firma - delta)
	_t_scudo = maxf(0.0, _t_scudo - delta)
	_t_passo_ombra = maxf(0.0, _t_passo_ombra - delta)
	_t_salto_tiro = maxf(0.0, _t_salto_tiro - delta)
	_t_chiodi = maxf(0.0, _t_chiodi - delta)
	_t_tana_attesa = maxf(0.0, _t_tana_attesa - delta)
	if _t_rotola > 0.0:
		_t_rotola -= delta
		if _t_rotola <= 0.0:
			_fine_rotolata()
	_t_finestra = maxf(0.0, _t_finestra - delta)
	_t_schiva = maxf(0.0, _t_schiva - delta)
	_t_parata = maxf(0.0, _t_parata - delta)
	_t_ricarica_parata = maxf(0.0, _t_ricarica_parata - delta)
	_t_fianco = maxf(0.0, _t_fianco - delta)
	_t_spinto = maxf(0.0, _t_spinto - delta)
	_t_cura = maxf(0.0, _t_cura - delta)
	if stato != Stato.MORTO:
		_t_vivo += delta
	if global_position.y > _limite_basso and stato != Stato.MORTO:
		_torna_dal_vuoto()
	_controlla_acqua_nemico()
	var vola := (tipo in VOLANTI and stato != Stato.MORTO) or tipo in ACQUATICI or tipo in RADICATI or tipo in CAPI \
			or (in_acqua and stato != Stato.MORTO) or aggrappato   # morto, il pesce sale a galla
	if not vola:
		velocity.y = minf(velocity.y + GRAVITA * delta, 500.0)

	if _giuramento > 0.0 and stato != Stato.MORTO:
		_giuramento_in_corso(delta)
		move_and_slide()
		return
	if _tana_fase != "":
		_tana(delta)   # sotto terra: la terra si muove verso chi gioca, poi esce
		move_and_slide()
		return
	if _t_ombra > 0.0:
		_passo_ombra(delta)   # sparisce e riappare: per quel mezzo secondo non guarda e non pensa
		move_and_slide()
		return
	if _t_issata > 0.0:
		_issata(delta)   # appeso a un bordo: si tira su, senza pensare ad altro
		return

	# Osserva.
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	var dx := 0.0
	var dy := 0.0
	var visto := false
	var sentito := false
	if g != null and g.stato != Giocatore.Stato.MORTO:
		dx = g.global_position.x - global_position.x
		dy = g.global_position.y - global_position.y
		var quota := 200.0 if tipo in TIRATORI or vola else (120.0 if tipo in SALTANO else 80.0)
		if tipo in SCALANO and (g.aggrappato() or aggrappato):
			quota = 320.0   # riga 18b: chi gioca sulla parete sopra di lui si vede (e lo si segue su)
		visto = absf(dx) < _vista_efficace(g) and absf(dy) < quota and _vede(g)
		sentito = _sente(g, dx, dy)
		_osserva_giocatore(g)
		if visto or sentito:
			_ultimo_visto = g.global_position
			_ha_ricordo = true
		if visto and not annunciato and not nemesi.is_empty() and stato != Stato.DORME:
			_annuncia()
		if visto and not _allertato and stato not in [Stato.DORME, Stato.RISVEGLIO, Stato.MORTO]:
			if tipo in DEBOLI and nemesi.is_empty() and not evocato and livello < 3 and _caso.randf() < 0.2 * Memoria.leggenda():
				_t_fuga = FUGA_DURATA   # riga 26: ha sentito parlare di te
				_fuggito = true
				Rapporto.conta("fughe_per_leggenda")
			_allertato = true
			_chiama_compagni(g)
			if _t_fuga <= 0.0:
				_forse_osservatore()
		_controlla_furia()
		if tipo not in ACQUATICI and _reagisci_al_colpo(g, dx, dy):
			move_and_slide()
			sprite.flip_h = verso < 0
			return
		if stato in [Stato.INSEGUE, Stato.FERMO, Stato.PATTUGLIA] and tipo not in ACQUATICI and _schiva_tiri():
			move_and_slide()
			sprite.flip_h = verso < 0
			return

	if tipo == "pipistrello" and stato not in [Stato.COLPITO, Stato.MORTO]:
		_pipistrello(g, delta, dx, dy, visto or sentito)
	elif tipo == "arpia" and stato not in [Stato.COLPITO, Stato.MORTO]:
		_arpia(g, delta, dx, dy, visto or sentito)
	elif tipo in ACQUATICI and stato not in [Stato.COLPITO, Stato.MORTO]:
		_acquatico(g, delta)
	elif tipo in CAPI and stato != Stato.MORTO:
		_capo(delta)
	elif tipo in RADICATI and stato not in [Stato.COLPITO, Stato.MORTO, Stato.ATTACCO]:
		_radicato(g, dx, dy)
	else:
		match stato:
			Stato.DORME:
				velocity.x = 0.0
				if g != null and ((absf(dx) < 120.0 and absf(dy) < 70.0) or sentito):
					_risvegliati()
			Stato.RISVEGLIO:
				velocity.x = 0.0
				if _t_stato >= sprite.durata("risveglio"):
					_bersaglio.set_deferred("monitorable", true)
					_ombra.visible = true
					_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)   # issue #19: il tiratore svegliato tira
			Stato.PATTUGLIA:
				if in_acqua:
					_nuota_nemico(g, delta, dx, dy, false)   # ha perso chi gioca in acqua: a galla e fuori
				else:
					_pattuglia(visto or sentito)
			Stato.FERMO:
				if _t_fuga > 0.0:
					_fuggi(g, delta)
				elif _t_allarme > 0.0:
					_dai_allarme(g, delta)
				else:
					_tiratore(g, dx, dy, visto, delta)
			Stato.INSEGUE:
				if _t_fuga > 0.0:
					_fuggi(g, delta)
				elif _t_allarme > 0.0:
					_dai_allarme(g, delta)
				elif aggrappato:
					_scala(g, delta, dx, dy)
				elif in_acqua:
					_nuota_nemico(g, delta, dx, dy, visto)
				elif tipo in SCALANO and g != null and visto and _verso_la_parete(g, dx, dy):
					pass
				elif tipo in SCALANO and g != null and _bordo_da_prendere(dx, dy):
					pass
				elif tipo in SALTANO:
					_saltatore(g, delta, dx, dy, visto)
				else:
					_insegui(g, delta, dx, dy, visto)
			Stato.ATTACCO:
				if _in_balzo:
					_balzo(g)
				else:
					_attacca(g)
			Stato.LANCIA:
				_lancia(g)
			Stato.COLPITO:
				if vola:
					velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
				else:
					velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
				if _t_stato >= 0.3:
					if tipo in VOLANTI:
						_fase_volo = "risale"
					_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)
			Stato.MORTO:
				velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
				if tipo in ACQUATICI:   # morto, sale piano a galla e resta lì
					velocity.y = move_toward(velocity.y, -42.0, 80.0 * delta)
				# Riga 13a (guida di stile: i nemici morendo si dissolvono in cenere o polvere): finita la caduta il corpo si
				# scurisce, poi si sfalda in cenere e sparisce. Il pesce morto sale invece a galla; i pezzi delle figure hanno i loro.
				var dissolve := tipo not in ACQUATICI and tipo not in CAPI and tipo not in RADICATI
				var fine_morte := 0.9 if tipo == "arpia" else (sprite.durata("morte") + 0.5 if sprite.ha("morte") else 1.2)
				if dissolve and _t_stato < fine_morte and _t_stato > fine_morte - 0.6:
					sprite.self_modulate = Color.WHITE.lerp(Color(0.35, 0.32, 0.36), (_t_stato - fine_morte + 0.6) / 0.6)
				if dissolve and _t_stato >= fine_morte and _t_stato - delta < fine_morte:
					Effetti.cenere(get_parent(), centro() if tipo not in VOLANTI else global_position + Vector2(0, -6),
							52 if tipo in ["bestione", "gigante"] else 28)
					if tipo == "arpia":
						Effetti.scoppio(get_parent(), global_position, Color(0.3, 0.27, 0.3, 0.9), 10, 50.0, 0.9, -30.0, false, 1.4,
								Vector2.UP, 90.0)   # piume
				if _t_stato >= (6.0 if tipo in ACQUATICI else (fine_morte if dissolve else 2.6)):
					sprite.modulate.a = maxf(0.0, sprite.modulate.a - delta * (2.2 if dissolve else 1.6))
					if sprite.modulate.a <= 0.0:
						queue_free()

	if tipo in ACQUATICI:
		_resta_in_acqua(delta)
	if (in_acqua or aggrappato) and stato in [Stato.ATTACCO, Stato.COLPITO, Stato.FERMO]:
		velocity.y = move_toward(velocity.y, 0.0, 300.0 * delta)   # senza peso: in acqua e sulla parete non si cade
	if tipo in RADICATI or tipo in CAPI:
		velocity = Vector2.ZERO   # radicati: colpi e spinte non li spostano
	_ammorbidisci_passo(delta)
	_x_prima = global_position.x
	var vy_prima := velocity.y
	var a_terra_prima := is_on_floor()
	move_and_slide()
	_vx_passo = velocity.x
	if is_on_floor():
		_ultima_terra = global_position
	# Altezza della caduta: dal punto più alto in aria a dove si atterra (non da zero: un nemico appena nato in aria
	# sembrava caduto da 480 px).
	if a_terra_prima or _y_terra == INF:
		_y_terra = global_position.y
	else:
		_y_terra = minf(_y_terra, global_position.y)
		if is_on_floor() and stato != Stato.MORTO and tipo not in VOLANTI and global_position.y - _y_terra > CADUTA_CRITICA \
				and _t_spinto > 0.0:
			critico_ambiente(2, global_position + Vector2(0, -10), "caduta")   # spinto giù da una piattaforma
	if _t_spinto > 0.0 and stato != Stato.MORTO and tipo not in ACQUATICI and tipo not in VOLANTI and tipo not in NUOTANO \
			and not _in_acqua_spinto:
		var st := get_parent() as Stanza
		if st != null and not st.acqua_in(global_position + Vector2(0, -6)).is_empty():
			_in_acqua_spinto = true
			critico_ambiente(3, global_position, "acqua")   # spinto in acqua: non sa nuotare
	if not a_terra_prima and is_on_floor() and vy_prima > 200.0 and tipo not in VOLANTI:
		_deforma(Vector2(1.0, -1.0) * 0.14 * clampf((vy_prima - 200.0) / 300.0, 0.3, 1.0))   # atterrando si schiaccia
	if stato != Stato.MORTO and tipo not in ACQUATICI and tipo not in RADICATI and tipo not in CAPI:
		_sfonda_barili()
		_guarda_casse(delta)
		_separa_dai_compagni()
		_scosta_dagli_oggetti(delta)
		_controlla_incastro(delta)
	_aggiorna_giro(delta)


func _aggiorna_giro(delta: float) -> void:
	# Mezzo giro (0.1.35): girandosi il nemico passa di fronte a chi guarda invece di ribaltarsi di colpo.
	# Solo camminando o fermo: colpi, balzi, attacchi e colpi subiti restano secchi.
	var calmo := stato in [Stato.PATTUGLIA, Stato.INSEGUE, Stato.FERMO] and is_on_floor() and sprite.ha("giro")
	if verso != _verso_mostrato and _t_giro_visivo <= 0.0 and calmo:
		_giro_durata = GIRO_NEMICO * (2.0 if tipo == "bestione" else 1.0)
		_t_giro_visivo = _giro_durata
		_giro_da = _verso_mostrato
	_verso_mostrato = verso
	if _t_giro_visivo > 0.0:
		_t_giro_visivo = _t_giro_visivo - delta if calmo else 0.0
	if _t_giro_visivo > 0.0:
		var k := 1.0 - _t_giro_visivo / _giro_durata
		sprite.posa("giro", 1.0 - absf(1.0 - 2.0 * k))   # di profilo -> di fronte -> di profilo dall'altra parte
		sprite.flip_h = (_giro_da if k < 0.5 else verso) < 0
		return
	var al_contrario := false   # figure a più pezzi: alcuni disegni guardano a sinistra (riga 11b)
	if tipo in RADICATI:
		if stato == Stato.ATTACCO:
			al_contrario = bool(MosseNemici.mossa(tipo, mossa).get("specchiata", false))
		else:
			al_contrario = tipo == "testa_idra"   # la testa, ferma, guarda a sinistra nel foglio
	sprite.flip_h = (verso < 0) != al_contrario


# ------------------------------------------------------------------ percezione

const CADUTA_CRITICA := 110.0    # px di caduta che fanno male a chi è stato spinto giù
var _in_acqua_spinto := false
