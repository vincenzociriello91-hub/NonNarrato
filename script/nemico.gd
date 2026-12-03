class_name Nemico
extends CharacterBody2D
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
# Pezzi di ogni figura (riga 11b): [tipo, spostamento dal capo]. Il kraken è sotto il pavimento (non si vede), l'idra è
# il corpo da cui escono i colli.
const PEZZI_FIGURA := {
	"kraken": [["tentacolo", Vector2(-130, 0)], ["tentacolo", Vector2(0, 0)], ["tentacolo", Vector2(130, 0)]],
	"idra": [["testa_idra", Vector2(-22, -12)], ["testa_idra", Vector2(2, -20)], ["testa_idra", Vector2(24, -10)]],
}
const RICRESCITA_IDRA := 7.0   # una testa tagliata ricresce una volta dopo tanti secondi, se ne resta un'altra viva
const VOLANTI := ["pipistrello", "arpia"]   # volano: posizione al centro del corpo, niente gravità finché sono vivi
const ACQUATICI := ["pesce", "medusa"]   # vivono solo nell'acqua dove nascono (Stanza.acqua_in): galleggiano, non cadono
const SALTANO := ["saltatore", "mimic"]   # si muovono a balzi (stesso cervello)
const SENZA_NEMESI := ["mimic", "granchio", "pesce", "medusa", "tentacolo", "testa_idra", "kraken", "idra", "gigante", "arpia", "penitenza", "custode"]
const MID_BOSS := {"penitenza": "La Penitenza"}   # riga 32: barra della vita in basso, giuramento a metà vita   # non diventano nemesi (le creature: per ora niente frasi né titoli)
const TIRATORI := ["mago", "arciere"]
const GRAVITA := 1200.0
const ATTACCO_DURATA := 0.86
const ATTACCO_INIZIO := 0.40
const ATTACCO_FINE := 0.56
const TEMPI_BESTIONE := [1.14, 0.62, 0.78]   # durata, inizio e fine del colpo d'ascia
const FINTA_MOMENTO := 0.22
const AFFONDO_VELOCITA := 95.0
const AFFONDO_PORTATA := 14.0
const LANCIO_DURATA := 0.83
const LANCIO_MOMENTO := 0.45
const RICARICA_MAGO := 2.4
const VELOCITA_SFERA := 115.0
const VELOCITA_DARDO := 185.0
const UDITO := 150.0
const RICERCA_MASSIMA := 3.5
const BALZO_DURATA := 0.86
const CARICA_BALZO := 0.2   # il ghoul resta accucciato tanto prima di lanciarsi (il segnale del balzo)
const GIRO_BESTIONE := 0.8      # secondi che il bestione impiega a girarsi
const CORPO_A_CORPO := ["scheletro", "bestione", "saltatore", "mimic", "granchio", "tentacolo", "testa_idra", "gigante", "penitenza", "custode"]
const RICHIAMO := 200.0          # chi ti vede chiama i compagni entro questa distanza
const COMBO_VELOCE := 0.72       # i colpi concatenati partono prima
const PARATA_NEMICO := 0.45

var tipo := "scheletro"
var dorme := false
var stato := Stato.PATTUGLIA
var verso := -1
var vita := 3
var sprite: SpriteAnimato
var nemesi := {}                 # se non è vuoto, questo nemico è una nemesi (record di Memoria)
var potere := 0
var tattica := ""
var annunciato := false
var id_posto := ""               # posto nella stanza: la sua esperienza resta fra un sogno e l'altro
var livello := 0                 # livello da veterano (Memoria)
var ondata := 1                  # ondata in cui è comparso: ogni ondata in più lo rende più forte
var evocato := false             # chiamato da una nemesi con "rinforzi": niente esperienza
var rialzato := false            # torna in un'ondata: si rialza da terra
var capacita: Array = []
var mosse: Array = []             # mosse che sa fare (MosseNemici: base + sbloccate crescendo, fino al tetto)
var mossa := "colpo"              # mossa d'attacco in corso (tempi, danno e animazione dalla scheda)
var _t_rotola := 0.0              # rotolata in corso: passa attraverso chi gioca e gli si gira alle spalle
var _verso_rotola := 1
var _vita_rotola := 0
var _segnale_dato := false        # la stoccata si annuncia con un lampo sulla lama (segnale proprio)
var _t_firma := 0.0               # attesa prima di poter ripensare alla mossa firma
var _schivata_in_corso := false
var _t_prep_carica := 0.0          # il bestione raspa il terreno prima di caricare (il segnale della carica)
var _t_scudo := 0.0                # attesa prima di ripensare al colpo di scudo
var _onda_data := false            # la mazzata ha già mandato l'onda a terra   # balzo indietro in corso: riuscito se finisce senza essere colpito
var _t_ombra := 0.0                # passo d'ombra del mago in corso (secondi passati; 0 = no)
var _ombra_meta := Vector2.ZERO    # dove riappare
var _ombra_sparito := false        # già sparito (corpo spento, intoccabile)
var _t_passo_ombra := 0.0          # attesa prima del prossimo passo d'ombra
var _t_salto_tiro := 0.0           # arciere: attesa prima del prossimo salto indietro tirando
var _t_chiodi := 0.0               # arciere: attesa prima di gettare altri chiodi
var mira_punto := Vector2.INF      # tiro mirato dell'arciere: dove punta il filo (il bot lo legge)
var mira_fissata := false          # il filo non segue più chi gioca: tra poco parte il dardo
var _linea_mira: Line2D
var _tana_fase := ""               # ghoul sotto terra: "scava", "sotto", "avviso" ("" = no)
var _t_tana := 0.0
var _t_tana_attesa := 0.0          # attesa prima di scavare di nuovo
var tana_punto := Vector2.INF      # dove sta per uscire (il bot lo legge)
var _tumulo: Node2D                # la terra che si muove sopra di lui
var _strati_tana := 0              # strati di collisione messi da parte mentre è sotto terra
var _salti_frenesia := 0           # balzi rimasti della frenesia
var _secondo_artiglio := false
var _spinta_balzo := Vector2.ZERO  # ghoul: la spinta del balzo, data dopo l'accucciata     # il secondo artiglio dell'artigliata è già arrivato
var colonna_punto := Vector2.INF   # colonna di luce del mago: il segno a terra (il bot lo legge)
var colonna_fissata := false       # il segno non segue più chi gioca: ora si deve uscire
var _segno: Node2D                 # il segno disegnato
var _cercante: Proiettile          # la sfera che insegue lanciata da questo mago (una alla volta)
var _cercante_pronta := 0.0        # _t_vivo da cui può lanciarne un'altra (scheda: "attesa"; issue #17)

var _dati := {}
var _t_stato := 0.0
var _t_ricarica := 1.0
var _t_senza_vista := 0.0
var _t_tattica := 0.0
var _t_pausa := 0.0
var _mancato := false    # revisione 62 (02 C-04): il colpo è arrivato ma parato, schivato o su chi era protetto
var _t_scoperto := 0.0   # revisione 62 (03 C-03): il Boia scoperto dopo la carica (non a ogni pausa davanti a un ostacolo)
var _anim_attacco := ""  # revisione 62 (03 C-06, C-07): l'animazione scelta per il colpo in corso
var _t_incastrato := 0.0          # cammina ma non si sposta (vedi _controlla_incastro)
var _x_prima := 0.0
var _verso_mostrato := 1          # verso in cui è disegnato (per accorgersi che si gira)
var _t_giro_visivo := 0.0         # mezzo giro in corso (vedi _aggiorna_giro)
var _giro_durata := 0.14
var _giro_da := 1
var _f_fuori_marcia := 0          # fotogrammi di fila senza camminare (finestra di _controlla_incastro)
var _vx_passo := 0.0              # velocità orizzontale vera del fotogramma prima (avvio e frenata morbidi)
var _x_inizio_incastro := 0.0
var _segno_incastro := 0.0
var _t_cassa_davanti := 0.0       # ha appena urtato una cassa nella direzione in cui va
var _verso_cassa := 0
var _blocchi_di_fila := 0
var _t_salto_cassa := 0.0
var _x_lungo := 0.0                # dove stava all'ultimo spostamento vero di 6 px (camminare sul posto, ogni stato)
var _f_lungo := 0                  # fotogrammi di camminata senza quello spostamento
var _giri_ronda: Array = []        # fotogrammi degli ultimi giri della ronda (ronda chiusa in pochi pixel)
# Riga 58 (issue #25): la routine di chi non si è accorto di chi gioca. "" = ronda, "parla", "mangia".
var routine := ""
var compagno_routine: Nemico = null
var _t_routine := 0.0
var _durata_routine := 0.0
var _t_riposo_routine := 0.0       # dopo una routine si fa un po' di ronda prima di cominciarne un'altra
var _t_cerca_routine := 0.0
var _parla_pari := false           # chi ha cominciato parla nei turni pari, l'altro nei dispari
var _turno_parola := -1
var _cibo := Vector2.INF
var _mangia_contato := false
var _fumetto: Node2D = null
var _ultimo_incastro := -100000   # fotogramma dell'ultimo incastro (ronda chiusa da due parti: 1,5 s = 90)
var _t_ultimo_blocco := -99.0
var _t_balzo := 0.0
var _t_finestra := 0.0           # chi gioca ha appena finito un rotolo/uno scatto: è il momento
var _t_schiva := 0.0
var _t_giro := 0.0
var _colpo_dato := false
var _lanciato := false
var _luce_data := false            # il segnale luminoso di questo tiro del mago è già partito
var _secondo := false
var _affondo := false
var _finta := false
var _carica := false
var _in_balzo := false
var _mancati := 0
var _ultimo_visto := Vector2.ZERO
var _ha_ricordo := false
var _stato_giocatore_prima := -1
var _casa := Vector2.ZERO        # pipistrello: dove torna a volare
var _fase_volo := ""             # pipistrello: "giro", "scende", "risale"
var _meta_volo := Vector2.ZERO
var _caso := RandomNumberGenerator.new()
var _bersaglio: Area2D
var _colpo: Area2D
var _forma_colpo: CollisionShape2D
var _ombra: LightOccluder2D
var ombra: Ombra                 # ombra corta sul pavimento (macchia e sagome)
var _centro_locale := Vector2.ZERO
var _forza := 0                  # livello + ondata: quanto è cresciuto
var _t_parata := 0.0
var _t_ricarica_parata := 0.0
var _combo_rimasti := 0
var _veloce := false
var _allertato := false
var _fianco := 0                 # -1/1: ti sta girando attorno per prenderti dall'altra parte
var _t_fianco := 0.0
var _furioso := false
var _rinforzi_chiamati := false
var _danno_inflitto := 0
var _t_vivo := 0.0
var _schivate := 0
var _ultima_famiglia := ""
var _t_bloccato := 0.0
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


func ferite() -> Array:
	return nemesi.get("ferite", []) as Array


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


# Controllo dei rapporti (Pixel 0.1.133): uno scheletro dell'ondata 2 è uscito dal mondo (caduto per sempre sotto la galleria)
# e l'ondata non poteva più finire. Chi nasce accanto a un altro nasce dalla parte giusta del muro e su un pavimento
# (posto_vicino); chi cade sotto il fondo della stanza torna dove stava in piedi l'ultima volta e il rapporto dice da dove.
var _limite_basso := INF
var _ultima_terra := Vector2.INF
var _nascita := Vector2.ZERO
var _ritorni_dal_vuoto := 0
const SOTTO_IL_FONDO := 160.0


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
const ISTERESI_PASSO := 6.0        # avvicinandosi ci si ferma tanto dentro la distanza voluta (vedi _lontano)
const GIRO_NEMICO := 0.14           # mezzo giro (il bestione ci mette il doppio)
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
const SOTTO_DI_TE := 16.0          # chi gioca è sopra o sotto entro tanto in orizzontale: si aspetta fermi
const ACCELERAZIONE_PASSO := 520.0   # camminando si parte e ci si ferma in circa un decimo di secondo...
const ACCELERAZIONE_PESANTE := 260.0 # ...il bestione ci mette il doppio: pesa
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

func _vede(g: Giocatore) -> bool:
	# Niente vista attraverso i muri.
	var da := global_position + (Vector2.ZERO if tipo in VOLANTI or tipo in ACQUATICI else Vector2(0, -30))
	var a := g.global_position + Vector2(0, -22)
	var domanda := PhysicsRayQueryParameters2D.create(da, a, Effetti.S_MONDO)
	return get_world_2d().direct_space_state.intersect_ray(domanda).is_empty()


func _sente(g: Giocatore, dx: float, dy: float) -> bool:
	# Colpi, rotoli, scatti e scavalchi fanno rumore.
	var rumore := g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA, Giocatore.Stato.SCAVALCO, Giocatore.Stato.TIRO, Giocatore.Stato.CARICA]
	return rumore and absf(dx) < UDITO and absf(dy) < 90.0


func _osserva_giocatore(g: Giocatore) -> void:
	# Appena finisce un rotolo o uno scatto, chi gioca è scoperto per un attimo.
	var ora := int(g.stato)
	if _stato_giocatore_prima in [Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA] and ora == Giocatore.Stato.NORMALE:
		_t_finestra = 0.4
	_stato_giocatore_prima = ora


func _annuncia() -> void:
	annunciato = true
	var testo := Memoria.incontro(nemesi)
	Suoni.suona("nemesi", global_position)
	if testo != "":
		get_tree().call_group("hud", "messaggio", testo, 4.0, true)


func _lezione() -> String:
	return nemesi.get("lezione", "") if not nemesi.is_empty() else Memoria.lezione_attuale()


func _schiva_tiri() -> bool:
	# Chi ha imparato che colpisci da lontano scansa i tuoi tiri (il bestione no: si fida della corazza).
	if tipo == "bestione" or _t_schiva > 0.0 or _lezione() != "schiva_tiri":
		return false
	for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
		var tiro := t as Proiettile
		var d := global_position + Vector2(0, -16) - tiro.global_position
		if d.length() < 80.0 and d.dot(tiro.velocita) > 0.0 and absf(d.y) < 40.0:
			_t_schiva = 1.2
			var via := signf(d.x) if d.x != 0.0 else float(-verso)
			if tipo in VOLANTI:
				velocity = Vector2(via * 60.0, -170.0)
			elif is_on_floor():
				velocity = Vector2(via * 120.0, -230.0)
			else:
				return false
			Rapporto.conta("tiri_schivati_dai_nemici")
			return true
	return false


# ------------------------------------------------------------------ comportamenti

func _risvegliati() -> void:
	Suoni.suona("pipistrello" if tipo == "pipistrello" else ("mimic_ruggito" if tipo == "mimic" else "risveglio"), global_position, -4.0)
	_cambia(Stato.RISVEGLIO)
	sprite.riproduci("risveglio", true)
	Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})


func _pattuglia(allerta: bool) -> void:
	if allerta:
		_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)
		return
	if _t_pausa > 0.0:
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return
	if _routine(get_physics_process_delta_time()):
		return
	if _di_guardia(get_physics_process_delta_time()):
		return
	velocity.x = verso * float(_dati["passo"])
	var chiuso := false
	if is_on_floor() and (is_on_wall() or _vuoto_davanti() or _corpo_davanti()):
		_segna_svolta()
		verso = -verso   # anche contro un compagno: si torna indietro invece di spingerlo sul posto
		# Tre giri in un secondo e mezzo = ronda chiusa in pochi pixel (saltatore fra il bordo della balconata e il
		# mago, 0.1.58; issue #12): si sta fermi invece di camminare sul posto girandosi avanti e indietro.
		_giri_ronda.append(Engine.get_physics_frames())
		while not _giri_ronda.is_empty() and Engine.get_physics_frames() - int(_giri_ronda[0]) > 90:
			_giri_ronda.pop_front()
		if _giri_ronda.size() >= 3:
			_giri_ronda.clear()
			velocity.x = 0.0
			_t_pausa = 1.5
			sprite.riproduci("fermo")
			return
		velocity.x = verso * float(_dati["passo"])
		if _vuoto_davanti() or _corpo_davanti() or test_move(global_transform, Vector2(verso * 2.0, 0.0)):
			# Chiuso da tutte e due le parti (fra un barile e chi gioca, per esempio): si sta fermi
			# invece di girarsi a ogni fotogramma camminando sul posto.
			verso = -verso
			velocity.x = 0.0
			chiuso = true
			_t_pausa = 1.0   # chiuso da due parti: resta fermo davvero, poi riprova
	sprite.riproduci("fermo" if chiuso else "cammina")


# Controllo da capo (02/12/2026): nella partita del bot sul Pixel 149-325 "incastri" a partita; sul computer 400, di cui
# 271 di un solo balestriere su una balconata larga pochi passi: la ronda andava avanti e indietro su 36 px e la regola
# anti-incastro (giusta per chi trema contro un ostacolo) la fermava di continuo. Chi ha uno spazio di ronda più corto
# di RONDA_MINIMA sta di guardia: fermo, e ogni GUARDIA_GIRO secondi si gira a guardare dall'altra parte.
const RONDA_MINIMA := 72.0
const GUARDIA_GIRO := 2.6
var _svolte_x: Array = []
var _guardia := false
var _t_guardia := 0.0
var _x_guardia := 0.0


func _segna_svolta() -> void:
	_svolte_x.append(global_position.x)
	if _svolte_x.size() > 4:
		_svolte_x.pop_front()
	if _svolte_x.size() >= 3:
		var da: float = _svolte_x.min()
		var a: float = _svolte_x.max()
		if a - da < RONDA_MINIMA:
			_guardia = true
			_t_guardia = GUARDIA_GIRO
			_x_guardia = (da + a) * 0.5   # di guardia nel mezzo del suo tratto, non sul bordo
			Rapporto.conta("ronde_di_guardia")


func _di_guardia(delta: float) -> bool:
	if not _guardia:
		return false
	var dx := _x_guardia - global_position.x
	if absf(dx) > 3.0:
		verso = int(signf(dx))
		velocity.x = verso * float(_dati["passo"]) * 0.6
		sprite.riproduci("cammina")
		return true
	velocity.x = 0.0
	_t_guardia -= delta
	if _t_guardia <= 0.0:
		_t_guardia = GUARDIA_GIRO + randf() * 1.2
		verso = -verso
	sprite.riproduci("fermo")
	return true


# ------------------------------------------------------------------ routine (riga 58, issue #25)
# Finché non si accorge di chi gioca un nemico vive la sua vita: due compagni vicini parlano fra loro, il ghoul mangia
# le ossa. Solo dentro la ronda: vista, rumore o un colpo lo fanno uscire subito (`_pattuglia` e `_cambia`).

const PARLANO := ["scheletro", "mago", "arciere", "bestione"]
const PARLA_DISTANZA := 70.0
const TURNO_PAROLA := 2.4          # secondi per battuta
const GESTI := {"scheletro": ["parata", 0.3], "bestione": ["parata", 0.25], "mago": ["giro", 0.45], "arciere": ["giro", 0.45]}
const CIBO_DISTANZA := 90.0
const COLORE_BRICIOLE := Color(0.5, 0.42, 0.36, 0.9)


func _libero_per_routine() -> bool:
	return stato == Stato.PATTUGLIA and not _allertato and routine == "" and _t_riposo_routine <= 0.0 and is_on_floor() \
			and not in_acqua and not aggrappato and _t_fuga <= 0.0 and not has_meta("arena")


func _routine(delta: float) -> bool:
	# Vero = la routine ha deciso il fotogramma (niente ronda).
	_t_riposo_routine = maxf(0.0, _t_riposo_routine - delta)
	if routine == "":
		_t_cerca_routine -= delta
		if _t_cerca_routine > 0.0 or not _libero_per_routine():
			return false
		_t_cerca_routine = 0.5   # si cerca due volte al secondo: le domande alla fisica costano
		if tipo in PARLANO:
			_cerca_chi_parla()
		elif tipo == "saltatore":
			_cerca_cibo()
		if routine == "":
			return false
	_t_routine += delta
	if routine == "parla":
		return _parla()
	return _mangia(delta)


func _in_vista_libera(punto: Vector2) -> bool:
	var domanda := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), punto + Vector2(0, -20), Effetti.S_MONDO)
	return get_world_2d().direct_space_state.intersect_ray(domanda).is_empty()


func _cerca_chi_parla() -> void:
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or altro.tipo not in PARLANO or not altro._libero_per_routine():
			continue
		var dx := altro.global_position.x - global_position.x
		if absf(dx) > PARLA_DISTANZA or absf(dx) < 16.0 or absf(altro.global_position.y - global_position.y) > 12.0:
			continue
		if not _in_vista_libera(altro.global_position):
			continue
		var durata := _caso.randf_range(7.0, 12.0)
		_comincia_a_parlare(altro, durata, true)
		altro._comincia_a_parlare(self, durata, false)
		Rapporto.conta("nemici_parlano")
		return


func _comincia_a_parlare(altro: Nemico, durata: float, primo: bool) -> void:
	routine = "parla"
	compagno_routine = altro
	_durata_routine = durata
	_t_routine = 0.0
	_parla_pari = primo
	_turno_parola = -1
	velocity.x = 0.0
	verso = 1 if altro.global_position.x > global_position.x else -1   # si guardano in faccia


func _parla() -> bool:
	var altro := compagno_routine
	if not is_instance_valid(altro) or altro.routine != "parla" or altro.compagno_routine != self or _t_routine > _durata_routine:
		_fine_routine(_caso.randf_range(8.0, 12.0), true)
		return false
	velocity.x = 0.0
	verso = 1 if altro.global_position.x > global_position.x else -1
	var turno := int(_t_routine / TURNO_PAROLA)
	var nel_turno := fmod(_t_routine, TURNO_PAROLA)
	var parlo := (turno % 2 == 0) == _parla_pari
	if parlo and turno != _turno_parola:
		_turno_parola = turno
		_mostra_fumetto()
		if turno % 2 == 0 or _caso.randf() < 0.5:
			Suoni.suona("verso_voce", global_position, -16.0, 0.55 if tipo == "bestione" else 0.75)   # un borbottio
	var gesto: Array = GESTI.get(tipo, ["fermo", 0.0])
	if parlo and nel_turno > 0.3 and nel_turno < 1.0 and sprite.ha(String(gesto[0])):
		sprite.posa(String(gesto[0]), float(gesto[1]))   # un gesto mentre parla
	else:
		sprite.riproduci("fermo")
	return true


func _cerca_cibo() -> void:
	var meglio := Vector2.INF
	for n: Node in get_tree().get_nodes_in_group("ossa"):
		var o := n as Node2D
		if o == null or not o.is_visible_in_tree():
			continue
		var p := o.global_position
		if absf(p.y - global_position.y) > 14.0 or absf(p.x - global_position.x) > CIBO_DISTANZA:
			continue
		if absf(p.x - global_position.x) < absf(meglio.x - global_position.x) and _in_vista_libera(p):
			meglio = p
	if meglio != Vector2.INF:
		routine = "mangia"
		_cibo = meglio
		_t_routine = 0.0
		_durata_routine = _caso.randf_range(10.0, 16.0)
		_mangia_contato = false


func _mangia(delta: float) -> bool:
	if _t_routine > _durata_routine:
		_fine_routine(_caso.randf_range(8.0, 12.0), true)
		return false
	var dx := _cibo.x - global_position.x
	if absf(dx) > 16.0:   # si ferma accanto alle ossa, non sopra: le mani ci arrivano e le ossa restano in vista
		# Va alle ossa con le stesse regole della ronda: davanti un muro, un vuoto o un corpo = lascia perdere.
		verso = 1 if dx > 0.0 else -1
		if is_on_wall() or _vuoto_davanti() or _corpo_davanti() or _t_routine > 6.0:
			_fine_routine(6.0, false)
			return false
		velocity.x = verso * float(_dati["passo"])
		sprite.riproduci("cammina")
		return true
	velocity.x = 0.0
	if not _mangia_contato:
		_mangia_contato = true
		Rapporto.conta("nemici_mangiano")
	# Accucciato sulle ossa: la fine di "scava" (mani a terra) avanti e indietro, e qualche briciola che salta via.
	sprite.posa("scava", 0.6 + 0.4 * (0.5 + 0.5 * sin(_t_routine * 7.0)))
	if fmod(_t_routine, 0.45) < delta:
		Effetti.scoppio(get_parent(), global_position + Vector2(verso * 10.0, -6.0), COLORE_BRICIOLE, 3, 40.0, 0.4, 260.0, false,
				0.6, Vector2.UP, 70.0)
	return true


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


func _mostra_fumetto() -> void:
	if not is_instance_valid(_fumetto):
		_fumetto = Fumetto.new()
		add_child(_fumetto)
	_fumetto.position = Vector2(verso * 7.0, _altezza_stelle() - 6.0)
	(_fumetto as Fumetto).mostra()


class Fumetto extends Node2D:
	# Nuvoletta "…" sopra chi parla: senza luci (la penombra non la tocca), si legge anche al buio.
	const FONDO := Color(0.13, 0.12, 0.15, 0.88)
	const PUNTI := Color(0.86, 0.82, 0.74)
	var _tween: Tween

	func _init() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		z_index = 6
		modulate.a = 0.0

	func mostra() -> void:
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.15)
		_tween.tween_interval(1.1)
		_tween.tween_property(self, "modulate:a", 0.0, 0.35)

	func _draw() -> void:
		draw_circle(Vector2(-4, 0), 4.5, FONDO)
		draw_circle(Vector2(4, 0), 4.5, FONDO)
		draw_rect(Rect2(-4, -4.5, 8, 9), FONDO)
		draw_colored_polygon(PackedVector2Array([Vector2(-2, 4), Vector2(2, 4), Vector2(-4, 8)]), FONDO)
		for x: float in [-4.0, 0.0, 4.0]:
			draw_circle(Vector2(x, 0.5), 1.1, PUNTI)


func _scegli_tattica() -> void:
	var prima := tattica
	var lezione := _lezione()
	for i in 3:
		tattica = Memoria.scegli_tattica(tipo, lezione, _caso)
		if tattica != prima or _mancati < 2:
			break
	_mancati = 0
	_t_tattica = 0.0


func _insegui(g: Giocatore, delta: float, dx: float, dy: float, visto: bool) -> void:
	if tipo in TIRATORI:
		# Issue #19: un mago o un balestriere che finiva qui (svegliato dal sonno) inseguiva a piedi e non tirava più.
		_cambia(Stato.FERMO)
		return
	if _t_rotola > 0.0:
		_rotola()
		return
	if tattica == "":
		_scegli_tattica()
	if not visto:
		# Non ti vede: va a cercarti dove ti ha visto (o sentito) l'ultima volta, poi si arrende.
		_t_senza_vista += delta
		if not _ha_ricordo or _t_senza_vista > RICERCA_MASSIMA:
			_ha_ricordo = false
			_t_senza_vista = 0.0
			_cambia(Stato.PATTUGLIA)
			return
		var verso_ricordo := _ultimo_visto.x - global_position.x
		if absf(verso_ricordo) < 10.0:
			_ha_ricordo = false
		else:
			verso = 1 if verso_ricordo > 0.0 else -1
		_cammina(float(_dati["passo"]) * 1.3)
		return
	_t_senza_vista = 0.0
	if _t_balzo > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		return
	if absf(dx) > 4.0 and not _carica:
		var voluto := 1 if dx > 0.0 else -1
		if tipo == "bestione" and voluto != verso:
			# Pesante: ci mette un attimo a girarsi, e alle spalle lo si può colpire.
			_t_giro += delta
			if _t_giro >= GIRO_BESTIONE:
				verso = voluto
				_t_giro = 0.0
		else:
			verso = voluto
			_t_giro = 0.0
	var distanza := absf(dx)
	var portata := float(_dati["portata"])
	var stessa_quota := absf(dy) < 44.0
	# Accerchiare: se un compagno ti è già addosso da questa parte, si passa dall'altra.
	if stessa_quota and not _carica and _accerchia(g, dx):
		return

	if _t_prep_carica > 0.0:
		# Prima della carica raspa il terreno a testa bassa, scudo avanti (il suo segnale); poi parte.
		_t_prep_carica -= delta
		velocity.x = 0.0
		sprite.riproduci("raspa" if sprite.ha("raspa") else "fermo")
		if Engine.get_physics_frames() % 6 == 0:   # il piede dietro gratta il terreno: sbuffi a ogni grattata
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 4.0, -2.0), Color(0.72, 0.68, 0.62, 0.85), 7, 55.0, 0.45,
					120.0, false, 1.8, Vector2(-verso, -0.6), 35.0)   # dal piede che striscia, lanciata all'indietro
		if _t_prep_carica <= 0.0:
			_carica = true
			_colpo_dato = false
			_forma_colpo.position.x = 20.0 * verso
			_t_tattica = 0.0
		return
	# Carica del bestione: corre dritto finché non ti raggiunge, sbatte o passa il tempo.
	if _carica:
		_colpisci_a_contatto(g, 1, 260.0)
		velocity.x = verso * 165.0
		if sprite.ha("carica"):
			if sprite.animazione != "carica":
				sprite.riproduci("carica", true)   # di spalla, scudo avanti
			if Engine.get_physics_frames() % 5 == 0:
				Effetti.scoppio(get_parent(), global_position + Vector2(-verso * 10.0, -2.0), Color(0.66, 0.62, 0.58, 0.7), 4, 35.0, 0.35,
						100.0, false, 1.4, Vector2(-verso, -0.4), 30.0)
		else:
			sprite.riproduci("cammina", false, 2.2)
		if _t_tattica > 0.9 or is_on_wall() or _vuoto_davanti() or _colpo_dato or _corpo_davanti():
			_carica = false
			_t_pausa = 0.5        # dopo la carica resta scoperto un attimo
			_t_scoperto = 0.5
			_verifica_attacco()
		return

	# Difesa: se attacchi da vicino, a volte balza indietro (di più se ha imparato che attacchi per primo).
	# Issue #19: anche mentre si riprende dal suo colpo (prima solo a ricarica finita, e allora attaccava subito: non si
	# difendeva quasi mai e la rotolata non compariva).
	if (tipo == "scheletro" or riflesso == "schivata") and g.attacco_in_carica() and distanza < 46.0 + (24.0 if riflesso != "" else 0.0) \
			and is_on_floor() and _t_pausa <= 0.0:
		var p := 0.12 + 0.12 * potere + (0.3 if nemesi.get("lezione", "") == "arretra" else 0.0)
		if _caso.randf() < p:
			var scelta := "schivata"
			if ha_mossa("rotolata") and _spazio_dietro(g):
				scelta = MosseNemici.preferita(["schivata", "rotolata"], Memoria.tattiche.get(tipo, {}), _caso, tipo)
			if scelta == "rotolata":
				_inizia_rotolata()
			else:
				_schiva_indietro(150.0, -110.0, 0.3)
				_t_ricarica = 0.35
				Rapporto.conta("balzi_nemici")
			return

	if _t_pausa > 0.0:
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return
	if not stessa_quota and distanza < SOTTO_DI_TE:
		# Chi gioca è proprio sopra (o sotto): andare avanti e indietro sotto di lui non serve a niente
		# (con l'avvio morbido del passo diventava un dondolio sul posto). Si ferma e lo aspetta.
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return

	var pronto := _t_ricarica <= 0.0 and is_on_floor() and stessa_quota and _posto_per_attaccare()
	# Mossa firma (stoccata): da un passo e mezzo, quando ha funzionato più spesso; ci ripensa ogni 2,5 s.
	if pronto and ha_mossa("stoccata") and _t_firma <= 0.0:
		var allungo := float(MosseNemici.mossa(tipo, "stoccata").get("portata", 30.0))
		if distanza > portata + 4.0 and distanza < portata + allungo + 60.0:   # issue #19: finestra più larga (si vedeva di rado)
			_t_firma = float(MosseNemici.mossa(tipo, "stoccata").get("attesa", 2.5))
			# Issue #19 (gioco difficile come i Souls): la dose della 0.1.67 (0,2 + 0,35 e 4,5 s) è tolta.
			if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "stoccata", tipo):
				_inizia_attacco(false, false, false, "stoccata")
				return
	# Bestione: colpo di scudo a chi gli sta addosso; mazzata a terra (firma) quando sei a portata dell'onda.
	if pronto and ha_mossa("colpo_scudo") and distanza < portata - 6.0 and _t_scudo <= 0.0:
		_t_scudo = 1.5
		if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "colpo_scudo", tipo):
			_inizia_attacco(false, false, false, "colpo_scudo")
			return
	if pronto and ha_mossa("mazzata") and _t_firma <= 0.0:
		if distanza < float(MosseNemici.mossa(tipo, "mazzata").get("raggio", 150.0)) * 0.85:
			_t_firma = 3.0
			if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "mazzata", tipo):
				_inizia_attacco(false, false, false, "mazzata")
				return
	match tattica:
		"attesa":
			# Resta appena fuori portata e colpisce quando sei scoperto (o dopo un po').
			var voluta := portata + 16.0
			if _lontano(distanza, voluta + 8.0):
				_cammina(float(_dati["corsa"]))
			elif distanza < portata - 6.0:
				verso = -verso
				_cammina(float(_dati["passo"]))
				verso = -verso
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
			var scoperto: bool = _t_finestra > 0.0 or g.attacco_scoperto()
			if pronto and distanza <= portata + 20.0 and (scoperto or _t_tattica > 2.2):
				_inizia_attacco(distanza > portata - 2.0, false)
		"affondo":
			if _lontano(distanza, portata + 34.0):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(true, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		"finta":
			if _lontano(distanza, portata):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, true)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		"carica":
			# Bestione: da lontano carica, da vicino colpisce.
			if pronto and distanza > 80.0 and distanza < 220.0 and _t_tattica > 0.6:
				_t_prep_carica = float(MosseNemici.mossa(tipo, "carica").get("preparazione", 0.0))
				if _t_prep_carica > 0.0:
					Suoni.suona("ruggito", global_position, -6.0, 1.15)
					Rapporto.conta("preparazioni_carica")
				else:
					_carica = true
					_colpo_dato = false
					_forma_colpo.position.x = 20.0 * verso
				_t_tattica = 0.0
				Rapporto.conta("cariche_bestione")
			elif _lontano(distanza, portata):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		_:
			if _lontano(distanza, portata) or not stessa_quota:
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")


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


func _lontano(distanza: float, soglia: float) -> bool:
	# Isteresi: chi sta già avanzando verso chi gioca si ferma qualche pixel dentro la soglia, chi è fermo
	# parte solo oltre la soglia. Senza, al limite della soglia il nemico faceva passettini da un pixel
	# (parti, fermati, parti): con l'avvio morbido del passo sembrava camminare sul posto.
	return distanza > soglia - (ISTERESI_PASSO if _vx_passo * float(verso) > 1.0 else 0.0)


func _deforma(quanto: Vector2) -> void:
	# Schiaccia o allunga lo sprite (perno ai piedi) e lo rimette subito a posto: peso nei salti (0.1.35).
	sprite.scale = sprite.scala_base * (Vector2.ONE + quanto)
	sprite.create_tween().tween_property(sprite, "scale", sprite.scala_base, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _ammorbidisci_passo(delta: float) -> void:
	# Movimenti naturali (0.1.33): camminando si parte e ci si ferma in un attimo, non di colpo, e la camminata
	# segue la velocità vera (niente piedi che scivolano). Solo per il passo: colpi, spinte, balzi e affondi
	# restano secchi, come devono.
	if tipo in VOLANTI or not is_on_floor() or _t_salto_cassa > 0.0 \
			or stato not in [Stato.PATTUGLIA, Stato.INSEGUE, Stato.FERMO] or sprite.animazione not in ["cammina", "fermo"]:
		return
	var voluta := velocity.x
	velocity.x = move_toward(_vx_passo, voluta, (ACCELERAZIONE_PESANTE if tipo in ["bestione", "gigante"] else ACCELERAZIONE_PASSO) * delta)
	if sprite.animazione == "cammina" and absf(voluta) > 1.0:
		sprite.velocita *= clampf(absf(velocity.x) / absf(voluta), 0.35, 1.0)
	if tipo == "gigante" and sprite.animazione == "cammina":
		# Il peso del gigante (revisione 0.1.70): a ogni passo polvere ai piedi e la terra che trema per chi è vicino.
		var fase := sprite.fotogramma * 2 / maxi(1, (sprite._anim.get("frame", []) as Array).size())   # due passi per giro
		if fase != _passo_gigante:
			_passo_gigante = fase
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 8.0, -1.0), Color(0.42, 0.39, 0.36, 0.8), 5, 40.0, 0.4,
					200.0, false, 1.2, Vector2.UP, 70.0)
			var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
			if g != null and g.global_position.distance_to(global_position) < 220.0:
				g.scuoti(0.6)
	elif sprite.animazione == "fermo" and absf(velocity.x) > 8.0:
		# Sta ancora frenando: gli ultimi passi, sempre più lenti, invece di scivolare in posa da fermo.
		sprite.riproduci("cammina", false, clampf(absf(velocity.x) / float(_dati["passo"]), 0.35, 1.0))


var _verso_tratto := 0
var _x_tratto := 0.0


func _controlla_incastro(delta: float) -> void:
	# Ultima difesa contro il "camminare sul posto": se vuole camminare ma per 0,4 s non si sposta
	# (un angolo, una cassa, un corpo che le altre regole non vedono), smette: la ronda si gira,
	# chi insegue si ferma un attimo a guardare invece di pestare i piedi.
	# Si misura lo spostamento su tutta la finestra: contro una cassa il corpo trema avanti e indietro
	# (si sposta un po' a ogni fotogramma) ma in mezzo secondo non va da nessuna parte.
	# Ultima difesa per ogni stato (prove complete 0.1.58 e 0.1.60: saltatore in ronda spinto dal mago, scheletro in
	# "attesa" che arretrava contro chi gioca): cammina ma in 0,9 s (54 fotogrammi) non si è spostato di 6 px, anche
	# girandosi avanti e indietro. Le regole sotto guardano finestre più corte e si azzerano quando cambia verso.
	# Anche con la velocità quasi a zero (frenata dolce, attesa sotto chi gioca): se l'animazione è la camminata conta
	# (compilazione 110: scheletro che inseguiva fermo con le gambe in movimento per 1,75 s).
	var in_marcia := sprite.animazione == "cammina" and (absf(velocity.x) > 5.0 or is_on_floor())
	# 12 px di avanzamento vero (compilazioni 110 e 111): chi trema avanti e indietro di 6 px azzerava la finestra a ogni
	# oscillazione e camminava sul posto per 1,75 s.
	# Fuori marcia conta solo se dura (prova completa della 0.1.128): lo scheletro in "attesa" alternava a ogni
	# fotogramma arretrare e frenare (cammina, fermo, cammina...) e quel fotogramma da fermo azzerava la finestra.
	_f_fuori_marcia = 0 if in_marcia else _f_fuori_marcia + 1
	# Controllo da capo (prova completa 132b: 368 "incastri", quasi tutti ronde che si giravano a fine giro): una svolta
	# dopo un tratto vero di cammino (almeno 24 px) azzera la finestra; chi trema avanti e indietro a passettini no.
	var svolta := verso != _verso_tratto
	if svolta:
		if absf(global_position.x - _x_tratto) >= 24.0:
			_x_lungo = global_position.x
			_f_lungo = 0
		_verso_tratto = verso
		_x_tratto = global_position.x
	if _f_fuori_marcia > 20 or absf(global_position.x - _x_lungo) >= 12.0:
		_x_lungo = global_position.x
		_f_lungo = 0
	else:
		_f_lungo += 1
		if _f_lungo > 54:
			_f_lungo = 0
			Rapporto.conta("nemici_incastrati")
			_registra_incastro("lunga")
			_t_pausa = maxf(_t_pausa, 1.5 if stato == Stato.PATTUGLIA else 0.8)
			velocity.x = 0.0
			sprite.riproduci("fermo")
			return
	var vuole := absf(velocity.x) > 5.0 and sprite.animazione == "cammina" and is_on_floor()
	if not vuole or signf(velocity.x) != _segno_incastro:
		# Anche quando cambia direzione: una ronda che si gira contro un muro non è incastrata
		# (prima la finestra scavalcava la svolta e il bestione della sala faceva avanti e indietro sul posto).
		_t_incastrato = 0.0
		_segno_incastro = signf(velocity.x) if vuole else 0.0
		if not vuole:
			return
	if _t_incastrato == 0.0:
		_x_inizio_incastro = _x_prima
	_t_incastrato += delta
	if _t_incastrato < 0.4:
		return
	var fermo := absf(global_position.x - _x_inizio_incastro) < 3.0
	_t_incastrato = 0.0
	if not fermo:
		return
	Rapporto.conta("nemici_incastrati")
	_registra_incastro("breve")
	var adesso := Engine.get_physics_frames()   # tempo di gioco (nelle prove il gioco va più veloce dell'orologio)
	if stato == Stato.PATTUGLIA and adesso - _ultimo_incastro < 90:
		# Incastrato anche dall'altra parte (Odin 0.1.53, issue #12: saltatore in ronda sul posto 2 s fra due ostacoli
		# che le altre regole non vedono): si sta fermi un secondo invece di girarsi avanti e indietro.
		_t_pausa = maxf(_t_pausa, 1.0)
	elif stato == Stato.PATTUGLIA:
		verso = -verso
	else:
		_t_pausa = maxf(_t_pausa, 0.6)
		_ha_ricordo = false   # se cercava dove ti aveva visto, lì non ci arriva: smette di cercare
	_ultimo_incastro = adesso
	velocity.x = 0.0
	sprite.riproduci("fermo")


func _registra_incastro(regola: String) -> void:
	# Controllo da capo (Vincenzo, 01/12): 149-325 incastri per partita sul Pixel. Il rapporto dice chi, in che stato,
	# dove (riquadri di 160 px) e contro cosa, per correggere la causa e non solo fermarli.
	var cosa := "niente"
	if _corpo_davanti():
		cosa = "corpo"
	elif is_on_wall():
		var c := get_last_slide_collision()
		var altro := c.get_collider() if c != null else null
		var oggetto: bool = altro is CollisionObject2D and ((altro as CollisionObject2D).collision_layer & Effetti.S_OGGETTI) != 0
		cosa = "oggetto" if oggetto else "muro"
	elif is_on_floor() and not _pavimento_davanti():
		cosa = "bordo"
	var nome_stato: String = Stato.keys()[stato]
	Rapporto.conta("incastro|%s|%s|%s|%s|%d,%d" % [tipo, nome_stato, regola, cosa,
			int(floor(global_position.x / 160.0)) * 160, int(floor(global_position.y / 160.0)) * 160])


func _pavimento_davanti() -> bool:
	var spazio := get_world_2d().direct_space_state
	var da := global_position + Vector2(float(verso) * (mezza_larghezza() + 6.0), -4.0)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 24), Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	return not spazio.intersect_ray(q).is_empty()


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


func _attacca(g: Giocatore) -> void:
	if mossa == "frenesia":
		_frenesia(g)   # l'ululato, poi i balzi
		return
	var tempi := tempi_attacco()
	velocity.x = 0.0
	if tipo == "gigante" and mossa in ["colpo", "mazzata"]:
		# Pugno caricato dietro la spalla: contorno cremisi senza luci che pulsa (revisione 0.1.70: la tinta su tutto il corpo
		# si confondeva con la luce della torcia), poi torna com'era quando il colpo parte.
		var acceso := _t_stato < float(tempi[1]) - (0.0 if mossa == "colpo" else 0.08)
		if acceso != _contorno_rosso:
			_contorno_rosso = acceso
			if acceso:
				sprite.material = Effetti.materiale_contorno(Color(0.86, 0.1, 0.14), sprite.densita_px)
			else:
				_applica_contorno()
		sprite.self_modulate = Color.WHITE.lerp(Color(1.15, 0.9, 0.9), absf(sin(_t_stato * 14.0))) if acceso else Color.WHITE
		if mossa == "colpo" and _t_stato >= float(tempi[1]) and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 50.0, -44.0), Color(0.5, 0.46, 0.42, 0.85), 6, 60.0, 0.35,
					120.0, false, 2.0, Vector2(verso, -0.3), 40.0)
	elif tipo in ["granchio", "tentacolo", "testa_idra"]:
		# Chele alzate (o tentacolo e collo che si tirano indietro): si accendono di cremisi fino al colpo (il suo segnale), poi tornano scure.
		var carica_k := clampf(_t_stato / maxf(0.01, float(tempi[1])), 0.0, 1.0)
		var rosso := Color(1.3, 0.86, 0.86) if tipo == "testa_idra" else Color(1.45, 0.86, 0.9)
		sprite.self_modulate = Color.WHITE.lerp(rosso, carica_k) if _t_stato < float(tempi[1]) else Color.WHITE
		if tipo == "testa_idra":
			# L'idra non diventa un palo rosso: si accende la testa (bagliore cremisi dove sta la testa nel foglio).
			_bagliore_testa(carica_k if _t_stato < float(tempi[1]) else 0.0)
		if _t_stato >= float(tempi[1]) and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			# Le chele calano: polvere e schegge di pietra dove battono (l'impatto si vede anche se va a vuoto).
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 30.0, -2.0), Color(0.72, 0.68, 0.62, 0.85), 10, 70.0, 0.4,
					220.0, false, 1.6, Vector2.UP, 70.0)
	if _affondo and _t_stato < float(tempi[1]) and not (is_on_wall() or _vuoto_davanti()):
		velocity.x = verso * AFFONDO_VELOCITA  # passo in avanti mentre carica il colpo
	var dati_m := MosseNemici.mossa(tipo, mossa)
	# Mosse con preparazione ("carica" nella scheda): la posa ferma della lama alzata, poi il colpo vero.
	var carica := float(dati_m.get("carica", 0.0)) * (COMBO_VELOCE if _veloce else 1.0)
	var anim := _anim_attacco if _anim_attacco != "" else String(dati_m.get("animazione", "attacco"))   # 03 C-06: anche sulla parete
	if carica > 0.0 and _t_stato >= carica and sprite.animazione == anim and not sprite.in_corso and sprite.fotogramma == 0:
		sprite.riproduci(anim, true, 1.0 / COMBO_VELOCE if _veloce else 1.0)
	if mossa == "stoccata":
		_stoccata(dati_m, tempi)
	elif mossa == "mazzata":
		_mazzata(g, dati_m, tempi)
	if _finta and _t_stato >= FINTA_MOMENTO:
		# Finta: interrompe, aspetta che tu reagisca, poi colpisce davvero.
		_finta = false
		_cambia(Stato.INSEGUE)
		_t_pausa = 0.3
		_t_ricarica = 0.0
		_inizia_attacco_dopo_finta()
		return
	if not _colpo_dato and _t_stato >= float(tempi[1]) and _t_stato <= float(tempi[2]):
		for area in _colpo.get_overlapping_areas():
			if area.get_meta("bersaglio", null) == g and g != null:
				_colpo_dato = true
				var danno := int(dati_m.get("danno", 2 if tipo == "bestione" else 1)) + int(_dati.get("danno_extra", 0))   # capobanda
				var spinta := float(dati_m.get("spinta", 240.0 if tipo == "bestione" else 190.0))
				if g.subisci(danno, global_position, spinta, self):
					_danno_inflitto += danno
				else:
					_mancato = true
		if tipo == "bestione" and mossa != "colpo_scudo" and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			_scossa_ascia()
	if mossa == "artigliata":
		_secondo_artiglio_colpisce(g, dati_m)
	if _t_stato >= float(tempi[0]):
		_verifica_attacco()
		# Combinazione: se sei ancora a portata, un altro colpo subito.
		if _combo_rimasti > 0 and g != null and g.stato != Giocatore.Stato.MORTO:
			var dx := g.global_position.x - global_position.x
			if absf(dx) < float(_dati["portata"]) + 26.0 and absf(g.global_position.y - global_position.y) < 40.0:
				_combo_rimasti -= 1
				verso = 1 if dx > 0.0 else -1
				Rapporto.conta("combo_nemici")
				_inizia_attacco(false, false, true)
				return
		_combo_rimasti = 0
		_veloce = false
		_t_ricarica = maxf(0.25, (0.9 if tipo == "bestione" else 0.5) - 0.06 * potere - 0.02 * _forza)
		if mossa == "stoccata":
			_t_ricarica += 0.4   # la firma lascia scoperti: chi la schiva ha il tempo di rispondere
		if _furioso:
			_t_ricarica *= 0.6
		_cambia(Stato.INSEGUE)


func _scossa_ascia() -> void:
	Effetti.scoppio(get_parent(), global_position + Vector2(verso * 30.0, -2.0), Color(0.55, 0.52, 0.5, 0.7), 8, 60.0, 0.4, 200.0, false)
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(global_position) < 200.0:
		g.scuoti(3.0)


func _colpisci_a_contatto(g: Giocatore, danno: int, spinta: float) -> void:
	if g == null or _colpo_dato:
		return
	for area in _bersaglio_giocatore_vicino():
		if area.get_meta("bersaglio", null) == g:
			_colpo_dato = g.subisci(danno, global_position, spinta, self)
			if _colpo_dato:
				_danno_inflitto += danno
			return


func _bersaglio_giocatore_vicino() -> Array:
	_colpo.monitoring = true
	return _colpo.get_overlapping_areas()


func _inizia_attacco_dopo_finta() -> void:
	tattica = "finta_colpo"  # dopo la pausa colpisce senza altre finte
	await get_tree().create_timer(0.3, false).timeout
	if is_instance_valid(self) and stato == Stato.INSEGUE:
		_inizia_attacco(false, false)
		tattica = "finta"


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


func portata_pericolo() -> float:
	# Fin dove arriva il colpo in corso (il bot la legge per sapere quando difendersi): la stoccata allunga.
	var base := 92.0 if tipo == "bestione" else 72.0
	if stato == Stato.ATTACCO and mossa == "stoccata":
		base += 50.0
	elif stato == Stato.ATTACCO and mossa == "mazzata":
		base = float(MosseNemici.mossa(tipo, "mazzata").get("raggio", 150.0)) + 10.0
	return base


func rotola() -> bool:
	return _t_rotola > 0.0


func _correggi_esito(nome: String) -> void:
	# La mossa era stata contata come non riuscita all'inizio (parata alzata): è andata a segno.
	var conti: Dictionary = Memoria.tattiche.get(tipo, {})
	var c: Array = conti.get("mossa:" + nome, [0, 0])
	if int(c[1]) < int(c[0]):
		conti["mossa:" + nome] = [int(c[0]), int(c[1]) + 1]


func _schiva_indietro(velocita: float, salto: float, durata: float) -> void:
	velocity = Vector2(-verso * velocita, salto)
	_t_balzo = durata
	_schivata_in_corso = true
	if sprite.ha("schiva"):
		sprite.riproduci("schiva", true)


func _spazio_dietro(g: Giocatore) -> bool:
	# Dietro chi gioca c'è pavimento e niente muro, cassa o barile per tutta la strada: ci si può rotolare.
	var m := MosseNemici.mossa(tipo, "rotolata")
	var corsa := float(m.get("velocita", 190.0)) * float(m.get("durata", 0.4)) + mezza_larghezza() + 4.0
	if verso * (g.global_position.x - global_position.x) + 20.0 > corsa:
		return false   # chi gioca è troppo lontano: la rotolata finirebbe davanti a lui
	var spazio := get_world_2d().direct_space_state
	var arrivo := Vector2(global_position.x + verso * corsa, global_position.y)
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -16), arrivo + Vector2(verso * 10.0, -16),
			Effetti.S_MONDO | Effetti.S_OGGETTI)
	muro.exclude = [get_rid()]
	if not spazio.intersect_ray(muro).is_empty():
		return false
	var terra := PhysicsRayQueryParameters2D.create(arrivo + Vector2(0, -16), arrivo + Vector2(0, 24),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	return not spazio.intersect_ray(terra).is_empty()


func _inizia_rotolata() -> void:
	var m := MosseNemici.mossa(tipo, "rotolata")
	_t_rotola = float(m.get("durata", 0.4))
	_verso_rotola = verso
	_vita_rotola = vita
	_t_parata = 0.0
	sprite.riproduci("rotola", true)
	Rapporto.conta("mossa_rotolata")
	_rotola()


func _rotola() -> void:
	var m := MosseNemici.mossa(tipo, "rotolata")
	verso = _verso_rotola
	velocity.x = 0.0 if is_on_wall() or _vuoto_davanti() else _verso_rotola * float(m.get("velocita", 190.0))


func _fine_rotolata() -> void:
	if stato == Stato.MORTO:
		return
	Memoria.esito_tattica(tipo, "mossa:rotolata", vita == _vita_rotola)
	velocity.x = 0.0
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null:
		verso = 1 if g.global_position.x > global_position.x else -1   # si gira: è alle spalle di chi gioca
	_verso_mostrato = verso   # niente mezzo giro: si rialza già girato
	_t_ricarica = 0.0         # e colpisce subito


func _stella_stoccata(dove: Vector2, durata: float) -> void:
	# Il segnale della stoccata: una stella bianca sulla punta della lama, che si accende e si spegne durante la
	# preparazione. Senza luci (CanvasItemMaterial senza ombre): si legge anche al buio, come la scia di una lama.
	var stella := Polygon2D.new()
	var punti := PackedVector2Array()
	for k in 8:
		var r := 7.0 if k % 2 == 0 else 1.6
		punti.append(Vector2.from_angle(TAU * k / 8.0 + PI / 4.0 * float(k % 2 == 0)) * r)
	stella.polygon = punti
	stella.color = Color(1.0, 0.97, 0.9)
	stella.material = Catena.materiale()
	stella.position = dove
	stella.z_index = 3
	stella.scale = Vector2.ONE * 0.2
	add_child(stella)
	var tw := stella.create_tween()
	tw.tween_property(stella, "scale", Vector2.ONE * 1.2, durata * 0.45)
	tw.parallel().tween_property(stella, "rotation", PI / 4.0, durata * 0.9)
	tw.tween_property(stella, "scale", Vector2.ONE * 0.6, durata * 0.45)
	tw.parallel().tween_property(stella, "modulate:a", 0.0, durata * 0.45)
	tw.tween_callback(stella.queue_free)


const VELOCITA_ONDA := 480.0   # px/s del fronte dell'onda della mazzata: 150 px in 0,31 s, il tempo di saltare


func _crepa(dove: Vector2) -> void:
	# Lampo e crepa sul pavimento dove l'ascia tocca terra (senza luci: si vede anche al buio).
	var crepa := Rettangoli.new()
	crepa.material = Catena.materiale()
	crepa.z_index = 4
	crepa.position = dove
	for k in 5:
		crepa.aggiungi(Rect2(-18.0 + k * 8.0, -1.0 - float(k % 2), 6.0, 2.0), Color(0.95, 0.92, 0.85))
	get_parent().add_child(crepa)
	var tw := crepa.create_tween()
	tw.tween_property(crepa, "modulate:a", 0.0, 0.5)
	tw.tween_callback(crepa.queue_free)


func _mazzata(g: Giocatore, dati_m: Dictionary, tempi: Array) -> void:
	# Mossa firma del bestione: l'ascia alta dietro la testa con la stella (il segnale), poi giù a terra: un'onda corre
	# lungo il pavimento e colpisce chi ci sta sopra entro il raggio. Si evita saltando (o rotolando).
	var carica := float(dati_m.get("carica", 0.5))
	if _t_stato < carica:
		velocity.x = 0.0
		if not _segnale_dato:
			_segnale_dato = true
			_stella_stoccata(Vector2(-verso * 16.0, -float(TESTA.get(tipo, 50.0)) - 16.0) if tipo != "gigante" else Vector2(0.0, -104.0), carica)
			Suoni.suona("carica", global_position, -4.0, 0.75)
			Rapporto.conta("segnali_mazzata")
		return
	velocity.x = 0.0
	var raggio := float(dati_m.get("raggio", 150.0))
	if not _onda_data and _t_stato >= float(tempi[1]):
		_onda_data = true
		_crepa(global_position + Vector2(verso * 26.0, 0.0))
		if g != null and g.global_position.distance_to(global_position) < 260.0:
			g.scuoti(5.0)
		Rapporto.conta("onde_mazzata")
	if not _onda_data:
		return
	# L'onda corre a velocità costante dai due lati: colpisce quando il suo fronte arriva a chi è a terra.
	var fronte := (_t_stato - float(tempi[1])) * VELOCITA_ONDA
	if fronte <= raggio:
		for lato in [-1.0, 1.0]:
			# Polvere scura a filo del pavimento (revisione 0.1.70: quella color crema saliva al bacino e sembrava scintille).
			Effetti.scoppio(get_parent(), global_position + Vector2(lato * maxf(fronte, 14.0), -2.0), Color(0.5, 0.46, 0.42, 0.9), 9,
					60.0, 0.45, 260.0, false, 1.2, Vector2(lato * 0.5, -1.0), 30.0)
	if not _colpo_dato and g != null and g.is_on_floor() and fronte <= raggio + 16.0 \
			and absf(g.global_position.x - global_position.x) <= fronte and absf(g.global_position.x - global_position.x) > fronte - 40.0 \
			and absf(g.global_position.y - global_position.y) < 26.0:
		_colpo_dato = true
		if g.subisci(int(dati_m.get("danno", 2)), global_position, float(dati_m.get("spinta", 260.0)), self):
			_danno_inflitto += int(dati_m.get("danno", 2))
			Rapporto.conta("colpiti_dall_onda")
		else:
			_mancato = true


func _stoccata(dati_m: Dictionary, tempi: Array) -> void:
	# Mossa firma del Sepolto: lama tirata indietro e un lampo (il suo segnale), poi un affondo lungo.
	var carica := float(dati_m.get("carica", 0.38))
	if _t_stato < carica:
		velocity.x = 0.0
		if not _segnale_dato:   # dal primo fotogramma della preparazione
			_segnale_dato = true
			var punta := global_position + Vector2(verso * 14.0, -22.0)   # la mano che stringe la lama
			_stella_stoccata(Vector2(verso * 22.0, -30.0), carica)   # punta della lama, mano accanto alla testa
			Effetti.scoppio(get_parent(), punta, Color(1.0, 0.98, 0.94), 12, 55.0, 0.35, 0.0, true, 1.3)
			Suoni.suona("carica", global_position, -6.0, 1.5)
			if Dispositivo.profilo.get("luci_doppie", true):
				var lampo := Effetti.luce(Color(1.0, 0.97, 0.92), 30.0, 1.8, 12.0)
				lampo.position = punta - global_position
				add_child(lampo)
				var tw := lampo.create_tween()
				tw.tween_property(lampo, "energy", 0.0, 0.35)
				tw.tween_callback(lampo.queue_free)
			Rapporto.conta("segnali_stoccata")
		return
	if _t_stato < float(tempi[1]) + 0.05 and not (is_on_wall() or _vuoto_davanti() or _corpo_davanti()):
		velocity.x = verso * float(dati_m.get("affondo", 160.0))

# ------------------------------------------------------------------ saltatore

func _saltatore(g: Giocatore, delta: float, dx: float, dy: float, visto: bool) -> void:
	# Ti segue saltando; da vicino ti balza addosso.
	if tattica == "":
		_scegli_tattica()
	if not visto:
		_insegui(g, delta, dx, dy, visto)
		return
	if absf(dx) > 4.0:
		verso = 1 if dx > 0.0 else -1
	if not is_on_floor():
		sprite.riproduci("salto")
		return
	var distanza := absf(dx)
	var pronto := _t_ricarica <= 0.0
	# Sei più in alto e vicino: salta su (le piattaforme si attraversano dal basso).
	if dy < -40.0 and distanza < 150.0 and pronto:
		velocity = Vector2(verso * 90.0, -430.0)
		_t_ricarica = 0.6
		Rapporto.conta("salti_saltatore")
		return
	# Sei più in basso: agguato, ti piomba addosso dal bordo.
	if dy > 40.0 and distanza < 120.0 and tattica == "agguato" and pronto:
		_inizia_balzo(g, true)
		return
	# Mosse cresciute del ghoul (riga 10e): frenesia (firma), tana sotto terra, artigliata da vicino.
	if tipo == "saltatore" and _mosse_del_ghoul(g, dx, dy, distanza, pronto):
		return
	match tattica:
		"zig":
			if pronto and distanza < 150.0 and distanza > 40.0:
				if _t_tattica < 0.8:
					velocity = Vector2(-verso * 110.0, -200.0)   # saltello indietro, poi il balzo
					_t_tattica = 0.8
					_t_ricarica = 0.35
				else:
					_inizia_balzo(g, false)
			elif distanza <= 40.0:
				# Troppo vicino per il saltello: prima ti passava attraverso, coi corpi solidi restava
				# a camminarti contro all'infinito. Ora salta indietro per prendere la rincorsa, o morde.
				if pronto and absf(dy) < 60.0:
					velocity = Vector2(-verso * 140.0, -220.0)
					_t_tattica = 0.8
					_t_ricarica = 0.35
				else:
					velocity.x = 0.0
					sprite.riproduci("fermo")
			else:
				_cammina(float(_dati["corsa"]))
		_:
			if pronto and distanza < 140.0 and distanza > 30.0 and absf(dy) < 60.0:
				_inizia_balzo(g, false)
			elif distanza > 30.0:
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_balzo(g, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")


func _inizia_balzo(g: Giocatore, dall_alto: bool) -> void:
	_colpo_dato = false
	_in_balzo = true
	_affondo = false
	_finta = false
	var dx := g.global_position.x - global_position.x if g != null else verso * 80.0
	if absf(dx) > 2.0:
		verso = 1 if dx > 0.0 else -1   # si lancia guardando chi gioca (revisione 0.1.65: a volte volava girato)
		_verso_mostrato = verso
		sprite.flip_h = verso < 0
	var salto := -200.0 if dall_alto else (-250.0 if mossa == "frenesia" else -310.0)
	velocity = Vector2(clampf(dx * 2.0, -260.0, 260.0), salto)
	if tipo in SALTANO:
		# Il ghoul si accuccia prima di lanciarsi (revisione 0.1.65: partiva senza segnale): la spinta arriva dopo. Anche
		# il mimic (revisione 62, scelta 5: "difficile ma giusto", il suo morso da 2 si vede arrivare).
		_spinta_balzo = velocity
		velocity = Vector2.ZERO
	_forma_colpo.position.x = 12.0 * verso
	_cambia(Stato.ATTACCO)
	sprite.riproduci("balzo", true)
	if tipo in SALTANO:
		_deforma(Vector2(0.16, -0.14))   # accucciato: lo slancio arriva con la spinta (in _balzo)
	else:
		_deforma(Vector2(-0.12, 0.14))   # slancio: un attimo allungato verso l'alto
	Rapporto.conta("balzi_saltatore")


func _balzo(g: Giocatore) -> void:
	if tipo in SALTANO and _spinta_balzo != Vector2.ZERO:
		velocity.x = 0.0
		if _t_stato < CARICA_BALZO:
			return   # accucciato: sta per lanciarsi
		velocity = _spinta_balzo
		_spinta_balzo = Vector2.ZERO
		_deforma(Vector2(-0.12, 0.14))
	if _t_stato > 0.08 + (CARICA_BALZO if tipo in SALTANO else 0.0):
		var danno := 2 if tipo == "mimic" else 1
		if mossa == "frenesia" and _salti_frenesia <= 1:
			danno = int(MosseNemici.mossa(tipo, "frenesia").get("danno_ultimo", 2))   # l'ultimo balzo della frenesia morde forte
		_colpisci_a_contatto(g, danno, 200.0 if tipo == "mimic" else 170.0)
	if is_on_floor() and _t_stato > 0.12 + (CARICA_BALZO if tipo in SALTANO else 0.0):
		velocity.x = move_toward(velocity.x, 0.0, 30.0)
		if tipo == "saltatore":
			_scosta_da_chi_gioca(g)   # a terra non scivola dentro chi gioca
	if _t_stato >= BALZO_DURATA and (is_on_floor() or in_acqua):   # 03 C-04: in acqua non tocca mai terra
		_in_balzo = false
		_verifica_attacco()
		_scosta_da_chi_gioca(g)
		if mossa == "frenesia" and _salti_frenesia > 1 and g != null and g.stato != Giocatore.Stato.MORTO:
			_salti_frenesia -= 1   # frenesia: subito un altro balzo
			verso = 1 if g.global_position.x > global_position.x else -1
			_deforma(Vector2(0.1, -0.1))
			_inizia_balzo(g, false)
			return
		_scosta_da_chi_gioca(g)   # atterrando non resta dentro chi gioca
		if mossa == "frenesia":
			mossa = "colpo"
			_salti_frenesia = 0
			_t_pausa = 0.6   # dopo la frenesia resta scoperto più a lungo
		_t_ricarica = maxf(0.3, 0.8 - 0.08 * potere) + (0.4 if tipo == "mimic" else 0.0)
		_t_pausa = 0.7 if tipo == "mimic" else 0.35   # atterrato: scoperto (il mimic pesa: ci mette di più)
		_cambia(Stato.INSEGUE)


# ------------------------------------------------------------------ pipistrello

func _pipistrello(g: Giocatore, delta: float, dx: float, dy: float, allerta: bool) -> void:
	if stato == Stato.DORME:
		velocity = Vector2.ZERO
		if g != null and ((absf(dx) < 110.0 and absf(dy) < 220.0 and _vede(g)) or (allerta and absf(dx) < 160.0)):
			stato = Stato.INSEGUE
			_fase_volo = "giro"
			_bersaglio.set_deferred("monitorable", true)
			_ombra.visible = true
			sprite.riproduci("vola")
			velocity = Vector2(0, 60)
			Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})
		return
	_t_senza_vista = 0.0 if allerta else _t_senza_vista + delta
	if g == null or (_t_senza_vista > 3.0 and _fase_volo == "giro"):
		# Non ti vede da un po': torna a girare attorno a dove dormiva.
		sprite.riproduci("vola")
		_vola_verso(_casa + Vector2(sin(_t_tattica * 1.3) * 40.0, cos(_t_tattica * 2.1) * 12.0), 60.0, delta)
		return
	stato = Stato.INSEGUE
	if tattica == "":
		_scegli_tattica()
	var corpo := g.global_position + Vector2(0, -22)
	match _fase_volo:
		"scende":
			sprite.riproduci("picchiata")
			velocity = velocity.move_toward((_meta_volo - global_position).normalized() * float(_dati["corsa"]), 900.0 * delta)
			_colpisci_a_contatto(g, 1, 120.0)
			if _t_stato > 0.9 or global_position.distance_to(_meta_volo) < 8.0 or _colpo_dato or is_on_floor() or is_on_wall():
				_fase_volo = "risale"
				_cambia(Stato.INSEGUE)
				_verifica_attacco()
		"risale":
			sprite.riproduci("vola")
			var su := Vector2(global_position.x - verso * 40.0, corpo.y - 80.0)
			_vola_verso(su, 110.0, delta)
			if global_position.y < corpo.y - 70.0 or _t_stato > 1.2:
				_fase_volo = "giro"
				_t_ricarica = maxf(0.6, 1.4 - 0.15 * potere)
				_cambia(Stato.INSEGUE)
		_:
			sprite.riproduci("vola")
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			# Si tiene sopra di te, un po' di lato; con "aggira" va dalla parte dove non guardi.
			var lato := -g.verso if tattica == "aggira" else (-1 if dx > 0.0 else 1)
			var posto := corpo + Vector2(lato * 46.0, -74.0 + sin(_t_tattica * 3.0) * 6.0)
			_vola_verso(posto, 95.0 * (1.0 + 0.1 * potere), delta)
			# Se il posto è irraggiungibile (sotto un soffitto) non resta a girare per sempre: scende lo stesso.
			if global_position.distance_to(posto) >= 40.0:
				_t_bloccato += delta
			else:
				_t_bloccato = 0.0
			var pronto := _t_ricarica <= 0.0 and (global_position.distance_to(posto) < 40.0 or _t_bloccato > 1.2)
			var scoperto := _t_finestra > 0.0 or g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.TIRO, Giocatore.Stato.USA, Giocatore.Stato.CARICA]
			if pronto and (tattica != "attesa" or scoperto or _t_tattica > 3.0):
				_fase_volo = "scende"
				_colpo_dato = false
				_meta_volo = corpo + Vector2(g.velocity.x * 0.25, 4.0)
				_t_bloccato = 0.0
				_cambia(Stato.INSEGUE)
				Rapporto.conta("picchiate_pipistrello")


func _vola_verso(dove: Vector2, velocita_voluta: float, delta: float) -> void:
	var d := dove - global_position
	var voluta := d.normalized() * minf(velocita_voluta, d.length() * 4.0)
	velocity = velocity.move_toward(voluta, 500.0 * delta)


# ------------------------------------------------------------------ tiratori (mago, arciere)

func _tiratore(g: Giocatore, dx: float, dy: float, visto: bool, delta: float) -> void:
	velocity.x = 0.0
	sprite.riproduci("fermo")
	if not visto or g == null:
		_t_senza_vista += delta
		if _t_senza_vista > 2.0:
			_t_senza_vista = 0.0
			_cambia(Stato.PATTUGLIA)
		return
	_t_senza_vista = 0.0
	if absf(dx) > 4.0:
		verso = 1 if dx > 0.0 else -1
	# Tiene le distanze: se ti avvicini troppo sulla sua quota, arretra (il mago cresciuto sparisce e riappare lontano).
	if absf(dx) < (90.0 if tipo == "arciere" else 70.0) and absf(dy) < 30.0:
		if tipo == "mago" and ha_mossa("passo_ombra") and _t_passo_ombra <= 0.0 and _inizia_passo_ombra(g):
			return
		if tipo == "arciere" and ha_mossa("salto_indietro") and _t_salto_tiro <= 0.0 and _inizia_salto_tiro(g):
			return
		verso = -verso
		_cammina(float(_dati["passo"]) * 1.4)
		verso = -verso
	if tipo == "arciere" and _dietro_al_compagno(g, dx):
		return   # si sposta dietro a chi tiene chi gioca a distanza (riga 25)
	if tipo == "mago" and _t_ricarica <= 0.0 and _t_cura <= 0.0 and _inizia_cura():
		return
	if _t_ricarica <= 0.0:
		if tattica == "" or _caso.randf() < 0.35:
			_scegli_tattica()
		_lanciato = false
		_secondo = false
		mossa = "raffica" if tattica == "raffica" else "sfera"
		if tipo == "mago":
			mossa = _mossa_del_mago(g, dx, dy)
		elif tipo == "arciere":
			mossa = _mossa_dell_arciere(g, dx, dy)
		_cambia(Stato.LANCIA)
		sprite.riproduci(String(MosseNemici.mossa(tipo, mossa).get("animazione", "lancia")), true)
		if mossa == "colonna":
			_inizia_colonna(g)
		elif mossa == "mira":
			_inizia_mira(g)


func _lancia(g: Giocatore) -> void:
	if tipo == "arciere" and mossa == "salto_indietro":
		_salto_tiro(g)   # in volo all'indietro: la velocità resta
		return
	velocity.x = 0.0
	if tipo == "arciere" and mossa == "chiodi":
		_getta_chiodi(g)
		return
	if tipo == "arciere" and mossa == "mira":
		_mira(g)
		return
	if tipo == "mago" and mossa == "colonna":
		_colonna(g)
		return
	if tipo == "mago" and mossa == "cura":
		_cura()
		return
	var momento := LANCIO_MOMENTO
	var durata := LANCIO_DURATA
	if tipo == "mago" and mossa == "sfera_cercante":
		var tempi_m := MosseNemici.tempi(tipo, mossa)
		durata = float(tempi_m[0])
		momento = float(tempi_m[1])
	if tipo == "mago" and not _luce_data:
		# Il segnale dei tiri: la luce cresce dove partirà il colpo (sulla mano; per la sfera che insegue sulla punta
		# del bastone, che resta ferma in avanti mentre la luce si raccoglie).
		_luce_data = true
		var ferma := float(MosseNemici.mossa(tipo, mossa).get("punta_ferma", 0.0))
		_raccogli_luce(PUNTA_RICHIAMO if mossa == "sfera_cercante" else MANO_LANCIO, momento - ferma, ferma)
	if not _lanciato and _t_stato >= momento:
		_lanciato = true
		if mossa == "sfera_cercante":
			_lancia_cercante(g)
		else:
			_tira(g)
	if tipo == "arciere" and tattica == "doppio" and _lanciato and not _secondo and _t_stato >= LANCIO_MOMENTO + 0.22:
		_secondo = true
		_tira(g)
	if _t_stato >= durata:
		var ricarica := RICARICA_MAGO * (1.0 - 0.06 * potere) * (1.0 - 0.03 * _forza)
		if tipo == "mago" and tattica == "raffica":
			ricarica += 0.8
		elif tipo == "arciere":
			ricarica = 2.6 * (1.0 - 0.06 * potere) * (1.0 - 0.03 * _forza) + (0.7 if tattica == "doppio" else 0.0)
		_t_ricarica = ricarica * (0.6 if _furioso else 1.0)
		_cambia(Stato.FERMO)


func _tira(g: Giocatore, etichetta: String = "") -> void:
	var da := global_position + Vector2(verso * 16.0, -30.0 if tipo == "arciere" else -34.0)
	var velocita := (VELOCITA_DARDO if tipo == "arciere" else VELOCITA_SFERA) * (1.0 + 0.05 * potere)
	var mira := da + Vector2(verso * 100.0, 0.0)
	if g != null:
		mira = g.global_position + Vector2(0.0, -22.0)
		if tattica == "anticipo":
			# Mira dove andrai, non dove sei.
			var tempo := da.distance_to(mira) / velocita
			mira += Vector2(g.velocity.x, clampf(g.velocity.y, -200.0, 200.0)) * tempo * 0.85
	var direzione := (mira - da).normalized()
	var arco := Proiettile.gravita_di("freccia") if tipo == "arciere" else 0.0
	var angoli := [0.0]
	if tipo == "mago" and tattica == "raffica":
		angoli = [-0.2, 0.0, 0.2]
	for a: float in angoli:
		var colpo := Proiettile.new()
		colpo.tipo = "freccia" if tipo == "arciere" else "sfera"
		colpo.position = da
		colpo.velocita = direzione.rotated(a) * velocita
		if arco > 0.0:
			colpo.velocita = Proiettile.lancio(da, mira, velocita, arco)   # la freccia cade: si mira più in alto
		colpo.autore = self
		colpo.tattica = etichetta if etichetta != "" else tattica
		get_parent().add_child(colpo)
	Suoni.suona("dardo" if tipo == "arciere" else "sfera_nemica", da, -3.0, 0.85 if tipo == "arciere" else 1.0)
	if tipo == "arciere":
		Suoni.suona("dardo_nemico", da)  # solo didascalia (nessun file con questo nome)
	Rapporto.conta("dardi_nemici" if tipo == "arciere" else "magie_lanciate")


func esito_sfera(tattica_sfera: String, colpito: bool) -> void:
	if tattica_sfera.begins_with("mossa:"):
		Memoria.esito_tattica(tipo, tattica_sfera, colpito)   # mosse cresciute (salto indietro, chiodi, tiro mirato)
		return
	if tattica_sfera == "cercante":
		Memoria.esito_tattica(tipo, "mossa:sfera_cercante", colpito)
		return
	Memoria.esito_tattica(tipo, tattica_sfera, colpito)
	if tipo == "mago":
		Memoria.esito_tattica(tipo, "mossa:" + ("raffica" if tattica_sfera == "raffica" else "sfera"), colpito)
	elif tipo == "arciere":
		Memoria.esito_tattica(tipo, "mossa:" + ("doppio" if tattica_sfera == "doppio" else "dardo"), colpito)


# ------------------------------------------------------------------ mosse del mago (ROADMAP riga 10c, issue #16)
# Eremita: sfere e raffica di base; crescendo il passo d'ombra (sparisce quando gli vai addosso e riappare lontano),
# la sfera che insegue (lenta, si spezza con un colpo) e la colonna di luce (firma: un segno a terra sotto chi gioca,
# che lo segue per un attimo e poi si ferma; poco dopo la colonna esce da terra).

const OMBRA_SPARISCE := 0.36   # secondi per svanire (si accuccia, poi sbiadisce: il segnale)
const OMBRA_ASSENTE := 0.3     # secondi senza corpo
const OMBRA_RIAPPARE := 0.3    # secondi per tornare (accucciato che si rialza); poi aspetta un attimo prima di tirare
const SIGILLO := Color(0.66, 0.76, 0.86)   # azzurro spento della colonna e del suo sigillo (non l'accento)
const COLONNA_LARGA := 40.0   # poco più del corpo di chi gioca: la zona che fa male si legge
const COLONNA_ALTA := 150.0


func in_ombra() -> bool:
	return _t_ombra > 0.0


func _mossa_del_mago(g: Giocatore, dx: float, dy: float) -> String:
	# Le sfere di base restano la scelta più comune; fra le mosse grandi sceglie quella che ha funzionato di più
	# (a volte una a caso, per imparare).
	var base := "raffica" if tattica == "raffica" else "sfera"
	var candidate: Array = [base]
	if ha_mossa("colonna") and _t_firma <= 0.0 and g != null and g.is_on_floor() and absf(dx) < 260.0 and absf(dy) < 120.0:
		candidate.append("colonna")
	if ha_mossa("sfera_cercante") and not is_instance_valid(_cercante) and _t_vivo >= _cercante_pronta:
		candidate.append("sfera_cercante")
	if candidate.size() == 1 or _caso.randf() < 0.4:
		return base   # issue #19: niente più dose (la 0.1.67 la abbassava al 45%)
	if candidate.has("colonna") and _caso.randf() < 0.5:
		return "colonna"   # la firma, quando c'è l'occasione (prima vinceva sempre la sfera che insegue: colonna usata 1 volta su 15)
	return MosseNemici.preferita(candidate, Memoria.tattiche.get(tipo, {}), _caso, tipo)


func _pavimento_sotto(punto: Vector2) -> Vector2:
	var domanda := PhysicsRayQueryParameters2D.create(punto + Vector2(0.0, -30.0), punto + Vector2(0.0, 60.0),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	var esito := get_world_2d().direct_space_state.intersect_ray(domanda)
	return Vector2.INF if esito.is_empty() else (esito["position"] as Vector2)


func _nella_pietra(punto: Vector2) -> bool:
	var domanda := PhysicsPointQueryParameters2D.new()
	domanda.position = punto
	domanda.collision_mask = Effetti.S_MONDO
	return not get_world_2d().direct_space_state.intersect_point(domanda, 1).is_empty()


func _posto_per_ombra(g: Giocatore) -> Vector2:
	# Dove riapparire: sullo stesso piano, lontano da chi gioca (prima dalla sua parte, poi alle sue spalle), in vista,
	# fuori dalla pietra e dalle trappole.
	var via := signf(global_position.x - g.global_position.x)
	if via == 0.0:
		via = float(-verso)
	var spazio := get_world_2d().direct_space_state
	for lato: float in [via, -via]:
		for distanza: float in [160.0, 130.0, 100.0]:
			var p := _pavimento_sotto(Vector2(g.global_position.x + lato * distanza, global_position.y))
			if p == Vector2.INF or absf(p.y - global_position.y) > 40.0:
				continue
			if _nella_pietra(p + Vector2(0.0, -20.0)) or _nella_pietra(p + Vector2(0.0, -40.0)):
				continue
			var vista := PhysicsRayQueryParameters2D.create(g.global_position + Vector2(0.0, -22.0), p + Vector2(0.0, -22.0), Effetti.S_MONDO)
			if not spazio.intersect_ray(vista).is_empty():
				continue
			var in_trappola := false
			for t: Node in get_tree().get_nodes_in_group("trappole"):
				if t.has_method("zona") and (t.zona() as Rect2).grow(12.0).has_point(p + Vector2(0.0, -4.0)):
					in_trappola = true
					break
			if not in_trappola:
				return p
	return Vector2.INF


func _fumo(dove: Vector2) -> void:
	# Fumo d'ombra: chiazze scure viola-nere di grandezze diverse che si gonfiano, qualche bordo più chiaro.
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -22.0), Color(0.14, 0.11, 0.18, 0.92), 16, 40.0, 0.6, -25.0, false, 2.6)
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -16.0), Color(0.24, 0.2, 0.3, 0.85), 16, 55.0, 0.5, -35.0, false, 1.7)
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -20.0), Color(0.5, 0.48, 0.58, 0.7), 8, 70.0, 0.35, -20.0, false, 1.0)


func _inizia_passo_ombra(g: Giocatore) -> bool:
	var meta := _posto_per_ombra(g)
	if meta == Vector2.INF:
		_t_passo_ombra = 1.0   # nessun posto buono: per ora arretra a piedi
		return false
	var dati_m := MosseNemici.mossa(tipo, "passo_ombra")
	_t_passo_ombra = float(dati_m.get("attesa", 4.0))
	_ombra_meta = meta
	_t_ombra = 0.0001
	_ombra_sparito = false
	velocity.x = 0.0
	sprite.riproduci(String(dati_m.get("animazione", "svanisce")), true)
	_fumo(global_position)
	Suoni.suona("sfera_nemica", global_position, -6.0, 0.5)
	Suoni.suona("ombra", global_position)   # solo didascalia
	Rapporto.conta("mossa_passo_ombra")
	return true


func _passo_ombra(delta: float) -> void:
	if not _ombra_sparito and stato in [Stato.COLPITO, Stato.MORTO]:
		_t_ombra = 0.0   # colpito mentre svaniva: resta dov'è
		sprite.modulate.a = 1.0
		return
	_t_ombra += delta
	velocity.x = 0.0
	if not _ombra_sparito:
		sprite.modulate.a = clampf(1.0 - (_t_ombra - OMBRA_SPARISCE * 0.4) / (OMBRA_SPARISCE * 0.6), 0.0, 1.0)
		if _t_ombra >= OMBRA_SPARISCE:
			_ombra_sparito = true
			sprite.visible = false
			_ombra.visible = false
			_bersaglio.set_deferred("monitorable", false)
			Effetti.scoppio(get_parent(), _ombra_meta + Vector2(0.0, -14.0), Color(0.18, 0.14, 0.22, 0.7), 8, 18.0, OMBRA_ASSENTE + 0.2,
					-15.0, false, 1.6)   # un fumo debole dove riapparirà: si capisce dove guardare
			global_position = _ombra_meta
			velocity = Vector2.ZERO
		return
	if _t_ombra < OMBRA_SPARISCE + OMBRA_ASSENTE:
		return
	if not sprite.visible:
		sprite.visible = true
		_ombra.visible = true
		_bersaglio.set_deferred("monitorable", true)
		_fumo(global_position)
		var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
		if g != null:
			verso = 1 if g.global_position.x > global_position.x else -1
			_verso_mostrato = verso
			sprite.flip_h = verso < 0
	var t := _t_ombra - OMBRA_SPARISCE - OMBRA_ASSENTE
	sprite.modulate.a = clampf(t / (OMBRA_RIAPPARE * 0.5), 0.0, 1.0)
	sprite.posa("svanisce", clampf(1.0 - t / OMBRA_RIAPPARE, 0.0, 1.0))   # riappare accucciato e si rialza
	if t >= OMBRA_RIAPPARE:
		sprite.riproduci("fermo", true)
		_t_ombra = 0.0
		_ombra_sparito = false
		sprite.modulate.a = 1.0
		_t_ricarica = maxf(_t_ricarica, 0.45)   # appena riapparso non tira subito: si ha il tempo di girarsi
		_cambia(Stato.FERMO)


# Punte misurate sui fogli (pixel rossi della punta del bastone rispetto ai piedi, verso 1).
const PUNTA_RICHIAMO := Vector2(30.0, -46.0)   # bastone spinto avanti nel richiamo
const PUNTA_EVOCA := Vector2(12.0, -48.0)      # bastone alzato nell'evoca
const MANO_LANCIO := Vector2(16.0, -34.0)      # mano che lancia la sfera


func _raccogli_luce(dove: Vector2, durata: float, ritardo: float = 0.0) -> void:
	# Il segnale dei tiri del mago: una luce che cresce dove partirà il colpo, con granelli che ci convergono.
	var punto := Vector2(dove.x * verso, dove.y)
	var luce := Polygon2D.new()
	luce.polygon = Proiettile.cerchio(6.0)
	luce.color = Proiettile.COLORE.lerp(Color.WHITE, 0.5)
	luce.material = Effetti.materiale_luminoso()
	luce.light_mask = 0
	luce.position = punto
	luce.z_index = 3
	luce.scale = Vector2.ONE * 0.3
	luce.visible = ritardo <= 0.0
	add_child(luce)
	var tw := luce.create_tween()
	if ritardo > 0.0:
		tw.tween_interval(ritardo)
		tw.tween_callback(func() -> void: luce.visible = true)
	tw.tween_property(luce, "scale", Vector2.ONE, durata * 0.9)
	tw.tween_property(luce, "modulate:a", 0.0, durata * 0.1 + 0.05)
	tw.tween_callback(luce.queue_free)
	var granelli := CPUParticles2D.new()
	granelli.amount = Effetti.quantita(10)
	granelli.lifetime = 0.3
	granelli.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	granelli.emission_sphere_radius = 16.0
	granelli.radial_accel_min = -220.0
	granelli.radial_accel_max = -160.0
	granelli.gravity = Vector2.ZERO
	granelli.color = Proiettile.COLORE.lerp(Color.WHITE, 0.3)
	granelli.color_ramp = Effetti.sfumatura()
	granelli.material = Effetti.materiale_luminoso()
	granelli.light_mask = 0
	granelli.position = punto
	add_child(granelli)
	granelli.emitting = ritardo <= 0.0
	var fine := granelli.create_tween()
	if ritardo > 0.0:
		fine.tween_interval(ritardo)
		fine.tween_callback(func() -> void: granelli.emitting = true)
	fine.tween_interval(durata * 0.8)
	fine.tween_callback(func() -> void: granelli.emitting = false)
	fine.tween_interval(0.35)
	fine.tween_callback(granelli.queue_free)


func _lancia_cercante(g: Giocatore) -> void:
	var dati_m := MosseNemici.mossa(tipo, "sfera_cercante")
	var da := global_position + Vector2(PUNTA_RICHIAMO.x * verso, PUNTA_RICHIAMO.y)   # dalla punta del bastone, lontano dalla testa
	var mira := da + Vector2(verso * 100.0, 0.0) if g == null else g.global_position + Vector2(0.0, -22.0)
	var colpo := Proiettile.new()
	colpo.tipo = "sfera"
	colpo.position = da
	colpo.velocita = (mira - da).normalized() * float(dati_m.get("velocita", 95.0))
	colpo.cerca = g
	colpo.virata = float(dati_m.get("virata", 2.2))
	colpo.durata = float(dati_m.get("durata", 4.0))
	colpo.danno = int(dati_m.get("danno", 1))
	colpo.autore = self
	_cercante_pronta = _t_vivo + float(dati_m.get("attesa", 0.0)) + float(dati_m.get("durata", 3.2))
	colpo.tattica = "cercante"
	get_parent().add_child(colpo)
	_cercante = colpo
	Suoni.suona("sfera_nemica", da, -2.0, 0.7)
	Rapporto.conta("mossa_sfera_cercante")


func _inizia_colonna(g: Giocatore) -> void:
	_colpo_dato = false
	_segnale_dato = false
	colonna_fissata = false
	colonna_punto = _pavimento_sotto(g.global_position) if g != null else Vector2.INF
	if colonna_punto == Vector2.INF:
		colonna_punto = g.global_position if g != null else global_position
	_togli_segno()
	# Il sigillo: un'ellisse spessa con il fondo che pulsa; la metà davanti si disegna sopra i piedi di chi gioca.
	_segno = Node2D.new()
	_segno.z_index = 4
	_segno.material = Catena.materiale()
	_segno.position = colonna_punto
	var fondo := Polygon2D.new()
	var ellisse := PackedVector2Array()
	for a in 20:
		ellisse.append((Vector2(cos(TAU * a / 20.0) * 21.0, sin(TAU * a / 20.0) * 6.0 - 1.0) * 2.0).round() * 0.5)
	fondo.polygon = ellisse
	fondo.color = Color(SIGILLO, 0.28)
	fondo.use_parent_material = true
	fondo.name = "Fondo"
	_segno.add_child(fondo)
	var davanti := Node2D.new()
	davanti.z_as_relative = false
	davanti.z_index = Giocatore.Z_NORMALE + 2
	davanti.use_parent_material = true
	davanti.name = "Davanti"
	_segno.add_child(davanti)
	for meta in 2:   # 0 = metà dietro (sotto i piedi), 1 = metà davanti (sopra i piedi)
		for k in 2:   # bordo esterno spesso e anello interno sottile
			var arco := Line2D.new()
			arco.width = 2.0 - k * 1.0
			arco.default_color = SIGILLO.lerp(Color.WHITE, 0.15 + k * 0.25)
			arco.use_parent_material = true
			var r := Vector2(21.0, 6.0) - Vector2(8.0, 2.4) * k
			for a in 11:
				var ang := PI + PI * a / 10.0 if meta == 0 else PI * a / 10.0
				arco.add_point(Vector2(cos(ang) * r.x, sin(ang) * r.y - 1.0))
			(davanti if meta == 1 else _segno).add_child(arco)
	for k in 4:   # quattro tacche, come rune
		var tacca := Polygon2D.new()
		var x := (-1.0 if k < 2 else 1.0) * (9.0 + 8.0 * (k % 2))
		tacca.polygon = PackedVector2Array([Vector2(x - 1.5, 0.0), Vector2(x, -5.0), Vector2(x + 1.5, 0.0)])
		tacca.color = SIGILLO.lerp(Color.WHITE, 0.4)
		tacca.use_parent_material = true
		davanti.add_child(tacca)
	_segno.modulate.a = 0.7
	_raccogli_luce(PUNTA_EVOCA, float(MosseNemici.tempi(tipo, "colonna")[1]) - 0.3, 0.3)   # la punta del bastone alzato si carica
	get_parent().add_child(_segno)
	Suoni.suona("carica", global_position, -4.0, 0.6)
	Suoni.suona("colonna", colonna_punto)   # solo didascalia
	Rapporto.conta("mossa_colonna")


func _togli_segno() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = null


func _colonna(g: Giocatore) -> void:
	# Mossa firma del mago: il bastone alzato, il segno segue chi gioca per un attimo, poi si ferma e si accende;
	# la colonna esce da terra e colpisce chi è ancora sopra il segno.
	var dati_m := MosseNemici.mossa(tipo, "colonna")
	var tempi := MosseNemici.tempi(tipo, "colonna")
	var segue := float(dati_m.get("segue", 0.45))
	if not colonna_fissata:
		if _t_stato < segue and g != null:
			var sotto := _pavimento_sotto(g.global_position)
			if sotto != Vector2.INF and absf(sotto.y - colonna_punto.y) < 50.0:
				colonna_punto = colonna_punto.move_toward(sotto, 160.0 * get_physics_process_delta_time())
			if is_instance_valid(_segno):
				_segno.position = colonna_punto
				_segno.modulate.a = 0.6 + 0.2 * sin(_t_stato * 24.0)
				(_segno.get_node("Fondo") as Polygon2D).color.a = 0.2 + 0.12 * sin(_t_stato * 24.0)
		else:
			colonna_fissata = true
			if is_instance_valid(_segno):
				# Si ferma: si accende di colpo, si stringe, manda scintille in su e un filo di luce sale.
				_segno.modulate = Color(1.6, 1.6, 1.6, 1.0)
				(_segno.get_node("Fondo") as Polygon2D).color.a = 0.5
				var tw := _segno.create_tween()
				tw.tween_property(_segno, "scale", Vector2(0.8, 0.9), 0.1)
				tw.parallel().tween_property(_segno, "modulate", Color(1.15, 1.15, 1.15, 1.0), 0.25)
				var filo := Line2D.new()
				filo.points = PackedVector2Array([Vector2.ZERO, Vector2(0.0, -2.0)])
				filo.width = 2.0
				filo.default_color = Color(SIGILLO.lerp(Color.WHITE, 0.4), 0.8)
				filo.use_parent_material = true
				_segno.add_child(filo)
				var sale := filo.create_tween()
				sale.tween_method(func(h: float) -> void: filo.set_point_position(1, Vector2(0.0, -h)), 2.0, 26.0,
						maxf(0.1, float(tempi[1]) - _t_stato))
			Effetti.scoppio(get_parent(), colonna_punto + Vector2(0.0, -2.0), Color(SIGILLO.lerp(Color.WHITE, 0.4), 0.95), 10,
					70.0, 0.4, -40.0, true, 1.0, Vector2.UP, 35.0)
			Suoni.suona("carica", colonna_punto, -6.0, 1.2)
	if not _segnale_dato and _t_stato >= float(tempi[1]):
		_segnale_dato = true
		_erutta()
	if _segnale_dato and not _colpo_dato and _t_stato <= float(tempi[2]) and g != null:
		var d := g.global_position - colonna_punto
		if absf(d.x) < COLONNA_LARGA * 0.5 + 6.0 and d.y > -COLONNA_ALTA and d.y < 10.0:
			_colpo_dato = true
			if g.subisci(int(dati_m.get("danno", 2)), colonna_punto + Vector2(0.0, 20.0), float(dati_m.get("spinta", 200.0)), self):
				_danno_inflitto += int(dati_m.get("danno", 2))
			else:
				_mancato = true
				Rapporto.conta("colpiti_dalla_colonna")
	if _t_stato >= float(tempi[0]):
		Memoria.esito_tattica(tipo, "mossa:colonna", _colpo_dato)
		_t_firma = float(dati_m.get("attesa", 6.0))
		_t_ricarica = RICARICA_MAGO * (1.0 - 0.03 * _forza)
		_cambia(Stato.FERMO)


func _erutta() -> void:
	# La colonna: un fascio freddo dai bordi frastagliati con strisce chiare dentro, granelli e schegge di pietra
	# che salgono; poi si ritira in terra lasciando braci (senza ombre, si legge anche al buio).
	_togli_segno()
	var p := colonna_punto
	var caso := RandomNumberGenerator.new()
	caso.seed = int(p.x * 7.0 + p.y)
	var colonna := Node2D.new()
	colonna.z_index = 11
	colonna.position = p
	colonna.scale = Vector2(0.4, 0.15)
	get_parent().add_child(colonna)
	var mezzo := COLONNA_LARGA * 0.5
	var sinistra := PackedVector2Array()
	var destra := PackedVector2Array()
	var passi := 10
	for k in passi + 1:
		var y := -COLONNA_ALTA * k / passi
		var stringe := 1.0 - 0.3 * k / passi
		sinistra.append(Vector2(roundf(-mezzo * stringe + caso.randf_range(-3.0, 3.0)), y))
		destra.append(Vector2(roundf(mezzo * stringe + caso.randf_range(-3.0, 3.0)), y))
	var corpo := Polygon2D.new()
	var punti := sinistra.duplicate()
	var colori := PackedColorArray()
	for k in passi + 1:
		colori.append(Color(SIGILLO.darkened(0.35), 0.3 * (1.0 - float(k) / passi)))   # tenue: il bagliore la schiarisce già
	destra.reverse()
	punti.append_array(destra)
	var colori_destra := colori.duplicate()
	colori_destra.reverse()
	colori.append_array(colori_destra)
	corpo.polygon = punti
	corpo.vertex_colors = colori
	corpo.material = Effetti.materiale_luminoso()
	corpo.light_mask = 0
	colonna.add_child(corpo)
	var nucleo := Polygon2D.new()   # nucleo chiaro dal bordo netto, fino alla cima
	nucleo.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(-3, -COLONNA_ALTA), Vector2(3, -COLONNA_ALTA), Vector2(4, 0)])
	var bianco := SIGILLO.lerp(Color.WHITE, 0.6)
	nucleo.vertex_colors = PackedColorArray([Color(bianco, 0.7), Color(bianco, 0.2), Color(bianco, 0.2), Color(bianco, 0.7)])
	nucleo.material = corpo.material
	nucleo.light_mask = 0
	colonna.add_child(nucleo)
	for k in 4:   # strisce chiare verticali dentro il fascio
		var x := roundf(caso.randf_range(-mezzo * 0.55, mezzo * 0.55))
		var alta := COLONNA_ALTA * caso.randf_range(0.5, 0.95)
		var striscia := Polygon2D.new()
		striscia.polygon = PackedVector2Array([Vector2(x - 1.0, 0), Vector2(x - 0.5, -alta), Vector2(x + 0.5, -alta), Vector2(x + 1.0, 0)])
		var chiaro := SIGILLO.lerp(Color.WHITE, 0.5)
		striscia.vertex_colors = PackedColorArray([Color(chiaro, 0.55), Color(chiaro, 0.0), Color(chiaro, 0.0), Color(chiaro, 0.55)])
		striscia.material = corpo.material
		striscia.light_mask = 0
		colonna.add_child(striscia)
	var tw := colonna.create_tween()
	tw.tween_property(colonna, "scale", Vector2.ONE, 0.07)
	tw.tween_interval(0.16)
	tw.tween_property(colonna, "scale", Vector2(0.6, 0.0), 0.25).set_ease(Tween.EASE_IN)   # si ritira in terra
	tw.parallel().tween_property(colonna, "modulate:a", 0.3, 0.25)
	tw.tween_callback(func() -> void:
		Effetti.scoppio(get_parent(), p + Vector2(0.0, -2.0), Color(0.95, 0.6, 0.35, 0.9), 6, 30.0, 0.6, 60.0, true, 1.0)   # braci
		colonna.queue_free())
	if Dispositivo.profilo.get("luci_doppie", true):
		var luce := Effetti.luce(SIGILLO, 80.0, 0.7, 24.0)
		luce.position = Vector2(0.0, -40.0)
		colonna.add_child(luce)
	Effetti.scoppio(get_parent(), p + Vector2(0.0, -4.0), Color(SIGILLO.lerp(Color.WHITE, 0.3), 0.9), 16, 150.0, 0.5, -40.0, true, 1.0, Vector2.UP, 12.0)
	Effetti.scoppio(get_parent(), p + Vector2(0.0, -2.0), Color(0.42, 0.4, 0.44), 8, 120.0, 0.6, 380.0, false, 1.4, Vector2.UP, 40.0)   # schegge di pietra
	Suoni.suona("esplosione", p, -6.0, 1.4)
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(p) < 200.0:
		g.scuoti(3.0)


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

func _chiama_compagni(g: Giocatore) -> void:
	# Ti ha visto: lo dice ai compagni vicini (anche a chi dorme).
	var chiamati := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or altro.stato == Stato.MORTO:
			continue
		if altro.global_position.distance_to(global_position) > RICHIAMO:
			continue
		if altro.abbandonato_da.has(get_instance_id()):
			Rapporto.conta("richiami_ignorati")   # riga 25: mi hai lasciato solo, ora arrangiati
			continue
		if altro.stato in [Stato.DORME, Stato.PATTUGLIA, Stato.FERMO]:
			altro._sveglia_da_richiamo(g.global_position)
			chiamati += 1
	if chiamati > 0:
		Rapporto.conta("richiami")
	# Una nemesi con "rinforzi" non viene da sola.
	if capacita.has("rinforzi") and not _rinforzi_chiamati and not evocato:
		_rinforzi_chiamati = true
		var aiuto := Nemico.new()
		aiuto.tipo = "saltatore" if tipo != "saltatore" else "scheletro"
		aiuto.evocato = true
		aiuto.ondata = ondata
		aiuto.position = posto_vicino(Vector2(-verso * 30.0, -4.0 if tipo not in VOLANTI else 30.0), false)
		aiuto.add_to_group("nemici")
		get_parent().add_child.call_deferred(aiuto)
		Rapporto.conta("rinforzi")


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


func _accerchia(g: Giocatore, dx: float) -> bool:
	# Vero se in questo fotogramma si sta spostando per prenderti dall'altra parte.
	if tipo not in CORPO_A_CORPO or tipo in SALTANO or _forza < 1:
		return false   # ad accerchiare si impara: dalla seconda ondata, o da veterani
	var mio_lato := -1 if dx > 0.0 else 1    # da che parte di te sono
	if _t_fianco <= 0.0:
		_t_fianco = 0.6
		var prima := _fianco
		_fianco = 0
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			var altro := n as Nemico
			if altro == null or altro == self or altro.tipo not in CORPO_A_CORPO or altro.stato in [Stato.MORTO, Stato.DORME]:
				continue
			var sua := altro.global_position.x - g.global_position.x
			if signf(sua) == float(mio_lato) and absf(sua) < 70.0 and absf(sua) < absf(dx) \
					and absf(altro.global_position.y - global_position.y) < 40.0:
				_fianco = -mio_lato
				if prima == 0:
					Rapporto.conta("accerchiamenti")
				break
	if _fianco == 0 or mio_lato == _fianco:
		return false
	var meta := g.global_position.x + _fianco * 40.0
	var verso_prima := verso
	verso = 1 if meta > global_position.x else -1
	if _corpo_davanti():
		# Coi corpi solidi non si passa attraverso chi gioca o un compagno: niente giro, si combatte da qui.
		verso = verso_prima
		_fianco = 0
		return false
	_cammina(float(_dati["corsa"]) * 1.15)
	return true


func _reagisci_al_colpo(g: Giocatore, dx: float, dy: float) -> bool:
	# Legge il tuo attacco. Vero se in questo fotogramma sta reagendo (parata o passo indietro).
	if _t_parata > 0.0:
		velocity.x = 0.0
		return true
	if _t_rotola > 0.0 or _t_balzo > 0.0:
		return false
	if stato not in [Stato.INSEGUE, Stato.FERMO, Stato.PATTUGLIA] or not g.attacco_in_carica():
		return false
	if absf(dy) > 40.0 or absf(dx) > 72.0 or signf(dx) != float(verso) or _t_ricarica_parata > 0.0:
		return false
	_t_ricarica_parata = 0.9
	var famiglia := g.famiglia_arma()
	var lezione := Memoria.lezione_arma() if nemesi.is_empty() else ""
	# Contro un'arma lenta: un passo indietro mentre carichi, poi si risponde subito.
	if lezione == "punisce_lente" and Armi.LENTE.has(famiglia) and tipo in CORPO_A_CORPO and is_on_floor() \
			and _caso.randf() < 0.3 + 0.04 * _forza:
		_schiva_indietro(170.0, -90.0, 0.25)
		_t_ricarica = 0.0
		_schivate += 1
		Rapporto.conta("letture_arma")
		return true
	# Parata: lo scheletro per natura, gli altri se l'hanno imparata.
	if tipo == "scheletro" or riflesso == "parata" or (capacita.has("parata") and tipo in CORPO_A_CORPO):
		var p := 0.06 + 0.03 * _forza + (0.25 if capacita.has("parata") else 0.0) + (0.2 if riflesso == "parata" else 0.0)
		if lezione == "para_rapide" and Armi.RAPIDE.has(famiglia):
			p += 0.25
		if _caso.randf() < p:
			_t_parata = PARATA_NEMICO
			velocity.x = 0.0
			sprite.riproduci("parata" if sprite.ha("parata") else "fermo", true)
			Rapporto.conta("parate_nemici")
			if ha_mossa("parata"):
				Memoria.esito_tattica(tipo, "mossa:parata", false)   # diventa riuscita se para davvero (_parato)
			return true
	return false


func _parato(da: Vector2) -> void:
	if ha_mossa("parata"):
		_correggi_esito("parata")
	Effetti.impatto(get_parent(), global_position + Vector2(verso * 14.0, -30.0), "metallo", signf(global_position.x - da.x), 1.0)
	_schivate += 1
	_t_ricarica = 0.0   # risponde subito
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(da) < 80.0:
		g.velocity.x = signf(g.global_position.x - global_position.x) * 140.0   # respinto


func _controlla_furia() -> void:
	if _furioso or not capacita.has("furia") or vita > maxi(1, int(int(_dati["vita"]) * 0.4)):
		return
	_furioso = true
	_dati["corsa"] = float(_dati["corsa"]) * 1.3
	sprite.modulate = sprite.modulate * Color(1.15, 0.75, 0.7)
	Rapporto.conta("furie")


# ------------------------------------------------------------------ danni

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

func _mossa_dell_arciere(g: Giocatore, dx: float, dy: float) -> String:
	var base := "doppio" if tattica == "doppio" else "dardo"
	var candidate: Array = [base]
	if ha_mossa("mira") and _t_firma <= 0.0 and g != null and absf(dx) > 70.0:
		candidate.append("mira")
	# Issue #17: anche dalla balconata, giù sul pavimento di chi gioca (prima solo sullo stesso piano: il Balestriere sta
	# sempre in alto e i chiodi non comparivano mai).
	if ha_mossa("chiodi") and _t_chiodi <= 0.0 and g != null and g.is_on_floor() and absf(dx) > 50.0 and absf(dx) < 200.0 \
			and dy > -30.0 and dy < 160.0 and _punto_chiodi(g) != Vector2.INF:
		candidate.append("chiodi")
	if candidate.size() == 1 or _caso.randf() < 0.4:
		return base
	if candidate.has("mira") and _caso.randf() < 0.5:
		return "mira"   # la firma, quando c'è l'occasione (issue #17: tiro mirato mai visto in partita)
	return MosseNemici.preferita(candidate, Memoria.tattiche.get(tipo, {}), _caso, tipo)


func _inizia_salto_tiro(g: Giocatore) -> bool:
	# Balza all'indietro (via da chi gioca) solo se dietro c'è pavimento e niente muro.
	var dati_m := MosseNemici.mossa(tipo, "salto_indietro")
	var via := -1.0 if g.global_position.x > global_position.x else 1.0
	var arrivo := _pavimento_sotto(global_position + Vector2(via * 70.0, 0.0))
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -20.0), global_position + Vector2(via * 80.0, -20.0), Effetti.S_MONDO)
	if arrivo == Vector2.INF or absf(arrivo.y - global_position.y) > 30.0 or not get_world_2d().direct_space_state.intersect_ray(muro).is_empty():
		_t_salto_tiro = 1.0
		return false
	verso = int(-via)   # guarda chi gioca mentre salta indietro
	_verso_mostrato = verso
	sprite.flip_h = verso < 0
	var v: Array = dati_m.get("velocita", [150, 210])
	velocity = Vector2(via * float(v[0]), -float(v[1]))
	_t_salto_tiro = float(dati_m.get("attesa", 3.0))
	mossa = "salto_indietro"
	_lanciato = false
	_cambia(Stato.LANCIA)
	sprite.riproduci(String(dati_m.get("animazione", "salto_tiro")), true)
	_deforma(Vector2(-0.1, 0.12))
	Suoni.suona("balzo", global_position, -6.0, 1.2)
	Rapporto.conta("mossa_salto_indietro")
	return true


func _salto_tiro(g: Giocatore) -> void:
	var tempi := MosseNemici.tempi(tipo, "salto_indietro")
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		_tira(g, "mossa:salto_indietro")   # il dardo parte in volo
		Rapporto.conta("dardi_in_volo")
	if (is_on_floor() and _t_stato > 0.2) or _t_stato > 1.5:
		velocity.x = 0.0
		_t_ricarica = maxf(_t_ricarica, 1.0)
		_cambia(Stato.FERMO)


class Chiodi extends Node2D:
	# Chiodi di ferro gettati a terra dal balestriere: per qualche secondo pungono chi ci cammina sopra (a terra).
	# Per il bot è una trappola come le altre (zona, sicura_per, attraversabile).
	var larghezza := 44.0
	var durata := 4.0
	var danno := 1
	var autore: Node
	var colpito := false
	var _t := 0.0
	var _attesa_colpo := 0.0

	func _ready() -> void:
		add_to_group("trappole")
		z_index = 3
		var disegno := Rettangoli.new()
		disegno.material = Catena.materiale()
		var caso := RandomNumberGenerator.new()
		caso.seed = int(global_position.x * 13.0)
		# Triboli sparsi: ferro quasi nero con un filo di luce sul bordo, distanze e quote irregolari, tre forme.
		var ferro := Color(0.2, 0.18, 0.2)
		var bordo := Color(0.62, 0.6, 0.62)
		var x := -larghezza * 0.5 + caso.randf_range(2.0, 5.0)
		while x < larghezza * 0.5 - 3.0:
			var c := Vector2(x, -1.5 + caso.randf_range(-2.0, 1.5))
			var forma := caso.randi() % 3
			var su := Vector2.from_angle(-PI * 0.5 + caso.randf_range(-0.8, 0.8)) * caso.randf_range(3.5, 6.0)
			var punte: Array = [su, Vector2(-3.5, 1.0), Vector2(3.5, 1.0)]
			if forma == 1:
				punte = [su, Vector2(-2.5, 1.5), Vector2(4.0, 0.0), Vector2(0.5, 2.0)]
			elif forma == 2:
				punte = [Vector2(-4.0, 0.5), Vector2(4.0, -0.5), su * 0.6]
			for p: Vector2 in punte:
				var lato := p.orthogonal().normalized() * 1.1
				disegno.aggiungi_poligono(PackedVector2Array([c - lato, c + p, c + lato]), ferro)
				disegno.aggiungi(Rect2((c + p).round() - Vector2(0.5, 0.5), Vector2(1, 1)), bordo)
			x += caso.randf_range(5.0, 10.0)
		add_child(disegno)
		scale = Vector2(0.4, 0.4)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.12)

	func zona() -> Rect2:
		return Rect2(global_position + Vector2(-larghezza * 0.5, -14.0), Vector2(larghezza, 14.0))

	func attivi() -> bool:
		return _t < durata

	func sicura_per(_secondi: float) -> bool:
		return not attivi()

	func attraversabile(_x: float, _verso: int, _velocita: float, _ritardo: float = 0.0) -> bool:
		return _t >= durata - 0.3

	func _physics_process(delta: float) -> void:
		_t += delta
		_attesa_colpo -= delta
		var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
		if attivi() and g != null and g.is_on_floor() and _attesa_colpo <= 0.0 and zona().grow(2.0).has_point(g.global_position):
			_attesa_colpo = 0.8
			g.set_meta("modo_colpo", "chiodi")
			if g.subisci(danno, global_position, 140.0, autore if is_instance_valid(autore) else null):
				colpito = true
				Rapporto.conta("colpiti_dai_chiodi")
			if g.has_meta("modo_colpo"):
				g.remove_meta("modo_colpo")   # colpo non andato a segno (protetto, parata): non vale per il prossimo
		if _t >= durata - 1.0 and _t < durata:
			modulate = Color(1.6, 1.6, 1.6, 1.0) if fmod(_t, 0.2) < 0.1 else Color.WHITE   # stanno per sparire: lampeggiano chiari
		if _t >= durata:
			modulate = Color(0.5, 0.5, 0.5, clampf(1.0 - (_t - durata) / 0.5, 0.0, 1.0))   # si scuriscono...
			scale.y = clampf(1.0 - (_t - durata) / 0.5, 0.1, 1.0)   # ...e si abbassano
			if _t >= durata + 0.5:
				if is_instance_valid(autore) and autore.has_method("esito_sfera"):
					autore.call("esito_sfera", "mossa:chiodi", colpito)
				queue_free()


func _punto_chiodi(g: Giocatore) -> Vector2:
	# Dove cadono: davanti a sé sullo stesso piano, o sul pavimento di chi gioca se lui sta più in basso.
	var dati_m := MosseNemici.mossa(tipo, "chiodi")
	if g != null and g.global_position.y - global_position.y > 30.0:
		return _pavimento_sotto(Vector2(g.global_position.x - verso * 10.0, g.global_position.y))
	return _pavimento_sotto(global_position + Vector2(verso * float(dati_m.get("distanza", 50.0)), 0.0))


func _getta_chiodi(g: Giocatore) -> void:
	var dati_m := MosseNemici.mossa(tipo, "chiodi")
	var tempi := MosseNemici.tempi(tipo, "chiodi")
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		var dove := _punto_chiodi(g)
		if dove != Vector2.INF:
			# Cinque triboli partono dalla mano (lampo) e volano ognuno col suo arco; dove toccano terra, polvere.
			var mano := global_position + Vector2(verso * 10.0, -14.0)
			Effetti.scoppio(get_parent(), mano, Color(1.0, 0.95, 0.85, 0.9), 6, 40.0, 0.18, 0.0, true, 0.9)
			var larga := float(dati_m.get("larghezza", 44.0))
			for k in 5:
				var meta := dove + Vector2((k - 2) * larga * 0.2 + _caso.randf_range(-3.0, 3.0), 0.0)
				var pezzo := Polygon2D.new()
				pezzo.polygon = PackedVector2Array([Vector2(-2.5, 1), Vector2(0, -3), Vector2(2.5, 1), Vector2(0, 2.5)])
				pezzo.color = Color(0.3, 0.28, 0.3)
				pezzo.material = Catena.materiale()
				pezzo.z_index = 4
				pezzo.position = mano
				get_parent().add_child(pezzo)
				var volo := pezzo.create_tween()
				volo.tween_method(_volo_chiodi.bind(pezzo, mano, meta, 18.0 + 8.0 * float(k % 3)), 0.0, 1.0, CADUTA_CHIODI + 0.03 * k)
				volo.tween_callback(_atterra_tribolo.bind(pezzo, meta))
			get_tree().create_timer(CADUTA_CHIODI + 0.12).timeout.connect(_posa_chiodi.bind(dove, dati_m, null))
		Rapporto.conta("mossa_chiodi")
	if _t_stato >= float(tempi[0]):
		_t_chiodi = float(dati_m.get("attesa", 6.0))
		_t_ricarica = 1.2
		_cambia(Stato.FERMO)


const CADUTA_CHIODI := 0.22   # secondi di volo del mucchietto di chiodi


func _volo_chiodi(k: float, pezzo: Node2D, mano: Vector2, dove: Vector2, alto: float) -> void:
	if is_instance_valid(pezzo):
		pezzo.position = mano.lerp(dove, k) + Vector2(0.0, -alto * 4.0 * k * (1.0 - k))
		pezzo.rotation = k * 8.0


func _atterra_tribolo(pezzo: Node, dove: Vector2) -> void:
	if is_instance_valid(pezzo):
		pezzo.queue_free()
	if is_inside_tree():
		Effetti.scoppio(get_parent(), dove + Vector2(0.0, -1.0), Color(0.55, 0.52, 0.5, 0.85), 4, 35.0, 0.3, 250.0, false, 0.9, Vector2.UP, 60.0)


func _posa_chiodi(dove: Vector2, dati_m: Dictionary, mucchio: Node) -> void:
	if is_instance_valid(mucchio):
		mucchio.queue_free()
	if not is_inside_tree():
		return
	var chiodi := Chiodi.new()
	chiodi.larghezza = float(dati_m.get("larghezza", 44.0))
	chiodi.durata = float(dati_m.get("durata", 4.0))
	chiodi.danno = int(dati_m.get("danno", 1))
	chiodi.autore = self
	chiodi.position = dove
	get_parent().add_child(chiodi)
	Suoni.suona("dardo", dove, -8.0, 1.6)
	Suoni.suona("chiodi", dove)   # solo didascalia


const PUNTA_BALESTRA := Vector2(16.0, -30.0)   # da dove parte il dardo (verso 1)
const COLORE_MIRA := Color(0.92, 0.86, 0.74)


func _inizia_mira(g: Giocatore) -> void:
	_lanciato = false
	mira_fissata = false
	mira_punto = g.global_position + Vector2(0.0, -22.0) if g != null else global_position + Vector2(verso * 200.0, -22.0)
	_linea_mira = Line2D.new()
	_linea_mira.width = 2.0
	_linea_mira.default_color = Color(COLORE_MIRA, 0.65)
	_linea_mira.material = Catena.materiale()
	_linea_mira.z_index = 4
	_linea_mira.points = PackedVector2Array([Vector2(PUNTA_BALESTRA.x * verso, PUNTA_BALESTRA.y), mira_punto - global_position])
	add_child(_linea_mira)
	Suoni.suona("mira", global_position)   # solo didascalia
	Rapporto.conta("mossa_mira")


func _mira(g: Giocatore) -> void:
	# Mossa firma dell'arciere: il filo segue chi gioca per un attimo, poi si ferma e lampeggia; il dardo parte lungo il filo.
	var dati_m := MosseNemici.mossa(tipo, "mira")
	var tempi := MosseNemici.tempi(tipo, "mira")
	var da := global_position + Vector2(PUNTA_BALESTRA.x * verso, PUNTA_BALESTRA.y)
	if not mira_fissata:
		if _t_stato < float(dati_m.get("segue", 0.6)) and g != null:
			mira_punto = mira_punto.move_toward(g.global_position + Vector2(0.0, -22.0), 220.0 * get_physics_process_delta_time())
			if is_instance_valid(_linea_mira):
				_linea_mira.default_color.a = 0.6 + 0.15 * sin(_t_stato * 30.0)
		else:
			mira_fissata = true
			if is_instance_valid(_linea_mira):
				_linea_mira.width = 2.5
			Suoni.suona("carica", global_position, -6.0, 1.7)
	if mira_fissata and is_instance_valid(_linea_mira):
		_linea_mira.default_color = Color(COLORE_MIRA, 0.9 if fmod(_t_stato, 0.12) < 0.07 else 0.45)   # lampeggia: sta per partire
	if is_instance_valid(_linea_mira):
		# Il filo arriva oltre il bersaglio, fino al primo muro: si vede tutta la strada del dardo.
		var dir := (mira_punto - da).normalized()
		var fine := da + dir * 420.0
		var urto := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, fine, Effetti.S_MONDO))
		if not urto.is_empty():
			fine = urto["position"]
		_linea_mira.points = PackedVector2Array([da - global_position, fine - global_position])
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		if is_instance_valid(_linea_mira):
			_linea_mira.queue_free()
		_linea_mira = null
		var colpo := Proiettile.new()
		colpo.tipo = "freccia"
		colpo.position = da
		colpo.velocita = (mira_punto - da).normalized() * float(dati_m.get("velocita", 560.0))
		colpo.gravita = 0.0   # dritto lungo il filo
		colpo.danno = int(dati_m.get("danno", 2))
		colpo.autore = self
		colpo.tattica = "mossa:mira"
		colpo.pesante = true
		get_parent().add_child(colpo)
		Effetti.scoppio(get_parent(), da, Color(1.0, 0.95, 0.85, 0.9), 8, 90.0, 0.25, 0.0, true, 1.0, Vector2(verso, 0.0), 25.0)
		Suoni.suona("dardo", da, 0.0, 0.7)
		Rapporto.conta("dardi_mirati")
	if _t_stato >= float(tempi[0]):
		_t_firma = float(dati_m.get("attesa", 6.0))
		_t_ricarica = 1.5
		_cambia(Stato.FERMO)


# ------------------------------------------------------------------ mosse del ghoul (ROADMAP riga 10e, issue #16)
# Ghoul: balzo e saltello di base; crescendo l'artigliata (due artigli di fila da vicino), la tana (scava, la terra si
# muove sotto il pavimento verso chi gioca, si ferma e trema, poi esce di colpo) e la frenesia (firma: ulula a testa
# all'indietro con gli occhi accesi, poi tre balzi di fila; l'ultimo morde forte).

func sotto_terra() -> bool:
	return _tana_fase in ["sotto", "avviso"]


func _mosse_del_ghoul(g: Giocatore, dx: float, dy: float, distanza: float, pronto: bool) -> bool:
	# Tana: anche mentre si riprende da un balzo (issue #19: a ricarica finita era quasi sempre già addosso e non scavava mai).
	if ha_mossa("tana") and _t_tana_attesa <= 0.0 and distanza > 90.0 and distanza < 260.0 and absf(dy) < 30.0 and _caso.randf() < 0.04:
		_inizia_tana()
		return true
	if not pronto:
		return false
	if ha_mossa("frenesia") and _t_firma <= 0.0 and distanza > 60.0 and distanza < 200.0 and absf(dy) < 40.0 and _caso.randf() < 0.04:
		_inizia_frenesia()
		return true
	if ha_mossa("artigliata") and distanza <= 40.0 and absf(dy) < 30.0:
		_inizia_attacco(false, false, false, "artigliata")
		return true
	return false


func _scosta_da_chi_gioca(g: Giocatore) -> void:
	if g == null or not g.is_inside_tree():
		return
	var dx := global_position.x - g.global_position.x
	var minimo := float(SPAZIO.get(tipo, 12.0)) + Giocatore.SPAZIO - 4.0
	if absf(dx) < minimo and absf(global_position.y - g.global_position.y) < 30.0:
		var via := signf(dx) if dx != 0.0 else float(-verso)
		move_and_collide(Vector2(via * (minimo - absf(dx)), 0.0))


func _graffio(alto: bool) -> void:
	# Il segno dell'artiglio: un arco chiaro che svanisce (si distinguono i due colpi: uno dall'alto, uno dal basso).
	var segno := Node2D.new()   # tre righe d'artiglio, larghe: si leggono anche sul telefono
	segno.z_index = 4
	var y0 := -44.0 if alto else -10.0
	var y1 := -10.0 if alto else -44.0
	for k in 3:
		var arco := Line2D.new()
		var o := Vector2(k * 3.0 * verso, k * 2.0 - 2.0)
		arco.points = PackedVector2Array([Vector2(verso * 6.0, y0) + o, Vector2(verso * 26.0, (y0 + y1) * 0.5) + o, Vector2(verso * 16.0, y1) + o])
		arco.width = 3.0 if k == 1 else 2.0
		arco.default_color = Color(0.9, 0.93, 0.98, 0.95)
		arco.material = Catena.materiale()
		segno.add_child(arco)
	add_child(segno)
	var tw := segno.create_tween()
	tw.tween_interval(0.08)
	tw.tween_property(segno, "modulate:a", 0.0, 0.16)
	tw.tween_callback(segno.queue_free)


func _secondo_artiglio_colpisce(g: Giocatore, dati_m: Dictionary) -> void:
	# Il secondo artiglio prende chi ha schivato il primo arretrando: prima un passo avanti.
	var sec: Array = dati_m.get("secondo", [])
	var tempi_m: Array = dati_m.get("tempi", [0.7, 0.3, 0.42])
	var prima := _t_stato - get_physics_process_delta_time()
	if prima < float(tempi_m[1]) and _t_stato >= float(tempi_m[1]):
		_graffio(true)
	if sec.size() == 2 and prima < float(sec[0]) and _t_stato >= float(sec[0]):
		_graffio(false)
	var contatto := float(SPAZIO.get(tipo, 12.0)) + Giocatore.SPAZIO
	if sec.size() == 2 and _t_stato > float(sec[0]) - 0.1 and _t_stato < float(sec[0]) and not (is_on_wall() or _vuoto_davanti()) \
			and g != null and absf(g.global_position.x - global_position.x) > contatto:
		velocity.x = verso * 140.0   # solo fino al contatto: mai dentro chi gioca
	if g == null or _secondo_artiglio or sec.size() != 2 or _t_stato < float(sec[0]) or _t_stato > float(sec[1]):
		return
	for area in _colpo.get_overlapping_areas():
		if area.get_meta("bersaglio", null) == g:
			_secondo_artiglio = true
			var danno := int(dati_m.get("danno", 1))
			if g.subisci(danno, global_position, float(dati_m.get("spinta", 150.0)), self):
				_danno_inflitto += danno
				_colpo_dato = true
				Rapporto.conta("secondi_artigli")
			return


func _inizia_frenesia() -> void:
	var dati_m := MosseNemici.mossa(tipo, "frenesia")
	mossa = "frenesia"
	_salti_frenesia = int(dati_m.get("salti", 3))
	_segnale_dato = false
	_in_balzo = false
	_colpo_dato = false
	velocity.x = 0.0
	_t_firma = float(dati_m.get("attesa", 7.0))
	_cambia(Stato.ATTACCO)
	sprite.riproduci(String(dati_m.get("animazione", "ulula")), true)
	Rapporto.conta("mossa_frenesia")


func _frenesia(g: Giocatore) -> void:
	velocity.x = 0.0
	var tempi := MosseNemici.tempi(tipo, "frenesia")
	if not _segnale_dato:
		# Il segnale: ulula a testa all'indietro, gli occhi si accendono (senza luci: si legge anche al buio).
		_segnale_dato = true
		Suoni.suona("ruggito", global_position, -2.0, 1.35)
		Suoni.suona("frenesia", global_position)   # solo didascalia
		var occhi := Rettangoli.new()   # occhi rossi con un alone, che lampeggiano
		occhi.material = Catena.materiale()
		occhi.aggiungi_poligono(Proiettile.cerchio(7.0), Color(0.7, 0.1, 0.08, 0.3))
		occhi.aggiungi_poligono(Proiettile.cerchio(4.0), Color(0.85, 0.15, 0.1, 0.45))
		occhi.aggiungi(Rect2(-2.5, -1.0, 2.0, 2.0), Color(1.0, 0.4, 0.3))
		occhi.aggiungi(Rect2(0.5, -1.0, 2.0, 2.0), Color(1.0, 0.4, 0.3))
		occhi.position = Vector2(verso * 1.0, -TESTA["saltatore"] + 2.0)
		occhi.z_index = 3
		add_child(occhi)
		var tw := occhi.create_tween().set_loops(3)
		tw.tween_property(occhi, "modulate:a", 0.3, float(tempi[0]) / 6.0)
		tw.tween_property(occhi, "modulate:a", 1.0, float(tempi[0]) / 6.0)
		get_tree().create_timer(float(tempi[0])).timeout.connect(occhi.queue_free)

	if _t_stato >= float(tempi[0]):
		if g != null:
			verso = 1 if g.global_position.x > global_position.x else -1
		_inizia_balzo(g, false)


func _inizia_tana() -> void:
	_tana_fase = "scava"
	_t_tana = 0.0
	velocity.x = 0.0
	sprite.riproduci(String(MosseNemici.mossa(tipo, "tana").get("animazione", "scava")), true)
	Suoni.suona("crollo", global_position, -12.0, 1.5)
	Suoni.suona("tana", global_position)   # solo didascalia
	Rapporto.conta("mossa_tana")


func _annulla_tana() -> void:
	_tana_fase = ""
	tana_punto = Vector2.INF
	sprite.scale = sprite.scala_base
	sprite.visible = true
	_ombra.visible = true
	if _strati_tana != 0:
		collision_layer = _strati_tana
		_strati_tana = 0
	_bersaglio.set_deferred("monitorable", true)
	if is_instance_valid(_tumulo):
		_tumulo.queue_free()
	_tumulo = null


func _tana(delta: float) -> void:
	var dati_m := MosseNemici.mossa(tipo, "tana")
	if _tana_fase == "scava" and stato in [Stato.COLPITO, Stato.MORTO]:
		_annulla_tana()   # colpito mentre scavava: resta fuori
		return
	_t_tana += delta
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	match _tana_fase:
		"scava":
			velocity.x = 0.0
			var scava := float(dati_m.get("scava", 0.4))
			var k := clampf((_t_tana - 0.12) / (scava - 0.12), 0.0, 1.0)
			sprite.scale = Vector2(sprite.scala_base.x, sprite.scala_base.y * (1.0 - 0.92 * k))   # affonda nel pavimento
			if fmod(_t_tana, 0.1) < delta:
				Effetti.scoppio(get_parent(), global_position + Vector2(0.0, -2.0), Color(0.4, 0.34, 0.3, 0.9), 6, 60.0, 0.4, 260.0, false, 1.4, Vector2.UP, 70.0)
			if _t_tana >= scava:
				sprite.visible = false
				_ombra.visible = false
				_bersaglio.set_deferred("monitorable", false)
				_strati_tana = collision_layer
				collision_layer = 0
				_tumulo = _crea_tumulo()
				_tana_fase = "sotto"
				_t_tana = 0.0
		"sotto":
			velocity.x = 0.0
			if g != null:
				var dx := g.global_position.x - global_position.x
				var passo := signf(dx) * minf(absf(dx), float(dati_m.get("velocita", 150.0)) * delta)
				var dopo := _pavimento_sotto(global_position + Vector2(passo + signf(dx) * 6.0, 0.0))
				var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -6.0), global_position + Vector2(passo + signf(dx) * 8.0, -6.0), Effetti.S_MONDO)
				if dopo != Vector2.INF and absf(dopo.y - global_position.y) < 6.0 and get_world_2d().direct_space_state.intersect_ray(muro).is_empty():
					global_position.x += passo   # sotto il pavimento, solo dove il pavimento continua
				if absf(dx) < 8.0:
					_t_tana = maxf(_t_tana, float(dati_m.get("sotto", 1.4)))
			if is_instance_valid(_tumulo):
				_tumulo.global_position = global_position
				_tumulo.rotation = sin(_t_tana * 30.0) * 0.06
			if fmod(_t_tana, 0.08) < delta:
				Effetti.scoppio(get_parent(), global_position + Vector2(0.0, -3.0), Color(0.5, 0.44, 0.38, 0.9), 6, 50.0, 0.4, 260.0, false, 1.6, Vector2.UP, 60.0)
			if _t_tana >= float(dati_m.get("sotto", 1.4)):
				_tana_fase = "avviso"
				_t_tana = 0.0
				tana_punto = global_position
				Suoni.suona("crepa", global_position, -6.0, 0.8)
		"avviso":
			# Si ferma e trema, la terra si alza: si ha il tempo di spostarsi.
			velocity.x = 0.0
			if is_instance_valid(_tumulo):
				_tumulo.scale = Vector2(1.0 + 0.15 * sin(_t_tana * 50.0), 1.0 + _t_tana * 1.2)
				_tumulo.position.x = global_position.x + sin(_t_tana * 70.0) * 1.0
			if fmod(_t_tana, 0.08) < delta:
				for lato in [-1.0, 1.0]:   # zolle che saltano ai lati del corpo di chi gioca: l'avviso si vede
					Effetti.scoppio(get_parent(), global_position + Vector2(lato * 16.0, -4.0), Color(0.36, 0.32, 0.32, 0.95), 3, 90.0, 0.35, 320.0, false, 1.4, Vector2(lato * 0.3, -1.0), 25.0)
			if _t_tana >= float(dati_m.get("avviso", 0.4)):
				_erompi(g, dati_m)


func _crea_tumulo() -> Node2D:
	# Pezzi di lastra e mattoni che si sollevano sul pavimento, terra scura fra loro e crepe ai lati (niente contorno
	# liscio). Disegnato sopra chi gioca: quando gli arriva sotto i piedi l'avviso resta visibile.
	var t := Node2D.new()
	t.z_as_relative = false
	t.z_index = Giocatore.Z_NORMALE + 2
	var terra := Rettangoli.new()
	terra.material = Catena.materiale()
	terra.aggiungi_poligono(PackedVector2Array([Vector2(-15, 1), Vector2(-9, -3), Vector2(0, -5), Vector2(9, -3), Vector2(15, 1)]), Color(0.22, 0.18, 0.16))
	var pietra := Color(0.34, 0.32, 0.36)
	var lastre := [[Vector2(-13, 0), Vector2(-11, -6), Vector2(-5, -8), Vector2(-4, -2)], [Vector2(-3, -3), Vector2(-1, -10), Vector2(5, -9), Vector2(4, -2)],
			[Vector2(5, -1), Vector2(8, -7), Vector2(13, -5), Vector2(14, 0)]]
	for l: Array in lastre:
		terra.aggiungi_poligono(PackedVector2Array(l), pietra)
		terra.aggiungi_poligono(PackedVector2Array([l[1], l[2], (l[2] as Vector2) + Vector2(0, 1.0), (l[1] as Vector2) + Vector2(0, 1.0)]), pietra.lightened(0.15))   # spigolo alto
	for x in [-20.0, -17.0, 17.0, 20.0]:
		terra.aggiungi(Rect2(x, -1.0, 2.0, 1.0), Color(0.1, 0.08, 0.08))   # crepe nel pavimento
	t.add_child(terra)
	t.global_position = global_position
	get_parent().add_child(t)
	return t


func _erompi(g: Giocatore, dati_m: Dictionary) -> void:
	var colpito := false
	var punto := global_position
	_annulla_tana()
	velocity = Vector2(0.0, -180.0)
	sprite.riproduci("erompe", true)
	_deforma(Vector2(-0.15, 0.2))
	Effetti.scoppio(get_parent(), punto + Vector2(0.0, -4.0), Color(0.3, 0.25, 0.22, 0.95), 16, 170.0, 0.55, 380.0, false, 1.8, Vector2.UP, 50.0)
	Effetti.scoppio(get_parent(), punto + Vector2(0.0, -4.0), Color(0.48, 0.45, 0.5, 0.95), 10, 200.0, 0.6, 420.0, false, 2.4, Vector2.UP, 40.0)   # pezzi di lastra
	Suoni.suona("crollo", punto, -6.0, 1.3)
	if g != null and absf(g.global_position.x - punto.x) < 24.0 and absf(g.global_position.y - punto.y) < 40.0:
		if g.subisci(int(dati_m.get("danno", 2)), punto + Vector2(0.0, 20.0), float(dati_m.get("spinta", 220.0)), self, "schiacciamento"):
			colpito = true
			_danno_inflitto += int(dati_m.get("danno", 2))
			Rapporto.conta("colpiti_dalla_tana")
	if g != null:
		g.scuoti(2.5)
	Memoria.esito_tattica(tipo, "mossa:tana", colpito)
	_t_tana_attesa = float(dati_m.get("attesa", 6.0))
	_t_ricarica = 0.8
	_t_pausa = 0.5   # uscito da terra resta scoperto un attimo
	_cambia(Stato.INSEGUE)



# ------------------------------------------------------------------ creature dell'acqua (riga 11a, fase 15.6)

const LANTERNA := Vector2(22, -8)        # lanterna sulla fronte del pesce abissale rispetto al centro (foglio pesce_abissale, a destra): si accende
const MIRA_PESCE := 0.65                 # il pesce si ferma e la lanterna lampeggia tanto prima di scattare (il suo segnale)
const SCATTO_PESCE := 1.0                # quanto dura lo scatto al massimo
const PORTATA_SCATTO := 130.0            # scatta solo da così vicino (165 px/s per SCATTO_PESCE: arriva sempre)
const RIPOSO_PESCE := 2.4                # dopo un assalto torna a girare per tanto
const CICLO_MEDUSA := 1.7                # una pulsazione: spinta in su, poi lenta discesa
const RIPOSO_MEDUSA := 1.2               # fra una puntura e l'altra
const MARGINE_ACQUA := 10.0              # resta così lontana dalla superficie e dal fondo
const TINTA_ACQUATICI := Color(0.82, 0.88, 1.0)
const TINTA_PESCE := Color(0.8, 0.85, 0.98)   # scuro ma leggibile senza la luce degli occhi (riga 48: chiaro sembrava uno squalo qualunque)
const LUCE_LANTERNA := 0.45
const LUCE_MEDUSA := 0.35
const AVVISO_MEDUSA := 0.65              # i tentacoli si accendono di rosso tanto prima di pungere
const COLORE_PUNTURA := Color(0.85, 0.16, 0.2)

var _acqua := Rect2()                    # il rettangolo d'acqua dove vive (non ne esce mai)
var _lume: PointLight2D                  # lanterna del pesce, bagliore della medusa
var _assalto := ""                       # pesce: "" (gira), "mira", "scatto", "torna"
var _t_assalto := 0.0
var _t_riposo := 0.0
var _dir_scatto := Vector2.ZERO
var _fase_medusa := 0.0


func _prepara_acquatico() -> void:
	var stanza := get_parent() as Stanza
	if stanza != null:
		_acqua = stanza.acqua_in(position).get("rett", Rect2())
	_fase_medusa = _caso.randf() * CICLO_MEDUSA
	_ombra.visible = false   # nell'acqua niente ombra sul muro
	if ombra != null:
		ombra.visible = false
	# Sopra il velo dell'acqua come chi nuota (Giocatore.Z_SOTT_ACQUA), con la stessa tinta: altrimenti al buio spariscono.
	z_index = Giocatore.Z_SOTT_ACQUA
	sprite.self_modulate = TINTA_ACQUATICI if tipo == "medusa" else TINTA_PESCE   # non più chiari di chi nuota
	if tipo == "pesce":
		_lume = Effetti.luce(Color(0.95, 0.9, 0.62), 30.0, LUCE_LANTERNA, 14.0)   # piccola
		_lume.range_item_cull_mask = Effetti.L_SFONDO   # rischiara l'acqua e il muro, non il suo corpo (che resta scuro)
		_lume.position = Vector2(LANTERNA.x * verso, LANTERNA.y)
		# La lampadina della lanterna si vede da sola, anche lontano dalle torce: un punto chiaro senza luci.
		var punto := Node2D.new()
		punto.name = "Lampadina"
		var alone := Sprite2D.new()   # alone morbido (la forma delle luci del gioco), non un disco pieno
		alone.texture = Effetti.texture_luce()
		alone.scale = Vector2.ONE * (10.0 / 64.0)
		alone.modulate = Color(1.0, 0.9, 0.55, 0.5)
		var somma := CanvasItemMaterial.new()   # additiva: la texture delle luci ha il fondo nero
		somma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		somma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		alone.material = somma
		var nucleo := Polygon2D.new()
		nucleo.polygon = Proiettile.cerchio(1.8)
		nucleo.color = Color(1.0, 0.98, 0.8)
		var senza_luci := CanvasItemMaterial.new()
		senza_luci.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		punto.material = senza_luci
		nucleo.use_parent_material = true
		punto.add_child(alone)
		punto.add_child(nucleo)
		_lume.add_child(punto)
	else:
		_lume = Effetti.luce(Color(0.6, 0.68, 0.8), 26.0, LUCE_MEDUSA, 14.0)
	add_child(_lume)


func nuota_in(g: Giocatore) -> bool:
	# Chi gioca è nella sua stessa acqua (e nuota): solo allora il pesce lo assale.
	return g != null and g.stato == Giocatore.Stato.NUOTO and _acqua.has_point(g.global_position + Vector2(0, -12))


func assalto_imminente() -> bool:
	# Il pesce ha visto chi nuota e sta per scattare (o scatta): il bot lo legge qui.
	return tipo == "pesce" and _assalto in ["mira", "scatto"]


func _acquatico(g: Giocatore, delta: float) -> void:
	if _acqua.size == Vector2.ZERO:
		velocity = Vector2.ZERO
		return
	_t_riposo = maxf(0.0, _t_riposo - delta)
	if tipo == "pesce":
		_pesce(g, delta)
		if _assalto != "scatto" and g != null and nuota_in(g):
			var lontano := global_position - (g.global_position + Vector2(0, -12))
			if lontano.length() < 30.0:   # mai sopra chi nuota: si scosta
				velocity += lontano.normalized() * 80.0
	else:
		_medusa(g, delta)
	sprite.flip_h = verso < 0
	if tipo == "pesce" and is_instance_valid(_lume):
		_lume.position = Vector2(LANTERNA.x * verso, LANTERNA.y)


func _pesce(g: Giocatore, delta: float) -> void:
	if _assalto != "scatto":
		sprite.scale = sprite.scala_base   # anche dopo un colpo subito a metà scatto
	var dentro := nuota_in(g)
	var bersaglio := g.global_position + Vector2(0, -12) if g != null else global_position
	match _assalto:
		"":
			# Gira avanti e indietro nella parte bassa dell'acqua, ondeggiando.
			var limite_s := _acqua.position.x + 24.0
			var limite_d := _acqua.end.x - 24.0
			if (verso < 0 and global_position.x < limite_s) or (verso > 0 and global_position.x > limite_d) or is_on_wall():
				verso = -verso
			var quota := _casa.y + sin(_t_vivo * 1.3) * 10.0
			velocity = Vector2(verso * float(_dati["passo"]), clampf((quota - global_position.y) * 2.0, -30.0, 30.0))
			if sprite.animazione != "nuota":
				sprite.riproduci("nuota")
			_lume.energy = LUCE_LANTERNA
			_lampadina(1.0)
			var vicino := dentro and _t_riposo <= 0.0 and global_position.distance_to(bersaglio) < float(_dati["vista"]) and _vede(g)
			if vicino and global_position.distance_to(bersaglio) > PORTATA_SCATTO:
				# Ti ha visto ma sei lontano: si avvicina piano, la lanterna avanti.
				var verso_te := (bersaglio - global_position).normalized()
				velocity = verso_te * float(_dati["passo"]) * 1.8
				verso = 1 if verso_te.x > 0.0 else -1
			elif vicino:
				_assalto = "mira"
				_t_assalto = MIRA_PESCE
				verso = 1 if bersaglio.x > global_position.x else -1
				sprite.riproduci("slancio", true)
				Suoni.suona("risveglio", global_position, -10.0, 1.6)
				Rapporto.conta("assalti_pesce")
		"mira":
			# Si ferma e arretra caricandosi, la lanterna lampeggia forte e si gonfia: poi scatta dove sei adesso.
			_t_assalto -= delta
			velocity = velocity.move_toward(Vector2(-verso * 34.0, 0.0), 260.0 * delta)
			verso = 1 if bersaglio.x > global_position.x else -1
			var lampo := 1.0 if fmod(_t_assalto, 0.16) < 0.09 else 0.35
			var cresce := 1.0 - _t_assalto / MIRA_PESCE   # la lampadina si gonfia fino allo scatto
			_lume.energy = LUCE_LANTERNA + 2.4 * lampo
			_lampadina((1.2 + 1.8 * cresce) * lampo + 1.0 - lampo)
			if _t_assalto <= 0.0:
				_assalto = "scatto"
				_t_assalto = SCATTO_PESCE
				_dir_scatto = (bersaglio - global_position).normalized() if dentro else Vector2(verso, 0)
				_colpo_dato = false
				_forma_colpo.position = Vector2(12.0 * verso, 0.0)
				_lampadina(1.0)
				sprite.riproduci("scatto")
				sprite.scale = Vector2(1.22, 0.86) * sprite.scala_base   # allungato nello scatto
		"scatto":
			# Dritto con la bocca avanti; si ferma al contatto (mai dentro chi gioca) e lì morde.
			_t_assalto -= delta
			var davanti := (bersaglio - global_position).dot(_dir_scatto)
			velocity = _dir_scatto * float(_dati["corsa"])
			_forma_colpo.position = Vector2(12.0 * verso, 0.0)
			_colpisci_a_contatto(g, 1, 170.0)
			if Engine.get_physics_frames() % 3 == 0:   # scia di bolle dietro la coda
				Effetti.scoppio(get_parent(), global_position - _dir_scatto * 14.0, Color(0.7, 0.8, 0.9, 0.7), 3, 25.0, 0.5, -30.0, false, 1.2)
			var passato := davanti < 2.0   # arrivato alla sua altezza senza averlo preso: non lo attraversa
			if _colpo_dato or _t_assalto <= 0.0 or passato or is_on_wall():   # sul fondo o sotto la volta scivola e continua
				if _colpo_dato:
					sprite.riproduci("morso", true)
				velocity = -_dir_scatto * 90.0   # rimbalza indietro: i due corpi si separano
				sprite.scale = Vector2.ONE * sprite.scala_base
				_assalto = "torna"
				_t_assalto = 1.0
				_t_riposo = RIPOSO_PESCE
				_registra_assalto("mossa:morso", _colpo_dato)
		"torna":
			_t_assalto -= delta
			var verso_casa := (_casa - global_position)
			velocity = velocity.move_toward(verso_casa.normalized() * float(_dati["passo"]) * 1.5, 260.0 * delta)
			if absf(verso_casa.x) > 4.0:
				verso = 1 if verso_casa.x > 0.0 else -1
			if _t_assalto <= 0.0 and (sprite.animazione != "morso" or not sprite.in_corso):
				_assalto = ""
				sprite.riproduci("nuota")


func _medusa(g: Giocatore, delta: float) -> void:
	# Pulsa: una spinta in su e una lenta discesa; va alla deriva attorno a casa, verso chi nuota vicino.
	_fase_medusa = fmod(_fase_medusa + delta, CICLO_MEDUSA)
	var su := _fase_medusa < CICLO_MEDUSA * 0.35
	var vy := -34.0 if su else 13.0
	if global_position.y < _casa.y - 26.0:
		vy = maxf(vy, 6.0)
	elif global_position.y > _casa.y + 26.0:
		vy = minf(vy, -10.0)
	var meta_x := _casa.x + sin(_t_vivo * 0.35) * 40.0
	if nuota_in(g) and g.global_position.distance_to(global_position) < float(_dati["vista"]):
		meta_x = g.global_position.x
	var vx := clampf((meta_x - global_position.x) * 0.5, -float(_dati["corsa"]), float(_dati["corsa"]))
	velocity = velocity.move_toward(Vector2(vx, vy), 90.0 * delta)
	if absf(vx) > 2.0:
		verso = 1 if vx > 0.0 else -1
	# Chi le arriva vicino: i tentacoli si accendono di rosso (il suo segnale), poi punge chi la tocca e riposa.
	var vicino := nuota_in(g) and g.global_position.distance_to(global_position) < 46.0
	if nuota_in(g):
		var via := global_position - (g.global_position + Vector2(0, -12))
		if via.length() < 24.0:   # mai sopra chi nuota: si scosta (non è solida, ma una figura dentro l'altra non si legge)
			velocity += via.normalized() * 70.0
	if _t_riposo <= 0.0 and _t_assalto <= 0.0 and vicino:
		_t_assalto = AVVISO_MEDUSA
		_lume.color = COLORE_PUNTURA
	if _t_assalto > 0.0:
		_t_assalto -= delta
		_lume.energy = LUCE_MEDUSA + 1.6 * (1.0 - _t_assalto / AVVISO_MEDUSA)
		sprite.self_modulate = TINTA_ACQUATICI.lerp(Color(1.4, 0.6, 0.65), 1.0 - _t_assalto / AVVISO_MEDUSA)
		if _t_assalto <= 0.0:
			sprite.riproduci("punge", true)   # tentacoli tesi verso il basso: la puntura
			_colpo_dato = false
			_colpisci_a_contatto(g, 1, 130.0)
			if _colpo_dato:   # lo schizzo sul punto colpito, poi si stacca e risale
				Effetti.scoppio(get_parent(), g.global_position + Vector2(0, -12), Color(0.9, 0.2, 0.25, 0.95), 10, 60.0, 0.35, -20.0, false,
						1.4, Vector2.UP, 120.0)
			velocity = Vector2(0, -70)
			_t_riposo = RIPOSO_MEDUSA
			_registra_assalto("mossa:puntura", _colpo_dato)
			if _colpo_dato:
				Rapporto.conta("punture_medusa")
				g.applica_stato("rallentato", 2.5)   # riga 31: il veleno della medusa
			var tw := create_tween().set_parallel()
			tw.tween_property(_lume, "energy", LUCE_MEDUSA, 0.6)
			tw.tween_property(_lume, "color", Color(0.6, 0.68, 0.8), 0.6)
			tw.tween_property(sprite, "self_modulate", TINTA_ACQUATICI, 0.6)
	if not sprite.in_corso or sprite.animazione != "punge":
		if sprite.animazione != "nuota":
			sprite.riproduci("nuota")


func avviso_medusa() -> bool:
	return tipo == "medusa" and _t_assalto > 0.0


func _lampadina(scala: float) -> void:
	var punto := _lume.get_node_or_null("Lampadina") as Node2D if is_instance_valid(_lume) else null
	if punto != null:
		punto.scale = Vector2.ONE * scala


func _registra_assalto(nome: String, riuscito: bool) -> void:
	# Come le altre mosse: i conti in Memoria.tattiche (il pesce sceglierà quando scattare, più avanti).
	Memoria.esito_tattica(tipo, nome, riuscito)


func _resta_in_acqua(delta: float) -> void:
	# Non esce mai dall'acqua: né sopra la superficie (da morto ci arriva e galleggia) né oltre i bordi.
	if _acqua.size == Vector2.ZERO:
		return
	var p := global_position + velocity * delta
	var alto := _acqua.position.y + (2.0 if stato == Stato.MORTO else MARGINE_ACQUA)
	if p.y < alto and velocity.y < 0.0:
		velocity.y = 0.0 if stato == Stato.MORTO else absf(velocity.y) * 0.3
	if p.y > _acqua.end.y - MARGINE_ACQUA and velocity.y > 0.0:
		velocity.y = 0.0
	if (p.x < _acqua.position.x + 8.0 and velocity.x < 0.0) or (p.x > _acqua.end.x - 8.0 and velocity.x > 0.0):
		velocity.x = 0.0


# ------------------------------------------------------------------ figure a più pezzi (riga 11b, fase 15.6)

var pezzi_figura: Array = []       # capo: i suoi pezzi (Nemico), uno per posto (null = morto, in attesa di ricrescere)
var _morte_pezzo: Array = []       # capo: quando è morto il pezzo di ogni posto (-1 = vivo)
var _ricresciuti: Array = []       # idra: quante volte è ricresciuta la testa di ogni posto
var capo_figura: Nemico = null     # pezzo: il suo capo
var _t_figura := 0.0


func _prepara_figura() -> void:
	collision_mask = 0   # fermi e senza fisica: non cadono, non spingono
	collision_layer = 0
	_ombra.visible = false
	if tipo == "kraken":
		sprite.visible = false   # il kraken è sotto il pavimento: si vedono solo i tentacoli
		if ombra != null:
			ombra.visible = false
	if tipo in CAPI:
		_bersaglio.set_deferred("monitorable", false)   # invulnerabile finché ha pezzi vivi
		_crea_pezzi.call_deferred()
	else:
		# Il buco nel pavimento da cui esce (tentacolo) o il punto del corpo da cui parte il collo.
		if tipo == "tentacolo":
			sprite.visible = false   # dentro il buco finché non arrivi
			_bersaglio.set_deferred("monitorable", false)
			var buco := Polygon2D.new()
			var punti := PackedVector2Array()
			for i in 14:
				var a := TAU * float(i) / 14.0
				punti.append(Vector2(cos(a) * 21.0 * (0.85 + 0.15 * sin(a * 3.0)), sin(a) * 5.0 + 1.0))
			buco.polygon = punti
			buco.color = Color(0.06, 0.05, 0.07)
			buco.z_index = -1
			buco.show_behind_parent = true
			add_child(buco)
			# Un velo freddo nel fondo del buco e le schegge della lastra rotta davanti alla base (il tentacolo esce da sotto).
			var fondo := Polygon2D.new()
			fondo.polygon = PackedVector2Array([Vector2(-9, 1), Vector2(-4, -1), Vector2(4, -1), Vector2(9, 1), Vector2(4, 3), Vector2(-4, 3)])
			fondo.color = Color(0.22, 0.28, 0.36, 0.55)
			fondo.z_index = -1
			fondo.show_behind_parent = true
			add_child(fondo)
			var caso := RandomNumberGenerator.new()
			caso.seed = hash(id_posto) + int(position.x)
			var schegge := Node2D.new()
			schegge.z_index = 1   # davanti alla base del tentacolo
			for k in 7:
				var x := -22.0 + k * 7.0 + caso.randf_range(-1.5, 1.5)
				var h := caso.randf_range(2.0, 5.0)
				var w := caso.randf_range(3.5, 6.0)
				var pietra := Polygon2D.new()
				pietra.polygon = PackedVector2Array([Vector2(x, 3), Vector2(x + w * 0.2, 3 - h), Vector2(x + w * 0.8, 3 - h - caso.randf_range(-1.0, 1.0)), Vector2(x + w, 3)])
				pietra.color = Color(0.46, 0.44, 0.5).darkened(caso.randf_range(0.0, 0.25))
				schegge.add_child(pietra)
			add_child(schegge)
			# Crepe nella lastra attorno al buco: si vede che sotto c'è qualcosa anche quando il tentacolo è dentro.
			var crepe := Node2D.new()
			crepe.z_index = -1
			crepe.show_behind_parent = true
			for k in 5:
				var linea := Line2D.new()
				linea.width = 1.2
				linea.default_color = Color(0.08, 0.07, 0.09)
				var dir := -1.0 if k % 2 == 0 else 1.0
				var x0 := dir * caso.randf_range(18.0, 22.0)
				linea.add_point(Vector2(x0, caso.randf_range(-1.0, 2.0)))
				linea.add_point(Vector2(x0 + dir * caso.randf_range(6.0, 10.0), caso.randf_range(-2.0, 3.0)))
				linea.add_point(Vector2(x0 + dir * caso.randf_range(12.0, 18.0), caso.randf_range(-1.0, 3.0)))
				crepe.add_child(linea)
			add_child(crepe)


func _crea_pezzi() -> void:
	var elenco: Array = PEZZI_FIGURA.get(tipo, [])
	for i in elenco.size():
		pezzi_figura.append(null)
		_morte_pezzo.append(-1.0)
		_ricresciuti.append(0)
		_nasci_pezzo(i, false)


func _nasci_pezzo(i: int, ricresce: bool) -> void:
	var voce: Array = PEZZI_FIGURA[tipo][i]
	var n: Nemico = load("res://script/nemico.gd").new()
	n.tipo = voce[0]
	n.evocato = true   # niente esperienza né bottino: li ha il capo
	n.capo_figura = self
	n.position = position + (voce[1] as Vector2)
	n.verso = verso if tipo == "idra" else (1 if i % 2 == 0 else -1)
	n.ondata = ondata
	if has_meta("sotterraneo"):
		n.set_meta("sotterraneo", true)
	n.add_to_group("nemici")
	get_parent().add_child(n)
	if tipo == "idra":
		n.z_index = z_index + (1 if i == 1 else -1)   # la testa di mezzo davanti, le altre dietro il corpo
	pezzi_figura[i] = n
	_morte_pezzo[i] = -1.0
	if ricresce:
		# Una testa nuova esce dal moncone: cresce dal basso, con un getto scuro.
		var piena := n.sprite.scale
		n.sprite.scale = Vector2(piena.x, 0.05)
		n.sprite.create_tween().tween_property(n.sprite, "scale", piena, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Effetti.scoppio(get_parent(), n.global_position + Vector2(0, -6), Color(0.3, 0.34, 0.28, 0.9), 12, 70.0, 0.5, 200.0, false, 1.6)
		Rapporto.conta("teste_ricresciute")


func pezzi_vivi() -> int:
	var vivi := 0
	for n: Variant in pezzi_figura:
		if is_instance_valid(n) and (n as Nemico).stato != Stato.MORTO:
			vivi += 1
	return vivi


func _capo(delta: float) -> void:
	velocity = Vector2.ZERO
	_t_figura += delta
	if pezzi_figura.is_empty():
		return
	for i in pezzi_figura.size():
		var n: Variant = pezzi_figura[i]
		var morto := not is_instance_valid(n) or (n as Nemico).stato == Stato.MORTO
		if morto and _morte_pezzo[i] < 0.0:
			_morte_pezzo[i] = _t_figura
	var vivi := pezzi_vivi()
	if vivi == 0:
		# Tutti i pezzi tagliati: la figura muore (bottino, esperienza e memoria come un nemico qualsiasi).
		vita = 0
		_ultima_arma = "mischia"
		_muori(0.0)
		if tipo == "idra":
			Effetti.cenere(get_parent(), global_position + Vector2(0, -20), 48)
		return
	if tipo == "idra":
		# Ogni testa tagliata ricresce una volta, se nel frattempo non sono state tagliate tutte.
		for i in pezzi_figura.size():
			if _morte_pezzo[i] < 0.0:
				continue
			_moncone(i, true)
			var manca: float = RICRESCITA_IDRA - (_t_figura - float(_morte_pezzo[i]))
			var ferita := (_monconi[i] as Node).get_node("Ferita") as Polygon2D
			var luce_m := (_monconi[i] as Node).get_node("Luce") as PointLight2D
			if _ricresciuti[i] == 0 and manca < 2.0:
				# Sta per ricrescere: la ferita pulsa forte di cremisi e gocciola (il segnale: è ora di allontanarsi).
				var battito := absf(sin(_t_figura * 6.0))
				ferita.color = Color(0.42, 0.08, 0.12).lerp(Color(0.85, 0.2, 0.24), battito)
				luce_m.energy = 1.2 * battito
				(_monconi[i] as Node2D).scale = Vector2.ONE * (1.0 + 0.12 * battito)
				if Engine.get_physics_frames() % 20 == 0:
					Effetti.scoppio(get_parent(), (_monconi[i] as Node2D).global_position + Vector2(0, -26), Color(0.7, 0.12, 0.16, 0.9),
							3, 30.0, 0.5, 260.0, false, 1.2, Vector2.UP, 40.0)
			if _ricresciuti[i] == 0 and manca <= 0.0:
				_ricresciuti[i] = 1
				_moncone(i, false)
				_nasci_pezzo(i, true)


func _radicato(g: Giocatore, dx: float, dy: float) -> void:
	# Fermo dove è nato: guarda chi gioca e, quando è a portata, lo sferza (tentacolo) o lo morde (testa).
	velocity = Vector2.ZERO
	if g == null:
		return
	if tipo == "tentacolo":
		# Esce dal buco quando arrivi (mai se ci sei sopra), rientra quando te ne vai.
		if not _emerso:
			if absf(dx) < 190.0 and absf(dx) > 26.0 and absf(dy) < 90.0:
				emergi()
			return
		if absf(dx) > 340.0 and _t_ricarica <= 0.0:
			_rientra()
			return
	if absf(dx) > 2.0:
		verso = 1 if dx > 0.0 else -1
	if sprite.animazione != "fermo":
		sprite.riproduci("fermo")
	if stato != Stato.INSEGUE:
		_cambia(Stato.INSEGUE)
	var portata := float(_dati["portata"])
	if _t_ricarica <= 0.0 and absf(dx) < portata and dy > -70.0 and dy < 30.0 and _posto_per_attaccare():
		var scelte: Array = MosseNemici.attive(tipo, 0, 1, [], _caso)
		var m: String = MosseNemici.preferita(scelte, Memoria.tattiche.get(tipo, {}), _caso, tipo)
		_inizia_attacco(false, false, false, m)
		_t_ricarica = 1.1 + _caso.randf() * 0.6


var _emerso := false       # tentacolo: fuori dal buco (dentro non si vede e non si colpisce)
var _monconi := {}         # idra: posto -> moncone disegnato mentre la testa ricresce


func nascosto() -> bool:
	return (tipo == "tentacolo" and not _emerso and stato != Stato.MORTO) or (tipo in CAPI and pezzi_vivi() > 0)


func emergi() -> void:
	if _emerso or stato == Stato.MORTO:
		return
	_emerso = true
	sprite.visible = true
	_bersaglio.set_deferred("monitorable", true)
	var piena := sprite.scala_base
	sprite.scale = Vector2(piena.x, piena.y * 0.05)
	sprite.create_tween().tween_property(sprite, "scale", piena, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -2), Color(0.45, 0.42, 0.4, 0.9), 12, 90.0, 0.45, 260.0, false,
			1.8, Vector2.UP, 50.0)   # schegge della lastra
	_t_ricarica = 0.5   # appena uscito non colpisce subito: si vede prima
	Rapporto.conta("tentacoli_emersi")


func _rientra() -> void:
	_emerso = false
	_bersaglio.set_deferred("monitorable", false)
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "scale", Vector2(sprite.scala_base.x, sprite.scala_base.y * 0.05), 0.35)
	tw.tween_callback(func() -> void: sprite.visible = false)


func _muori_pezzo() -> void:
	# Un pezzo che muore non torna dritto: il tentacolo rientra nel buco, il collo dell'idra si affloscia nel corpo.
	var tw := sprite.create_tween().set_parallel()
	tw.tween_property(sprite, "scale", Vector2(sprite.scala_base.x * 1.1, sprite.scala_base.y * 0.08), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(sprite, "modulate", Color(0.35, 0.3, 0.32, 1.0), 0.7)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -20), Color(0.55, 0.12, 0.16, 0.9), 10, 70.0, 0.5, 220.0, false, 1.6)


func _moncone(i: int, mostra: bool) -> void:
	# Idra: al posto della testa tagliata il moncone del collo (stesso tono, contorno scuro) con la carne aperta cremisi,
	# che pulsa forte e gocciola prima della ricrescita.
	if not mostra:
		if _monconi.has(i):
			(_monconi[i] as Node).queue_free()
			_monconi.erase(i)
		return
	if _monconi.has(i):
		return
	var m := Node2D.new()
	var forma := PackedVector2Array([Vector2(-7, 2), Vector2(-6, -14), Vector2(-5, -26), Vector2(-2, -23), Vector2(0, -28),
			Vector2(3, -24), Vector2(5, -27), Vector2(6, -14), Vector2(7, 2)])
	var contorno := Polygon2D.new()
	var piu_grande := PackedVector2Array()
	for p: Vector2 in forma:
		piu_grande.append(p * 1.18 + Vector2(0, 0.5))
	contorno.polygon = piu_grande
	contorno.color = Color(0.05, 0.05, 0.05)
	var base := Polygon2D.new()
	base.polygon = forma
	base.color = Color(0.11, 0.12, 0.11)   # colori dello schermo (senza luci): sotto la sua luce rossa diventava un blocco chiaro
	m.material = Catena.materiale()
	for n: CanvasItem in [contorno, base]:
		n.use_parent_material = true
	var ferita := Polygon2D.new()
	ferita.polygon = PackedVector2Array([Vector2(-5, -23), Vector2(-4, -26), Vector2(-2, -24), Vector2(0, -27), Vector2(3, -24),
			Vector2(5, -26), Vector2(5, -22), Vector2(0, -20)])
	ferita.color = Color(0.42, 0.08, 0.12)
	ferita.name = "Ferita"
	ferita.use_parent_material = true
	var luce := Effetti.luce(Color(0.95, 0.18, 0.22), 22.0, 0.0, 10.0)
	luce.name = "Luce"
	luce.position = Vector2(0, -24)
	m.add_child(contorno)
	m.add_child(base)
	m.add_child(ferita)
	m.add_child(luce)
	m.position = (PEZZI_FIGURA[tipo][i][1] as Vector2)
	m.show_behind_parent = true   # esce dal dorso come i colli, non sta davanti al corpo
	add_child(m)
	_monconi[i] = m


var _contorno_rosso := false   # gigante: contorno cremisi mentre carica il pugno o lo schianto
var _passo_gigante := -1
const TESTA_IDRA := Vector2(-13, -58)   # dove sta la testa nella posa da fermo (foglio collo_idra, che guarda a sinistra)
var _luce_testa: PointLight2D


func _bagliore_testa(k: float) -> void:
	if _luce_testa == null:
		_luce_testa = Effetti.luce(Color(0.95, 0.18, 0.22), 26.0, 0.0, 12.0)
		add_child(_luce_testa)
	# Il foglio guarda a sinistra quando sprite.flip_h è falso: la testa sta dalla parte del verso.
	_luce_testa.position = Vector2(-TESTA_IDRA.x * float(verso), TESTA_IDRA.y)
	_luce_testa.energy = 2.2 * k


# ------------------------------------------------------------------ arpia (ROADMAP riga 11d)
# Corpo d'uccello (Mesh2Motion, CC0) con la testa di una donna (Quaternius): l'arpia antica. Dorme appollaiata, si alza
# in volo quando ti vede e gira sopra di te. La picchiata ha il suo segnale: si ferma, alza le ali e grida, gli occhi si
# accendono di cremisi; alla fine del grido la linea è fissata e scende dritta (si evita rotolando o scattando via).
# Dopo la picchiata risale piano: è il momento di colpirla. Da vicino graffia con gli artigli; cresciuta lancia un
# ventaglio di piume (piume) e ripete la picchiata dall'altra parte senza risalire (doppia, la sua firma).

const ARPIA_SOPRA := 92.0        # quanto sta sopra il centro di chi gioca mentre gira
const ARPIA_LATO := 84.0         # quanto sta di lato
const ARPIA_RISALITA := 70.0     # velocità della risalita dopo la picchiata: lenta, scoperta
const ARPIA_ARTIGLI_LATO := 38.0   # da che distanza di lato graffia (non entra nel corpo di chi gioca)
const ARPIA_OCCHI := Vector2(18, -6)   # dove stanno gli occhi nel foglio (che guarda a destra), dal centro del corpo
var _picchiate_di_fila := 0
var _t_piume := 0.0
var _t_doppia := 0.0
var _luce_strido: PointLight2D
var _piume_lanciate := false


func _arpia(g: Giocatore, delta: float, dx: float, dy: float, allerta: bool) -> void:
	_t_piume = maxf(0.0, _t_piume - delta)
	_t_doppia = maxf(0.0, _t_doppia - delta)
	match stato:
		Stato.DORME:
			velocity = Vector2.ZERO
			if g != null and ((absf(dx) < 200.0 and absf(dy) < 160.0 and _vede(g)) or (allerta and absf(dx) < 240.0)):
				_cambia(Stato.RISVEGLIO)
				sprite.riproduci("risveglio", true)
				Suoni.suona("pipistrello", global_position, -2.0, 0.5)
				Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})
			return
		Stato.RISVEGLIO:
			velocity = velocity.move_toward(Vector2(0, -70), 300.0 * delta)
			if _t_stato >= sprite.durata("risveglio"):
				_bersaglio.set_deferred("monitorable", true)
				_ombra.visible = true
				_fase_volo = "giro"
				_cambia(Stato.INSEGUE)
			return
		Stato.ATTACCO:
			_artigli_arpia(g, delta)
			return
		Stato.LANCIA:
			_piume_arpia(g, delta)
			return
	_t_senza_vista = 0.0 if allerta else _t_senza_vista + delta
	if g == null or (_t_senza_vista > 4.0 and _fase_volo == "giro"):
		sprite.riproduci("vola")
		_vola_verso(_casa + Vector2(sin(_t_tattica * 0.9) * 60.0, -30.0 + cos(_t_tattica * 1.7) * 10.0), 70.0, delta)
		return
	stato = Stato.INSEGUE
	if tattica == "":
		_scegli_tattica()
	var corpo := g.global_position + Vector2(0, -22)
	match _fase_volo:
		"strido":
			velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			sprite.riproduci("strido")
			var dati_s := MosseNemici.mossa(tipo, mossa)
			var dur := float(dati_s.get("strido", 0.6))
			_accendi_occhi(clampf(_t_stato / dur, 0.0, 1.0))
			if _t_stato >= dur:
				# La linea si fissa alla fine del grido e va oltre chi gioca: chi si sposta in tempo la evita.
				var punto := corpo + Vector2(g.velocity.x * 0.12, 0.0)
				var dir := (punto - global_position).normalized()
				if dir == Vector2.ZERO:
					dir = Vector2(verso, 1.0).normalized()
				_meta_volo = global_position + dir * (global_position.distance_to(punto) + 70.0)
				_fase_volo = "scende"
				_colpo_dato = false
				_accendi_occhi(0.0)
				_cambia(Stato.INSEGUE)
				Rapporto.conta("mossa_" + mossa)
		"scende":
			sprite.riproduci("picchiata")
			var dati_p := MosseNemici.mossa(tipo, "picchiata")
			var dir := (_meta_volo - global_position)
			velocity = dir.normalized() * float(dati_p.get("velocita", 330.0)) if dir.length() > 6.0 else Vector2.ZERO
			if dir.x != 0.0:
				verso = 1 if dir.x > 0.0 else -1
			# Punta su chi gioca: il corpo si inclina lungo la linea della picchiata (artigli avanti).
			var dir_vista := dir if verso > 0 else -dir
			sprite.rotation = clampf(dir_vista.angle(), -1.1, 1.1)
			_colpisci_a_contatto(g, int(dati_p.get("danno", 2)), float(dati_p.get("spinta", 240.0)))
			if _t_stato > 1.4 or dir.length() < 8.0 or _colpo_dato or is_on_floor() or is_on_wall() or is_on_ceiling():
				sprite.rotation = 0.0
				Memoria.esito_tattica(tipo, "mossa:" + mossa, _colpo_dato)
				if is_on_floor() or is_on_wall():
					Effetti.scoppio(get_parent(), global_position + Vector2(0, 8), Color(0.62, 0.58, 0.55, 0.8), 8, 60.0, 0.35, 60.0,
							false, 1.2, Vector2.UP, 60.0)
				if ha_mossa("doppia") and _t_doppia <= 0.0 and _picchiate_di_fila == 0 and not _colpo_dato:
					# La firma: non risale, grida ancora (più breve) e riparte dall'altra parte.
					_picchiate_di_fila = 1
					_t_doppia = float(MosseNemici.mossa(tipo, "doppia").get("attesa", 6.0))
					mossa = "doppia"
					_fase_volo = "strido"
					velocity = Vector2(0, -60)
					Suoni.suona("pipistrello", global_position, -1.0, 0.45)
				else:
					_picchiate_di_fila = 0
					mossa = "picchiata"
					_fase_volo = "risale"
					velocity = Vector2(-verso * 0.8, -0.6) * ARPIA_RISALITA   # frena di colpo e si stacca da chi gioca: resta lì, scoperta
				_cambia(Stato.INSEGUE)
		"risale":
			sprite.riproduci("vola")
			var su := Vector2(global_position.x - verso * 30.0, corpo.y - ARPIA_SOPRA)
			_vola_verso(su, ARPIA_RISALITA, delta)
			if global_position.y < corpo.y - ARPIA_SOPRA + 14.0 or _t_stato > 1.8:
				_fase_volo = "giro"
				_t_ricarica = maxf(0.9, 1.8 - 0.15 * potere)
				_cambia(Stato.INSEGUE)
		_:
			sprite.riproduci("vola")
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			var lato := -g.verso if tattica == "aggira" else (-1 if dx > 0.0 else 1)
			var posto := corpo + Vector2(lato * ARPIA_LATO, -ARPIA_SOPRA + sin(_t_tattica * 2.4) * 8.0)
			_vola_verso(posto, float(_dati["corsa"]) * 0.45, delta)
			if global_position.distance_to(posto) >= 40.0:
				_t_bloccato += delta
			else:
				_t_bloccato = 0.0
			var vicino := corpo - global_position
			if _t_ricarica <= 0.0 and absf(vicino.x) < 44.0 and absf(vicino.y) < 36.0:
				_inizia_artigli()   # chi le arriva sotto (o salta fino a lei) viene graffiato
				return
			var pronto := _t_ricarica <= 0.0 and (global_position.distance_to(posto) < 40.0 or _t_bloccato > 1.4)
			if not pronto or not _vede(g):
				return
			if ha_mossa("piume") and _t_piume <= 0.0 and _caso.randf() < 0.4:
				_inizia_piume()
				return
			var scoperto := _t_finestra > 0.0 or g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.TIRO, Giocatore.Stato.USA, Giocatore.Stato.CARICA]
			if tattica != "attesa" or scoperto or _t_tattica > 3.0:
				_inizia_strido()


func _inizia_strido() -> void:
	mossa = "picchiata"
	_picchiate_di_fila = 0
	_fase_volo = "strido"
	_t_bloccato = 0.0
	_cambia(Stato.INSEGUE)
	Suoni.suona("pipistrello", global_position, -1.0, 0.5)   # il grido: si sente prima che scenda


func strido_in_corso() -> bool:
	# Per il bot e le prove: sta gridando, la picchiata arriva alla fine del grido.
	return tipo == "arpia" and _fase_volo == "strido" and stato == Stato.INSEGUE


func in_picchiata() -> bool:
	return tipo == "arpia" and _fase_volo == "scende" and stato == Stato.INSEGUE


func _accendi_occhi(k: float) -> void:
	# Il segnale della picchiata: gli occhi si accendono di cremisi mentre grida (senza luci: si vede anche al buio).
	if _luce_strido == null:
		if k <= 0.0:
			return
		_luce_strido = Effetti.luce(Color(0.95, 0.16, 0.2), 30.0, 0.0, 12.0)
		add_child(_luce_strido)
	_luce_strido.position = Vector2(ARPIA_OCCHI.x * float(verso), ARPIA_OCCHI.y)
	_luce_strido.energy = 2.6 * k
	sprite.self_modulate = Color.WHITE.lerp(Color(1.35, 0.85, 0.88), k * (0.6 + 0.4 * absf(sin(_t_stato * 16.0))))


func _inizia_artigli() -> void:
	mossa = "artigli"
	_colpo_dato = false
	_cambia(Stato.ATTACCO)
	sprite.riproduci("artigli", true)
	Rapporto.conta("mossa_artigli")


func _artigli_arpia(g: Giocatore, delta: float) -> void:
	var tempi := tempi_attacco()
	if g != null:
		# Graffia di lato e dall'alto, senza entrare nel corpo di chi gioca (revisione 0.1.71).
		var lato := -1.0 if g.global_position.x > global_position.x else 1.0
		var posto := g.global_position + Vector2(lato * ARPIA_ARTIGLI_LATO, -40.0)
		_vola_verso(posto, 160.0, delta)
		verso = -int(lato)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	var dati_a := MosseNemici.mossa(tipo, "artigli")
	if _t_stato >= float(tempi[1]) and _t_stato - delta < float(tempi[1]):
		_graffio_arpia()
	# Gli artigli si accendono di cremisi fino al colpo, come chele e pugni.
	var k := clampf(_t_stato / maxf(0.01, float(tempi[1])), 0.0, 1.0)
	sprite.self_modulate = Color.WHITE.lerp(Color(1.4, 0.86, 0.9), k) if _t_stato < float(tempi[1]) else Color.WHITE
	if _t_stato >= float(tempi[1]) and _t_stato <= float(tempi[2]):
		_colpisci_a_contatto(g, int(dati_a.get("danno", 1)), float(dati_a.get("spinta", 140.0)))
	if _t_stato >= float(tempi[0]):
		sprite.self_modulate = Color.WHITE
		Memoria.esito_tattica(tipo, "mossa:artigli", _colpo_dato)
		_fase_volo = "risale"
		_t_ricarica = 0.8
		_cambia(Stato.INSEGUE)


func _graffio_arpia() -> void:
	# Tre righe chiare d'artiglio dove arrivano le zampe (senza luci: si leggono anche al buio).
	var segno := Node2D.new()
	segno.z_index = 6
	segno.position = global_position + Vector2(verso * 14.0, 22.0)
	for k in 3:
		var riga := Line2D.new()
		var x := (float(k) - 1.0) * 5.0
		riga.points = PackedVector2Array([Vector2(x - verso * 6.0, -10.0), Vector2(x + verso * 8.0, 12.0)])
		riga.width = 2.0
		riga.default_color = Color(0.95, 0.88, 0.86, 0.95)
		riga.material = Catena.materiale()
		segno.add_child(riga)
	get_parent().add_child(segno)
	var tw := segno.create_tween()
	tw.tween_property(segno, "modulate:a", 0.0, 0.3)
	tw.tween_callback(segno.queue_free)


func _inizia_piume() -> void:
	mossa = "piume"
	_piume_lanciate = false
	_t_piume = float(MosseNemici.mossa(tipo, "piume").get("attesa", 5.0))
	_cambia(Stato.LANCIA)
	sprite.posa("piume", 0.0)   # ali spalancate e ferme: il segnale, poi il colpo d'ali
	Suoni.suona("pipistrello", global_position, -4.0, 0.7)


func _piume_arpia(g: Giocatore, delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	var dati_p := MosseNemici.mossa(tipo, "piume")
	var tempi: Array = dati_p.get("tempi", [0.75, 0.5, 0.75])
	var ferma := float(dati_p.get("ferma", 0.25))
	if _t_stato < ferma:
		sprite.self_modulate = Color.WHITE.lerp(Color(1.25, 1.2, 1.15), absf(sin(_t_stato * 24.0)) * 0.6)
	elif _t_stato - delta < ferma:
		sprite.self_modulate = Color.WHITE
		sprite.riproduci("piume", true)
	# Le ali si aprono all'indietro (il segnale), poi un colpo d'ali lancia il ventaglio verso chi gioca.
	if not _piume_lanciate and _t_stato >= float(tempi[1]):
		_piume_lanciate = true
		var mira := (g.global_position + Vector2(0, -18)) if g != null else global_position + Vector2(verso * 100.0, 80.0)
		var dir := (mira - global_position).normalized()
		var n := int(dati_p.get("piume", 3))
		for i in n:
			var a := (float(i) - float(n - 1) * 0.5) * 0.22
			var p := Proiettile.new()
			p.tipo = "piuma"
			p.danno = int(dati_p.get("danno", 1))
			p.position = global_position + dir * 12.0
			p.velocita = dir.rotated(a) * float(dati_p.get("velocita", 210.0))
			p.autore = self
			p.tattica = "mossa:piume"
			get_parent().add_child(p)
		Suoni.suona("sfera_nemica", global_position, -6.0, 1.4)
		Rapporto.conta("mossa_piume")
	if _t_stato >= float(tempi[0]):
		_fase_volo = "giro"
		_t_ricarica = 0.8
		_cambia(Stato.INSEGUE)


# ------------------------------------------------------------------ ambiente come arma (ROADMAP riga 15)

const SPINTO_PER := 1.2          # secondi dopo un tuo colpo in cui trappole, acqua e cadute contano come critico
const CADUTA_CRITICA := 110.0    # px di caduta che fanno male a chi è stato spinto giù
const VISTA_AL_BUIO := 0.65      # lontano dalle torce accese i nemici vedono meno
var _t_spinto := 0.0
var _y_terra := INF
var _in_acqua_spinto := false


func spinto_da_chi_gioca() -> bool:
	return _t_spinto > 0.0


func critico_ambiente(danno: int, dove: Vector2, causa: String) -> void:
	# Spinto in una trappola, in acqua o giù di sotto da un tuo colpo: fa molto più male, e si vede e si sente.
	_t_spinto = 0.0
	if String(nemesi.get("evita", "")) == causa:
		# Riga 26: la nemesi che ci è già morta non ci ricasca: un colpo qualunque, niente critico.
		Rapporto.conta("vendette_ambiente")
		subisci(1, dove, 30.0, "trappola")
		return
	_causa_ambiente = causa
	Rapporto.conta("critici_ambiente")
	Rapporto.conta("critici_" + causa)
	Effetti.scoppio(get_parent(), dove, Color(0.95, 0.85, 0.6, 0.95), 12, 90.0, 0.35, 120.0, true, 1.4)
	Suoni.suona("colpo_pesante", dove, -2.0)
	subisci(danno, dove, 60.0, "trappola", {"critico": true})


func _vista_efficace(g: Giocatore) -> float:
	var vista := float(_dati["vista"])
	var st := get_parent() as Stanza
	if st != null and is_instance_valid(g) and not st.illuminato(g.global_position) and not st.illuminato(global_position):
		vista *= VISTA_AL_BUIO
	if Crescita.reliquia == "occhio_chiuso":
		vista *= 0.8   # riga 30
	return vista

