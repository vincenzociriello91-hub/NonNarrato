extends CharacterBody2D
# Nemico, parte comune (riga 63, passo 4: file diviso in una catena, ogni file estende il precedente).
# Qui: corpo, fisica, acqua, pareti, guardia, effetti dei colpi.

enum Stato { DORME, RISVEGLIO, FERMO, PATTUGLIA, INSEGUE, ATTACCO, LANCIA, COLPITO, MORTO }

var _ha_ruggito := false

const TIPI := {
	"scheletro": {"foglio": "scheletro", "vita": 4, "passo": 30.0, "corsa": 58.0, "vista": 180.0, "portata": 38.0},
	"mago": {"foglio": "mago", "vita": 3, "passo": 26.0, "corsa": 26.0, "vista": 250.0, "portata": 0.0},
	"arciere": {"foglio": "arciere", "vita": 3, "passo": 28.0, "corsa": 28.0, "vista": 260.0, "portata": 0.0},
	"pipistrello": {"foglio": "pipistrello", "vita": 2, "passo": 34.0, "corsa": 190.0, "vista": 190.0, "portata": 0.0},
	"arpia": {"foglio": "arpia", "vita": 7, "passo": 40.0, "corsa": 300.0, "vista": 280.0, "portata": 0.0},
	"bestione": {"foglio": "bestione", "vita": 8, "passo": 22.0, "corsa": 40.0, "vista": 190.0, "portata": 50.0},
	"gigante": {"foglio": "gigante", "vita": 14, "passo": 16.0, "corsa": 30.0, "vista": 210.0, "portata": 66.0},   # riga 11c
	"penitenza": {"foglio": "penitenza", "vita": 24, "passo": 26.0, "corsa": 52.0, "vista": 420.0, "portata": 52.0},   # riga 32: mid boss
	"custode": {"foglio": "penitenza", "vita": 34, "passo": 28.0, "corsa": 56.0, "vista": 460.0, "portata": 56.0},   # riga 38: boss segreto
	"saltatore": {"foglio": "saltatore", "vita": 3, "passo": 44.0, "corsa": 88.0, "vista": 210.0, "portata": 30.0},
	"mimic": {"foglio": "mimic", "vita": 6, "passo": 40.0, "corsa": 70.0, "vista": 240.0, "portata": 34.0},
	"granchio": {"foglio": "granchio", "vita": 4, "passo": 26.0, "corsa": 62.0, "vista": 170.0, "portata": 58.0},
	"pesce": {"foglio": "pesce_abissale", "vita": 3, "passo": 30.0, "corsa": 165.0, "vista": 210.0, "portata": 0.0},
	"medusa": {"foglio": "medusa", "vita": 2, "passo": 12.0, "corsa": 16.0, "vista": 120.0, "portata": 0.0},
	"tentacolo": {"foglio": "tentacolo", "vita": 3, "passo": 0.0, "corsa": 0.0, "vista": 200.0, "portata": 78.0},
	"testa_idra": {"foglio": "collo_idra", "vita": 3, "passo": 0.0, "corsa": 0.0, "vista": 220.0, "portata": 72.0},
	"kraken": {"foglio": "tentacolo", "vita": 1, "passo": 0.0, "corsa": 0.0, "vista": 0.0, "portata": 0.0},
	"idra": {"foglio": "corpo_idra", "vita": 1, "passo": 0.0, "corsa": 0.0, "vista": 0.0, "portata": 0.0},
}
const RADICATI := ["tentacolo", "testa_idra"]   # pezzi di una figura grande: fermi dove nascono, colpiscono chi arriva
const CAPI := ["kraken", "idra"]                # il "capo" di una figura a più pezzi: crea i pezzi e muore quando muoiono
const VOLANTI := ["pipistrello", "arpia"]   # volano: posizione al centro del corpo, niente gravità finché sono vivi
const ACQUATICI := ["pesce", "medusa"]   # vivono solo nell'acqua dove nascono (Stanza.acqua_in): galleggiano, non cadono
const SALTANO := ["saltatore", "mimic"]   # si muovono a balzi (stesso cervello)
const TIRATORI := ["mago", "arciere"]
const ATTACCO_DURATA := 0.86
const ATTACCO_INIZIO := 0.40
const ATTACCO_FINE := 0.56
const TEMPI_BESTIONE := [1.14, 0.62, 0.78]   # durata, inizio e fine del colpo d'ascia
const AFFONDO_PORTATA := 14.0
const CORPO_A_CORPO := ["scheletro", "bestione", "saltatore", "mimic", "granchio", "tentacolo", "testa_idra", "gigante", "penitenza", "custode"]
const RICHIAMO := 200.0          # chi ti vede chiama i compagni entro questa distanza
const COMBO_VELOCE := 0.72       # i colpi concatenati partono prima
var tipo := "scheletro"
var stato := Stato.PATTUGLIA
var verso := -1
var vita := 3
var sprite: SpriteAnimato
var nemesi := {}                 # se non è vuoto, questo nemico è una nemesi (record di Memoria)
var potere := 0
var tattica := ""
var id_posto := ""               # posto nella stanza: la sua esperienza resta fra un sogno e l'altro
var ondata := 1                  # ondata in cui è comparso: ogni ondata in più lo rende più forte
var evocato := false             # chiamato da una nemesi con "rinforzi": niente esperienza
var capacita: Array = []
var mosse: Array = []             # mosse che sa fare (MosseNemici: base + sbloccate crescendo, fino al tetto)
var mossa := "colpo"              # mossa d'attacco in corso (tempi, danno e animazione dalla scheda)
var _t_rotola := 0.0              # rotolata in corso: passa attraverso chi gioca e gli si gira alle spalle
var _segnale_dato := false        # la stoccata si annuncia con un lampo sulla lama (segnale proprio)
var _schivata_in_corso := false
var _t_prep_carica := 0.0          # il bestione raspa il terreno prima di caricare (il segnale della carica)
var _onda_data := false            # la mazzata ha già mandato l'onda a terra   # balzo indietro in corso: riuscito se finisce senza essere colpito
var _ombra_sparito := false        # già sparito (corpo spento, intoccabile)
var mira_punto := Vector2.INF      # tiro mirato dell'arciere: dove punta il filo (il bot lo legge)
var mira_fissata := false          # il filo non segue più chi gioca: tra poco parte il dardo
var _linea_mira: Line2D
var _tana_fase := ""               # ghoul sotto terra: "scava", "sotto", "avviso" ("" = no)
var _salti_frenesia := 0           # balzi rimasti della frenesia
var _secondo_artiglio := false
var colonna_punto := Vector2.INF   # colonna di luce del mago: il segno a terra (il bot lo legge)
var colonna_fissata := false       # il segno non segue più chi gioca: ora si deve uscire
var _segno: Node2D                 # il segno disegnato
var _dati := {}
var _t_stato := 0.0
var _t_ricarica := 1.0
var _t_tattica := 0.0
var _t_pausa := 0.0
var _mancato := false    # revisione 62 (02 C-04): il colpo è arrivato ma parato, schivato o su chi era protetto
var _t_scoperto := 0.0   # revisione 62 (03 C-03): il Boia scoperto dopo la carica (non a ogni pausa davanti a un ostacolo)
var _anim_attacco := ""  # revisione 62 (03 C-06, C-07): l'animazione scelta per il colpo in corso
var _t_cassa_davanti := 0.0       # ha appena urtato una cassa nella direzione in cui va
var _verso_cassa := 0
var _blocchi_di_fila := 0
var _t_salto_cassa := 0.0
# Riga 58 (issue #25): la routine di chi non si è accorto di chi gioca. "" = ronda, "parla", "mangia".
var routine := ""
var compagno_routine: Nemico = null
var _t_riposo_routine := 0.0       # dopo una routine si fa un po' di ronda prima di cominciarne un'altra
var _fumetto: Node2D = null
var _t_ultimo_blocco := -99.0
var _colpo_dato := false
var _luce_data := false            # il segnale luminoso di questo tiro del mago è già partito
var _affondo := false
var _finta := false
var _carica := false
var _in_balzo := false
var _mancati := 0
var _ultimo_visto := Vector2.ZERO
var _ha_ricordo := false
var _fase_volo := ""             # pipistrello: "giro", "scende", "risale"
var _caso := RandomNumberGenerator.new()
var _bersaglio: Area2D
var _forma_colpo: CollisionShape2D
var _ombra: LightOccluder2D
var _centro_locale := Vector2.ZERO
var _forza := 0                  # livello + ondata: quanto è cresciuto
var _t_parata := 0.0
var _combo_rimasti := 0
var _veloce := false
var _allertato := false
var _danno_inflitto := 0
var _t_vivo := 0.0
var _schivate := 0
var _ultima_famiglia := ""
var _ultima_arma := ""             # con cosa è arrivato l'ultimo colpo: decide il bottino
var bottino_lasciato: Array = []   # cosa ha lasciato morendo (per il rapporto e le prove)
var in_tregua := false             # prove del bot: fermo, intoccabile e senza corpo per gli altri
var _corpo := Vector2(14, 40)
# Guardia aperta (0.1.43): stordito per un po' (barcolla e non reagisce); allo stremo si può giustiziare.
var _t_stordito := 0.0
var _vita_massima := 3            # con i bonus di nemesi, veterano, ondata e pelle dura
var _stelle: Stordimento
var _stelle_come := 0             # 0 nascoste, 1 gialle, 2 rosse (eseguibile)
const FINESTRA_DEVIAZIONE := 0.12  # un colpo che arriva tanto prima del suo (o mentre fa male) lo devia
const SOGLIA_ESECUZIONE := 0.4     # frazione della vita massima sotto cui uno stordito si giustizia
# Dove sta la testa nella posa "colpito" (pixel sopra i piedi), se il foglio non è ritagliato: lì girano le stelle.
const TESTA := {"scheletro": 43.0, "mago": 45.0, "arciere": 44.0, "bestione": 50.0, "saltatore": 40.0, "mimic": 50.0, "gigante": 78.0, "penitenza": 54.0, "custode": 60.0}
# Barcollare secondo il peso del colpo (Armi.peso): secondi in COLPITO e quanto sposta.
const BARCOLLA_DURATA := {"leggero": 0.18, "medio": 0.3, "pesante": 0.5}
const BARCOLLA_SPINTA := {"leggero": 0.5, "medio": 1.0, "pesante": 1.5}


func ferite() -> Array:
	return nemesi.get("ferite", []) as Array


func _lampo_maestria() -> void:
	# Un lampo chiaro sulla testa appena comincia l'attacco: chi gioca, che lo conosce, lo legge prima.
	var lampo := Polygon2D.new()
	lampo.polygon = PackedVector2Array([Vector2(0, -4), Vector2(2, 0), Vector2(0, 4), Vector2(-2, 0)])
	lampo.color = Color(1.0, 0.95, 0.85)
	lampo.material = Effetti.materiale_luminoso()
	lampo.light_mask = 0
	lampo.position = Vector2(0, _centro_locale.y * 2.0 - 8.0)
	lampo.z_index = 6
	add_child(lampo)
	var tw := lampo.create_tween()
	tw.tween_property(lampo, "scale", Vector2(2.2, 2.2), 0.18)
	tw.parallel().tween_property(lampo, "modulate:a", 0.0, 0.25)
	tw.tween_callback(lampo.queue_free)
	Rapporto.conta("lampi_maestria")


# ------------------------------------------------------------------ mid boss (riga 32)

var fase_boss := 1
var contromisura := ""            # riga 37: come il boss si è preparato alle tue abitudini (Boss.CONTROMISURE)
var _alleati_chiamati := false


func _prepara_boss() -> void:
	# Riga 37: il boss legge l'abitudine principale di chi gioca e si prepara (se la sua voce dice "preparato").
	_barra_boss()
	var d := Boss.dati(tipo)
	if d.has("tinta") and is_instance_valid(sprite):
		sprite.modulate = Color(String(d["tinta"]))   # riga 38: il Custode è la Penitenza sbiadita, più grande
	if d.has("scala") and is_instance_valid(sprite):
		sprite.scale = Vector2.ONE * sprite.scala_base * float(d["scala"])
	if bool(d.get("preparato", false)):
		contromisura = Boss.contromisura(Memoria.abitudine_principale())
		if contromisura == "lunga_portata":
			_dati["portata"] = float(_dati["portata"]) * Boss.PORTATA_LUNGA
		if contromisura != "":
			Rapporto.conta("boss_preparati")


func _chiama_alleati() -> void:
	# Riga 37: all'inizio della seconda fase chiama i suoi fedeli (vengono dal sogno: niente bottino né esperienza).
	if _alleati_chiamati:
		return
	_alleati_chiamati = true
	var elenco: Array = Boss.dati(tipo).get("alleati", [])
	for i in elenco.size():
		var a := Nemico.new()
		a.tipo = String(elenco[i])
		a.evocato = true
		a.ondata = ondata
		a.position = posto_vicino(Vector2((70.0 + 30.0 * i) * (1.0 if i % 2 == 0 else -1.0), -4.0), a.tipo in VOLANTI)
		a.add_to_group("nemici")
		get_parent().add_child.call_deferred(a)
		Effetti.scoppio(get_parent(), a.position + Vector2(0, -20), Color(1.0, 0.85, 0.55, 0.7), 10, 40.0, 0.6, -30.0)
	if not elenco.is_empty():
		get_tree().call_group("hud", "messaggio", "%s chiama i suoi fedeli." % Boss.nome(tipo), 2.5)
		Rapporto.conta("alleati_boss", elenco.size())
	# Controllo da capo (riga 37, idea 40 dell'issue #1): alleanze. La nemesi più forte che ti conosce risponde alla chiamata
	# del boss e combatte con lui (una sola, e non per il boss segreto, che è solo).
	if String(Boss.dati(tipo).get("grado", "")) != "segreto" and not Memoria.nemesi.is_empty():
		var migliore: Dictionary = {}
		for rec: Dictionary in Memoria.nemesi:
			if not Nemico.TIPI.has(String(rec.get("tipo", ""))) or String(rec.get("tipo", "")) in VOLANTI:
				continue
			if migliore.is_empty() or int(rec.get("potere", 0)) > int(migliore.get("potere", 0)):
				migliore = rec
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			var gia := n as Nemico
			if gia != null and gia.stato != Stato.MORTO and not migliore.is_empty() and str(gia.nemesi.get("id", "")) == str(migliore.get("id", "?")):
				migliore = {}   # è già qui nella stanza: non si sdoppia
		if not migliore.is_empty():
			var alleata := Nemico.new()
			alleata.tipo = String(migliore["tipo"])
			alleata.nemesi = migliore
			alleata.ondata = ondata
			alleata.set_meta("alleata_del_boss", tipo)
			alleata.position = posto_vicino(Vector2(-verso * 110.0, -4.0), false)
			alleata.add_to_group("nemici")
			get_parent().add_child.call_deferred(alleata)
			Effetti.scoppio(get_parent(), alleata.position + Vector2(0, -20), Color(0.9, 0.3, 0.3, 0.7), 12, 50.0, 0.7, -30.0)
			get_tree().call_group("hud", "messaggio", "%s risponde alla chiamata." % Memoria.nome_completo(migliore).strip_edges(), 3.0, true)
			Rapporto.conta("alleanze_boss_nemesi")


func _ricompensa_boss() -> void:
	# Riga 37: pozioni grandi, un oggetto nuovo che resta, essenza in più e il sigillo (per sempre).
	var d := Boss.dati(tipo)
	var r: Dictionary = d.get("ricompensa", {})
	var elenco: Array = []
	for p: Variant in r.get("pozioni", []):
		elenco.append({"cosa": "pozione", "tipo": String(p[0]), "taglia": String(p[1])})
	if not elenco.is_empty():
		Bottino.lascia(get_parent(), global_position + Vector2(0, -20), elenco, false, _caso)
		bottino_lasciato.append_array(elenco)
	if int(r.get("essenza", 0)) > 0:
		var e := Raccoglibile.new()
		e.cosa = "essenza"
		e.quante = int(r["essenza"])
		e.position = global_position + Vector2(0, -10)
		e.lancio = Vector2(_caso.randf_range(-30.0, 30.0), -200.0)
		get_parent().add_child.call_deferred(e)
	var testo := String(d.get("fine", ""))
	var unico := String(d.get("oggetto_unico", ""))
	if unico != "" and not Crescita.sbloccato(unico):
		# Controllo da capo (riga 38): il boss segreto lascia la sua ricompensa leggendaria, che non esce dai forzieri.
		Crescita.sbloccati.append(unico)
		Crescita.salva()
		testo += " · Leggendario: %s" % Equipaggiamento.nome(unico)
		Rapporto.conta("oggetti_leggendari")
	elif bool(r.get("oggetto", false)):
		var id := Crescita.trova_oggetto(_caso)
		if id != "":
			testo += " · Trovato: %s (portalo a un altare)" % Equipaggiamento.nome(id)
	if d.has("pagina") and Crescita.pagina_segreta == "":
		Crescita.pagina_segreta = String(Dialogo.testi().get(String(d["pagina"]), ""))   # riga 38: la pagina segreta del diario
		Crescita.salva()
	var mat := int(Crescita.MATERIALI_BOSS.get(String(d.get("grado", "mid")), 5))   # riga 30b: bottino per grado
	Crescita.materiali += mat
	Crescita.salva()
	testo += " · +%d materiali" % mat
	if d.has("sigillo"):
		Crescita.prendi_sigillo(String(d["sigillo"]))
		testo += " · Un sigillo si spezza."
	if testo.strip_edges() != "":
		get_tree().call_group("hud", "messaggio", testo.strip_edges(), 4.0)
	Rapporto.conta("boss_battuti")
var _giuramento := 0.0            # > 0: in ginocchio a curarsi (colpendola si interrompe)
var _t_cura_giuramento := 0.0


func _barra_boss() -> void:
	_con_barra = stato != Stato.MORTO
	get_tree().call_group("hud", "barra_boss", Boss.nome(tipo), float(vita) / float(maxi(1, _vita_massima)) if stato != Stato.MORTO else -1.0,
			Boss.sottotitolo(tipo))


var _con_barra := false   # la barra del boss è accesa per questo nemico


func _exit_tree() -> void:
	# Controllo da capo (riga 14): un boss che sparisce senza morire (stanza nuova, area segreta lasciata) spegne la sua
	# barra; altrimenti restava accesa e la musica restava quella del boss.
	if _con_barra and is_inside_tree():
		_con_barra = false
		get_tree().call_group("hud", "barra_boss", "", -1.0)


const RIFLESSI := {"rotolate": "schivata", "scatti_indietro": "schivata", "scatti_avanti": "schivata", "salti": "schivata",
	"attacchi": "parata", "colpi_caricati": "parata"}
var riflesso := ""   # riga 32: la difesa che il boss copia da chi gioca nella seconda fase


func _boss_dopo_colpo() -> void:
	# Riga 37: a ogni soglia di vita della sua voce una fase nuova: alla seconda chiama gli alleati; con il giuramento
	# (La Penitenza) si inginocchia e si cura, altrimenti diventa più rapido.
	_barra_boss()
	var d := Boss.dati(tipo)
	var f := Boss.fase_per(float(vita) / float(maxi(1, _vita_massima)), d.get("fasi", []))
	if f > fase_boss and vita > 0:
		fase_boss = f
		_chiama_alleati()
		Rapporto.conta("fasi_boss")
		if bool(d.get("riflesso", false)) and riflesso == "":
			# Controllo da capo (riga 32): il riflesso del Non Narrato. Dalla seconda fase copia l'abitudine principale di chi
			# gioca: chi rotola, scatta o salta se la trova che schiva; chi attacca per primo (o non ha abitudini) che para.
			riflesso = String(RIFLESSI.get(Memoria.abitudine_principale(), "parata"))
			Rapporto.conta("riflessi_boss")
		if not (bool(d.get("giuramento", false)) and f == 2):
			_dati["corsa"] = float(_dati["corsa"]) * 1.2
			_dati["passo"] = float(_dati["passo"]) * 1.2
			get_tree().call_group("hud", "messaggio", "%s cambia: più rapido, più feroce." % Boss.nome(tipo), 2.5)
			return
		_giuramento = 2.6
		_t_cura_giuramento = 0.0
		velocity = Vector2.ZERO
		sprite.riproduci("inginocchio", true)
		get_tree().call_group("hud", "messaggio", "%s si inginocchia e rinnova il giuramento: interrompila." % Boss.nome(tipo), 2.5)
		Rapporto.conta("giuramenti_boss")


func _giuramento_in_corso(delta: float) -> bool:
	if _giuramento <= 0.0:
		return false
	_giuramento -= delta
	_t_cura_giuramento -= delta
	velocity.x = 0.0
	if _t_cura_giuramento <= 0.0:
		_t_cura_giuramento = 0.6
		vita = mini(_vita_massima, vita + 1)
		_barra_boss()
		Effetti.scoppio(get_parent(), centro(), Color(1.0, 0.85, 0.55, 0.8), 8, 30.0, 0.6, -40.0)
	if _giuramento <= 0.0:
		_dati["corsa"] = float(_dati["corsa"]) * 1.3   # seconda fase: più veloce
		_dati["passo"] = float(_dati["passo"]) * 1.3
		sprite.riproduci("risveglio", true)
	return true


func nome_da_mostrare() -> String:
	# Per le statistiche di fine sogno e il diario.
	if not nemesi.is_empty():
		return Memoria.nome_completo(nemesi)
	if Boss.e_boss(tipo):
		return Boss.nome(tipo)
	return Nemico.nome_tipo(tipo)


# Nomi per chi gioca dei tipi senza scheda delle mosse (riga 48: il "granchio" è ora una tessitrice a otto zampe).
const NOMI_TIPI := {"granchio": "Tessitrice", "pesce": "Occhio dell'abisso", "medusa": "Velo che punge", "pipistrello": "Pipistrello",
		"mimic": "Mimic", "kraken": "Kraken", "idra": "Idra"}


static func nome_tipo(t: String) -> String:
	var scheda := MosseNemici.di(t)
	if not scheda.is_empty():
		return String(scheda.get("nome", t))
	return String(NOMI_TIPI.get(t, t.capitalize()))


func _compagni_vicini(raggio: float) -> Array:
	var vicini: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro != null and altro != self and altro.stato != Stato.MORTO and altro.tipo not in CAPI \
				and altro.global_position.distance_to(global_position) < raggio:
			vicini.append(altro)
	return vicini


func _valuta_paura() -> void:
	# I deboli feriti scappano: soli sempre, coi compagni intorno a volte (e quelli si sentono abbandonati).
	# Le nemesi, gli evocati e chi è già scappato una volta restano.
	if tipo not in DEBOLI or vita > PAURA_VITA or vita <= 0 or _fuggito or not nemesi.is_empty() or evocato or in_acqua or aggrappato:
		return
	var vicini := _compagni_vicini(260.0)
	if not vicini.is_empty() and _caso.randf() > 0.3:
		return
	_fuggito = true
	_t_fuga = FUGA_DURATA
	for altro: Nemico in vicini:
		altro.abbandonato_da.append(get_instance_id())
	if not vicini.is_empty():
		Rapporto.conta("compagni_abbandonati")
	Rapporto.conta("fughe")


func in_fuga() -> bool:
	return _t_fuga > 0.0


func _fuggi(g: Giocatore, delta: float) -> void:
	# Scappa lontano da chi gioca; alla fine chiama chi trova (più lontano del solito) e torna con loro.
	_t_fuga -= delta
	var via := -1 if g != null and g.global_position.x > global_position.x else 1
	verso = via
	if is_on_wall() or _vuoto_davanti():
		velocity.x = 0.0
		sprite.riproduci("fermo")
	else:
		_cammina(float(_dati["passo"]) * 1.7)
		sprite.riproduci("cammina", false, 1.6)
	if _t_fuga <= 0.0:
		_t_fuga = 0.0
		Scelte.risparmiato()   # riga 46c: l'hai lasciato andare (torna coi compagni: la pietà ha un prezzo)
		var portati := 0
		for altro: Nemico in _compagni_vicini(RINFORZI_RAGGIO):
			if altro.abbandonato_da.has(get_instance_id()):
				continue
			if altro.stato in [Stato.DORME, Stato.PATTUGLIA, Stato.FERMO, Stato.INSEGUE]:
				altro._sveglia_da_richiamo(g.global_position if g != null else global_position)
				portati += 1
		if portati > 0:
			Rapporto.conta("rinforzi_portati")
		Suoni.suona("avviso_attacco", global_position, -4.0, 0.8)   # il grido di chi torna con gli altri
		_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)


const OSSERVATORE_RAGGIO := 640.0   # riga 25: compagni da avvisare lontani al massimo tanto (oltre il richiamo a voce)
const OSSERVATORE_PROB := 0.35
const ALLARME_DURATA := 3.2
var _t_allarme := 0.0
var _t_allarme_chiuso := 0.0
var _da_avvisare: Nemico = null


func _forse_osservatore() -> void:
	# Controllo da capo (riga 25, "osservatori che riferiscono"): un debole che ti vede per primo, con compagni lontani
	# che non sanno ancora niente (oltre il richiamo a voce, sullo stesso piano), a volte corre ad avvisarli invece di
	# attaccarti. Se lo fermi prima, gli altri non sanno nulla.
	if tipo not in DEBOLI or not nemesi.is_empty() or evocato or in_acqua or aggrappato or _caso.randf() > OSSERVATORE_PROB:
		return
	var migliore: Nemico = null
	var d_min := INF
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or altro.stato not in [Stato.DORME, Stato.PATTUGLIA, Stato.FERMO] or altro._allertato:
			continue
		var d := altro.global_position.distance_to(global_position)
		if d > RICHIAMO and d < OSSERVATORE_RAGGIO and absf(altro.global_position.y - global_position.y) < 60.0 and d < d_min:
			d_min = d
			migliore = altro
	if migliore == null:
		return
	_da_avvisare = migliore
	_t_allarme = ALLARME_DURATA
	Rapporto.conta("osservatori")


func sta_dando_allarme() -> bool:
	return _t_allarme > 0.0


func _dai_allarme(g: Giocatore, delta: float) -> void:
	_t_allarme -= delta
	var arrivato := false
	if is_instance_valid(_da_avvisare) and _da_avvisare.stato != Stato.MORTO:
		verso = 1 if _da_avvisare.global_position.x > global_position.x else -1
		arrivato = absf(_da_avvisare.global_position.x - global_position.x) < 70.0
		if is_on_floor() and (is_on_wall() or _vuoto_davanti()):
			_t_allarme_chiuso += delta
			arrivato = _t_allarme_chiuso > 0.4   # la strada è chiusa davvero: grida da qui
			velocity.x = 0.0
		else:
			_t_allarme_chiuso = 0.0
			_cammina(float(_dati["corsa"]) * 1.1)   # corre: deve arrivare prima di chi gioca
			sprite.riproduci("cammina", false, 1.7)
	else:
		arrivato = true
	if arrivato or _t_allarme <= 0.0:
		_t_allarme = 0.0
		var avvisati := 0
		for altro: Nemico in _compagni_vicini(RICHIAMO * 1.5):
			if altro.stato in [Stato.DORME, Stato.PATTUGLIA, Stato.FERMO]:
				altro._sveglia_da_richiamo(g.global_position if g != null else global_position)
				avvisati += 1
		if avvisati > 0:
			Rapporto.conta("allarmi_dati")
		Suoni.suona("avviso_attacco", global_position, -3.0, 0.9)   # il grido d'allarme
		_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)


func _dietro_al_compagno(g: Giocatore, dx: float) -> bool:
	# Il balestriere vuole un compagno da mischia fra sé e chi gioca: se c'è un compagno che combatte e lui sta davanti
	# (o allo stesso punto), arretra dietro di lui di 70 px. Vero mentre si sposta.
	var lato := signf(dx)
	if lato == 0.0:
		return false
	for altro: Nemico in _compagni_vicini(240.0):
		if altro.tipo not in CORPO_A_CORPO or altro.stato not in [Stato.INSEGUE, Stato.ATTACCO] or absf(altro.global_position.y - global_position.y) > 30.0:
			continue
		var meta := altro.global_position.x - lato * 70.0
		if (global_position.x - meta) * lato > 8.0 and absf(dx) < 200.0:
			verso = -int(lato)
			_cammina(float(_dati["passo"]) * 1.3)
			verso = int(lato)
			Rapporto.conta("dietro_al_compagno")
			return true
	return false


func _inizia_cura() -> bool:
	# Il mago cura un compagno ferito vicino (non sé stesso): bastone alzato e luce, poi un punto di vita.
	var migliore: Nemico = null
	for altro: Nemico in _compagni_vicini(CURA_RAGGIO):
		if altro.vita < altro._vita_massima and altro.tipo not in CAPI and altro.tipo not in RADICATI \
				and (migliore == null or altro.vita < migliore.vita):
			migliore = altro
	if migliore == null:
		return false
	_da_curare = migliore
	_cura_data = false
	mossa = "cura"
	_t_cura = CURA_ATTESA
	_cambia(Stato.LANCIA)
	sprite.riproduci("evoca" if sprite.ha("evoca") else "lancia", true)
	Effetti.scoppio(get_parent(), global_position + Vector2(verso * 8.0, -50.0), Color(0.68, 0.55, 0.95, 0.85), 8, 30.0, 0.6, -40.0)
	# Il segnale per tutta la durata: una luce viola sul bastone alzato, che si spegne quando la cura arriva.
	var luce := Effetti.luce(Color(0.68, 0.55, 0.95), 60.0, 1.0)
	luce.position = Vector2(0, -58)
	add_child(luce)
	var tw := luce.create_tween()
	tw.tween_property(luce, "energy", 1.6, float(CURA_TEMPI[1]))
	tw.tween_property(luce, "energy", 0.0, float(CURA_TEMPI[0]) - float(CURA_TEMPI[1]))
	tw.tween_callback(luce.queue_free)
	return true


func _cura() -> void:
	velocity.x = 0.0
	if not _cura_data and _t_stato >= float(CURA_TEMPI[1]):
		_cura_data = true
		if is_instance_valid(_da_curare) and _da_curare.stato != Stato.MORTO:
			_da_curare.vita = mini(_da_curare._vita_massima, _da_curare.vita + 1)
			Effetti.scoppio(get_parent(), _da_curare.centro(), Color(0.7, 0.58, 1.0, 0.9), 14, 50.0, 0.7, -60.0)
			Suoni.suona("carica_piena", _da_curare.centro(), -8.0, 1.3)
			Rapporto.conta("cure_del_mago")
	if _t_stato >= float(CURA_TEMPI[0]):
		_t_ricarica = 0.8
		_cambia(Stato.FERMO)


func _controlla_acqua_nemico() -> void:
	if tipo not in NUOTANO:
		return
	var st := get_parent() as Stanza
	var acqua: Dictionary = st.acqua_in(centro()) if st != null else {}
	var prima := in_acqua
	in_acqua = not acqua.is_empty() and stato != Stato.MORTO
	if in_acqua:
		_superficie = acqua["superficie"]
	if in_acqua == prima:
		return
	if _z_fuori < 0:
		_z_fuori = z_index
	# Come chi gioca: sopra il velo dell'acqua, tinto di blu (sotto il velo scuro non si vedrebbe).
	z_index = Giocatore.Z_SOTT_ACQUA if in_acqua else _z_fuori
	sprite.self_modulate = Giocatore.TINTA_SOTT_ACQUA if in_acqua else Color.WHITE
	if in_acqua:
		if aggrappato:
			_lascia_parete()
		velocity *= 0.35
		Effetti.scoppio(get_parent(), Vector2(global_position.x, _superficie), Color(0.55, 0.7, 0.85, 0.8), 10, 70.0, 0.5, 300.0,
				false, 1.0, Vector2.UP, 50.0)
		Suoni.suona("tuffo", Vector2(global_position.x, _superficie), -6.0)
		Rapporto.conta("nemici_in_acqua")


func _nuota_nemico(g: Giocatore, delta: float, dx: float, dy: float, visto: bool) -> void:
	# In acqua insegue chi nuota (anche sotto) e lo colpisce da vicino; se chi gioca è fuori, o è sparito, torna a galla
	# verso la riva dalla sua parte ed esce con un balzo.
	var alto := -_centro_locale.y * 2.0
	var testa := global_position.y - alto + 6.0
	var dentro := g != null and visto and g.in_acqua and g.stato != Giocatore.Stato.MORTO
	if g != null and (visto or _ha_ricordo):
		var vx_meta := dx if visto else _ultimo_visto.x - global_position.x
		if absf(vx_meta) > 6.0:
			verso = 1 if vx_meta > 0.0 else -1
	var vx := 0.0
	var vy := 0.0
	if dentro:
		var portata := float(_dati["portata"])
		if absf(dx) < portata + 4.0 and absf(dy) < 30.0 and _t_ricarica <= 0.0 and _posto_per_attaccare():
			_inizia_attacco(false, false)
			return
		vx = verso * NUOTO_NEMICO if absf(dx) > portata - 6.0 else 0.0
		vy = clampf(dy * 2.0, -NUOTO_NEMICO, NUOTO_NEMICO)
	else:
		vx = verso * NUOTO_NEMICO
		vy = clampf(((_superficie - 2.0) - testa) * 4.0, -NUOTO_NEMICO, NUOTO_NEMICO)
		if testa <= _superficie + 6.0 and is_on_wall():
			velocity = Vector2(verso * 90.0, -330.0)   # fuori sulla riva
			global_position.y -= 2.0
			return
	velocity.x = move_toward(velocity.x, vx, 260.0 * delta)
	velocity.y = move_toward(velocity.y, vy, 260.0 * delta)
	sprite.riproduci("nuota" if sprite.ha("nuota") else "cammina")


func _verso_la_parete(g: Giocatore, dx: float, dy: float) -> bool:
	# Chi gioca è in alto (sulla parete o in cima) e una parete scalabile porta da lui: ci si va e ci si aggrappa.
	var st := get_parent() as Stanza
	if st == null:
		return false
	if not is_on_floor():
		# Nel salto verso la presa: appena il corpo arriva alla parete ci si aggrappa.
		var presa: Dictionary = st.zona_scalabile(centro())
		if not presa.is_empty() and dy < -40.0 and velocity.y < 0.0:
			_aggrappa(presa)
			return true
		return false
	if dy > -60.0 or absf(dx) > 200.0 or _t_pausa > 0.0:
		return false
	var migliore: Dictionary = {}
	for z: Dictionary in st.pareti_scalabili():
		var r: Rect2 = z["rett"]
		var cx := r.get_center().x
		if absf(cx - global_position.x) > 180.0 or absf(cx - g.global_position.x) > 120.0:
			continue
		if centro().y < r.position.y or centro().y > r.end.y + 60.0 or r.position.y > g.global_position.y + 12.0:
			continue   # non si arriva alla parete da qui, o non porta fin dove sta chi gioca
		if migliore.is_empty() or absf(cx - global_position.x) < absf((migliore["rett"] as Rect2).get_center().x - global_position.x):
			migliore = z
	if migliore.is_empty():
		return false
	var meta := (migliore["rett"] as Rect2).get_center().x
	if absf(meta - global_position.x) < 4.0:
		if (migliore["rett"] as Rect2).has_point(centro()):
			_aggrappa(migliore)
		else:
			velocity = Vector2(0.0, -340.0)   # la parete comincia più in alto: un salto verso la presa
		return true
	verso = 1 if meta > global_position.x else -1
	_cammina(float(_dati["passo"]) * 1.3)
	return true


func _aggrappa(z: Dictionary) -> void:
	aggrappato = true
	_lato_muro = int(z["lato"])
	verso = _lato_muro
	velocity = Vector2.ZERO
	_t_stato = 0.0
	sprite.riproduci("arrampica" if sprite.ha("arrampica") else "fermo")
	Suoni.suona("presa", global_position, -6.0)
	Rapporto.conta("nemici_arrampicati")


func _lascia_parete() -> void:
	aggrappato = false
	_lato_muro = 0


# Controllo da capo (riga 18): come chi gioca, i nemici che scalano si aggrappano ai bordi. Inseguendo chi sta su un bordo
# poco più alto saltano verso il bordo; se il salto è corto lo afferrano con le mani e si issano. Colpiti, cadono.
const BORDO_PRESA := 62.0          # bordi fino a tanto sopra i piedi si afferrano in aria (come chi gioca)
const BORDO_SALTO := [30.0, 118.0] # da terra si salta verso bordi alti fra questi due valori
const ISSATA_NEMICO := 0.5         # appeso un attimo, poi su, poi avanti sul bordo
var _t_issata := 0.0
var _issata_da := Vector2.ZERO
var _issata_a := Vector2.ZERO
var _t_salto_bordo := 0.0


func _bordo_da_prendere(dx: float, dy: float) -> bool:
	_t_salto_bordo = maxf(0.0, _t_salto_bordo - get_physics_process_delta_time())
	if _t_pausa > 0.0 or stato != Stato.INSEGUE:
		return false
	if not is_on_floor():
		if velocity.y > -90.0 and signf(velocity.x) != -float(verso):   # in cima al salto o scendendo, verso il bordo
			var arrivo: Variant = _bordo_davanti(BORDO_PRESA, 12.0)
			if arrivo != null:
				_inizia_issata(arrivo)
				return true
		return false
	if dy > -BORDO_SALTO[0] + 4.0 or absf(dx) > 140.0 or _t_salto_bordo > 0.0:
		return false
	verso = 1 if dx > 0.0 else -1
	if _bordo_davanti(BORDO_SALTO[1], BORDO_SALTO[0]) == null:
		return false   # nessun bordo subito davanti: prima ci si avvicina camminando
	velocity = Vector2(verso * 50.0, -390.0)
	_t_salto_bordo = 1.4
	sprite.riproduci("salto" if sprite.ha("salto") else "cammina")
	Rapporto.conta("salti_verso_un_bordo")
	return true


func _bordo_davanti(sopra: float, sotto: float) -> Variant:
	# Come Giocatore._appiglio: subito davanti, una superficie fra "sopra" e "sotto" pixel sopra i piedi, con spazio per stare in
	# piedi. Restituisce dove arrivare, oppure null.
	var fx := global_position.x + verso * (_corpo.x * 0.5 + 5.0)
	var domanda := PhysicsRayQueryParameters2D.create(Vector2(fx, global_position.y - sopra), Vector2(fx, global_position.y - sotto),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME, [get_rid()])
	var esito := get_world_2d().direct_space_state.intersect_ray(domanda)
	if esito.is_empty() or (esito["normal"] as Vector2).y > -0.7:
		return null
	var arrivo := Vector2(global_position.x + verso * (_corpo.x * 0.5 + 8.0), (esito["position"] as Vector2).y - 0.5)
	var forma := RectangleShape2D.new()
	forma.size = _corpo - Vector2(2.0, 2.0)
	var spazio := PhysicsShapeQueryParameters2D.new()
	spazio.shape = forma
	spazio.transform = Transform2D(0.0, arrivo + Vector2(0.0, -_corpo.y * 0.5 - 1.0))
	spazio.collision_mask = Effetti.S_MONDO | Effetti.S_OGGETTI
	spazio.exclude = [get_rid()]
	return arrivo if get_world_2d().direct_space_state.intersect_shape(spazio, 1).is_empty() else null


func _inizia_issata(arrivo: Vector2) -> void:
	_issata_da = global_position
	_issata_a = arrivo
	_t_issata = ISSATA_NEMICO
	velocity = Vector2.ZERO
	sprite.riproduci("arrampica" if sprite.ha("arrampica") else "fermo")
	Suoni.suona("presa", global_position, -6.0)
	Rapporto.conta("bordi_presi_dai_nemici")


var _ultima_terra := Vector2.INF
var _nascita := Vector2.ZERO
var _ritorni_dal_vuoto := 0
func posto_vicino(spostamento: Vector2, volante: bool) -> Vector2:
	var spazio := get_world_2d().direct_space_state
	var meta := global_position + Vector2(0.0, -20.0)
	var x := global_position.x + spazio_libero_fino(spazio, meta, spostamento.x)
	if volante:
		return Vector2(x, global_position.y + spostamento.y)
	var giu := PhysicsRayQueryParameters2D.create(Vector2(x, meta.y), Vector2(x, meta.y + 260.0),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME, [get_rid()])
	var terra := spazio.intersect_ray(giu)
	if terra.is_empty() or (terra["normal"] as Vector2).y > -0.7:
		return global_position + Vector2(0.0, -4.0)   # oltre c'è un vuoto: nasce accanto a chi lo chiama
	return (terra["position"] as Vector2) + Vector2(0.0, -4.0)


func spazio_libero_fino(spazio: PhysicsDirectSpaceState2D, da: Vector2, dx: float) -> float:
	# Quanto ci si può spostare di lato da "da" prima di un muro, con mezzo corpo di margine.
	if absf(dx) < 1.0:
		return dx
	var muro := spazio.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(dx + signf(dx) * 12.0, 0.0),
			Effetti.S_MONDO, [get_rid()]))
	if muro.is_empty():
		return dx
	return signf(dx) * maxf(0.0, absf((muro["position"] as Vector2).x - da.x) - 12.0)


func _torna_dal_vuoto() -> void:
	_ritorni_dal_vuoto += 1
	Rapporto.conta("nemici_fuori_dal_mondo")
	Rapporto.evento("fuori_dal_mondo", {"tipo": tipo, "stato": Stato.keys()[stato], "evocato": evocato, "posto": id_posto,
			"ultima_terra": [roundi(_ultima_terra.x), roundi(_ultima_terra.y)] if _ultima_terra != Vector2.INF else [],
			"nascita": [roundi(_nascita.x), roundi(_nascita.y)], "volte": _ritorni_dal_vuoto})
	if _ritorni_dal_vuoto > 3:
		stato = Stato.MORTO   # cade ancora: non conta più per le ondate (niente bottino né esperienza)
		queue_free()
		return
	_lascia_parete()
	_t_issata = 0.0
	velocity = Vector2.ZERO
	_y_terra = INF
	global_position = _ultima_terra if _ultima_terra != Vector2.INF and _ritorni_dal_vuoto == 1 else _nascita
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -10), Color(0.6, 0.55, 0.75, 0.8), 14, 60.0, 0.6, -40.0, false)


func issata_in_corso() -> bool:
	return _t_issata > 0.0


func _issata(delta: float) -> void:
	_t_issata = maxf(0.0, _t_issata - delta)
	var t := 1.0 - _t_issata / ISSATA_NEMICO
	velocity = Vector2.ZERO
	if t < 0.25:
		global_position = _issata_da   # appeso: le mani sul bordo
	elif t < 0.75:
		global_position = Vector2(_issata_da.x, lerpf(_issata_da.y, _issata_a.y, (t - 0.25) / 0.5))   # su, lungo il muro
	else:
		global_position = Vector2(lerpf(_issata_da.x, _issata_a.x, (t - 0.75) / 0.25), _issata_a.y)   # avanti, sul bordo
	sprite.riproduci("arrampica" if sprite.ha("arrampica") else "fermo")
	if _t_issata <= 0.0:
		global_position = _issata_a
		sprite.riproduci("fermo")


func _scala(g: Giocatore, delta: float, dx: float, dy: float) -> void:
	# Sulla parete: sale (o scende) verso chi gioca; da vicino colpisce; in cima si issa sul bordo con un balzo.
	var st := get_parent() as Stanza
	verso = _lato_muro
	velocity.x = _lato_muro * 20.0
	# Da vicino colpisce: chi è accanto sulla parete o chi sta subito sopra (fino a un corpo e mezzo).
	if g != null and g.stato != Giocatore.Stato.MORTO and _t_ricarica <= 0.0 and dy > -78.0 and dy < 30.0 \
			and absf(dx) < (58.0 if signf(dx) == -_lato_muro else 30.0):   # verso fuori arriva fino alla parete di fronte
		_inizia_attacco(false, false)
		return
	var vy := 0.0
	if g != null and dy < -8.0:
		vy = -SCALATA_NEMICO
	elif g != null and dy > 40.0:
		vy = SCALATA_NEMICO
	velocity.y = vy
	var zona: Dictionary = st.zona_scalabile(centro() + Vector2(0.0, velocity.y * delta)) if st != null else {}
	if zona.is_empty() or _t_stato > 14.0:
		_lascia_parete()
		if vy < 0.0 and zona.is_empty():
			velocity = Vector2(_lato_muro * 110.0, -330.0)   # in cima: balzo sul bordo
		return
	if is_on_floor() and vy > 0.0:
		_lascia_parete()
		return
	sprite.riproduci("arrampica" if sprite.ha("arrampica") else "fermo")
	sprite.velocita = 1.0 if vy != 0.0 else 0.0


func centro() -> Vector2:
	# Il centro del corpo (dove mirano i tiri di chi gioca).
	return global_position + _centro_locale


func bersagliabile() -> bool:
	return stato != Stato.MORTO and _bersaglio != null and _bersaglio.monitorable


func tempi_attacco() -> Array:
	# Durata, inizio e fine della parte del colpo che fa male (il bot li legge per difendersi).
	var tempi: Array = TEMPI_BESTIONE if tipo == "bestione" else [ATTACCO_DURATA, ATTACCO_INIZIO, ATTACCO_FINE]
	var da_scheda := MosseNemici.tempi(tipo, mossa)
	if da_scheda.size() == 3:
		tempi = da_scheda
	if _veloce:
		return tempi.map(func(t: float) -> float: return t * COMBO_VELOCE)
	return tempi


func tregua(si: bool) -> void:
	# SOLO per i controlli automatici sul computer (test/prova.gd), per provare un nemico alla volta.
	# Il bot NON la usa mai: durante il bot i nemici sono sempre svegli (decisione di Vincenzo, 27/11/2026).
	in_tregua = si
	set_physics_process(not si)
	if stato == Stato.MORTO:
		return
	_bersaglio.set_deferred("monitorable", not si and stato not in [Stato.DORME, Stato.RISVEGLIO] or (not si and tipo in VOLANTI))
	if si:
		velocity = Vector2.ZERO
		if stato not in [Stato.DORME, Stato.RISVEGLIO]:
			sprite.riproduci("vola" if tipo in VOLANTI else ("nuota" if tipo in ACQUATICI else "fermo"))


func materiale() -> String:
	# Di cosa è fatto, per gli schizzi dei colpi (Effetti.impatto): ossa, stoffa, carne, metallo, legno.
	match tipo:
		"scheletro", "granchio":
			return "ossa"
		"mago", "arciere":
			return "stoffa"
		"mimic":
			return "legno"
		"bestione":
			return "metallo" if _t_parata > 0.0 else "carne"   # la corazza risuona quando para
	return "carne"


func solido() -> bool:
	# Ha un corpo che non si attraversa: non chi è morto, chi dorme a terra, chi vola, chi è in tregua.
	return stato not in [Stato.MORTO, Stato.DORME] and tipo not in VOLANTI and tipo not in ACQUATICI \
			and tipo not in RADICATI and tipo not in CAPI and not in_tregua and is_inside_tree() \
			and _t_rotola <= 0.0 and not _ombra_sparito and not sotto_terra()   # rotolando (o sparito nell'ombra) passa attraverso chi gioca


const SALTA_CASSE := ["scheletro", "saltatore", "mimic"]   # il bestione è troppo pesante
const PAUSA_OSTACOLO := 0.35   # quanto resta fermo dopo aver trovato la strada chiusa (contro il tremolio)
# Riga 18b (fase 15.4, issue #16): i nemici agili inseguono in acqua e su per le pareti, come chi gioca. Gli altri
# (bestione, gigante, tiratori) non nuotano e non si arrampicano.
# Riga 25 (fase 6.2): comportamento da gruppo.
const DEBOLI := ["scheletro", "saltatore", "arciere", "mago"]   # chi ha paura quando è ferito e solo
const PAURA_VITA := 1
const FUGA_DURATA := 2.6
const RINFORZI_RAGGIO := 460.0
const CURA_RAGGIO := 220.0
const CURA_ATTESA := 7.0
const CURA_TEMPI := [1.0, 0.62]      # durata, momento in cui la cura arriva (il bastone alzato e la luce sono il segnale)
var _t_fuga := 0.0
var _fuggito := false                # scappa una volta sola: poi torna con chi ha trovato
var abbandonato_da: Array = []       # chi l'ha lasciato solo scappando: ai suoi richiami non risponde più
var _t_cura := 0.0
var _da_curare: Nemico
var _cura_data := false
const NUOTANO := ["scheletro", "saltatore"]
const SCALANO := ["scheletro", "saltatore"]
const NUOTO_NEMICO := 62.0
const SCALATA_NEMICO := 50.0
var in_acqua := false
var aggrappato := false
var _superficie := 0.0
var _lato_muro := 0
var _z_fuori := -1
const FORZIERE_MEZZO := 17.0   # metà della larghezza visibile di un forziere (36 px dalla 0.1.45)
const CASSA_MEZZO := 17.0      # metà della cassa (Stanza._cassa: 34 px)
const SPAZIO := {"penitenza": 16.0, "custode": 18.0, "scheletro": 14.0, "mago": 13.0, "arciere": 13.0, "bestione": 20.0, "saltatore": 12.0, "mimic": 15.0, "granchio": 36.0, "gigante": 26.0}   # granchio: le chele sporgono oltre il corpo   # mimic largo 31 px dalla 0.1.45 (prima 51)


func mezza_larghezza() -> float:
	# Quanto è largo da vedere (armi e mantelli compresi): due sprite a questa distanza non si coprono.
	return float(SPAZIO.get(tipo, _corpo.x * 0.5 + 3.0))


func estensione_verticale() -> Vector2:
	# [alto, basso] del corpo nel mondo (la posizione è ai piedi).
	return Vector2(global_position.y - _corpo.y, global_position.y)


func spingi(dx: float) -> void:
	# Spinto di lato da chi gioca o da un compagno: si sposta, ma non dentro i muri.
	if absf(dx) > 0.01:
		move_and_collide(Vector2(dx, 0.0))


func _separa_dai_compagni() -> void:
	# Due nemici non stanno uno dentro l'altro: ognuno si sposta di metà.
	if not solido():
		return
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or not altro.solido():
			continue
		var dx := global_position.x - altro.global_position.x
		var mezzo := mezza_larghezza() + altro.mezza_larghezza()
		if absf(dx) >= mezzo:
			continue
		var v := altro.estensione_verticale()
		if global_position.y <= v.x + 2.0 or global_position.y - _corpo.y >= v.y - 2.0:
			continue
		var lato := signf(dx)
		if lato == 0.0:
			lato = 1.0 if get_instance_id() > altro.get_instance_id() else -1.0
		move_and_collide(Vector2(lato * (mezzo - absf(dx)) * 0.5, 0.0))


func _scosta_dagli_oggetti(delta: float) -> void:
	# Un nemico fermo non resta piantato dentro un forziere o una cassa (il mago della balconata
	# stava sopra il forziere, l'arciere mezzo dentro la cassa):
	# scivola piano di lato. Solo da fermo e a terra, mai verso un vuoto: chi cammina passa davanti
	# al forziere come davanti a un mobile, senza fermarsi (niente "camminare sul posto").
	if not solido() or tipo in VOLANTI or not is_on_floor() or absf(velocity.x) > 8.0:
		return
	if stato == Stato.ATTACCO or stordito():
		return   # stordito resta dov'è: scivolando via con le stelle in testa il colpo di chi gioca non lo raggiungeva
	var oggetti: Array = get_tree().get_nodes_in_group("forzieri") + get_tree().get_nodes_in_group("casse")
	for n: Node in oggetti:
		var f := n as Node2D
		if f == null or absf(f.global_position.y - global_position.y) > 12.0:
			continue
		var dx := global_position.x - f.global_position.x
		var mezzo := mezza_larghezza() + (CASSA_MEZZO if n.is_in_group("casse") else FORZIERE_MEZZO)
		if absf(dx) >= mezzo:
			continue
		var lato := signf(dx) if dx != 0.0 else -1.0
		var passo := minf(mezzo - absf(dx), 60.0 * delta)
		var da := global_position + Vector2(lato * (passo + mezza_larghezza()), -4.0)
		var domanda := PhysicsRayQueryParameters2D.create(da, da + Vector2(0.0, 26.0),
				Effetti.S_MONDO | Effetti.S_PIATTAFORME | Effetti.S_OGGETTI)
		if get_world_2d().direct_space_state.intersect_ray(domanda).is_empty():
			lato = -lato   # da quella parte c'è il vuoto: si va dall'altra
			passo = minf(mezzo + absf(dx), 60.0 * delta)
		move_and_collide(Vector2(lato * passo, 0.0))
		return


func _guarda_casse(delta: float) -> void:
	# Una cassa davanti fa da muro per un attimo: il contatto con un corpo rigido va e viene,
	# e prima il nemico ci tremava contro camminando sul posto.
	_t_cassa_davanti = maxf(0.0, _t_cassa_davanti - delta)
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var corpo := c.get_collider() as Node
		if corpo != null and corpo.is_in_group("casse") and signf(c.get_normal().x) == -float(verso):
			_t_cassa_davanti = 0.3
			_verso_cassa = verso


func _sfonda_barili() -> void:
	# Un barile sulla strada: il nemico lo sfonda passando (invece di restarci incastrato o di attraversarlo).
	# Chi è di ronda invece torna indietro (_pattuglia lo vede come un muro): prima scheletro e bestione
	# rompevano i barili vicini appena partito il sogno, senza motivo.
	if stato == Stato.PATTUGLIA:
		return
	for i in get_slide_collision_count():
		var corpo := get_slide_collision(i).get_collider() as Node
		if corpo != null and corpo.get_parent() is Rompibile and absf(get_slide_collision(i).get_normal().x) > 0.5:
			(corpo.get_parent() as Rompibile).subisci(1, global_position, 0.0)
			Rapporto.conta("barili_sfondati")


func sta_parando() -> bool:
	return _t_parata > 0.0


func colpi_in_arrivo() -> int:
	# Quanti colpi aggiungerà alla combinazione in corso (chi gioca lo impara dal ritmo; il bot lo legge qui).
	return _combo_rimasti if stato == Stato.ATTACCO else 0


func apri_guardia(durata: float) -> void:
	# Parata perfetta, deviazione, guardia rotta, colpo che stordisce: barcolla e resta stordito (stelle) per durata.
	# Il pipistrello vola via e basta; chi dorme o si sta svegliando non ha guardia da aprire.
	if stato in [Stato.MORTO, Stato.DORME, Stato.RISVEGLIO]:
		return
	if tipo == "pipistrello" or tipo in ACQUATICI:
		barcolla(durata)
		return
	var d := maxf(durata, _t_stordito if stordito() else 0.0)
	barcolla(d)
	_t_stordito = d
	Suoni.suona("stordito", centro(), -4.0)
	Rapporto.conta("guardie_aperte")
	_aggiorna_stelle()


func stordito() -> bool:
	return _t_stordito > 0.0 and stato == Stato.COLPITO


func soglia_esecuzione() -> int:
	return maxi(1, ceili(float(_vita_massima) * SOGLIA_ESECUZIONE))


func eseguibile() -> bool:
	return stordito() and vita > 0 and vita <= soglia_esecuzione()


func giustizia(lato: float, famiglia: String = "") -> void:
	# Esecuzione: muore sul colpo (bottino, memoria e veterani come una morte qualsiasi) e si dissolve in cenere.
	if stato == Stato.MORTO:
		return
	if famiglia != "":
		_ultima_famiglia = famiglia
	_ultima_arma = "mischia"
	vita = 0
	_muori(lato)
	Effetti.cenere(get_parent(), centro(), 36 if tipo != "bestione" else 52)
	var tw := sprite.create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(sprite, "modulate", Color(0.32, 0.3, 0.34, 0.0), 0.6)


func colpo_imminente() -> bool:
	# Il suo colpo da mischia sta per fare male (o fa già male e non ti ha ancora preso): si può deviare.
	# Non i balzi (saltatore, mimic), non le finte, non chi vola.
	if stato != Stato.ATTACCO or _in_balzo or _finta or _colpo_dato or tipo not in CORPO_A_CORPO or tipo in SALTANO:
		return false
	var tempi := tempi_attacco()
	return _t_stato >= float(tempi[1]) - FINESTRA_DEVIAZIONE and _t_stato <= float(tempi[2])


func devia() -> void:
	# Colpo deviato da chi gioca: il suo non fa danno, la combinazione finisce e la guardia si apre.
	if tattica != "":
		_verifica_attacco()   # la tattica non ha funzionato: se lo ricorda
	_colpo_dato = true
	_combo_rimasti = 0
	apri_guardia(1.2)


func _aggiorna_stelle() -> void:
	var come := 0 if not stordito() else (2 if eseguibile() else 1)
	if come > 0 and _stelle != null:
		_stelle.position.y = lerpf(_stelle.position.y, _altezza_stelle(), 0.3)   # seguono la testa che si piega
	if come == _stelle_come:
		return
	_stelle_come = come
	if come > 0 and _stelle == null:
		_stelle = Stordimento.new()
		add_child(_stelle)
	if come > 0:
		_stelle.position = Vector2(0.0, _altezza_stelle())
	if _stelle != null:
		_stelle.mostra(come > 0, come == 2)


func _altezza_stelle() -> float:
	# Poco sopra la cima del fotogramma che si vede: i fogli sono ritagliati attorno alla figura, quindi la cima
	# è la testa anche quando il colpo la piega in avanti (il bestione si accascia).
	var cima := -float(TESTA.get(tipo, _corpo.y))
	if not (sprite.get("_fotogrammi") as Array).is_empty():
		cima = (sprite.offset.y + 2.0) * absf(sprite.scale.y)   # 2 = margine del ritaglio
	return minf(cima, -12.0) - 4.0


func barcolla(durata: float) -> void:
	# Colpito su uno scudo, stordito, o con la guardia rotta: resta scoperto per un po'.
	if stato in [Stato.MORTO, Stato.DORME, Stato.RISVEGLIO]:
		return
	var resta := maxf(durata, _t_stordito if stordito() else 0.0)   # non accorcia uno stordimento in corso
	_carica = false
	_in_balzo = false
	_combo_rimasti = 0
	_t_parata = 0.0
	_cambia(Stato.COLPITO)
	_t_stato = 0.3 - resta   # COLPITO finisce a 0,3
	velocity.x = 0.0
	sprite.riproduci("colpito", true)
	Rapporto.conta("nemici_barcollano")


# Controllo da capo (riga 30): effetti che restano dopo il colpo: [danno ogni, durata, colore]. Il veleno rallenta.
const EFFETTI_COLPO := {"fuoco": [0.8, 2.4, Color(1.0, 0.55, 0.2)], "sanguinamento": [1.2, 3.6, Color(0.75, 0.08, 0.1)],
	"veleno": [2.0, 6.0, Color(0.45, 0.8, 0.3)]}
var effetti_colpo := {}   # nome -> {"t": durata rimasta, "prossimo": secondi al prossimo danno}


func applica_effetto_colpo(nome: String) -> void:
	if not EFFETTI_COLPO.has(nome) or stato == Stato.MORTO or tipo in RADICATI or tipo in CAPI:
		return
	var d: Array = EFFETTI_COLPO[nome]
	if effetti_colpo.has(nome):
		effetti_colpo[nome]["t"] = float(d[1])   # un altro colpo rinnova la durata, non la raddoppia
	else:
		effetti_colpo[nome] = {"t": float(d[1]), "prossimo": float(d[0])}
	Rapporto.conta("effetti_" + nome)


func _aggiorna_effetti_colpo(delta: float) -> void:
	if effetti_colpo.is_empty():
		return
	for nome: String in effetti_colpo.keys():
		var e: Dictionary = effetti_colpo[nome]
		var d: Array = EFFETTI_COLPO[nome]
		e["t"] = float(e["t"]) - delta
		e["prossimo"] = float(e["prossimo"]) - delta
		if Engine.get_physics_frames() % 6 == 0:
			Effetti.scoppio(get_parent(), centro() + Vector2(randf_range(-6, 6), randf_range(-8, 8)), Color(d[2], 0.85), 2, 18.0, 0.4,
					-40.0 if nome == "fuoco" else 60.0, true, 0.8)
		if float(e["prossimo"]) <= 0.0 and stato != Stato.MORTO:
			e["prossimo"] = float(d[0])
			# Danno senza barcollare (altrimenti un veleno terrebbe il nemico fermo per sempre); l'ultimo punto passa da
			# subisci, così la morte è quella di sempre (bottino, memoria, cenere).
			if vita > 1:
				vita -= 1
				Effetti.lampo(sprite)
			else:
				subisci(1, global_position, 0.0, "effetto")
			Rapporto.conta("danni_da_effetto")
		if float(e["t"]) <= 0.0 or stato == Stato.MORTO:
			effetti_colpo.erase(nome)


func lento_per_veleno() -> float:
	return 0.75 if effetti_colpo.has("veleno") else 1.0


func _lezione() -> String:
	return nemesi.get("lezione", "") if not nemesi.is_empty() else Memoria.lezione_attuale()


func _risvegliati() -> void:
	Suoni.suona("pipistrello" if tipo == "pipistrello" else ("mimic_ruggito" if tipo == "mimic" else "risveglio"), global_position, -4.0)
	_cambia(Stato.RISVEGLIO)
	sprite.riproduci("risveglio", true)
	Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})


var _svolte_x: Array = []
var _guardia := false
func _fine_routine(riposo: float, si_allontana: bool) -> void:
	if routine == "":
		return
	var altro := compagno_routine
	var era := routine
	routine = ""
	compagno_routine = null
	_t_riposo_routine = riposo
	if is_instance_valid(_fumetto):
		_fumetto.queue_free()
	_fumetto = null
	if si_allontana and era == "parla":
		verso = -verso   # finito di parlare ognuno riprende la sua strada
	if is_instance_valid(altro) and altro.compagno_routine == self:
		altro._fine_routine(riposo, si_allontana)


func _scegli_tattica() -> void:
	var prima := tattica
	var lezione := _lezione()
	for i in 3:
		tattica = Memoria.scegli_tattica(tipo, lezione, _caso)
		if tattica != prima or _mancati < 2:
			break
	_mancati = 0
	_t_tattica = 0.0


func _cammina(velocita_voluta: float) -> void:
	var muro_davanti := (is_on_wall() and signf(get_wall_normal().x) == -float(verso)) \
			or (_t_cassa_davanti > 0.0 and verso == _verso_cassa)
	if _t_salto_cassa > 0.0 and not is_on_floor():
		velocity.x = verso * 95.0   # in volo sopra la cassa: avanti senza fermarsi contro il suo fianco
		return
	if _t_pausa <= 0.0 and _t_cassa_davanti > 0.0 and verso == _verso_cassa and is_on_floor() \
			and stato == Stato.INSEGUE and tipo in SALTA_CASSE:
		# Una cassa fra lui e chi gioca: ci salta sopra (come i mob di Minecraft con un blocco),
		# invece di sbatterci contro di continuo.
		velocity = Vector2(verso * 95.0, -360.0)
		_t_cassa_davanti = 0.0
		_t_salto_cassa = 0.8
		Rapporto.conta("casse_saltate_dai_nemici")
		return
	if _t_pausa > 0.0 or muro_davanti or (is_on_floor() and ((_vuoto_davanti() and not _puo_scendere()) or _corpo_davanti())):
		velocity.x = 0.0
		sprite.riproduci("fermo")
		if _t_pausa <= 0.0:
			# Fermo per un attimo vero: il contatto con muro, cassa o corpo va e viene a ogni fotogramma
			# (fermo -> nessun contatto -> cammina -> contatto) e il nemico tremava come una gif impazzita.
			# Se la strada resta chiusa, aspetta sempre di più prima di riprovare (fino a 2 s).
			_blocchi_di_fila = _blocchi_di_fila + 1 if _t_vivo - _t_ultimo_blocco < 1.5 else 0
			_t_pausa = minf(PAUSA_OSTACOLO * (1.0 + _blocchi_di_fila), 2.0)
			_t_ultimo_blocco = _t_vivo + _t_pausa
		return
	velocity.x = verso * velocita_voluta * lento_per_veleno()   # riga 30: avvelenato cammina più piano
	sprite.riproduci("cammina", false, 1.6 if velocita_voluta > float(_dati["passo"]) * 1.2 else 1.0)


func _corpo_davanti() -> bool:
	# Dalla 0.1.22 i corpi sono solidi: chi gioca o un compagno fermo davanti, a contatto, non si attraversano.
	# Camminarci contro voleva dire "camminare sul posto" (bug del 26/11/2026): ci si ferma.
	if not solido():
		return false
	var mio := estensione_verticale()
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.solido_per_i_nemici():
		var dx := g.global_position.x - global_position.x
		if signf(dx) == float(verso) and absf(dx) <= mezza_larghezza() + Giocatore.SPAZIO + 3.0 \
				and g.global_position.y > mio.x + 2.0 and g.global_position.y - 40.0 < mio.y - 2.0:
			return true
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or not altro.solido():
			continue
		var dx := altro.global_position.x - global_position.x
		if signf(dx) != float(verso) or absf(dx) > mezza_larghezza() + altro.mezza_larghezza() + 3.0:
			continue
		var v := altro.estensione_verticale()
		if global_position.y > v.x + 2.0 and mio.x < v.y - 2.0:
			return true
	return false


func _inizia_attacco(affondo: bool, finta: bool, concatenato: bool = false, nuova_mossa: String = "colpo") -> void:
	_veloce = concatenato
	# Mossa: nelle combinazioni il fendente si alterna al colpo; da solo a volte il fendente al posto del colpo.
	var prima := mossa
	mossa = nuova_mossa
	if mossa == "colpo" and not finta and ha_mossa("fendente"):
		if concatenato:
			mossa = "colpo" if prima == "fendente" else "fendente"
		elif _caso.randf() < 0.3:
			mossa = "fendente"
	_segnale_dato = false
	_onda_data = false
	if mossa != "colpo":
		Rapporto.conta("mossa_" + mossa)
	if not concatenato:
		# Quanti colpi aggiungerà di fila: più è esperto, più spesso; la capacità "combo" lo garantisce.
		var massimo := 2 if tipo == "bestione" else 1
		if capacita.has("combo"):
			massimo += 1
		_combo_rimasti = 0
		if tipo in ["scheletro", "bestione"] and not finta:
			var p := 0.08 * _forza + (0.35 if capacita.has("combo") else 0.0)   # all'inizio quasi mai: lo imparano
			while _combo_rimasti < massimo and _caso.randf() < p:
				_combo_rimasti += 1
	_colpo_dato = false
	_secondo_artiglio = false
	_affondo = affondo
	_finta = finta
	_in_balzo = false
	var base := float((_forma_colpo.shape as RectangleShape2D).size.x) * 0.6
	var dati_m := MosseNemici.mossa(tipo, mossa)
	var allungo := float(dati_m.get("portata", 0.0))
	_forma_colpo.position.x = (base + (AFFONDO_PORTATA if affondo else 0.0) + allungo) * verso
	_cambia(Stato.ATTACCO)
	var anim := String(dati_m.get("animazione", "attacco"))
	if not sprite.ha(anim):
		anim = "attacco"
	if not sprite.ha(anim):   # revisione 62 (03 C-07): il ghoul non ha "attacco" (in acqua colpiva senza muoversi)
		for altra: String in ["artigli", "colpo_parete"]:
			if sprite.ha(altra):
				anim = altra
				break
	if aggrappato or in_acqua:
		velocity = Vector2.ZERO
	if aggrappato and sprite.ha("colpo_parete"):
		anim = "colpo_parete"
		var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
		var sopra := g != null and g.global_position.y < global_position.y - 20.0
		# Sulla parete colpisce chi è accanto verso fuori, o chi sale sopra di lui.
		_forma_colpo.position = Vector2(-_lato_muro * 10.0, _centro_locale.y * 2.0 - 8.0) if sopra \
				else Vector2(-_lato_muro * 36.0, _centro_locale.y)
	_anim_attacco = anim
	if float(dati_m.get("carica", 0.0)) > 0.0:
		sprite.posa(anim, 0.0)   # la lama tirata indietro: resta ferma finché il colpo non parte (vedi _attacca)
	else:
		sprite.riproduci(anim, true, 1.0 / COMBO_VELOCE if concatenato else 1.0)   # i colpi concatenati sono più rapidi: anche il disegno


func _verifica_attacco() -> void:
	# Verifica e ricorda: com'è andata questa tattica?
	var usata := "finta" if tattica == "finta_colpo" else tattica
	var a_segno := _colpo_dato and not _mancato
	_mancato = false
	Memoria.esito_tattica(tipo, usata, a_segno)
	if mossa != "colpo" and stato == Stato.ATTACCO:
		Memoria.esito_tattica(tipo, "mossa:" + mossa, a_segno)
	if _colpo_dato:
		_mancati = 0
	else:
		_mancati += 1
	if _mancati >= 2 or _caso.randf() < 0.25:
		_scegli_tattica()



# ------------------------------------------------------------------ mosse (scheda: MosseNemici)

func ha_mossa(nome: String) -> bool:
	return mosse.has(nome)


func _correggi_esito(nome: String) -> void:
	# La mossa era stata contata come non riuscita all'inizio (parata alzata): è andata a segno.
	var conti: Dictionary = Memoria.tattiche.get(tipo, {})
	var c: Array = conti.get("mossa:" + nome, [0, 0])
	if int(c[1]) < int(c[0]):
		conti["mossa:" + nome] = [int(c[0]), int(c[1]) + 1]


func _togli_segno() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = null


func _puo_scendere() -> bool:
	# Controllo da capo (riga 18): chi sale sui bordi deve anche saperne scendere. Inseguendo chi sta più in basso, il
	# Sepolto e il ghoul scendono da un bordo se sotto c'è un pavimento non troppo lontano (prima uno scheletro salito su una
	# piattaforma ci restava per sempre e l'ondata non finiva).
	if tipo not in SCALANO or stato != Stato.INSEGUE:
		return false
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	if g == null or g.global_position.y - global_position.y < 30.0:
		return false
	var da := global_position + Vector2(verso * (_corpo.x * 0.5 + 6.0), -4.0)
	var giu := PhysicsRayQueryParameters2D.create(da, da + Vector2(0.0, BORDO_SALTO[1] + 60.0), Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	var esito := get_world_2d().direct_space_state.intersect_ray(giu)
	if esito.is_empty() or (esito["normal"] as Vector2).y > -0.7:
		return false
	var st := get_parent() as Stanza
	return st == null or st.acqua_in((esito["position"] as Vector2) + Vector2(0, 4)).is_empty()


func _vuoto_davanti() -> bool:
	var da := global_position + Vector2(verso * 12.0, -4.0)
	var domanda := PhysicsRayQueryParameters2D.create(da, da + Vector2(0.0, 26.0),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME | Effetti.S_OGGETTI)
	return get_world_2d().direct_space_state.intersect_ray(domanda).is_empty()


func _cambia(nuovo: Stato) -> void:
	if nuovo != Stato.PATTUGLIA:
		_guardia = false   # la guardia vale per la ronda di quel posto: lasciata la ronda si ricomincia a misurare
		_svolte_x.clear()
	if routine != "" and nuovo != Stato.PATTUGLIA:
		_fine_routine(6.0, false)   # visto, sentito, colpito o chiamato: la routine finisce subito
	if aggrappato and nuovo not in [Stato.INSEGUE, Stato.ATTACCO]:
		_lascia_parete()   # colpito o morto sulla parete: cade
	if nuovo != Stato.INSEGUE:
		_t_issata = 0.0   # colpito mentre si issa su un bordo: cade
	if tipo == "arpia" and not (nuovo == Stato.INSEGUE and _fase_volo == "scende"):
		sprite.rotation = 0.0   # inclinata solo lungo la picchiata
	if _luce_strido != null and (nuovo != Stato.INSEGUE or _fase_volo != "strido"):
		_luce_strido.energy = 0.0   # arpia colpita mentre gridava: gli occhi non restano accesi
		sprite.self_modulate = Color.WHITE
	if _contorno_rosso and nuovo != Stato.ATTACCO:
		_contorno_rosso = false   # gigante colpito mentre caricava: il contorno cremisi non resta acceso
		_applica_contorno()
		sprite.self_modulate = Color.WHITE
	# Suoni che servono a giocare: il colpo in carica si sente prima di vederlo, il bestione ruggisce quando ti scopre.
	if nuovo == Stato.ATTACCO and stato != Stato.ATTACCO and Memoria.maestria(tipo) >= 1:
		_lampo_maestria()   # riga 27: chi gioca lo conosce e lo vede partire prima
	if nuovo == Stato.ATTACCO and stato != Stato.ATTACCO:
		var avviso := "avviso_attacco"
		match tipo:
			"pipistrello":
				avviso = "pipistrello"
			"saltatore":
				avviso = "balzo"
			"mimic":
				avviso = "mimic_morso"
		Suoni.suona(avviso, global_position, -4.0)
	elif nuovo == Stato.INSEGUE and tipo == "bestione" and not _ha_ruggito:
		_ha_ruggito = true
		Suoni.suona("ruggito", global_position)
	if nuovo == Stato.LANCIA:
		_luce_data = false
	if stato == Stato.LANCIA and nuovo != Stato.LANCIA:
		if is_instance_valid(_linea_mira):
			_linea_mira.queue_free()   # tiro mirato finito o interrotto: il filo sparisce
		_linea_mira = null
		mira_punto = Vector2.INF
		mira_fissata = false
		_togli_segno()   # fine della colonna, o colonna interrotta (colpito, morto): il segno sparisce
		colonna_punto = Vector2.INF
		colonna_fissata = false
	stato = nuovo
	_t_stato = 0.0


# ------------------------------------------------------------------ insieme e reazioni

func _sveglia_da_richiamo(dove: Vector2) -> void:
	_ultimo_visto = dove
	_ha_ricordo = true
	_allertato = true
	if stato == Stato.DORME:
		if tipo == "pipistrello":
			return   # il pipistrello si sveglia da solo, vedendoti
		_risvegliati()
	elif stato != Stato.FERMO or tipo not in TIRATORI:
		_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)


func _posto_per_attaccare() -> bool:
	# Non tutti insieme: all'inizio uno alla volta, poi due, poi tre, man mano che crescono.
	var massimo := 1 + (1 if _forza >= 2 else 0) + (1 if _forza >= 6 else 0)
	var occupati := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro != null and altro != self and altro.stato == Stato.ATTACCO and altro.tipo in CORPO_A_CORPO:
			occupati += 1
	return occupati < massimo


func _parato(da: Vector2) -> void:
	if ha_mossa("parata"):
		_correggi_esito("parata")
	Effetti.impatto(get_parent(), global_position + Vector2(verso * 14.0, -30.0), "metallo", signf(global_position.x - da.x), 1.0)
	_schivate += 1
	_t_ricarica = 0.0   # risponde subito
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(da) < 80.0:
		g.velocity.x = signf(g.global_position.x - global_position.x) * 140.0   # respinto


func esposto() -> bool:
	# Il bestione si può ferire solo quando è scoperto: dopo un suo colpo, dopo una carica, mentre incassa.
	if tipo != "bestione":
		return true
	if stato == Stato.COLPITO or _t_scoperto > 0.0:
		return true
	return stato == Stato.ATTACCO and _t_stato >= float(tempi_attacco()[2])


var _ultimo_colpo := ""   # riga 26: con che colpo è stato battuto (la ferita che resta alla nemesi)
var _causa_ambiente := ""   # riga 26: l'ultimo critico d'ambiente subito (la nemesi battuta così poi lo evita)

func _colpito_da_chi_gioca() -> bool:
	# Riga 46c: l'ultimo colpo era di chi gioca (non una trappola o l'ambiente da sé).
	return _ultimo_colpo in ["mischia", "tiro", "magia"] or _t_spinto > 0.0


func subisci(danno: int, da: Vector2, spinta: float, tipo_colpo: String = "", dettagli: Dictionary = {}) -> bool:
	_ultimo_colpo = tipo_colpo
	if tipo_colpo != "trappola":
		_causa_ambiente = ""
	if has_meta("solo_arco") and String(dettagli.get("munizione", "")) != "frecce" and stato != Stato.MORTO:
		Effetti.impatto(get_parent(), centro(), "metallo", signf(global_position.x - da.x), 0.6)   # riga 33: sfida con l'arco
		return false
	if contromisura != "" and stato != Stato.MORTO and not stordito() and _giuramento <= 0.0:
		# Riga 37: il boss si è preparato alle tue abitudini.
		if (contromisura == "para_tiri" and tipo_colpo in ["tiro", "magia"] and _caso.randf() < Boss.PARA_TIRI) \
				or (contromisura == "guardia" and tipo_colpo == "mischia" and not dettagli.get("rompe", false) \
				and not dettagli.get("devia", false) and _caso.randf() < Boss.GUARDIA):
			Rapporto.conta("parate_del_boss")
			Effetti.impatto(get_parent(), centro(), "metallo", signf(global_position.x - da.x), 1.0)
			return false
	if not nemesi.is_empty() and stato != Stato.MORTO:
		var fer := ferite()
		if (tipo_colpo == "tiro" and fer.has("occhio") and _caso.randf() < 0.3) or (tipo_colpo == "magia" and fer.has("ustione") and _caso.randf() < 0.3):
			Rapporto.conta("ferite_che_proteggono")   # la parte ferita la protegge: quel colpo lo para
			Effetti.impatto(get_parent(), centro(), "metallo", signf(global_position.x - da.x), 0.8)
			return false
	if stato == Stato.MORTO or stato == Stato.RISVEGLIO:
		return false
	if _ombra_sparito or sotto_terra() or nascosto():
		return false   # passo d'ombra, sotto terra, tentacolo nel buco, capo con i pezzi vivi: non si colpisce
	if _t_rotola > 0.08 and tipo_colpo != "trappola":
		Rapporto.conta("rotolate_schivate")   # rotolando non lo si prende (tranne nell'ultimo istante)
		return false
	var davanti := signf(da.x - global_position.x) == float(verso)
	var famiglia: String = dettagli.get("famiglia", "")
	if famiglia != "":
		_ultima_famiglia = famiglia
	_ultima_arma = String(dettagli.get("munizione", tipo_colpo))
	var devia: bool = dettagli.get("devia", false)   # colpo che ha deviato il suo: passa parata e corazza
	var era_stordito := stordito()
	# Parata: da davanti la spada e i tiri non passano, a meno che l'arma non rompa la guardia.
	if _t_parata > 0.0 and davanti and tipo_colpo in ["mischia", "tiro"] and not devia:
		if dettagli.get("rompe", false):
			Rapporto.conta("guardie_rotte")
			Effetti.impatto(get_parent(), global_position + Vector2(verso * 12.0, -30.0), "metallo", signf(global_position.x - da.x), 1.6)
			_t_parata = 0.0
			apri_guardia(1.0)
			return true
		_parato(da)
		return false
	# La nemesi che hai battuto con quest'arma ha imparato a difendersene (non da stordita).
	if famiglia != "" and famiglia == String(nemesi.get("arma_nemica", "")) and davanti and not era_stordito and not devia \
			and _caso.randf() < 0.4:
		Rapporto.conta("resistenze_nemesi")
		_parato(da)
		return false
	if stato == Stato.DORME:
		if tipo == "pipistrello":
			vita = 0
			_muori(1.0)   # appeso e addormentato: un colpo basta
			return true
		_risvegliati()  # un colpo lo sveglia soltanto
		return false
	# Il bestione para da davanti, se non è scoperto (la magia e le trappole passano la corazza).
	if tipo == "bestione" and tipo_colpo not in ["magia", "trappola"] and not esposto() and davanti \
			and not dettagli.get("rompe", false) and not devia:
		sprite.riproduci("parata", true)
		Effetti.impatto(get_parent(), global_position + Vector2(verso * 14.0, -34.0), "metallo", signf(global_position.x - da.x), 1.2)
		Rapporto.conta("parate_bestione")
		return false
	if tipo_colpo == "mischia" and era_stordito and not devia:
		danno += 1   # stordito: incassa di più
		Rapporto.conta("colpi_su_storditi")
	vita -= danno
	# Riga 30 (controllo da capo): l'effetto dell'arma (o il fuoco della magia caricata) resta dopo il colpo.
	var effetto := String(dettagli.get("effetto", ""))
	if effetto != "" and vita > 0:
		applica_effetto_colpo(effetto)
	if _giuramento > 0.0 and tipo_colpo in ["mischia", "tiro", "magia"]:
		_giuramento = 0.0   # giuramento interrotto: resta scoperta
		_dati["corsa"] = float(_dati["corsa"]) * 1.3
		_dati["passo"] = float(_dati["passo"]) * 1.3
		apri_guardia(1.2)
		era_stordito = true   # revisione 62 (03 C-02): resta stordita 1,2 s (il barcollare sotto lo accorciava)
		Rapporto.conta("giuramenti_interrotti")
	if Boss.e_boss(tipo):
		_boss_dopo_colpo.call_deferred()
	if tipo_colpo in ["mischia", "tiro", "magia"]:
		_t_spinto = SPINTO_PER   # riga 15: per un attimo, se finisce in una trappola, in acqua o giù di sotto, è colpa tua
	Effetti.lampo(sprite)
	Effetti.numero_danno(get_parent(), centro() + Vector2(0, -14), danno)
	var lato := signf(global_position.x - da.x)
	if lato == 0.0:
		lato = 1.0
	if vita <= 0:
		_muori(lato)
		return true
	_carica = false
	_t_prep_carica = 0.0
	_in_balzo = false
	if mossa == "frenesia":   # revisione 62 (03 C-01): interrotta, la frenesia ricomincia intera, con l'ululato
		mossa = "colpo"
		_salti_frenesia = 0
	_combo_rimasti = 0
	_t_parata = 0.0
	if _t_rotola > 0.0:
		_t_rotola = 0.0
		Memoria.esito_tattica(tipo, "mossa:rotolata", false)
	if _schivata_in_corso:
		_schivata_in_corso = false
		Memoria.esito_tattica(tipo, "mossa:schivata", false)
	var stordisce := float(dettagli.get("stordisce", 0.0))
	if era_stordito:
		# Uno stordito colpito resta stordito fino alla fine del suo tempo (non si riprende prima) e non vola via.
		var resta := maxf(_t_stordito, stordisce)
		_cambia(Stato.COLPITO)
		_t_stato = 0.3 - resta
		_t_stordito = resta
		velocity = Vector2(lato * spinta * (0.08 if tipo == "bestione" else 0.2), 0.0)
		sprite.riproduci("colpito", true)
		_aggiorna_stelle()   # sotto la soglia le stelle diventano rosse
		return true
	_valuta_paura()
	_cambia(Stato.COLPITO)
	if stordisce > 0.0:
		apri_guardia(stordisce)
		return true
	# Barcolla secondo il peso del colpo: le armi leggere fanno sussultare, quelle pesanti spostano e fanno polvere.
	var peso := Armi.peso(famiglia, bool(dettagli.get("caricato", false))) if tipo_colpo == "mischia" else "medio"
	var durata: float = BARCOLLA_DURATA[peso]
	var forza: float = BARCOLLA_SPINTA[peso]
	if tipo == "bestione" and peso == "pesante":
		durata = 0.4
	_t_stato = 0.3 - durata   # COLPITO finisce a 0,3
	if tipo == "bestione":
		velocity = Vector2(lato * spinta * (0.35 if peso == "pesante" else 0.15 * forza), 0.0)   # pesante: quasi non si sposta
	elif tipo in VOLANTI:
		velocity = Vector2(lato * spinta * 0.6 * forza, -60.0)
	else:
		velocity = Vector2(lato * spinta * 0.7 * forza, 0.0 if peso == "leggero" else -90.0)
	if peso == "pesante" and tipo not in VOLANTI:
		Effetti.scoppio(get_parent(), global_position + Vector2(0, -2), Color(0.62, 0.58, 0.55, 0.75), 11, 60.0, 0.45, 40.0,
				false, 1.2, Vector2.UP, 80.0)
	sprite.riproduci("colpito", true, 0.3 / durata)
	return true


func _muori(lato: float) -> void:
	if _t_fuga > 0.0 and _colpito_da_chi_gioca():
		Scelte.ucciso_chi_scappava()   # riga 46c: scappava ferito, e l'hai finito
	Suoni.suona("morte_nemico", global_position, 0.0, 0.7 if tipo == "bestione" else (1.5 if tipo == "pipistrello" else 1.0))
	# L'ultimo colpo pesa più degli altri: fermo un po' più lungo (vince su quello del colpo).
	Effetti.fermo_immagine(self, 0.1 if tipo in ["bestione", "mimic"] or not nemesi.is_empty() else 0.07)
	Suoni.suona("tamburo", global_position, -7.0 if tipo not in ["bestione", "gigante"] and nemesi.is_empty() else -3.0)   # riga 14
	_cambia(Stato.MORTO)
	_t_stordito = 0.0
	# Controllo da capo (riga 48): steso a terra il filo di luce di taglio disegnava un contorno chiaro attorno al corpo.
	var taglio_corpo := sprite.get_node_or_null("Taglio") as CanvasItem
	if taglio_corpo != null:
		create_tween().tween_property(taglio_corpo, "modulate:a", 0.0, 0.35)
	if Boss.e_boss(tipo):
		get_tree().call_group("hud", "barra_boss", "", -1.0)
		Rapporto.conta("mid_boss_battuti")
		Crescita.scrivi_diario("Ho battuto %s." % Boss.nome(tipo))
		_ricompensa_boss.call_deferred()
	_aggiorna_stelle()
	_controlla_ultimo()
	velocity = Vector2(lato * 60.0, -80.0)
	collision_layer = 0
	if tipo in VOLANTI:
		motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
		collision_mask = Effetti.S_MONDO | Effetti.S_PIATTAFORME
	elif tipo in RADICATI:
		_muori_pezzo()
	elif tipo in ACQUATICI:
		velocity = Vector2(lato * 30.0, -10.0)   # nell'acqua non vola via: si gira e sale a galla
		if is_instance_valid(_lume):
			var tw := _lume.create_tween().set_parallel()
			tw.tween_property(_lume, "energy", 0.0, 1.2)   # la lanterna si spegne
			tw.tween_property(_lume, "modulate:a", 0.0, 1.2)
	_bersaglio.set_deferred("monitorable", false)
	_ombra.visible = false
	z_index = 3
	sprite.riproduci("morte", true)
	Rapporto.conta("nemici_uccisi")
	Rapporto.conta("uccisi_" + tipo)
	Rapporto.evento("nemico_ucciso", {"tipo": tipo, "x": roundi(global_position.x), "y": roundi(global_position.y),
			"nemesi": Memoria.nome_completo(nemesi) if not nemesi.is_empty() else ""})
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -22), Color(0.82, 0.8, 0.7, 0.8), 12, 80.0, 0.5, 220.0, false)
	if not evocato and tipo not in CAPI and tipo not in RADICATI and not has_meta("arena"):
		var e := Raccoglibile.new()   # riga 28: l'essenza
		e.cosa = "essenza"
		e.quante = Crescita.essenza_di(tipo, not nemesi.is_empty())
		e.position = global_position + Vector2(0, -6)
		e.lancio = Vector2(_caso.randf_range(-40.0, 40.0), -160.0)
		get_parent().add_child.call_deferred(e)
		if Bottino.forte(tipo, _forza, not nemesi.is_empty()):
			var m := Raccoglibile.new()   # riga 42: i forti lasciano anche monete (i deboli niente)
			m.cosa = "monete"
			m.quante = _caso.randi_range(2, 5) + (3 if not nemesi.is_empty() else 0)
			m.position = global_position + Vector2(0, -6)
			m.lancio = Vector2(_caso.randf_range(-60.0, 60.0), -180.0)
			get_parent().add_child.call_deferred(m)
			var ma := Raccoglibile.new()   # riga 30b: e un materiale per migliorare le armi
			ma.cosa = "materiale"
			ma.quante = 1 + (1 if not nemesi.is_empty() else 0)
			ma.position = global_position + Vector2(0, -6)
			ma.lancio = Vector2(_caso.randf_range(-60.0, 60.0), -200.0)
			get_parent().add_child.call_deferred(ma)
	if not evocato:
		var xp := 1.0 + _danno_inflitto * 2.0 + minf(4.0, _t_vivo / 20.0) + _schivate * 0.5 + (ondata - 1) * 0.5
		Memoria.veterano_morto(id_posto, xp, ondata)
	var frase := Memoria.nemico_sconfitto(self, _ultima_famiglia)
	if frase != "":
		get_tree().call_group("hud", "messaggio", frase, 3.0, true)
	_lascia_bottino()


func _controlla_ultimo() -> void:
	# Morto l'ultimo nemico dell'ondata (quelli del sotterraneo non contano): la regia dilata il tempo.
	var stanza := get_parent() as Stanza
	if stanza == null or has_meta("sotterraneo") or stanza.nemici_vivi() > 0:
		return
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.regia != null:
		g.regia.ultimo_nemico()


func _lascia_bottino() -> void:
	# I deboli niente; i forti secondo l'arma del colpo finale (dardi, frecce, mana) e a volte pozioni.
	if evocato:
		return   # i rinforzi di una nemesi non portano niente
	# Riga 51: battuto da vicino, il bottino segue l'arma che chi gioca ha in mano (balestra dardi, arco frecce, bastone mana).
	var arma := _ultima_arma
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if not arma in ["dardi", "frecce", "magia"] and g != null:
		arma = g.arma_distanza
	bottino_lasciato = Bottino.per_nemico(tipo, _forza, not nemesi.is_empty(), arma, _caso)
	if bottino_lasciato.is_empty():
		return
	Bottino.lascia(get_parent(), global_position + Vector2(0, -16), bottino_lasciato, false, _caso)
	Rapporto.evento("bottino", {"tipo": tipo, "arma": _ultima_arma,
			"cosa": bottino_lasciato.map(func(v: Dictionary) -> String: return Bottino.descrizione(v))})
	if tipo == "mimic":
		Rapporto.conta("mimic_battuti")


func _su_impostazione(chiave: String) -> void:
	if chiave == "acc/contorni" and is_instance_valid(sprite):
		_applica_contorno()


func _applica_contorno() -> void:
	# Accessibilità "contorni chiari": i nemici hanno un contorno rosso chiaro, ben distinto dal fondo.
	sprite.material = Effetti.materiale_contorno(Color(1.0, 0.42, 0.36), sprite.densita_px) if Impostazioni.leggi("acc/contorni") else null


# ------------------------------------------------------------------ mosse dell'arciere (ROADMAP riga 10d, issue #16)
# Balestriere: dardo e doppio di base; crescendo il salto indietro tirando (quando gli vai addosso balza via e tira in
# volo), i chiodi a terra (una zona che punge chi ci cammina) e il tiro mirato (firma: un filo di mira segue chi gioca,
# poi si ferma e lampeggia; poco dopo parte un dardo pesante e dritto lungo il filo).

func sotto_terra() -> bool:
	return _tana_fase in ["sotto", "avviso"]


var _lume: PointLight2D                  # lanterna del pesce, bagliore della medusa
var pezzi_figura: Array = []       # capo: i suoi pezzi (Nemico), uno per posto (null = morto, in attesa di ricrescere)
func pezzi_vivi() -> int:
	var vivi := 0
	for n: Variant in pezzi_figura:
		if is_instance_valid(n) and (n as Nemico).stato != Stato.MORTO:
			vivi += 1
	return vivi


var _emerso := false       # tentacolo: fuori dal buco (dentro non si vede e non si colpisce)
func nascosto() -> bool:
	return (tipo == "tentacolo" and not _emerso and stato != Stato.MORTO) or (tipo in CAPI and pezzi_vivi() > 0)


func _muori_pezzo() -> void:
	# Un pezzo che muore non torna dritto: il tentacolo rientra nel buco, il collo dell'idra si affloscia nel corpo.
	var tw := sprite.create_tween().set_parallel()
	tw.tween_property(sprite, "scale", Vector2(sprite.scala_base.x * 1.1, sprite.scala_base.y * 0.08), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "modulate", Color(0.35, 0.3, 0.32, 1.0), 0.7)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -20), Color(0.55, 0.12, 0.16, 0.9), 10, 70.0, 0.5, 220.0, false, 1.6)


var _contorno_rosso := false   # gigante: contorno cremisi mentre carica il pugno o lo schianto
var _luce_strido: PointLight2D
const SPINTO_PER := 1.2          # secondi dopo un tuo colpo in cui trappole, acqua e cadute contano come critico
var _t_spinto := 0.0
var _y_terra := INF
