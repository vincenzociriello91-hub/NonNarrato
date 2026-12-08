class_name Bot
extends Node
# Il bot di prova: gioca da solo la stanza come farebbe chi gioca (corsa, salti, colpi, cassa,
# barili, nemici, cunicolo, piattaforme, schivate, tasti a schermo, menu, poi la galleria con leve,
# trappole, montacarichi, lastre che crollano, enigmi e forzieri), prova ogni gruppo di mosse,
# ogni azione del menu, molti aspetti e le tre qualità, e misura la fluidità di ogni fase.
# Alla fine rimette impostazioni e aspetto di chi gioca e salva il rapporto (che finisce in
# Download/NonNarrato_report e da lì su Drive). Sul telefono poi chiude il gioco.
# Lo usa anche la prova automatica sul computer (test/prova.gd).

signal finito(falliti: int)
signal _mai                                 # non arriva mai: tiene ferma la sequenza dopo uno stop

const SEGNO := "user://bot_in_corso.txt"   # stato di chi gioca, se il gioco si chiude a metà
const AZIONI: Array[String] = ["sinistra", "destra", "su", "giu", "salta", "attacca", "rotola", "schiva", "afferra", "tira", "cambia_arma"]
const LENTO_MS := 33.4                      # sotto i 30 FPS
const MOLTO_LENTO_MS := 50.0                # sotto i 20 FPS

var chiudi_alla_fine := true     # sul telefono: chiude il gioco dopo aver salvato il rapporto
var scritta := true              # la scritta "Bot in azione" in alto
var cartella_foto := ""          # solo nelle prove sul computer
var solo_fasi: Array = []        # fa soltanto queste fasi: --fasi= nelle prove sul computer, ["partita"] dal menu o da
                                  # `--bot-partita` (giro "solo partita" sulla Odin, issue #13)
var _sovrapposti := {}            # coppie di corpi uno dentro l'altro adesso: secondi di fila
var _sovrapposti_massimo := 0.0
var _posti_nemici := {}           # dove stava ogni nemico al controllo precedente (0,25 s fa)
var _sul_posto := {}              # nemici che camminano senza spostarsi: secondi di fila
var _sul_posto_massimo := 0.0
var _sul_posto_chi := ""
var _sovrapposti_chi := ""
var durata_partita := DURATA_PARTITA   # `--durata-partita=N` (issue #27: confronto dei renderer sul computer, dove il disegno software è lento)
var foto_ogni := 0               # solo nelle prove: una foto ogni N fotogrammi ("controllo da giocatore")
var falliti := 0
var controlli: Array = []
var fasi: Array = []
var in_corso := false
var fase_nome := ""

var _principale: Node
var _fase := {}
var _etichetta: Label
var _stato_utente := {}
var _fermato := false
var _inizio_ms := 0
var _scatti := 0
var _numero_fase := 0
var _nav: Navigatore
var _caso := RandomNumberGenerator.new()
var _combatte_minacce := true    # per strada affronta i nemici svegli vicini
var _arrampicate := 0              # pareti salite (sotterraneo)
var _riposi_mensola := 0           # soste sulle mensole per riprendere fiato
var _respiro_minimo := 100.0       # il respiro più basso durante le nuotate
var _foto_acqua := false
var _in_combattimento := false
var _difese := {}                # schivata -> [prove, riuscite]
var _passaggi := {}              # modo di muoversi -> volte
var _morti_impreviste := 0
var _memoria_bot := {}
var _attese_trappole := 0        # quante volte ha aspettato il momento giusto davanti a una trappola
var _difese_in_cammino := 0      # frecce e sfere schivate mentre camminava
var _tesori_bot := {}
var _piastre_saltate := 0
var _alle_spalle := 0            # volte che è passato alle spalle del bestione
var _tana_vista := false         # il ghoul sotto terra che si sta evitando è già contato
var _ombra_vista := false        # il mago sparito che si sta aspettando è già contato
var _contro_mosse := {}          # risposte alle mosse dei nemici (parate, rotolate) per il rapporto
var _usa_tiri := true            # spento quando una fase vuole provare il corpo a corpo
var _fase_interrotta := false
var _pericolo_da_chi: Nemico = null
var _esito_ondate := {}
var _ondate_permesse := false
var seme := 0                    # 0 = a caso (sul telefono ogni partita è diversa); la prova sul computer ne fissa uno
var _in_partita := false         # nella partita libera i controlli delle vecchie fasi diventano risultati, non errori
var _esiti_partita := {}
var _dettagli_partita := {}   # perché un esito della partita non è riuscito (prima il rapporto diceva solo "falso")
var _umore := {}                 # carattere di questa partita: coraggio, prudenza, curiosità, avidità
var _diario: Array = []          # gli obiettivi scelti, in ordine (finisce nel rapporto)
var _obiettivi := {}             # nome -> [scelto, riuscito]: il bot ricorda cosa gli riesce
var _visitate := {}
var _armi_provate := {}
var _pericolosi := {}            # tipo di nemico -> quante volte l'ha ucciso: ne terrà conto
var _stallo_massimo := 0.0
var _obiettivi_storici := {}
var _partita_finale := {}
var _t_fermo := 0.0
var _fermate: Array = []
var _ultimo_posto := Vector2.ZERO
var _obiettivo_ora := ""
var _esito_armi := {}            # tipo di nemico -> famiglia d'arma -> [combattimenti, vinti]
var _pacchi_ignorati := {}        # oggetti a terra che non si è riusciti a prendere: lasciati stare per un po'
var _ignorati := {}              # nemici che non si riesce a raggiungere: lasciati stare per un po'
var _ignorati_volte := {}         # quante volte un nemico è stato lasciato stare: ogni volta si aspetta di più (fino a 6 volte)

const MORTI_PER_INVINCIBILE := 4    # riga 48a (Vincenzo): se il bot muore troppo o resta indietro diventa invincibile (con 8 arrivava a 905 s e non finiva)
const META_SENZA_ONDATE := 0.28      # ...o se a un quarto del tempo non ha superato la prima ondata (come nel gioco dei Varchi)
const META_INDIETRO := 0.3           # ...o se a quasi un terzo del tempo non è ancora invincibile: la partita deve arrivare in fondo con tempo di scorta (62e)
const DURATA_PARTITA := 3000.0   # 11.3/62e: la partita finisce dopo livelli, rifugio e portale; questo è solo il tetto (secondi di gioco; la 0.1.145 lo alza da 2400: giri puliti finivano fra 1750 e 2400 s)
const DOPO_IL_SOGNO := 120.0     # a sogno completato, ancora al massimo tanto per ciò che non ha visto o usato
const PARTITA_BOT := "user://bot_partita.cfg"   # il sogno del bot: quello di chi gioca non si tocca mai
const MOSSE_DA_USARE := ["ROTOLATA", "SCHIVATA", "SCAVALCO", "PRESA", "TIRO", "PARATA", "ARRAMPICATA", "NUOTO", "CARICA"]
var _copertura := {}             # 11.3: cosa ha visto e usato nella partita completa (gruppo -> nome -> volte)
var _attesi := {}                # cosa c'era da vedere e da usare (gruppo -> nome -> true), anche dalle stanze dei sogni nuovi
var _saltati := {}               # gruppo/nome -> perché non l'ha visto o usato (quando lo sa)
var _contati := {}               # id di nemici e tiri già contati
var _posti_iniziali := {}        # id di casse -> dove stavano all'inizio
var _lati := {}                  # trappola -> [visto a sinistra, visto a destra]
var _tentativi_scoperta := {}    # zona -> tentativi falliti di arrivarci
var _partita_di_chi_gioca := ""  # percorso del salvataggio di chi gioca (rimesso alla fine)
var _salvataggio_prima := ""     # il file del sogno di chi gioca com'era all'inizio (deve restare uguale)
var _salvataggio_di_chi_gioca := ""   # il suo percorso, per il controllo finale
var _dal_titolo := ""            # come è entrato dalla schermata iniziale ("tocco", "tasto") o "" se non ci è riuscito
var _cambi_dal_menu := 0
var _sogni_giocati := 0
var _invincibile_da := -1.0   # riga 48a: da quando (secondi della partita) il bot è invincibile; -1 = mai
var _sogni_completati := 0
var _fine_partita := ""
var _pozioni_inizio := {}
var _armi_inizio := {}
var _bersaglio_ora := ""          # il nemico che si sta combattendo adesso (per capire da chi arrivano i colpi, fase 11.6)
var _vita_vista := 0
var _colpi_visti := 0             # colpi subiti già registrati in _ferite (dal contatore del rapporto, a ogni fotogramma)
var _ferite: Array = []           # per ogni colpo subito nella partita: obiettivo, bersaglio, chi ha colpito
var _sotto_tiro: Array = []       # riga 46: [tiratore, fotogramma] dell'ultimo colpo da lontano (per mettersi al riparo)
var _tempo_inizio_partita := 0.0
# Prove tecniche: l'ordine cambia a ogni giro (ordine_prove), il bot non ripete mai la stessa sequenza.
const PROVE := ["movimento", "oggetti", "tasti_a_schermo", "qualita", "menu_e_aspetto", "mosse_in_partita",
		"ambiente", "sotterraneo", "bottino", "armi_da_mischia", "armi_a_distanza", "colpi", "livello", "rifugio"]
const NOMI_PROVE := {"movimento": "movimento", "oggetti": "casse e barili", "tasti_a_schermo": "tasti a schermo",
		"qualita": "grafica", "menu_e_aspetto": "menu e aspetto", "mosse_in_partita": "gruppi di mosse",
		"ambiente": "trappole e passaggi", "sotterraneo": "sotterraneo", "bottino": "forzieri e bottino",
		"armi_da_mischia": "armi da mischia", "armi_a_distanza": "armi a distanza", "colpi": "colpi caricati e parate",
		"livello": "livello costruito", "rifugio": "ritorno al rifugio"}
# Colpi che si sentono (0.1.43): quanto spesso il bot prova le mosse nuove (poi conta com'è andata, per tipo di nemico).
const CONTATORI_MOSSE_NEMICI := {"schivata": "balzi_nemici", "parata": "parate_nemici", "fendente": "mossa_fendente",
		"rotolata": "mossa_rotolata", "stoccata": "mossa_stoccata", "carica di spalla": "preparazioni_carica",
		"colpo di scudo": "mossa_colpo_scudo", "mazzata": "mossa_mazzata", "passo d'ombra": "mossa_passo_ombra",
		"sfera che insegue": "mossa_sfera_cercante", "colonna di luce": "mossa_colonna", "salto indietro tirando": "mossa_salto_indietro",
		"chiodi a terra": "mossa_chiodi", "tiro mirato": "mossa_mira", "artigliata": "mossa_artigliata",
		"tana sotto terra": "mossa_tana", "frenesia": "mossa_frenesia"}
const VOGLIA_TIRO_OMBRA := 0.5       # contro il mago che sparisce: tirargli da lontano invece di rincorrerlo
const VOGLIA_ALLE_SPALLE := 0.4       # contro chi para: rotolargli attraverso e colpirlo alle spalle
const VOGLIA_CARICATO_PARATA := 0.5    # contro chi para (lo scheletro con lo scudo alzato): il colpo pieno rompe la guardia
const VOGLIA_CARICATO_BESTIONE := 0.35 # contro il bestione da davanti: in alternativa alla magia e al rotolo alle spalle
const VOGLIA_CARICATO_SCOPERTO := 0.25 # contro chi non può colpire subito (dorme, gira le spalle, ricarica)
const VOGLIA_CARICATO_STORDITO := 0.35 # su uno stordito con tempo d'avanzo: il colpo pieno fa di più
var _usa_speciali := true
const VOGLIA_SPECIALE := 0.25          # la mossa in più dell'arma (riga 29), quando il nemico è scoperto o lontano dal colpo
const MIRA_PARATA := 0.07              # lo scudo si alza tanto prima che il suo colpo faccia male (finestra perfetta 0,14)
const MIRA_DEVIAZIONE := 0.05          # il proprio colpo arriva tanto prima del suo (finestra della deviazione 0,12)
const ERRORE_PARATA := 0.13            # errore sui tempi da inesperto (secondi, ±); col livello cala, mai sotto il 40%
const ERRORE_DEVIAZIONE := 0.11
var _mosse := {}                 # tipo di nemico -> mossa d'attacco -> [prove, riuscite] (bot_cervello.cfg, mai azzerato)
var _colpi_bot := {}             # questo giro: mosse nuove tentate e riuscite (per il rapporto)
var _ultimo_caricato := {}       # com'è andato l'ultimo colpo caricato (carica al rilascio, bersaglio intero)
const TENTATIVI_PROVA := 4
const BOT_NOIA := 0.7          # nella partita: ogni volta che una scelta compare fra le ultime 3, vale così tanto in meno
# Crescita del bot (come il bot di Minecraft): cinque bravure che salgono con l'esperienza di ogni giro e non
# si azzerano mai. Livello = radice(xp / XP_LIVELLO), massimo 10.
const ABILITA := ["combattere", "schivare", "muoversi", "enigmi", "tirare"]
const XP_LIVELLO := 30.0
const CONTATORI_CRESCITA := ["nemici_uccisi", "tiri_a_segno", "enigmi_risolti", "forzieri_aperti", "colpi_subiti", "morti", "scavalchi",
		"colpi_caricati", "cariche_piene", "parate_perfette", "deviazioni", "esecuzioni", "colpi_su_storditi", "guardie_aperte"]
const CONTATORI_COLPI := ["colpi_caricati", "cariche_piene", "parate_riuscite", "parate_perfette", "deviazioni", "guardie_aperte",
		"guardie_rotte", "esecuzioni", "colpi_su_storditi", "nemici_barcollano"]
var _abilita := {}               # bravura -> xp di sempre
var _cronologia: Array = []      # un riassunto per ogni giro del bot, mai cancellato
var _contatori_inizio := {}
var _crescita_inizio := {}
var _crescita_giro := {}         # xp guadagnata in questo giro (per il rapporto)
var _lotte := 0                  # combattimenti iniziati (per capire se una prova è stata disturbata)
# revisione 62 (08 C-15): colpi e combattimenti che la prova chiede da sé (il mimic del bottino): non disturbano
var _disturbo_voluto := {"colpi": 0, "lotte": 0}
var _in_tentativo := false
var _tentativo: Array = []       # controlli di una prova tecnica in corso: si registrano solo alla fine
var _prove_ripetute := {}
var disturbate: Array = []       # controlli rovinati dai nemici anche all'ultimo tentativo: non verificati, non falliti
var _pause_viste := 0            # nemici trovati in pausa durante il bot: deve restare 0
var _schivate_inizio := 0
const ESPERIENZA_CERVELLO := "user://bot_cervello.cfg"
var _armatura_provata := false   # il primo colpo di spada sul bestione si prova da davanti (come farebbe una persona)
var _trappole_forzate := {}      # trappola -> fino a quando non la si aspetta più (ms)


static func ripara_se_interrotto() -> void:
	# All'avvio: se l'ultima volta il bot non ha finito, rimette impostazioni e aspetto di chi gioca.
	if not FileAccess.file_exists(SEGNO):
		return
	var stato: Variant = str_to_var(FileAccess.get_file_as_string(SEGNO))
	if typeof(stato) == TYPE_DICTIONARY:
		_rimetti(stato)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SEGNO))
	Rapporto.evento("bot_ripristino_dopo_interruzione")


static func _rimetti(stato: Dictionary) -> void:
	var imp: Dictionary = stato.get("impostazioni", {})
	for chiave: String in imp:
		Impostazioni.scrivi(chiave, imp[chiave])
	Equipaggiamento.ripristina_stato(stato.get("aspetto", {}))
	if stato.has("crescita"):
		Crescita.carica()   # revisione 62 (grave 13): prima il percorso del posto giusto, poi lo stato di chi gioca
		Crescita.ripristina_stato(stato["crescita"])   # riga 28: livelli ed essenza di chi gioca restano i suoi
		Crescita.salva()
	# La memoria dei nemici NON si rimette mai com'era: una sola memoria che cresce sempre, con le partite
	# del bot e con quelle di chi gioca (decisione di Vincenzo, 27/11/2026). Un vecchio file con "memoria" si ignora.


static var spettatore := false   # riga 34: il bot gioca la partita a velocità doppia, con le sue scelte scritte in alto

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_principale = get_parent()


func avvia() -> void:
	if in_corso:
		return
	in_corso = true
	_inizio_ms = Time.get_ticks_msec()
	_stato_utente = {"impostazioni": Impostazioni.tutte(), "aspetto": Equipaggiamento.stato(), "crescita": Crescita.stato()}
	_caso.seed = seme if seme != 0 else int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
	_carica_crescita()
	_contatori_inizio = {}
	for nome: String in CONTATORI_CRESCITA + CONTATORI_COLPI:
		_contatori_inizio[nome] = Rapporto.contatore(nome)
	_crescita_inizio = Memoria.crescita()
	_colpi_bot = {"caricati_provati": 0, "caricati_a_segno": 0, "pieni_a_segno": 0, "parate_provate": 0, "deviazioni_provate": 0,
			"storditi_colpiti": 0, "esecuzioni_cercate": 0}
	_schivate_inizio = 0
	for mossa: String in _difese:
		_schivate_inizio += int((_difese[mossa] as Array)[1])
	_nav = Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali())
	_nav.condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
	var f := FileAccess.open(SEGNO, FileAccess.WRITE)
	if f != null:
		f.store_string(var_to_str(_stato_utente))
		f.close()
	Dispositivo.bot_attivo = true
	Effetti.applica_velocita()
	Rapporto.evento("bot_inizio")
	if scritta:
		_crea_scritta()
	_esegui()


func ferma() -> void:
	# Chi gioca ha premuto pausa (o è uscito dal gioco): il bot si ferma e salva quello che ha.
	if not in_corso or _fermato:
		return
	_fermato = true
	_rilascia_tutto()
	_chiudi_fase()
	_verifica("bot fermato da chi gioca", true)
	await _concludi("bot_fermato")


# ------------------------------------------------------------------ aiuti

func _g() -> Giocatore:
	return _principale.stanza.giocatore


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if _fermato:
			await _mai
			return


func _fotogrammi_in_pausa(n: int) -> void:
	# A gioco in pausa i giri della fisica si fermano: conto quelli dello schermo.
	for i in n:
		await get_tree().process_frame
		if _fermato:
			await _mai
			return


func _attendi_in_pausa(secondi: float) -> void:
	await get_tree().create_timer(secondi, true).timeout
	if _fermato:
		await _mai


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
	# Solo i tasti davvero premuti: lasciare e ripremere un tasto nello stesso istante vale come
	# un tocco rapidissimo (per esempio un salto cortissimo).
	for azione in AZIONI:
		if Input.is_action_pressed(azione):
			Input.action_release(azione)


# I messaggi di prova escono solo nella prova e sul computer (build di debug): sul telefono non servono, il rapporto
# dice già tutto (revisione 62, 08 P-05).
func _dica(testo: String, resto: Variant = null) -> void:
	if Dispositivo.in_prova or OS.is_debug_build():
		print(testo if resto == null else testo + str(resto))


func _verifica(nome: String, riuscita: bool, dettaglio: String = "") -> void:
	if _in_partita:
		# Nella partita libera il bot sceglie da sé: quello che riesce o no è un risultato da raccontare.
		_esiti_partita[nome] = riuscita
		if not riuscita and dettaglio != "":
			_dettagli_partita[nome] = dettaglio.left(200)
		if Dispositivo.in_prova:
			_dica("PROVA partita: %s %s %s" % ["riuscito" if riuscita else "non riuscito", nome, dettaglio])
		return
	var c := {"nome": nome, "ok": riuscita, "dettaglio": dettaglio.left(200), "fase": fase_nome,
			"t": snappedf((Time.get_ticks_msec() - _inizio_ms) / 1000.0, 0.1)}
	if _in_tentativo:
		# revisione 62 (08 C-15): i contatori di questo momento, così un disturbo arrivato dopo il controllo non lo nasconde
		c["disturbo"] = _contatori_disturbo()
		_tentativo.append(c)   # prova tecnica: conta solo il tentativo che vale (vedi _prova_tecnica)
		return
	_registra(c)


func _contatori_disturbo() -> Dictionary:
	# Revisione 62 (08 C-15): colpi subiti, morti e combattimenti fin qui, senza quelli che la prova chiede da sé.
	return {"colpi": Rapporto.contatore("colpi_subiti") - int(_disturbo_voluto["colpi"]), "morti": Rapporto.contatore("morti"),
			"lotte": _lotte - int(_disturbo_voluto["lotte"])}


func _disturbata_prima(c: Dictionary, inizio: Dictionary) -> bool:
	# Revisione 62 (08 C-15): un controllo è disturbato solo se il colpo, la morte o il combattimento è arrivato prima di lui.
	var d: Dictionary = c.get("disturbo", {})
	return int(d.get("colpi", 0)) > int(inizio["colpi"]) or int(d.get("morti", 0)) > int(inizio["morti"]) \
			or int(d.get("lotte", 0)) > int(inizio["lotte"])


func _lotta_voluta(n: Nemico) -> void:
	# Revisione 62 (08 C-15): un combattimento che fa parte della prova (il mimic del bottino): i suoi colpi e il suo
	# combattimento non rendono "disturbati" i controlli dopo. Le morti invece contano sempre (la stanza ricomincia).
	var colpi := Rapporto.contatore("colpi_subiti")
	var lotte := _lotte
	await _affronta(n)
	_disturbo_voluto["colpi"] = int(_disturbo_voluto["colpi"]) + Rapporto.contatore("colpi_subiti") - colpi
	_disturbo_voluto["lotte"] = int(_disturbo_voluto["lotte"]) + _lotte - lotte


func _registra(c: Dictionary) -> void:
	c.erase("disturbo")
	_dica("PROVA %s: %s %s" % ["ok" if c["ok"] else "FALLITA", c["nome"], c["dettaglio"]])
	controlli.append(c)
	if not c["ok"]:
		falliti += 1


func _scatta(nome: String) -> void:
	if cartella_foto == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_scatti += 1
	var immagine := get_viewport().get_texture().get_image()
	immagine.save_png(cartella_foto.path_join("%02d_%s.png" % [_scatti, nome]))


func _tocco_schermo(indice: int, dove: Vector2, premuto: bool) -> void:
	# "dove" è in unità dell'interfaccia: lo porto in pixel veri della finestra.
	var fattore := float(get_window().size.x) / maxf(1.0, get_viewport().get_visible_rect().size.x)
	var e := InputEventScreenTouch.new()
	e.index = indice
	e.position = dove * fattore
	e.pressed = premuto
	Input.parse_input_event(e)


func _trascina(indice: int, da: Vector2, a: Vector2) -> void:
	var fattore := float(get_window().size.x) / maxf(1.0, get_viewport().get_visible_rect().size.x)
	var e := InputEventScreenDrag.new()
	e.index = indice
	e.position = a * fattore
	e.relative = (a - da) * fattore
	Input.parse_input_event(e)


# ------------------------------------------------------------------ muoversi come chi gioca
# Niente teletrasporti: il bot si sposta solo premendo i comandi. Il Navigatore sceglie il percorso
# (camminare, saltare, aggrapparsi, scendere, attraversare, rotolare); una cassa sulla strada si
# scavalca; un nemico sveglio vicino si affronta prima di proseguire.

func _guarda(v: int) -> void:
	if _g().verso != v:
		await _tieni("destra" if v > 0 else "sinistra", 2)


func _atterra(massimo: int = 150) -> void:
	for i in massimo:
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO or g.in_acqua or g.aggrappato():
			return   # in acqua o su una parete non si aspetta il pavimento: ci pensa _vai_a
		if g.is_on_floor() and g.stato in [Giocatore.Stato.NORMALE, Giocatore.Stato.ATTACCO]:
			return
		await _fotogrammi(1)


func _rinasci() -> void:
	# Morto per strada: si aspetta il nuovo sogno e si riparte.
	_rilascia_tutto()
	_morti_impreviste += 1
	var sogno: int = _principale.sogno
	for i in 600:
		if _principale.sogno > sogno and not _principale._in_transizione:
			break
		await _fotogrammi(1)
	await _fotogrammi(20)


func _cassa_davanti(v: int) -> bool:
	var g := _g()
	for c: RigidBody2D in get_tree().get_nodes_in_group("casse"):
		var dx := c.global_position.x - g.global_position.x
		if signf(dx) == float(v) and absf(dx) < 28.0 and absf(c.global_position.y - g.global_position.y) < 8.0:
			return true
	return false


func _barile_davanti(v: int) -> Rompibile:
	var g := _g()
	for b: Node in get_tree().get_nodes_in_group("rompibili"):
		var r := b as Rompibile
		if r == null or r.vita <= 0:
			continue
		var dx := r.global_position.x - g.global_position.x
		if signf(dx) == float(v) and absf(dx) < 26.0 and absf(r.global_position.y - g.global_position.y) < 10.0:
			return r
	return null


func _cassa_sotto() -> RigidBody2D:
	var g := _g()
	for c: RigidBody2D in get_tree().get_nodes_in_group("casse"):
		if absf(c.global_position.x - g.global_position.x) < 26.0 and absf(c.global_position.y - 32.0 - g.global_position.y) < 6.0:
			return c
	return null


func _aspetta_marea(v: int, x: float) -> bool:
	# Vero se ha dovuto aspettare: c'è una marea non bassa il cui pozzo sta fra qui e la meta, ed è pericolosa o allaga la
	# stanza (sopra il pavimento). Si aspetta fermi, lontani dal bordo, al massimo 25 s.
	var g := _g()
	for n: Node in get_tree().get_nodes_in_group("maree"):
		var m := n as Marea
		if m == null or m.bassa():
			continue
		var pozzo: Array = m.dati.get("pozzo", [0, 0])
		var x0 := float(pozzo[0]) - 20.0
		var x1 := float(pozzo[1]) + 20.0
		var davanti := (v > 0 and g.global_position.x < x0 and x > x0) or (v < 0 and g.global_position.x > x1 and x < x1)
		var stanza_r: Rect2 = m.dati.get("stanza", Rect2())
		if not davanti or not stanza_r.has_point(g.global_position):
			continue
		if float(m.dati.get("danno", 0)) <= 0.0 and m.livello_acqua > float(m.dati.get("pavimento", 0.0)) + 8.0:
			continue   # acqua non pericolosa sotto il pavimento: si passa (anche a nuoto)
		_rilascia_tutto()
		Rapporto.conta("maree_aspettate")
		for i in 60 * 25:
			await _fotogrammi(1)
			if m == null or not is_instance_valid(m) or m.bassa() or _g().stato == Giocatore.Stato.MORTO:
				break
		return true
	return false


func _cammina_verso(x: float, tolleranza: float = 6.0, massimo: int = 600, scavalca: bool = true) -> bool:
	var fermo := 0
	var ultimo := _g().global_position.x
	for i in massimo:
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO:
			break
		var dx := x - g.global_position.x
		if absf(dx) <= tolleranza + 4.0:
			_rilascia_tutto()
			await _veglia(6)
			return absf(x - _g().global_position.x) <= tolleranza + 8.0
		var v := 1 if dx > 0.0 else -1
		Input.action_release("sinistra" if v > 0 else "destra")
		Input.action_press("destra" if v > 0 else "sinistra")
		# Controllo da capo (riga 17): una corrente o una trazione contro la strada: si tiene l'àncora finché c'è stamina.
		var stanza_c := g.get_parent() as Stanza
		var contro := false
		if g.in_forza and stanza_c != null:
			contro = stanza_c.forza_su(g.global_position, g.in_acqua).x * float(v) < -20.0 and g.stamina > 15.0
		if contro and not Input.is_action_pressed("ancora"):
			Input.action_press("ancora")
			Rapporto.conta("ancora_bot")
		elif not contro and Input.is_action_pressed("ancora"):
			Input.action_release("ancora")
		# Un barile sulla strada (ora è solido): lo si rompe con un colpo.
		var barile := _barile_davanti(v)
		if barile != null and g.is_on_floor() and g.stato == Giocatore.Stato.NORMALE:
			Input.action_release("destra" if v > 0 else "sinistra")
			await _tocca("attacca")
			await _fotogrammi(22)
			continue
		# Una cassa sulla strada: su + direzione per scavalcarla.
		if scavalca and g.is_on_floor() and _cassa_davanti(v):
			Input.action_press("su")
		else:
			Input.action_release("su")
		if i % 10 == 0 and _combatte_minacce and _minaccia() != null:
			_rilascia_tutto()
			return false
		# Una freccia o una sfera in arrivo: prima ci si difende.
		var colpo := _sfera_in_arrivo()
		if colpo != null:
			_difese_in_cammino += 1
			await _schiva_e_conta(colpo)
			continue
		# Una trappola sulla strada: ci si ferma prima e si passa al momento giusto.
		if g.is_on_floor() and await _aspetta_trappola(v, x):
			continue
		# Controllo da capo (riga 16): una marea pericolosa (fuoco) o alta fra qui e la meta: si aspetta che torni bassa.
		if g.is_on_floor() and await _aspetta_marea(v, x):
			continue
		# Una piastra che fa scattare una trappola: la si salta (a meno che non sia proprio la meta).
		if g.is_on_floor() and g.stato == Giocatore.Stato.NORMALE and _piastra_davanti(v, x):
			_piastre_saltate += 1
			Input.action_press("salta")
			await _fotogrammi(14)
			Input.action_release("salta")
			continue
		await _fotogrammi(1)
		if absf(_g().global_position.x - ultimo) < 0.5:
			fermo += 1
		else:
			fermo = 0
		ultimo = _g().global_position.x
		if fermo > 40:
			await _tocca("salta")  # bloccato: prova a saltare
			fermo = 0
	_rilascia_tutto()
	return false


func _vai_a(dove: Vector2, tolleranza: float = 8.0) -> bool:
	for tentativo in 12:
		await _atterra()
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO:
			await _rinasci()
			continue
		if g.in_acqua:
			await _esci_dall_acqua(dove)
			continue
		if g.aggrappato():
			# Ancora su una parete (salita non finita): ci si lascia andare e si riparte da terra.
			await _tieni("sinistra" if g.verso > 0 else "destra", 12)
			await _atterra()
			continue
		var minaccia := _minaccia() if _combatte_minacce else null
		if minaccia != null:
			await _combatti_contro(minaccia)
			continue
		var da := _nav.superficie_di(g.global_position)
		var a := _nav.superficie_per(dove)
		if a == "":
			return false
		if da == "" and _su_mensola():
			# Su una mensola a metà parete (sosta finita male, o caduti sopra): giù attraverso.
			Input.action_press("giu")
			await _tocca("salta")
			await _fotogrammi(12)
			Input.action_release("giu")
			await _atterra()
			continue
		if da == "":
			# Su una cassa: se la meta è più in alto e vicina, si salta da lì; altrimenti si scende.
			var sup: Dictionary = _nav.superfici[a]
			if float(sup["y"]) < g.global_position.y - 4.0 and dove.x > float(sup["x0"]) - 40.0 and dove.x < float(sup["x1"]) + 40.0:
				var v := 1 if dove.x > g.global_position.x else -1
				Input.action_press("salta")
				for i in 70:
					await _fotogrammi(1)
					if _g().velocity.y > -80.0 and not _g().is_on_floor():
						Input.action_press("destra" if v > 0 else "sinistra")
					if i > 6 and _g().is_on_floor():
						break
				_rilascia_tutto()
				await _atterra()
			else:
				# Si scende dalla cassa dalla parte della meta, oltre il bordo, senza riscavalcarla.
				var sotto := _cassa_sotto()
				var x_giu := dove.x
				if sotto != null:
					x_giu = sotto.global_position.x + (30.0 if dove.x >= sotto.global_position.x else -30.0)
				var prima_x := g.global_position.x
				await _cammina_verso(x_giu, 4.0, 90, false)
				if _cassa_sotto() != null and absf(_g().global_position.x - prima_x) < 4.0:
					# Ancora sopra, fermo (dall'altra parte c'è un barile o un muro attaccato alla cassa): si salta giù
					# verso la meta, come farebbe chi gioca (prima restava in piedi sulla cassa: prova del barile fallita).
					var verso_giu := "destra" if dove.x >= _g().global_position.x else "sinistra"
					Input.action_press(verso_giu)
					Input.action_press("salta")
					await _fotogrammi(10)
					Input.action_release("salta")
					await _fotogrammi(30)
					Input.action_release(verso_giu)
					await _atterra()
			continue
		if da == a:
			if await _cammina_verso(dove.x, tolleranza) and _nav.superficie_di(_g().global_position) == a:
				return true
			continue
		var cammino := _nav.percorso(da, a)
		if cammino.is_empty():
			return false
		var arco: Dictionary = cammino[0]
		var colpi_prima := Rapporto.contatore("colpi_subiti")
		var riuscito := await _esegui_arco(arco)
		_nav.esito(arco, riuscito, Rapporto.contatore("colpi_subiti") > colpi_prima)
		if Dispositivo.in_prova:
			_dica("PROVA passaggio: %s>%s %s %s -> %s" % [arco["da"], arco["a"], arco["tipo"], "ok" if riuscito else "NO",
					str(_g().global_position.round())])
		_passaggi[arco["tipo"]] = int(_passaggi.get(arco["tipo"], 0)) + 1
	return false


func _esegui_arco(arco: Dictionary) -> bool:
	if not await _cammina_verso(_nav.stacco(arco), 4.0, 500):
		return false
	var v: int = arco["verso"]
	var dir := "destra" if v > 0 else "sinistra"
	var b: Dictionary = _nav.superfici[arco["a"]]
	match arco["tipo"]:
		"salto":
			await _guarda(v)
			Input.action_press("salta")
			for i in 80:
				await _fotogrammi(1)
				var g := _g()
				if i == 3:
					Input.action_press(dir)
				# Sopra la meta smette di spingere, per non superarla.
				if g.global_position.x > float(b["x0"]) + 14.0 and g.global_position.x < float(b["x1"]) - 14.0 \
						and g.global_position.y < float(b["y"]) - 2.0:
					Input.action_release(dir)
				if i > 6 and g.is_on_floor() and g.stato == Giocatore.Stato.NORMALE:
					break
		"salto_su":
			var presa := float(arco["altezza"]) > Navigatore.SALTO_PIENO
			Input.action_press("salta")
			for i in 90:
				await _fotogrammi(1)
				var g := _g()
				# Troppo alto per un salto normale: vicino al punto più alto ci si aggrappa al bordo.
				if presa and g.velocity.y > -80.0 and not g.is_on_floor():
					Input.action_press(dir)
				if i > 6 and g.is_on_floor() and g.stato == Giocatore.Stato.NORMALE:
					break
		"attraversa":
			Input.action_press("giu")
			await _tocca("salta")
			await _fotogrammi(10)
			Input.action_release("giu")
		"caduta":
			Input.action_press(dir)
			for i in 60:
				await _fotogrammi(1)
				if not _g().is_on_floor():
					break
			await _fotogrammi(6)
		"rotola":
			await _guarda(v)
			await _tocca("rotola")
			for i in 150:
				await _fotogrammi(1)
				if _g().stato == Giocatore.Stato.NORMALE and _g().is_on_floor():
					break
		"passa":
			# Una grata aperta: si cammina oltre.
			await _cammina_verso(float(arco["meta"]), 6.0, 300)
		"ascensore":
			if not await _prendi_montacarichi(arco):
				_rilascia_tutto()
				return false
		"arrampica":
			if not await _arrampica(arco):
				_rilascia_tutto()
				return false
		"nuota":
			if not await _nuota(arco):
				_rilascia_tutto()
				return false
	_rilascia_tutto()
	await _atterra(120)
	return _nav.superficie_di(_g().global_position) == arco["a"]


# ------------------------------------------------------------------ pareti e acqua (0.1.18)

func _arrampica(arco: Dictionary) -> bool:
	# Salto pieno verso la parete (comincia sopra la testa), poi su. Se la stamina non basta fino in
	# cima ci si posa su una mensola (ci si scende sopra) e si riprende fiato prima di continuare.
	var v: int = arco["verso"]
	var dir := "destra" if v > 0 else "sinistra"
	for prova in 3:
		await _atterra(60)
		Input.action_press(dir)
		Input.action_press("salta")
		for i in 50:
			await _fotogrammi(1)
			if _g().aggrappato():
				break
		Input.action_release("salta")
		Input.action_release(dir)
		if _g().aggrappato():
			break
		await _atterra(60)
		await _cammina_verso(_nav.stacco(arco), 3.0, 120)
	if not _g().aggrappato():
		return false
	_arrampicate += 1
	if Dispositivo.in_prova:
		_dica("PROVA arrampicata: presa a %s, stamina %.0f" % [str(_g().global_position.round()), _g().stamina])
	var stanza: Stanza = _principale.stanza
	var mensola: Variant = null
	var scendo := false   # deciso di posarsi sulla mensola: giù finché non ci si è sopra
	for i in 1800:
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO:
			break
		if g.stato == Giocatore.Stato.SCAVALCO:
			Input.action_release("su")
			await _fotogrammi(1)
			continue
		if g.aggrappato():
			_colpo_se_vicino(g)
			if scendo and g.global_position.y > (mensola as Rect2).position.y + 12.0:
				scendo = false   # mancata (non doveva succedere): si riprende a salire
				mensola = null
			if mensola == null:
				mensola = _mensola_per_riposare(g, stanza)
				if mensola != null and Dispositivo.in_prova:
					_dica("PROVA arrampicata: sosta sulla mensola a y %.0f (piedi %.0f, stamina %.0f)" % [(mensola as Rect2).position.y,
							g.global_position.y, g.stamina])
			if mensola != null and (scendo or g.global_position.y < (mensola as Rect2).position.y - 3.0):
				# Coi piedi sopra la mensola: giù, ci si posa e la parete si lascia da sola.
				scendo = true
				Input.action_release("su")
				Input.action_press("giu")
			else:
				Input.action_release("giu")
				Input.action_press("su")
			await _fotogrammi(1)
			continue
		Input.action_release("su")
		Input.action_release("giu")
		if g.is_on_floor() and mensola != null and absf(g.global_position.y - (mensola as Rect2).position.y) < 3.0:
			# Sulla mensola: si riprende fiato, poi su per riaggrapparsi.
			_riposi_mensola += 1
			for j in 400:
				await _fotogrammi(1)
				if _g().stamina >= Giocatore.STAMINA_MASSIMA - 2.0:
					break
			mensola = null
			scendo = false
			await _tieni("su", 8)
			continue
		if g.is_on_floor():
			break   # arrivati in cima (oppure caduti: lo dice la superficie)
		await _fotogrammi(1)
	_rilascia_tutto()
	if Dispositivo.in_prova:
		_dica("PROVA arrampicata: fine a %s, stamina %.0f, %s" % [str(_g().global_position.round()), _g().stamina,
				Giocatore.Stato.keys()[_g().stato]])
	return _g().stato != Giocatore.Stato.MORTO


func _su_mensola() -> bool:
	var g := _g()
	if not g.is_on_floor():
		return false
	for m: Rect2 in Stanza.MENSOLE:
		if absf(g.global_position.y - m.position.y) < 3.0 and g.global_position.x > m.position.x - 7.0 and g.global_position.x < m.end.x + 7.0:
			return true
	return false


func _mensola_per_riposare(g: Giocatore, stanza: Stanza) -> Variant:
	# Serve una sosta? Si confronta la stamina che resta con quella per arrivare in cima; se non basta,
	# la mensola più alta sulla stessa parete che si raggiunge con la stamina di adesso.
	var zona: Dictionary = stanza.zona_scalabile(g.global_position + Vector2(0.0, -Giocatore.ALTO.y * 0.5))
	if zona.is_empty():
		return null
	var per_px := Giocatore.STAMINA_SCALA / Giocatore.ARRAMPICATA_VELOCITA
	var cima := (zona["rett"] as Rect2).position.y + Giocatore.ALTO.y * 0.5   # i piedi in cima alla parete
	if (g.global_position.y - cima) * per_px + 10.0 < g.stamina:
		return null
	var scelta: Variant = null
	for m: Rect2 in Stanza.MENSOLE:
		if g.global_position.x < m.position.x - 2.0 or g.global_position.x > m.end.x + 2.0:
			continue
		var salita := g.global_position.y - (m.position.y - 3.0)
		if salita > 0.0 and salita * per_px + 6.0 < g.stamina and (scelta == null or m.position.y < (scelta as Rect2).position.y):
			scelta = m
	return scelta


func _nuota(arco: Dictionary) -> bool:
	# Dalla riva in acqua; prima dell'arco giù finché i piedi stanno sotto la quota di "immersione",
	# sotto l'arco avanti, poi a galla e fuori con un salto verso la riva (il bordo si afferra da solo).
	var v: int = arco["verso"]
	var dir := "destra" if v > 0 else "sinistra"
	var meta := float(arco["meta"])
	var imm: Array = arco.get("immersione", [])
	var vasca := _vasca_vicina(Vector2(meta, Stanza.PAVIMENTO_SOTTO))
	var riva := vasca.end.x if v > 0 else vasca.position.x
	var entrato := _g().in_acqua
	var uscito := false
	if not entrato:
		await _aspetta_le_creature(vasca, v)
	for i in 1500:
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO:
			break
		if not g.in_acqua:
			if entrato and (g.is_on_floor() or g.stato == Giocatore.Stato.SCAVALCO):
				uscito = true
				break
			Input.action_press(dir)
			await _fotogrammi(1)
			continue
		entrato = true
		_colpo_se_vicino(g)
		_respiro_minimo = minf(_respiro_minimo, g.respiro)
		var x := g.global_position.x
		var piedi := g.global_position.y
		var alla_riva := (riva - x) * v   # > 0 finché non si tocca la riva
		var sotto_arco := false
		var all_arco := INF
		if imm.size() == 3:
			all_arco = (float(imm[0] if v > 0 else imm[1]) - x) * v        # < 0: già sotto l'arco
			var passato := (x - float(imm[1] if v > 0 else imm[0])) * v    # > 0: arco superato
			sotto_arco = all_arco < 70.0 and passato < 0.0
		if sotto_arco:
			if piedi < float(imm[2]) + 6.0:
				Input.action_press("giu")
			else:
				Input.action_release("giu")
			# Sotto l'arco si entra solo abbastanza in basso, altrimenti si sbatte contro la roccia.
			if all_arco < 24.0 and all_arco > -4.0 and piedi < float(imm[2]) - 4.0:
				Input.action_release(dir)
			else:
				Input.action_press(dir)
			if fase_nome == "sotterraneo" and not _foto_acqua and all_arco < -40.0 and g.sott_acqua:
				_foto_acqua = true
				await _scatta("bot_sott_acqua")
		else:
			Input.action_release("giu")
			if alla_riva > 10.0:
				Input.action_press(dir)
			elif not g.sott_acqua:
				# A galla accanto alla riva: salto verso il bordo.
				Input.action_press(dir)
				Input.action_press("salta")
				await _fotogrammi(16)
				Input.action_release("salta")
				continue
			else:
				Input.action_release(dir)
		await _fotogrammi(1)
	_rilascia_tutto()
	if uscito:
		await _atterra(60)
		await _cammina_verso(meta, 6.0, 200)
	return uscito


func _aspetta_le_creature(vasca: Rect2, v: int) -> void:
	# Come chi gioca: non si tuffa mentre il pesce sta per scattare né con la medusa vicino alla riva
	# d'entrata o d'uscita (al massimo 9 s). Dalla riga 18 in acqua si colpisce chi arriva accanto (_colpo_se_vicino),
	# ma tuffarsi davanti a un pesce che scatta resta un errore.
	var entrata := vasca.position.x if v > 0 else vasca.end.x
	var uscita := vasca.end.x if v > 0 else vasca.position.x
	for i in 540:
		var pericolo := false
		for n: Nemico in _nemici_vivi("pesce") + _nemici_vivi("medusa"):
			if not vasca.has_point(n.global_position):
				continue
			if n.assalto_imminente():
				pericolo = true
			elif n.tipo == "medusa" and minf(absf(n.global_position.x - entrata), absf(n.global_position.x - uscita)) < 50.0:
				pericolo = true
		if not pericolo:
			break
		if i == 0:
			Rapporto.conta("attese_creature")
		await _fotogrammi(1)


func _vasca_vicina(dove: Vector2) -> Rect2:
	var migliore := Rect2()
	var distanza := INF
	for a: Dictionary in Stanza.ACQUE:
		var r: Rect2 = a["rett"]
		var d := dove.distance_to(Vector2(clampf(dove.x, r.position.x, r.end.x), clampf(dove.y, r.position.y, r.end.y)))
		if d < distanza:
			distanza = d
			migliore = r
	return migliore


func _esci_dall_acqua(dove: Vector2) -> void:
	# Caduti (o rimasti) in acqua: si esce dalla riva dalla parte della meta, passando sotto l'arco se serve.
	var g := _g()
	for a: Dictionary in Stanza.ACQUE:
		var r: Rect2 = a["rett"]
		if r.grow(10.0).has_point(g.global_position):
			var v := 1 if dove.x > r.get_center().x else -1
			var riva := r.end.x if v > 0 else r.position.x
			await _nuota({"verso": v, "meta": riva + v * 16.0, "immersione": a.get("immersione", [])})
			return
	await _fotogrammi(10)


# ------------------------------------------------------------------ combattere come chi gioca

func _prendi_montacarichi(arco: Dictionary) -> bool:
	# Si aspetta il piano alla propria quota, ci si sale, si aspetta la sosta dall'altra parte e si scende.
	var m := _principale.stanza.meccanismi["montacarichi"] as PiattaformaMobile
	var sale := int(arco["verso"]) > 0
	var lato := float(arco["stacco"]) + (-48.0 if sale else 48.0)   # si aspetta di fianco, non sotto
	await _cammina_verso(lato, 6.0, 300)
	for i in 900:
		if not is_instance_valid(m) or _g().stato == Giocatore.Stato.MORTO:
			return false
		if _combatte_minacce and _minaccia() != null:
			return false   # prima si affronta chi arriva, poi si riprova
		if (m.fermo_in_basso(0.9) if sale else m.fermo_in_alto()):
			break
		await _veglia(1)
	await _cammina_verso(float(arco["stacco"]), 5.0, 120)
	for i in 900:
		await _veglia(1)
		if not is_instance_valid(m) or _g().stato == Giocatore.Stato.MORTO:
			return false
		if (m.fermo_in_alto() if sale else m.fermo_in_basso()) and _g().is_on_floor():
			break
	await _cammina_verso(float(arco["meta"]), 8.0, 200)
	return true


func _trappola_sotto_i_piedi(anticipo: float = 0.6) -> Node:
	# La trappola sopra cui si sta, se scatta entro "anticipo" secondi.
	var g := _g()
	for tr: Node in get_tree().get_nodes_in_group("trappole"):
		if not tr.has_method("sicura_per"):
			continue
		var z: Rect2 = tr.call("zona")
		if z.grow(4.0).has_point(g.global_position) and not bool(tr.call("sicura_per", anticipo)):
			return tr
	return null


func _esci_dalla_trappola() -> bool:
	# Vero se ha dovuto uscire da una trappola (verso il bordo più vicino).
	var tr := _trappola_sotto_i_piedi()
	if tr == null:
		return false
	var z: Rect2 = tr.call("zona")
	var x := _g().global_position.x
	var verso := -1 if x - z.position.x < z.end.x - x else 1
	_rilascia_tutto()
	Input.action_press("destra" if verso > 0 else "sinistra")
	for k in 45:
		await _fotogrammi(1)
		if not z.grow(6.0).has_point(_g().global_position):
			break
	_rilascia_tutto()
	Rapporto.conta("bot_uscite_dalle_trappole")
	return true


func _aspetta_trappola(v: int, meta_x: float) -> bool:
	# Se poco più avanti c'è una trappola che colpirebbe chi passa adesso, ci si ferma e si aspetta
	# il momento giusto (la trappola simula il passaggio). Dopo 8 secondi si passa comunque.
	# Vero se ha aspettato.
	var g := _g()
	var px := g.global_position.x
	for t: Node in get_tree().get_nodes_in_group("trappole"):
		var z: Rect2 = t.call("zona")
		if absf(g.global_position.y - z.end.y) > 8.0 or _trappole_forzate.get(t.get_instance_id(), 0) > Time.get_ticks_msec():
			continue
		var vicino := z.position.x - 8.0 if v > 0 else z.end.x + 8.0
		var distanza := (vicino - px) * v
		if distanza < 0.0 or distanza > 34.0 or (meta_x - vicino) * v <= 0.0:
			continue
		if t.call("attraversabile", px, v, Giocatore.VELOCITA * 0.92, 0.1):
			if Dispositivo.in_prova:
				_dica("PROVA trappola: passa %s da %.0f verso %d" % [t.name, px, v])
			return false
		_rilascia_tutto()
		_attese_trappole += 1
		for i in 480:
			await _fotogrammi(1)
			if _combatte_minacce and _minaccia() != null:
				return true
			# Revisione 62 (grave 14): morto nell'attesa, la stanza riparte e la trappola di prima non c'è più.
			if not is_instance_valid(t) or _g() == null or _g().stato == Giocatore.Stato.MORTO:
				return true
			if t.call("attraversabile", _g().global_position.x, v, Giocatore.VELOCITA * 0.92, 0.1):
				return true
		_trappole_forzate[t.get_instance_id()] = Time.get_ticks_msec() + 3000   # non si apre mai: si passa comunque
		return true
	return false


func _piastra_davanti(v: int, meta_x: float) -> bool:
	var px := _g().global_position.x
	for n: Node in get_tree().get_nodes_in_group("piastre"):
		var p := n as Piastra
		if p.modo != "scatto" or absf(p.global_position.y - _g().global_position.y) > 6.0:
			continue
		var vicino := p.global_position.x - 17.0 * v
		var lontano := p.global_position.x + 17.0 * v
		var distanza := (vicino - px) * v
		if distanza > 8.0 and distanza < 30.0 and (meta_x - lontano) * v > 10.0:
			return true
	return false


func _sfera_in_arrivo() -> Node2D:
	# Una sfera o una freccia che sta per arrivare addosso (conta anche come ci si sta muovendo).
	var g := _g()
	for s: Node in get_tree().get_nodes_in_group("sfere"):
		var sfera := s as Proiettile
		var ds := sfera.global_position - (g.global_position + Vector2(0, -22))
		var relativa := sfera.velocita - g.velocity
		var avvicina := -ds.dot(relativa) / maxf(1.0, ds.length())
		if avvicina > 20.0 and ds.length() / avvicina < 0.3 and absf(ds.y) < 60.0:
			return sfera
	return null


func _veglia(n: int) -> void:
	# Aspetta n fotogrammi, difendendosi da quello che arriva.
	for i in n:
		var colpo := _sfera_in_arrivo()
		if colpo != null:
			await _schiva_e_conta(colpo)
		else:
			await _fotogrammi(1)


var _schivate_tiratori := {}   # id del tiratore -> [schivate, fotogramma dell'ultima]


func _schiva_e_conta(colpo: Node2D) -> void:
	# Controllo da capo (prova completa 133a): un mago dalla piattaforma tirava per un minuto e il bot schivava e basta,
	# finché moriva. Le schivate si contano per tiratore (camminando e aspettando; dopo 20 s di calma si riparte da zero):
	# alla quarta lo si va ad affrontare.
	var autore: Variant = (colpo as Proiettile).autore if colpo is Proiettile else null
	await _difenditi(colpo, "sfera")
	if not (autore is Nemico) or not is_instance_valid(autore) or (autore as Nemico).stato == Nemico.Stato.MORTO:
		return
	var id := (autore as Nemico).get_instance_id()
	var ora := Engine.get_physics_frames()
	var c: Array = _schivate_tiratori.get(id, [0, ora])
	var conto := (0 if ora - int(c[1]) > 60 * 20 else int(c[0])) + 1
	_schivate_tiratori[id] = [conto, ora]
	if conto >= 4 and (autore as Nemico).bersagliabile():
		_schivate_tiratori[id] = [0, ora]
		_rilascia_tutto()
		Rapporto.conta("bot_affronta_chi_tira")
		await _combatti_contro(autore as Nemico, 1800)


func _usa(nodo: Node2D) -> bool:
	# Va accanto a una leva o a un forziere e preme "afferra". Vero se era a portata.
	if not is_instance_valid(nodo):
		return false
	var lato := -14.0 if _g().global_position.x < nodo.global_position.x else 14.0
	await _vai_a(nodo.global_position + Vector2(lato, 0.0), 5.0)
	if not is_instance_valid(nodo):
		return false   # morto per strada: la stanza è ricominciata
	await _guarda(1 if nodo.global_position.x > _g().global_position.x else -1)
	await _fotogrammi(4)
	var a_portata := _g().interagibile_vicino() == nodo
	var tipo_usato := _tipo_interagibile(nodo)
	var luogo := _luogo_attuale() if _in_partita else ""   # (un'uscita o il portale cambiano posto subito dopo)
	await _tocca("afferra")
	await _fotogrammi(30)
	if a_portata and _in_partita:
		_segna_uso(tipo_usato, luogo)   # 62e: il rapporto dice, posto per posto, cosa il bot ha usato
	return a_portata


var _attacca_premuto := false

func _colpo_se_vicino(g: Giocatore) -> void:
	# Riga 18: nuotando o aggrappati si colpisce chi arriva accanto (pesce, medusa, pipistrello, arpia, chi è sotto).
	# Un tocco solo: premuto in un fotogramma, lasciato nel successivo.
	if _attacca_premuto:
		Input.action_release("attacca")
		_attacca_premuto = false
		return
	if g.colpo_in_stato() or not (g.aggrappato() or g.stato == Giocatore.Stato.NUOTO):
		return
	var lato := g.lato_colpo()
	var corpo := g.global_position + Vector2(0.0, -Giocatore.ALTO.y * 0.5)
	for n: Nemico in get_tree().get_nodes_in_group("nemici"):
		if n.stato == Nemico.Stato.MORTO or n.tipo in Nemico.CAPI or not n.bersagliabile():
			continue
		var d := n.centro() - corpo
		var davanti := d.x * lato
		if davanti > -4.0 and davanti < 58.0 and absf(d.y) < (52.0 if g.aggrappato() else 30.0):
			if g.aggrappato() and g.stamina <= Giocatore.STAMINA_COLPO_PARETE + 12.0:
				return   # meglio tenersi: senza fiato si cade
			Input.action_press("attacca")
			_attacca_premuto = true
			Rapporto.conta("colpi_bot_parete" if g.aggrappato() else "colpi_bot_nuoto")
			return


func _nemici_vivi(tipo: String = "") -> Array:
	var elenco: Array = []
	for n: Nemico in get_tree().get_nodes_in_group("nemici"):
		# Pesce e medusa vivono nell'acqua, dove non si combatte ancora (ROADMAP riga 18): non sono bersagli del bot.
		# I capi delle figure a più pezzi (kraken, idra) sono invulnerabili: si battono i pezzi (tentacoli, teste).
		if n.stato != Nemico.Stato.MORTO and (tipo == n.tipo or (tipo == "" and n.tipo not in Nemico.ACQUATICI and n.tipo not in Nemico.CAPI)):
			elenco.append(n)
	var g := _g()
	elenco.sort_custom(func(a: Nemico, b: Nemico) -> bool:
		return a.global_position.distance_to(g.global_position) < b.global_position.distance_to(g.global_position))
	return elenco


func _minaccia() -> Nemico:
	# Un nemico sveglio e vicino: alla stessa quota, oppure un pipistrello che vola qui attorno.
	var g := _g()
	for n: Nemico in _nemici_vivi():
		if n.stato in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO] or _ignorato(n):
			continue
		var d := n.global_position - g.global_position
		if n.tipo in Nemico.VOLANTI:
			if d.length() < 150.0 and _visibile(n):
				return n
		elif absf(d.x) < 110.0 and absf(d.y) < (60.0 if n.tipo in Nemico.SALTANO else 40.0) and _visibile(n):
			return n   # dietro un muro non è una minaccia
	if _in_partita:
		return _minaccia_in_partita()
	return null


func _minaccia_in_partita() -> Nemico:
	# Issue #17 e #18 (rapporti della Odin, 0.1.64-0.1.65): due terzi dei colpi arrivavano mentre il bot faceva un enigma o
	# camminava, da nemici che non stava combattendo. Nella partita (non nelle prove tecniche, tarate su _minaccia)
	# per strada e negli enigmi conta anche chi è sveglio e viene verso di te più lontano, chi tira da lontano e il
	# pipistrello che gira qui attorno: si affronta prima, poi si riprende quello che si stava facendo.
	var g := _g()
	for n: Nemico in _nemici_vivi():
		if n.stato in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO, Nemico.Stato.MORTO] or _ignorato(n) or not n.bersagliabile():
			continue
		var d := n.global_position - g.global_position
		var all_attacco := n.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO, Nemico.Stato.LANCIA]
		if n.tipo in Nemico.VOLANTI:
			if d.length() < 220.0 and n.get("_fase_volo") in ["scende", "risale", "giro", "strido"] and _visibile(n):
				return n
			continue
		if n.tipo in Nemico.TIRATORI:
			# Solo chi si raggiunge sullo stesso piano: inseguire il mago della balconata sotto le sue sfere era peggio
			# (prima misura dell'issue #17: 110 colpi su 193 dal mago). Gli altri si schivano o si coprono (_riparo_da).
			if all_attacco and absf(d.x) < 300.0 and absf(d.y) < 50.0 and _visibile(n):
				return n
			continue
		if all_attacco and absf(d.x) < 240.0 and absf(d.y) < (120.0 if n.tipo in Nemico.SALTANO else 80.0) and _visibile(n):
			return n
	return null


func _tiratore_che_colpisce() -> Nemico:
	# Un mago o un balestriere che ha colpito il bot da meno di 5 s, è vivo e lo vede ancora (riga 46: alcova sotto tiro).
	if _sotto_tiro.size() < 2 or not is_instance_valid(_sotto_tiro[0]):
		return null
	var n := _sotto_tiro[0] as Nemico
	if n.stato == Nemico.Stato.MORTO or Engine.get_physics_frames() - int(_sotto_tiro[1]) > 300 or not _visibile(n):
		return null
	return n


func _ignora(n: Nemico, secondi: int) -> void:
	# Un nemico che non si raggiunge si lascia stare per un po'; se si ripresenta lo stesso problema si aspetta di più
	# (partita q12 del 05/12: 1300 s a ritentare lo stesso salto verso un mago che non si raggiungeva).
	var id := n.get_instance_id()
	var volte := int(_ignorati_volte.get(id, 0)) + 1
	_ignorati_volte[id] = volte
	_ignorati[id] = Engine.get_physics_frames() + 60 * secondi * mini(volte, 6)


func _ignorato(n: Nemico) -> bool:
	return int(_ignorati.get(n.get_instance_id(), 0)) > Engine.get_physics_frames()


func _visibile(n: Nemico) -> bool:
	# Niente muri fra noi e lui.
	var g := _g()
	var raggio := PhysicsRayQueryParameters2D.create(g.global_position + Vector2(0, -22), n.centro(), Effetti.S_MONDO)
	return g.get_world_2d().direct_space_state.intersect_ray(raggio).is_empty()


func _pericolo(n: Nemico) -> String:
	# Il pericolo può arrivare anche da chi non si sta guardando (chi ti gira alle spalle).
	if Dispositivo.bot_invincibile and _in_partita:
		return ""   # riga 48: invincibile non schiva più, attacca (schivando la Penitenza il tempo finiva prima di batterla)
	var mio := _pericolo_da(n)
	if mio != "":
		return mio
	for altro: Nemico in _nemici_vivi():
		if altro != n and _sopra_il_segno(altro):
			_pericolo_da_chi = altro   # la colonna arriva anche da un mago lontano
			return "colonna"
		if altro != n and _sulla_mira(altro):
			_pericolo_da_chi = altro   # anche il dardo mirato arriva da lontano
			return "mira"
		if altro == n or altro.global_position.distance_to(_g().global_position) > 110.0:
			continue
		var suo := _pericolo_da(altro)
		if suo in ["colpo", "carica", "picchiata", "picchiata_arpia", "balzo", "onda"]:
			_pericolo_da_chi = altro
			return suo
	return ""


func _pericolo_da(n: Nemico) -> String:
	_pericolo_da_chi = n
	var g := _g()
	var d := n.global_position - g.global_position
	var t := float(n.get("_t_stato"))
	var tempi := n.tempi_attacco()
	var portata := n.portata_pericolo()   # la stoccata del Sepolto arriva più lontano
	var arrivo := float(tempi[1]) + absf(d.x) / Nemico.VELOCITA_ONDA   # quando il fronte dell'onda arriva qui
	if _sopra_il_segno(n):
		return "colonna"
	if _sulla_mira(n):
		return "mira"
	if n.tipo == "arpia" and n.in_picchiata() and d.length() < 130.0:
		return "picchiata_arpia"   # la linea è fissata: si esce dalla sua strada
	if n.tipo == "arpia" and n.stato == Nemico.Stato.ATTACCO and n.mossa == "artigli" and t < float(tempi[1]) - 0.04 \
			and d.length() < 64.0:
		return "colpo"
	if _sopra_la_tana(n):
		return "tana"   # la terra si è fermata sotto i piedi e trema: il ghoul sta per uscire   # il filo del balestriere si è fermato su di te: salta o rotola prima che parta il dardo   # il segno della colonna di luce del mago si è fermato sotto i piedi: si esce
	if n.stato == Nemico.Stato.ATTACCO and n.mossa == "mazzata" and t > arrivo - 0.25 and t < arrivo - 0.02 \
			and absf(d.x) < portata and absf(d.y) < 40.0 and g.is_on_floor():
		return "onda"   # la mazzata del bestione manda un'onda lungo il pavimento: si salta
	if n.stato == Nemico.Stato.ATTACCO and not n.get("_in_balzo") and n.mossa != "frenesia" and t < float(tempi[1]) - 0.06 \
			and absf(d.x) < portata and absf(d.y) < 40.0:
		return "colpo"
	if n.tipo in Nemico.SALTANO and n.stato == Nemico.Stato.ATTACCO and n.get("_in_balzo") and t < 0.5 + Nemico.CARICA_BALZO and d.length() < 90.0:
		return "balzo"
	if n.tipo == "bestione" and n.get("_carica") and absf(d.x) < 110.0 and absf(d.y) < 40.0:
		return "carica"
	if n.tipo == "pipistrello" and n.get("_fase_volo") == "scende" and d.length() < 80.0:
		return "picchiata"
	# Si reagisce quando sta per arrivare (un rotolo protegge solo per un attimo).
	if _sfera_in_arrivo() != null:
		return "sfera"
	return ""


func _sopra_il_segno(n: Nemico) -> bool:
	# Colonna di luce (riga 10c): appena il segno smette di seguire si esce di lato, prima che la colonna salga.
	if not is_instance_valid(n) or n.tipo != "mago" or n.stato != Nemico.Stato.LANCIA or not n.colonna_fissata:
		return false
	var tempi := MosseNemici.tempi("mago", "colonna")
	var d := _g().global_position - n.colonna_punto
	return float(n.get("_t_stato")) < float(tempi[1]) - 0.04 and absf(d.x) < Nemico.COLONNA_LARGA * 0.5 + 10.0 \
			and d.y > -Nemico.COLONNA_ALTA and d.y < 12.0


func _sulla_mira(n: Nemico) -> bool:
	# Tiro mirato (riga 10d): quando il filo si ferma e passa vicino al petto, poco prima che parta il dardo.
	if not is_instance_valid(n) or n.tipo != "arciere" or n.stato != Nemico.Stato.LANCIA or not n.mira_fissata:
		return false
	var tempi := MosseNemici.tempi("arciere", "mira")
	var t := float(n.get("_t_stato"))
	if t >= float(tempi[1]) - 0.02 or t < float(tempi[1]) - 0.3:
		return false
	var da := n.global_position + Vector2(Nemico.PUNTA_BALESTRA.x * n.verso, Nemico.PUNTA_BALESTRA.y)
	var petto := _g().global_position + Vector2(0.0, -22.0)
	var vicino := Geometry2D.get_closest_point_to_segment(petto, da, da + (n.mira_punto - da).normalized() * 420.0)
	return vicino.distance_to(petto) < 18.0


func _sopra_la_tana(n: Nemico) -> bool:
	if not is_instance_valid(n) or n.tipo != "saltatore" or n.tana_punto == Vector2.INF:
		return false
	var d := _g().global_position - n.tana_punto
	return absf(d.x) < 34.0 and absf(d.y) < 40.0


const DEBOLI_DA_VICINO := ["arco", "balestra", "bacchetta", "bastone"]   # riga 51: armi per tirare, deboli in mischia
var _arma_mischia := ""   # l'arma da mischia di prima, da riprendere quando il nemico si avvicina


func _torna_alla_mischia() -> void:
	# Dopo aver tirato con arco, balestra o bacchetta, da vicino si riprende l'arma da mischia (col tasto Arma).
	var g := _g()
	if _arma_mischia == "" or not Armi.famiglia(Equipaggiamento.indossati.get("arma", "")) in DEBOLI_DA_VICINO:
		return
	for i in g.armi_a_disposizione().size():
		if Equipaggiamento.indossati.get("arma", "") == _arma_mischia:
			break
		await _tocca("cambia_arma")
		await _fotogrammi(2)
	Rapporto.conta("bot_torna_alla_mischia")


func _scegli_arma(n: Nemico) -> String:
	# La magia passa la corazza del bestione; per il resto prima le frecce (fanno più male), poi i dardi.
	var g := _g()
	if not _usa_tiri:
		return ""
	var ordine: Array = ["magia", "frecce", "dardi"] if n.tipo == "bestione" else ["frecce", "dardi", "magia"]
	if _in_partita and _tiro_da_provare() != "" and n.tipo != "bestione":
		ordine.push_front(_tiro_da_provare())   # 11.3: nella partita completa si usano tutte le armi a distanza
	for a: String in ordine:
		if g.puo_tirare(a):
			return a
	return ""


func _a_tiro(n: Nemico) -> int:
	# Da qui lo si prende? 0 = no, 1 = tiro dritto, 2 = tiro con su. Stessa geometria dell'aiuto alla
	# mira del giocatore (cono attorno alla direzione del tiro, portata, niente muri in mezzo).
	var g := _g()
	if not is_instance_valid(n) or not n.bersagliabile():
		return 0
	var v := 1 if n.global_position.x > g.global_position.x else -1
	var da := g.global_position + Vector2(v * 14.0, -22.0)
	var d := n.centro() - da
	if d.length() > Giocatore.MIRA_PORTATA - 10.0:
		return 0
	var raggio := PhysicsRayQueryParameters2D.create(da, n.centro(), Effetti.S_MONDO)
	if not g.get_world_2d().direct_space_state.intersect_ray(raggio).is_empty():
		return 0
	if absf(Vector2(v, 0.0).angle_to(d)) < Giocatore.MIRA_CONO - 0.05:
		return 1
	if absf(Vector2(v, -0.85).normalized().angle_to(d)) < Giocatore.MIRA_CONO - 0.05:
		return 2
	return 0


func _tira_contro(n: Nemico, arma: String) -> bool:
	# Sceglie l'arma (tasto "cambia_arma"), si gira verso il bersaglio e tira; con su se è in alto.
	var g := _g()
	if arma == "" or not g.puo_tirare(arma):
		return false
	# Riga 51: si tira solo con l'arma adatta in mano: il tasto Arma la fa impugnare (ci si ricorda di quella da mischia).
	var in_mano: String = Equipaggiamento.indossati.get("arma", "")
	if not Armi.famiglia(in_mano) in DEBOLI_DA_VICINO:
		_arma_mischia = in_mano
	for i in g.armi_a_disposizione().size():
		if g.arma_distanza == arma:
			break
		await _tocca("cambia_arma")
		await _fotogrammi(2)
	if g.arma_distanza != arma:
		return false
	_rilascia_tutto()
	if not is_instance_valid(n):
		return false
	await _guarda(1 if n.global_position.x > g.global_position.x else -1)
	var modo := _a_tiro(n)
	if modo == 0:
		return false
	if modo == 2:
		Input.action_press("su")
	# Ogni arma col suo attacco: l'arco sempre caricato (se c'è tempo), la magia caricata contro il
	# bestione o un gruppo, i dardi a raffica contro chi è piccolo e veloce.
	var vicini := _nemici_vivi().filter(func(m: Nemico) -> bool: return m.global_position.distance_to(n.global_position) < 50.0).size()
	var lontano := n.global_position.distance_to(g.global_position) > 110.0
	match arma:
		"frecce":
			if lontano:
				await _tieni_tiro(true, 60)
			else:
				await _tocca("tira")
		"magia":
			if g.energia >= g.costo_magia(true) and (n.tipo == "bestione" or vicini >= 2) and lontano:
				await _tieni_tiro(true, 50)
			else:
				await _tocca("tira")
		"dardi":
			if n.tipo in ["pipistrello", "saltatore", "mimic"]:
				await _tieni_tiro(false, 26)
			else:
				await _tocca("tira")
	if modo == 2:
		Input.action_release("su")
	if arma == "dardi" or g.stato == Giocatore.Stato.TIRO:
		await _fotogrammi(int(float(Giocatore.ARMI_DISTANZA[arma]["durata"]) * 60.0) + 2)
	return true


func _scegli_difesa(pericolo: String, n: Node2D = null) -> String:
	# Come i nemici: prova le schivate, ricorda quali funzionano e usa più spesso quelle.
	# Contro sfere e frecce si salta, si colpisce o si rotola verso il colpo (rotolando via, arriva a fine rotolo).
	var opzioni: Array = ["salto", "colpisci", "rotolo_avanti"]
	if pericolo == "colpo":
		opzioni = ["scatto_indietro", "rotolo_indietro", "rotolo_avanti"]
		# 0.1.43: con lo scudo la parata a tempo; contro un colpo da mischia ancora in tempo, la deviazione.
		if n is Nemico and _puo_parare():
			opzioni.append("parata")
		if n is Nemico and _puo_deviare(n as Nemico):
			opzioni.append("deviazione")
	elif pericolo == "picchiata":
		opzioni = ["colpisci", "rotolo_avanti", "scatto_indietro"]   # il pipistrello muore con un colpo
	elif pericolo == "picchiata_arpia":
		opzioni = ["rotolo_avanti", "scatto_indietro", "rotolo_indietro"]   # l'arpia non muore con un colpo: si esce dalla linea
	elif pericolo == "balzo":
		opzioni = ["rotolo_avanti", "salto", "rotolo_indietro"]   # un balzo arriva lontano: arretrando ti raggiunge
	elif pericolo == "onda":
		opzioni = ["salto", "rotolo_avanti"]   # l'onda corre a terra: arretrare non basta
	elif pericolo == "carica":
		opzioni = ["rotolo_avanti", "salto"]   # una carica non si scansa arretrando: la si passa
	elif pericolo == "tana":
		opzioni = ["scatto_indietro", "rotolo_avanti", "salto"]   # basta non essere lì quando esce
	elif pericolo == "mira":
		opzioni = ["salto", "rotolo_avanti", "rotolo_indietro"]   # il dardo va dritto dove puntava il filo
	elif pericolo == "colonna":
		opzioni = ["rotolo_avanti", "scatto_indietro", "rotolo_indietro"]   # basta uscire dal segno, di lato
	# Prova cose nuove più spesso finché è inesperto, ma non smette mai del tutto (niente azioni sempre uguali).
	var esplora := clampf(0.35 - 0.025 * livello("schivare"), 0.1, 0.35)
	if _caso.randf() < esplora:
		return opzioni[_caso.randi() % opzioni.size()]
	var migliore: String = opzioni[0]
	var punti := -1.0
	for o: String in opzioni:
		var c: Array = _difese.get(o, [0, 0])
		var p := (1.0 + float(c[1])) / (2.0 + float(c[0]))
		if c.size() > 2:
			# Parata e deviazione: non essere colpiti vale metà, il nemico stordito l'altra metà.
			p = (1.0 + 0.5 * float(c[1]) + 0.5 * float(c[2])) / (2.0 + float(c[0]))
		if p > punti:
			punti = p
			migliore = o
	return migliore


func _difenditi(n: Node2D, pericolo: String, forzata: String = "") -> void:
	var g := _g()
	var v := 1 if n.global_position.x > g.global_position.x else -1
	var avanti := "destra" if v > 0 else "sinistra"
	var indietro := "sinistra" if v > 0 else "destra"
	var mossa := forzata if forzata != "" else _scegli_difesa(pericolo, n)
	if forzata == "" and n is Node and (n as Node).is_in_group("sfere_cercanti"):
		mossa = "colpisci"   # la sfera che insegue vira dietro a salti e rotoli: si spezza con un colpo (issue #17)
	var vita_prima := g.vita
	var origine := ""
	if n is Proiettile:
		var autore: Variant = (n as Proiettile).autore
		origine = " (%s di %s)" % [(n as Proiettile).tipo, (autore as Nemico).tipo if autore is Nemico and is_instance_valid(autore) else "trappola"]
	elif n is Nemico:
		origine = " (%s)" % (n as Nemico).tipo
	# Riflessi: da inesperto reagisce un attimo dopo (fino a 4 fotogrammi), crescendo sempre più in fretta.
	var ritardo := maxi(0, 4 - int(livello("schivare") * 0.45))
	if ritardo > 0:
		await _fotogrammi(ritardo)
		g = _g()
		if not is_instance_valid(n):
			return   # il pericolo è già passato (la sfera si è spenta, il nemico è morto)
	if Dispositivo.in_prova:
		_dica("PROVA difesa: %s contro %s%s a %.0f px, stato %s, a terra %s" % [mossa, pericolo, origine,
				n.global_position.distance_to(g.global_position + Vector2(0, -22)), Giocatore.Stato.keys()[g.stato], g.is_on_floor()])
	_rilascia_tutto()
	if g.verso != v and mossa in ["scatto_indietro", "rotolo_indietro", "parata", "deviazione"]:
		await _guarda(v)
	match mossa:
		"parata":
			await _parata_a_tempo(n as Nemico)
		"deviazione":
			await _devia(n as Nemico)
		"scatto_indietro":
			await _premi_insieme(indietro, "schiva")
		"rotolo_indietro":
			await _premi_insieme(indietro, "rotola")
		"rotolo_avanti":
			await _premi_insieme(avanti, "rotola")  # gli si passa attraverso, alle spalle
		"salto":
			await _tieni("salta", 14)
		"colpisci":
			await _guarda(v)
			await _tocca("attacca")
	_rilascia_tutto()
	if mossa in ["parata", "deviazione"]:
		# Riuscita piena = guardia aperta: allora non si aspetta, lo stordito va colpito subito (ci pensa chi combatte).
		var piena := false
		for i in 30:
			if is_instance_valid(n) and (n as Nemico).stordito():
				piena = true
				break
			await _fotogrammi(1)
		var ok := _g().vita >= vita_prima
		var d: Array = _difese.get(mossa, [0, 0, 0])
		_difese[mossa] = [int(d[0]) + 1, int(d[1]) + (1 if ok else 0), int(d[2] if d.size() > 2 else 0) + (1 if piena else 0)]
		if Dispositivo.in_prova:
			_dica("PROVA difesa %s: %s%s" % [mossa, "non colpito" if ok else "colpito", ", nemico stordito" if piena else ""])
		return
	await _fotogrammi(30)
	var riuscita := _g().vita >= vita_prima
	var c: Array = _difese.get(mossa, [0, 0])
	_difese[mossa] = [int(c[0]) + 1, int(c[1]) + (1 if riuscita else 0)]


# ------------------------------------------------------------------ colpi che si sentono (0.1.43)
# Colpo caricato, parata a tempo, deviazione, colpi sugli storditi ed esecuzioni: solo tasti, come chi gioca.
# I tempi si leggono dal nemico (come per le schivate); da inesperto il bot sbaglia di più, crescendo meno,
# ma mai zero: resta vario e a volte sbaglia, come una persona.

func _imprecisione(base: float) -> float:
	return maxf(base * 0.4, base * (1.0 - 0.06 * livello("schivare")))


func _scudo_in_mano() -> bool:
	return Armi.dote_mano(Equipaggiamento.mano_sinistra()) == "scudo"


func _puo_parare() -> bool:
	var g := _g()
	return _scudo_in_mano() and g.is_on_floor() and float(g.get("_t_pausa_schivata")) <= 0.0 \
			and g.stato in [Giocatore.Stato.NORMALE, Giocatore.Stato.CARICA]


func _quando_deviare(n: Nemico) -> float:
	# Il momento del suo colpo in cui premere Attacca: il proprio colpo fa male `da` secondi dopo (più un fotogramma
	# per partire) e deve arrivare poco prima del suo (Nemico.FINESTRA_DEVIAZIONE).
	var da := float(((Armi.attuali()["colpi"] as Array)[0] as Dictionary)["da"])
	return float(n.tempi_attacco()[1]) - MIRA_DEVIAZIONE - da - 1.0 / 60.0


func _puo_deviare(n: Nemico) -> bool:
	# Solo i colpi da mischia (non i balzi né le finte che non si vedono), da davanti, a portata e ancora in tempo.
	var g := _g()
	if not is_instance_valid(n) or n.stato != Nemico.Stato.ATTACCO or n.tipo not in Nemico.CORPO_A_CORPO \
			or n.tipo in Nemico.SALTANO or n.get("_in_balzo") or n.get("_colpo_dato"):
		return false
	if g.stato != Giocatore.Stato.NORMALE or not g.is_on_floor():
		return false
	var dx := n.global_position.x - g.global_position.x
	var portata := float(((Armi.attuali()["colpi"] as Array)[0] as Dictionary)["p"])
	return n.verso == (-1 if dx > 0.0 else 1) and absf(dx) <= portata + n.mezza_larghezza() + 4.0 \
			and absf(n.global_position.y - g.global_position.y) < 30.0 and float(n.get("_t_stato")) <= _quando_deviare(n)


func _parata_a_tempo(n: Nemico) -> void:
	# Scudo alzato (Schiva da fermo) perché il colpo arrivi nei primi istanti della parata: parata perfetta.
	if not is_instance_valid(n):
		return
	_colpi_bot["parate_provate"] = int(_colpi_bot.get("parate_provate", 0)) + 1
	var quando := float(n.tempi_attacco()[1]) - MIRA_PARATA + _caso.randf_range(-1.0, 1.0) * _imprecisione(ERRORE_PARATA)
	_rilascia_tutto()
	for i in 90:
		if not is_instance_valid(n) or n.stato != Nemico.Stato.ATTACCO or float(n.get("_t_stato")) >= quando:
			break
		await _fotogrammi(1)
	if is_instance_valid(n) and n.stato == Nemico.Stato.ATTACCO:
		await _tocca("schiva")


func _devia(n: Nemico) -> void:
	# Il proprio colpo arriva mentre il suo sta per partire: il suo si annulla e la guardia si apre.
	if not is_instance_valid(n):
		return
	_colpi_bot["deviazioni_provate"] = int(_colpi_bot.get("deviazioni_provate", 0)) + 1
	var quando := _quando_deviare(n) + _caso.randf_range(-1.0, 1.0) * _imprecisione(ERRORE_DEVIAZIONE)
	_rilascia_tutto()
	for i in 90:
		if not is_instance_valid(n) or n.stato != Nemico.Stato.ATTACCO or float(n.get("_t_stato")) >= quando:
			break
		await _fotogrammi(1)
	if is_instance_valid(n) and n.stato == Nemico.Stato.ATTACCO:
		await _tocca("attacca")


func _colpo_caricato(n: Node2D, pieno: bool = true, guarda_prima: bool = true) -> bool:
	# Tiene premuto Attacca: parte il primo colpo, poi si carica (Giocatore.Stato.CARICA) restando rivolti al
	# bersaglio e avvicinandosi piano fino alla portata del colpo pesante; si lascia a carica piena (da inesperto
	# a volte prima, se non serve pieno), o appena sopra il minimo se un nemico sta per colpire. Vero se è partito.
	var caricati := Rapporto.contatore("colpi_caricati")
	_ultimo_caricato = {}
	_rilascia_tutto()
	for i in 40:   # da fermi e a terra (un colpo in corso lo prenoterebbe)
		if _g().stato == Giocatore.Stato.NORMALE and _g().is_on_floor():
			break
		await _fotogrammi(1)
	await _fotogrammi(1)   # mai lasciare e ripremere nello stesso istante
	if guarda_prima and n is Nemico and is_instance_valid(n):
		# Prima ci si avvicina a passo pieno (caricando si cammina piano: uno stordito finirebbe di esserlo).
		var vicino_colpo := Giocatore.SPAZIO + (n as Nemico).mezza_larghezza() + 6.0
		for i in 40:
			var dx := n.global_position.x - _g().global_position.x
			if absf(dx) <= vicino_colpo or absf(n.global_position.y - _g().global_position.y) > 30.0 \
					or _pericolo(n as Nemico) != "" or _g().stato != Giocatore.Stato.NORMALE:
				break
			Input.action_release("sinistra" if dx > 0.0 else "destra")
			Input.action_press("destra" if dx > 0.0 else "sinistra")
			await _fotogrammi(1)
			if not is_instance_valid(n):
				break
		_rilascia_tutto()
		await _fotogrammi(1)
	if guarda_prima and is_instance_valid(n):
		await _guarda(1 if n.global_position.x > _g().global_position.x else -1)
	if _g().stato != Giocatore.Stato.NORMALE:
		return false
	var fretta := not pieno and _caso.randf() < clampf(0.3 - 0.025 * livello("combattere"), 0.05, 0.3)
	var soglia := _caso.randf_range(Armi.CARICA_MINIMA + 0.05, 0.95) if fretta else 1.0
	Input.action_press("attacca")
	var entrata := false
	var t_pieno := 0
	var k := 0.0
	for i in 240:
		await _fotogrammi(1)
		var g := _g()
		if g.stato == Giocatore.Stato.CARICA:
			entrata = true
		elif entrata or (g.stato != Giocatore.Stato.ATTACCO and i >= 3):
			break   # colpiti, caduti, o il colpo è partito da solo (carica piena tenuta troppo a lungo)
		if not entrata:
			continue
		k = g.carica_colpo()
		var vicino := true
		var bersaglio := is_instance_valid(n) and not (n is Nemico and (n as Nemico).stato == Nemico.Stato.MORTO)
		if bersaglio:
			var dx := n.global_position.x - g.global_position.x
			var v := 1 if dx > 0.0 else -1
			var mezza := (n as Nemico).mezza_larghezza() if n is Nemico else 10.0
			var giusta := maxf(Giocatore.SPAZIO + mezza + 4.0, float(g.colpo_attuale().get("p", 40.0)) * 0.8)
			vicino = absf(dx) <= giusta + 8.0 and g.verso == v
			Input.action_release("sinistra" if v > 0 else "destra")
			if absf(dx) > giusta or g.verso != v:
				Input.action_press("destra" if v > 0 else "sinistra")   # caricando si gira e si cammina piano
			else:
				Input.action_release("destra" if v > 0 else "sinistra")
			if n is Nemico and _pericolo(n as Nemico) in ["colpo", "balzo", "carica"]:
				if k < Armi.CARICA_MINIMA:
					Input.action_release("attacca")   # troppo presto: nessun colpo, ci si difende
					_rilascia_tutto()
					await _fotogrammi(1)
					return false
				break   # sopra il minimo: parte adesso, prima del suo
		if k >= 1.0:
			t_pieno += 1
		if (k >= soglia and vicino) or t_pieno > 60:
			break
	_ultimo_caricato = {"k": k, "intero": is_instance_valid(n) and int(n.get("vita")) > 0, "entrata": entrata,
			"uscita": Giocatore.Stato.keys()[_g().stato]}
	_rilascia_tutto()
	await _fotogrammi(2)
	for i in 60:   # il colpo pesante va fino in fondo
		if _g().stato != Giocatore.Stato.ATTACCO:
			break
		await _fotogrammi(1)
	return Rapporto.contatore("colpi_caricati") > caricati


func _voglia(tipo: String, mossa: String, base: float) -> bool:
	# Quanto spesso provare una mossa contro questo tipo di nemico: dalla voglia di base e da com'è andata
	# (mai zero e mai sempre: un po' di caso resta).
	var c: Array = (_mosse.get(tipo, {}) as Dictionary).get(mossa, [0, 0])
	var riuscita := (1.0 + float(c[1])) / (2.0 + float(c[0]))
	return _caso.randf() < clampf(base * (0.4 + 1.2 * riuscita), 0.05, 0.85)


func _ricorda_mossa(tipo: String, mossa: String, ok: bool) -> void:
	if not _mosse.has(tipo):
		_mosse[tipo] = {}
	var c: Array = (_mosse[tipo] as Dictionary).get(mossa, [0, 0])
	_mosse[tipo][mossa] = [int(c[0]) + 1, int(c[1]) + (1 if ok else 0)]


func _alle_spalle_contro(n: Nemico) -> void:
	# Contro chi para da davanti: gli si rotola attraverso e lo si colpisce alle spalle prima che si giri.
	# Riuscito se lo ferisce senza essere colpito; il conto decide quanto spesso riprovarci (_voglia).
	var tipo := n.tipo
	var vita_n := n.vita
	var vita_mia := _g().vita
	var v := 1 if n.global_position.x > _g().global_position.x else -1
	var avanti := "destra" if v > 0 else "sinistra"
	await _premi_insieme(avanti, "rotola")
	Input.action_release(avanti)
	for k in 40:
		if _g().stato != Giocatore.Stato.ROTOLATA:
			break
		await _fotogrammi(1)
	if is_instance_valid(n) and n.stato != Nemico.Stato.MORTO \
			and signf(n.global_position.x - _g().global_position.x) == float(-v):
		await _guarda(-v)
		await _tocca("attacca")
		await _fotogrammi(10)
	var ok := (not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO or n.vita < vita_n) and _g().vita >= vita_mia
	_contro_mosse["alle_spalle_provate"] = int(_contro_mosse.get("alle_spalle_provate", 0)) + 1
	if ok:
		_contro_mosse["alle_spalle_riuscite"] = int(_contro_mosse.get("alle_spalle_riuscite", 0)) + 1
	_ricorda_mossa(tipo, "alle_spalle", ok)


const VOGLIA_AMBIENTE := 0.7


func _ambiente_dietro(n: Nemico, v: int) -> String:
	# Cosa c'è subito dietro al nemico, dalla parte opposta al bot: "trappola", "acqua", "caduta" oppure "".
	var st: Stanza = _principale.stanza
	var piedi := n.global_position
	for t: Node in get_tree().get_nodes_in_group("trappole"):
		if not (t is Spuntoni or t is Pendolo):   # solo queste danno il critico (Spuntoni.ferisci)
			continue
		var z: Rect2 = t.call("zona")
		var oltre := (z.position.x - piedi.x) if v > 0 else (piedi.x - z.end.x)
		if oltre > -6.0 and oltre < 60.0 and piedi.y > z.position.y - 8.0 and piedi.y - 30.0 < z.end.y:
			return "trappola"
	if n.tipo not in Nemico.NUOTANO and not st.acqua_in(piedi + Vector2(v * 46.0, 12.0)).is_empty():
		return "acqua"
	var da := piedi + Vector2(v * (n.mezza_larghezza() + 24.0), -4.0)
	var giu := PhysicsRayQueryParameters2D.create(da, da + Vector2(0.0, Nemico.CADUTA_CRITICA + 4.0),   # niente sotto per più di tanto = critico
			Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	if st.get_world_2d().direct_space_state.intersect_ray(giu).is_empty():
		return "caduta"
	return ""


func _caricato_contro(n: Nemico, mossa: String = "caricato", pieno: bool = true) -> void:
	# Un colpo caricato in combattimento: riuscito se ferisce o stordisce senza che il bot sia colpito.
	var tipo := n.tipo
	var vita_n := n.vita
	var vita_mia := _g().vita
	_colpi_bot["caricati_provati"] = int(_colpi_bot.get("caricati_provati", 0)) + 1
	var partito := await _colpo_caricato(n, pieno)
	var colpito := not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO or n.vita < vita_n or n.stordito()
	var ok := partito and colpito and _g().vita >= vita_mia
	if ok:
		_colpi_bot["caricati_a_segno"] = int(_colpi_bot.get("caricati_a_segno", 0)) + 1
		if float(_ultimo_caricato.get("k", 0.0)) >= 1.0:
			_colpi_bot["pieni_a_segno"] = int(_colpi_bot.get("pieni_a_segno", 0)) + 1
	_ricorda_mossa(tipo, mossa, ok)
	if Dispositivo.in_prova:
		_dica("PROVA colpo caricato contro %s (%s): %s, carica %.2f, %s" % [tipo, mossa, "a segno" if ok else "non riuscito",
				float(_ultimo_caricato.get("k", 0.0)), str(_ultimo_caricato)])


func _colpisci_stordito(n: Nemico) -> void:
	# Guardia aperta: ci si avvicina e si colpisce subito; allo stremo (eseguibile) un colpo lo giustizia.
	# Con tempo d'avanzo e vita alta, a volte un colpo caricato pieno (lo stordimento non finisce prima).
	var g := _g()
	if n.eseguibile():
		_colpi_bot["esecuzioni_cercate"] = int(_colpi_bot.get("esecuzioni_cercate", 0)) + 1
	var giusta := Giocatore.SPAZIO + n.mezza_larghezza() + 6.0
	for i in 40:
		var dx := n.global_position.x - _g().global_position.x
		if absf(dx) <= giusta or not n.stordito() or _g().stato == Giocatore.Stato.MORTO:
			break
		Input.action_release("sinistra" if dx > 0.0 else "destra")
		Input.action_press("destra" if dx > 0.0 else "sinistra")
		await _fotogrammi(1)
	_rilascia_tutto()
	if not is_instance_valid(n) or not n.stordito():
		await _fotogrammi(1)
		return
	_colpi_bot["storditi_colpiti"] = int(_colpi_bot.get("storditi_colpiti", 0)) + 1
	var resta := float(n.get("_t_stordito"))
	if not n.eseguibile() and resta > Armi.tempo_carica(g.famiglia_arma()) + 0.5 \
			and _voglia(n.tipo, "caricato_stordito", VOGLIA_CARICATO_STORDITO):
		await _caricato_contro(n, "caricato_stordito")
		return
	await _guarda(1 if n.global_position.x > _g().global_position.x else -1)
	await _tocca("attacca")
	await _fotogrammi(6)
	if is_instance_valid(n) and n.stordito():
		await _tocca("attacca")
		await _fotogrammi(10)


func _fiasca_se_serve() -> void:
	# Riga 41: la fiasca quando resta poca vita, e solo se nessun nemico sveglio è a meno di 110 px (bere è un impegno).
	var g := _g()
	if g.fiasche <= 0 or g.sta_bevendo() or g.stato != Giocatore.Stato.NORMALE or g.vita > maxi(2, g.vita_massima() / 3):
		return
	for n: Nemico in _nemici_vivi():
		if n.stato not in [Nemico.Stato.DORME, Nemico.Stato.MORTO] and n.global_position.distance_to(g.global_position) < 110.0:
			return
	if g.bevi_fiasca():
		Rapporto.conta("bot_fiasche")


func _riposa_se_serve() -> void:
	# Riga 41: fiasche finite e poca vita, nessuno vicino: si va all'altare del riposo (vita e fiasche tornano piene).
	var g := _g()
	if g.fiasche > 0 or g.vita > maxi(2, g.vita_massima() / 3) or g.stato != Giocatore.Stato.NORMALE:
		return
	var altare := get_tree().get_first_node_in_group("riposi") as Node2D
	if altare == null or altare.global_position.distance_to(g.global_position) > 900.0:
		return
	for n: Nemico in _nemici_vivi():
		if n.stato not in [Nemico.Stato.DORME, Nemico.Stato.MORTO] and n.global_position.distance_to(g.global_position) < 200.0:
			return
	if await _usa(altare):
		Rapporto.conta("bot_riposi")


func _combatti_contro(n: Nemico, massimo: int = 1200) -> void:
	_lotte += 1
	var bersaglio_prima := _bersaglio_ora
	_bersaglio_ora = n.tipo
	var gia_in_combattimento := _in_combattimento
	_in_combattimento = true
	var t_tiro := 0
	var nascosto := 0
	# Contro lo stallo: se per otto secondi non cambia niente (nessuno si muove, nessuno si ferisce), si lascia.
	var inizio_ms := Engine.get_physics_frames()
	var istantanea := ""
	var ultimo_progresso := Engine.get_physics_frames()
	var bloccato := 0
	var vita_nemico := n.vita
	var vita_mia := _g().vita
	var prossima_scelta := 0   # le mosse nuove si decidono una volta ogni tanto, non a ogni fotogramma
	var andate := 0            # quante volte si è andati a cercare un pipistrello nascosto
	for i in massimo:
		if is_instance_valid(n) and n.tipo == "pipistrello" and n.stato == Nemico.Stato.DORME and _ignorato(n):
			break   # appeso dove non si arriva: lasciato stare (vedi _contro_pipistrello)
		_fiasca_se_serve()
		if is_instance_valid(n) and n.global_position.distance_to(_g().global_position) < 80.0:
			await _torna_alla_mischia()
		if is_instance_valid(n) and (n.vita < vita_nemico or _g().vita < vita_mia):
			vita_nemico = n.vita
			vita_mia = _g().vita
			ultimo_progresso = Engine.get_physics_frames()
		elif Engine.get_physics_frames() - ultimo_progresso > 60 * 15:
			# Quindici secondi senza ferire né essere feriti: irraggiungibile, per ora lo si lascia stare.
			if is_instance_valid(n):
				_ignora(n, 25)
			Rapporto.conta("bot_rinunce")
			break
		if Engine.get_physics_frames() - inizio_ms >= 480:
			inizio_ms = Engine.get_physics_frames()
			var ora := "%s %d %d %s" % [str((_g().global_position / 8.0).round()), _g().vita,
					n.vita if is_instance_valid(n) else -1, str((n.global_position / 8.0).round()) if is_instance_valid(n) else ""]
			if ora == istantanea:
				Rapporto.conta("stalli_bot")
				if Dispositivo.in_prova:
					_dica("PROVA stallo contro %s" % (n.tipo if is_instance_valid(n) else "?"))
				if is_instance_valid(n):
					_ignora(n, 20)   # non lo si ri-sceglie subito
				break
			istantanea = ora
		if not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO:
			break
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO:
			break
		# Combattendo non si resta sopra una trappola che sta per scattare: prima se ne esce dal lato più vicino
		# (rapporto del Pixel 0.1.49: quattro colpi degli spuntoni in quattro secondi a x 1593-1613).
		if g.is_on_floor() and await _esci_dalla_trappola():
			continue
		var d := n.global_position - g.global_position
		t_tiro -= 1
		if n.tipo in Nemico.VOLANTI:
			# Chi vola dietro un muro non si insegue: si lascia perdere dopo un po'.
			nascosto = 0 if _visibile(n) else nascosto + 1
			if nascosto > 90:
				# 11.3: un pipistrello sveglio in un'altra zona (per esempio nel sotterraneo, sotto i piedi) si va a
				# cercare là, come farebbe chi gioca; prima lo si lasciava e lo si ri-sceglieva all'infinito (la terza
				# ondata non finiva mai).
				var posto := _sotto_o_sopra(n)
				if not gia_in_combattimento and andate < 2 and posto != Vector2.INF and posto.distance_to(g.global_position) > 80.0:
					andate += 1
					nascosto = 0
					_rilascia_tutto()
					await _vai_a(posto, 16.0)
					continue
				_ignora(n, 20)
				break
			if await _contro_pipistrello(n, t_tiro <= 0):
				t_tiro = 36
			continue
		if absf(d.y) > 40.0 and not (n.tipo in Nemico.SALTANO and absf(d.y) < 70.0):
			# È su un'altra quota (per esempio il mago sulla piattaforma): se è a tiro gli si tira,
			# altrimenti ci si arriva.
			_rilascia_tutto()
			var arma := _scegli_arma(n)
			if arma != "" and t_tiro <= 0 and n.stato != Nemico.Stato.DORME and _a_tiro(n) != 0:
				await _tira_contro(n, arma)
				t_tiro = 30
				continue
			if not gia_in_combattimento:
				var lato := -28.0 if d.x > 0.0 else 28.0
				var raggiunto := await _vai_a(n.global_position + Vector2(lato, 0.0), 24.0)
				if not raggiunto:
					await _fotogrammi(10)
				continue
			break   # combattimento dentro un altro: chi è su un'altra quota lo cercherà quello di fuori
		# Stessa quota ma superfici diverse (per esempio un muro in mezzo): ci si arriva col navigatore.
		if absf(d.x) > 60.0 and _pericolo(n) == "":
			var mia := _nav.superficie_di(g.global_position)
			var sua := _nav.superficie_di(n.global_position)
			if mia != "" and sua != "" and mia != sua:
				_rilascia_tutto()
				if gia_in_combattimento:
					break
				var lato := -28.0 if d.x > 0.0 else 28.0
				if not await _vai_a(n.global_position + Vector2(lato, 0.0), 24.0):
					await _fotogrammi(10)
				continue
		var pericolo := _pericolo(n)
		if pericolo != "":
			await _difenditi(_pericolo_da_chi if is_instance_valid(_pericolo_da_chi) else n, pericolo)
			continue
		# Guardia aperta (parata perfetta, deviazione, colpo che stordisce): lo si colpisce subito, o lo si giustizia.
		if n.stordito():
			await _colpisci_stordito(n)
			continue
		var scegli := Engine.get_physics_frames() >= prossima_scelta
		# Controllo da capo (riga 15): come chi gioca, se dietro al nemico c'è una trappola, l'acqua o un salto nel vuoto,
		# un colpo caricato ce lo spinge dentro (critico d'ambiente). Scelto secondo com'è andata contro quel tipo.
		if _usa_speciali and scegli and absf(d.x) < 80.0 and n.tipo in Nemico.CORPO_A_CORPO and not n.sta_parando():
			var ambiente := _ambiente_dietro(n, 1 if d.x > 0.0 else -1)
			if ambiente != "" and _voglia(n.tipo, "ambiente", VOGLIA_AMBIENTE):
				prossima_scelta = Engine.get_physics_frames() + 75
				var critici := Rapporto.contatore("critici_ambiente")
				Rapporto.conta("bot_spinte_ambiente")
				await _caricato_contro(n, "spinta")
				for k in 50:   # lo spinto vola: si aspetta di vedere dove cade
					if not is_instance_valid(n) or Rapporto.contatore("critici_ambiente") > critici:
						break
					await _fotogrammi(1)
				var riuscita := Rapporto.contatore("critici_ambiente") > critici
				_ricorda_mossa(n.tipo if is_instance_valid(n) else _bersaglio_ora, "ambiente", riuscita)
				if riuscita:
					Rapporto.conta("bot_critici_ambiente")
					Rapporto.conta("bot_critici_" + ambiente)
				continue
		var v := 1 if d.x > 0.0 else -1
		var avanti := "destra" if v > 0 else "sinistra"
		Input.action_release("sinistra" if v > 0 else "destra")
		# Legge il nemico: mentre carica un colpo non gli si va addosso; dopo il colpo è scoperto.
		var tempi := n.tempi_attacco()
		var carica := n.stato == Nemico.Stato.ATTACCO and (float(n.get("_t_stato")) < float(tempi[2]) or n.colpi_in_arrivo() > 0)
		var scoperto := (n.stato == Nemico.Stato.ATTACCO and float(n.get("_t_stato")) >= float(tempi[2]) and n.colpi_in_arrivo() == 0) \
				or n.stato == Nemico.Stato.COLPITO
		# Prudenza: con poca vita non si resta addosso a chi non è scoperto; da lontano si tira.
		if g.vita <= 2 and not scoperto and n.tipo in Nemico.CORPO_A_CORPO:
			if absf(d.x) > 90.0 and t_tiro <= 0 and _scegli_arma(n) != "" and _a_tiro(n) != 0:
				await _tira_contro(n, _scegli_arma(n))
				t_tiro = 30
				continue
			if absf(d.x) < 90.0:
				Input.action_release(avanti)
				Input.action_press("sinistra" if v > 0 else "destra")
				await _fotogrammi(8)
				Input.action_release("sinistra" if v > 0 else "destra")
				continue
		if n.sotto_terra():
			# Il ghoul è sotto terra e la terra ti segue: si resta in movimento (quando si ferma e trema, ci pensa _pericolo).
			_contro_mosse["tane_viste"] = int(_contro_mosse.get("tane_viste", 0)) + (0 if _tana_vista else 1)
			_tana_vista = true
			var via := "sinistra" if _g().global_position.x < n.global_position.x else "destra"
			Input.action_release(avanti)
			Input.action_press(via)
			await _fotogrammi(6)
			Input.action_release(via)
			continue
		_tana_vista = false
		if n.in_ombra():
			# Il mago è sparito: lo si aspetta girati verso dove riappare (la sua posizione è già quella nuova).
			Input.action_release(avanti)
			if not _ombra_vista:
				_contro_mosse["ombre_viste"] = int(_contro_mosse.get("ombre_viste", 0)) + 1
			_ombra_vista = true
			await _fotogrammi(2)
			if is_instance_valid(n):
				await _guarda(1 if n.global_position.x > _g().global_position.x else -1)
			continue
		_ombra_vista = false
		if n.rotola():
			# Il Sepolto rotola attraverso: colpirlo ora è a vuoto. Si aspetta e ci si gira verso dove si rialza.
			Input.action_release(avanti)
			_contro_mosse["rotolate_viste"] = int(_contro_mosse.get("rotolate_viste", 0)) + 1
			await _fotogrammi(2)
			if is_instance_valid(n):
				await _guarda(1 if n.global_position.x > _g().global_position.x else -1)
			continue
		if n.sta_parando() and absf(d.x) < 70.0:
			# Para: non si colpisce lo scudo. Tre risposte, scelte secondo com'è andata contro questo tipo:
			# un colpo caricato pieno rompe la guardia, rotolargli alle spalle (para solo da davanti), aspettare.
			if scegli:
				prossima_scelta = Engine.get_physics_frames() + 75
				if _voglia(n.tipo, "caricato", VOGLIA_CARICATO_PARATA):
					await _caricato_contro(n)
					continue
				if absf(d.x) < 60.0 and _voglia(n.tipo, "alle_spalle", VOGLIA_ALLE_SPALLE):
					await _alle_spalle_contro(n)
					continue
			Input.action_release(avanti)
			_contro_mosse["parate_aspettate"] = int(_contro_mosse.get("parate_aspettate", 0)) + 1
			await _fotogrammi(4)
			continue
		# Il bestione para da davanti: magia da lontano, oppure gli si rotola alle spalle.
		# La prima volta si prova comunque un colpo di spada da davanti, per vedere che para.
		if n.tipo == "bestione" and not _armatura_provata and absf(d.x) < 80.0 and not n.esposto() \
				and n.stato != Nemico.Stato.ATTACCO:
			_armatura_provata = true
			for k in 30:   # un passo avanti, finché è a portata di spada (se attacca, si lascia stare)
				if not is_instance_valid(n) or n.stato == Nemico.Stato.ATTACCO \
						or absf(n.global_position.x - _g().global_position.x) < Giocatore.SPAZIO + n.mezza_larghezza() + 4.0:
					break
				Input.action_press(avanti)
				await _fotogrammi(1)
			Input.action_release(avanti)
			if is_instance_valid(n) and n.stato != Nemico.Stato.ATTACCO:
				await _guarda(v)
				await _tocca("attacca")
				await _fotogrammi(16)
			else:
				_armatura_provata = false   # ci si riprova alla prossima occasione
			continue
		if n.tipo == "bestione" and not n.esposto() and signf(-d.x) == float(n.verso) and not carica:
			if scegli and absf(d.x) < 110.0:
				prossima_scelta = Engine.get_physics_frames() + 75
				if _voglia(n.tipo, "caricato", VOGLIA_CARICATO_BESTIONE):
					await _caricato_contro(n)   # pieno rompe la guardia: passa la corazza
					continue
			if t_tiro <= 0 and g.puo_tirare("magia") and absf(d.x) > 50.0:
				await _tira_contro(n, "magia")
				t_tiro = 40
				continue
			if absf(d.x) < 60.0:
				await _premi_insieme(avanti, "rotola")   # gli si passa attraverso
				Input.action_release(avanti)
				for k in 40:
					if _g().stato != Giocatore.Stato.ROTOLATA:
						break
					await _fotogrammi(1)
				if is_instance_valid(n) and signf(n.global_position.x - _g().global_position.x) == float(-v) \
						and n.verso == v:
					_alle_spalle += 1   # è passato dietro e il bestione guarda ancora dall'altra parte
					await _guarda(-v)
					await _tocca("attacca")
					await _fotogrammi(8)
					await _tocca("attacca")
					await _fotogrammi(10)
				continue
		# Il mago che sparisce quando gli si va addosso: da lontano gli si tira, invece di rincorrerlo (si impara se paga).
		if n.tipo == "mago" and n.ha_mossa("passo_ombra") and absf(d.x) > 80.0 and t_tiro <= 0 and scegli \
				and _scegli_arma(n) != "" and _a_tiro(n) != 0:
			prossima_scelta = Engine.get_physics_frames() + 60
			if _voglia(n.tipo, "tiro_contro_ombra", VOGLIA_TIRO_OMBRA):
				var vita_n := n.vita
				await _tira_contro(n, _scegli_arma(n))
				t_tiro = 30
				await _fotogrammi(20)
				var ok := is_instance_valid(n) and n.vita < vita_n or not is_instance_valid(n)
				_ricorda_mossa(n.tipo if is_instance_valid(n) else "mago", "tiro_contro_ombra", ok)
				_contro_mosse["tiri_contro_ombra"] = int(_contro_mosse.get("tiri_contro_ombra", 0)) + 1
				continue
		if carica and absf(d.x) < 90.0:
			Input.action_release(avanti)
			await _fotogrammi(1)
		elif absf(d.x) > 95.0 and _caso.randf() < 0.04:
			await _premi_insieme(avanti, "schiva")  # scatto in avanti per accorciare
			Input.action_release(avanti)
		elif absf(d.x) > Giocatore.SPAZIO + n.mezza_larghezza() + 6.0:   # finché non lo si tocca (ora i corpi non si attraversano)
			Input.action_press(avanti)
			if g.is_on_floor() and _cassa_davanti(v):
				Input.action_press("su")   # anche in combattimento le casse si scavalcano, non si spingono
			else:
				Input.action_release("su")
			await _fotogrammi(1)
			# Spinge ma non avanza (qualcosa in mezzo): un salto; se non basta, da lontano; se no, si lascia stare.
			bloccato = bloccato + 1 if absf(_g().velocity.x) < 15.0 else 0
			if bloccato == 45:
				Input.action_press("salta")
				await _fotogrammi(14)
				Input.action_release("salta")
			elif bloccato >= 120:
				_rilascia_tutto()
				var arma := _scegli_arma(n)
				if arma != "" and _a_tiro(n) != 0:
					await _tira_contro(n, arma)
					bloccato = 46
				else:
					_ignora(n, 20)
					Rapporto.conta("bot_rinunce")
					break
		else:
			Input.action_release(avanti)
			Input.action_release("su")
			# Chi non può colpire subito (dorme, gira le spalle, ricarica): a volte un colpo caricato.
			var lungo := n.stato == Nemico.Stato.DORME or n.verso == v \
					or float(n.get("_t_ricarica")) > Armi.tempo_carica(g.famiglia_arma()) * 0.8
			if scegli and lungo and not carica:
				prossima_scelta = Engine.get_physics_frames() + 75
				if _voglia(n.tipo, "caricato_scoperto", VOGLIA_CARICATO_SCOPERTO):
					await _caricato_contro(n, "caricato_scoperto", false)
					continue
			# Controllo da capo (riga 29): la mossa in più dell'arma (giù + Attacca), se c'è e resta fiato; impara se funziona.
			if _usa_speciali and scegli and not carica and g.is_on_floor() and g.stamina >= Armi.STAMINA_SPECIALE + 10.0 \
					and not Armi.speciale(g.famiglia_arma()).is_empty() and _voglia(n.tipo, "speciale", VOGLIA_SPECIALE):
				prossima_scelta = Engine.get_physics_frames() + 75
				var vita_n_spec := n.vita
				var vita_mia_spec := g.vita
				await _guarda(v)
				Input.action_press("giu")
				await _tocca("attacca")
				Input.action_release("giu")
				await _fotogrammi(30)
				_ricorda_mossa(n.tipo if is_instance_valid(n) else _bersaglio_ora, "speciale",
						(not is_instance_valid(n) or n.vita < vita_n_spec or n.stordito()) and _g().vita >= vita_mia_spec)
				Rapporto.conta("bot_mosse_speciali")
				continue
			await _guarda(v)
			await _tocca("attacca")
			await _fotogrammi(6)
			# Più è bravo a combattere, più osa la combinazione intera (il secondo colpo, e dal livello 5 il terzo).
			var osa := clampf(0.45 + 0.04 * livello("combattere"), 0.45, 0.85)
			if _pericolo(n) == "" and (scoperto or _caso.randf() < osa):
				await _tocca("attacca")   # secondo colpo solo se non arriva niente
				await _fotogrammi(12)
				if livello("combattere") >= 5 and scoperto and is_instance_valid(n) and _pericolo(n) == "":
					await _tocca("attacca")
					await _fotogrammi(10)
			else:
				await _fotogrammi(4)
	_rilascia_tutto()
	_in_combattimento = gia_in_combattimento
	_bersaglio_ora = bersaglio_prima
	await _fotogrammi(10)


func _contro_pipistrello(n: Nemico, puo_tirare: bool) -> bool:
	# Chi vola: si schiva la picchiata (o lo si colpisce mentre scende), quando è basso e vicino lo si
	# colpisce con la spada, altrimenti gli si tira (anche in alto, con su). Vero se ha tirato.
	var g := _g()
	if n.stato == Nemico.Stato.DORME and _a_tiro(n) == 0:
		# Appeso e addormentato: ci si va sotto (si sveglia) o finché non è a tiro.
		var posto := _sotto_o_sopra(n)
		if posto != Vector2.INF:
			var arrivato := await _vai_a(posto, 12.0)
			if not arrivato and is_instance_valid(n):   # nel frattempo può essere morto (0.1.89: istanza già liberata)
				# Non ci si arriva da qui: lo si lascia stare per un po' (0.1.81: 133 s fermo sullo zoccolo della torre a
				# riprovare un pipistrello appeso irraggiungibile).
				_ignora(n, 30)
				Rapporto.conta("pipistrelli_irraggiungibili")
				if Dispositivo.in_prova:
					_dica("PROVA pipistrello appeso: non arriva a %s da %s" % [str(posto), str(_g().global_position.round())])
		await _fotogrammi(10)
		return false
	var pericolo := _pericolo(n)
	if pericolo != "":
		await _difenditi(n, pericolo)
		return false
	var d := n.centro() - (g.global_position + Vector2(0, -22))
	var v := 1 if d.x > 0.0 else -1
	if absf(d.x) < 42.0 and absf(d.y) < 34.0:
		_rilascia_tutto()
		await _guarda(v)
		await _tocca("attacca")
		await _fotogrammi(8)
		return false
	if absf(d.x) < 56.0 and d.y < -30.0 and d.y > -100.0 and g.is_on_floor():
		# Poco sopra la testa: si salta e lo si colpisce in aria.
		_rilascia_tutto()
		await _guarda(v)
		Input.action_press("salta")
		await _fotogrammi(9)
		await _tocca("attacca")
		Input.action_release("salta")
		await _fotogrammi(16)
		return false
	var arma := _scegli_arma(n)
	if puo_tirare and arma != "" and _a_tiro(n) != 0:
		return await _tira_contro(n, arma)
	# Troppo sopra la testa per prenderlo: ci si allontana un po'; altrimenti si aspetta che scenda.
	_rilascia_tutto()
	if arma != "" and d.y < -20.0 and absf(Vector2(v, 0.0).angle_to(d)) > 1.2:
		Input.action_press("destra" if v < 0 else "sinistra")
	await _fotogrammi(4)
	_rilascia_tutto()
	return false


func _pezzi_attesi() -> Array:
	# Come la figura: con l'arco la sinistra tiene l'arco (riga 51), e un pezzo usato da due oggetti conta una volta.
	var attesi: Array = []
	for posto in Equipaggiamento.POSTI:
		var id: String = Equipaggiamento.mano_sinistra() if posto == "mano_sinistra" else Equipaggiamento.indossati[posto]
		for p: String in Equipaggiamento.pezzi(id):
			if not attesi.has(p):
				attesi.append(p)
	attesi.sort()
	return attesi


func _pezzi_figura() -> Array:
	var visti: Array = (_g().sprite as FiguraViva).pezzi_visibili()
	visti.sort()
	return visti


func _pixel_pieni(img: Image) -> int:
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a >= 0.5:
				n += 1
	return n


# ------------------------------------------------------------------ fasi e fluidità

func _nuova_fase(nome: String) -> void:
	if _in_partita:
		return   # gli obiettivi della partita libera restano tutti nella fase "partita"
	_chiudi_fase()
	_numero_fase += 1
	fase_nome = nome
	_fase = {"nome": nome, "fotogrammi": 0, "tempo": 0.0, "peggiore_ms": 0.0, "lenti": 0, "molto_lenti": 0,
			"qualita": Dispositivo.livello}
	if _etichetta != null:
		_aggiorna_scritta()


func _chiudi_fase() -> void:
	if _fase.is_empty():
		return
	var t: float = _fase["tempo"]
	fasi.append({
		"nome": _fase["nome"],
		"secondi": snappedf(t, 0.1),
		"fps_medio": snappedf(float(_fase["fotogrammi"]) / t, 0.1) if t > 0.0 else 0.0,
		"ms_peggiore": snappedf(_fase["peggiore_ms"], 0.1),
		"sotto_30_fps": _fase["lenti"],
		"sotto_20_fps": _fase["molto_lenti"],
		"a_velo_chiuso": int(_fase.get("a_velo_chiuso", 0)),
		"ms_peggiore_a_velo_chiuso": snappedf(float(_fase.get("peggiore_a_velo_chiuso_ms", 0.0)), 0.1),
		"qualita": _fase["qualita"],
	})
	_fase = {}


func _controlla_pause() -> void:
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		# Revisione 62 (08 C-18): anche un nemico fermato in altro modo (fisica spenta) mentre si vede, non solo la tregua.
		# I nemici delle stanze lontane di un livello sono spenti e nascosti apposta (Stanza._aggiorna_pezzi): quelli no.
		if e.in_tregua or (e.is_inside_tree() and e.is_visible_in_tree() and not e.is_physics_processing() and e.stato != Nemico.Stato.MORTO):
			_pause_viste += 1   # non deve succedere mai: il bot non mette in pausa i nemici
			break


func _controlla_sovrapposti() -> void:
	# Controllo da giocatore: due nemici (o un nemico e chi gioca) che restano uno dentro l'altro.
	# Ogni coppia sovrapposta per più di metà della distanza giusta conta il tempo; il massimo va nel rapporto.
	var corpi: Array = []
	var visti_ora := {}
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		if e != null and e.solido():
			corpi.append([e, e.mezza_larghezza(), e.estensione_verticale(), e.tipo])
		# Nemici che "camminano sul posto": animazione di camminata e velocità, ma non si spostano.
		# 62e: nei livelli i nemici delle stanze lontane sono fermi e nascosti apposta (fase 14.2): non camminano sul posto.
		if e != null and e.stato != Nemico.Stato.MORTO and not e.in_tregua and e.is_physics_processing():
			var id := e.get_instance_id()
			visti_ora[id] = true
			var cammina := e.sprite.animazione == "cammina" and absf(e.velocity.x) > 5.0
			# Si guarda dove era un secondo fa (4 controlli): contro una cassa il corpo trema ma non avanza.
			var storia: Array = _posti_nemici.get(id, [])
			var prima: Vector2 = storia[0] if storia.size() >= 4 else e.global_position + Vector2(99, 0)
			if cammina and absf(prima.x - e.global_position.x) < 3.0:
				_sul_posto[id] = float(_sul_posto.get(id, 0.0)) + 0.25
				if Dispositivo.in_prova and is_equal_approx(float(_sul_posto[id]), 1.0):
					var urto := ""
					for i in e.get_slide_collision_count():
						var c := e.get_slide_collision(i)
						urto += "%s(%s n%s) " % [str((c.get_collider() as Node).get_path()), str((c.get_collider() as Node).get_parent().name), str(c.get_normal().snapped(Vector2(0.01, 0.01)))]
					_dica("PROVA sul posto: %s a %s stato %s tattica %s verso %d vel %s muro %s vuoto %s corpo %s anim %s urti %s giocatore %s %s fisica %s incastro %.2f pausa %.2f può %s modo %d padre %s t_stato %.2f id %d stanza %s" % [
						e.tipo, str(e.global_position.round()), Nemico.Stato.keys()[e.stato], e.tattica, e.verso,
						str(e.velocity.round()), e.is_on_wall(), e._vuoto_davanti(), e._corpo_davanti(), e.sprite.animazione,
						urto, str(_g().global_position.round()), Giocatore.Stato.keys()[_g().stato],
						e.is_physics_processing(), e._t_incastrato, e._t_pausa, e.can_process(), e.process_mode,
						str(e.get_parent()), e._t_stato, e.get_instance_id(), str(_principale.stanza)])
					for o: Node in get_tree().get_nodes_in_group("nemici"):
						var vicino := o as Nemico
						if vicino != e and vicino.global_position.distance_to(e.global_position) < 50.0:
							_dica("PROVA   vicino: %s a %s stato %s solido %s tregua %s" % [vicino.tipo,
								str(vicino.global_position), Nemico.Stato.keys()[vicino.stato], vicino.solido(), vicino.in_tregua])
					for f: Node in get_tree().get_nodes_in_group("forzieri") + get_tree().get_nodes_in_group("casse"):
						if (f as Node2D).global_position.distance_to(e.global_position) < 60.0:
							_dica("PROVA   oggetto vicino: %s a %s" % [f.name, str((f as Node2D).global_position)])
				if float(_sul_posto[id]) > _sul_posto_massimo:
					_sul_posto_massimo = float(_sul_posto[id])
					_sul_posto_chi = "%s a %s (%s)" % [e.tipo, str(e.global_position.round()), Nemico.Stato.keys()[e.stato]]
			else:
				_sul_posto.erase(id)
			storia.append(e.global_position)
			if storia.size() > 4:
				storia.pop_front()
			_posti_nemici[id] = storia
	for id: int in _posti_nemici.keys():
		if not visti_ora.has(id):
			_posti_nemici.erase(id)
			_sul_posto.erase(id)
	var g := _g()
	if g.stato not in [Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA, Giocatore.Stato.MORTO]:
		corpi.append([g, Giocatore.SPAZIO, Vector2(g.global_position.y - 40.0, g.global_position.y), "giocatore"])
	var viste := {}
	for i in corpi.size():
		for j in range(i + 1, corpi.size()):
			var a: Array = corpi[i]
			var b: Array = corpi[j]
			var dx := absf((a[0] as Node2D).global_position.x - (b[0] as Node2D).global_position.x)
			var va: Vector2 = a[2]
			var vb: Vector2 = b[2]
			if dx >= (float(a[1]) + float(b[1])) * 0.5 or va.y <= vb.x + 2.0 or vb.y <= va.x + 2.0:
				continue
			var chiave := "%d-%d" % [(a[0] as Node).get_instance_id(), (b[0] as Node).get_instance_id()]
			viste[chiave] = true
			_sovrapposti[chiave] = float(_sovrapposti.get(chiave, 0.0)) + 0.25
			if float(_sovrapposti[chiave]) > _sovrapposti_massimo:
				_sovrapposti_massimo = float(_sovrapposti[chiave])
				_sovrapposti_chi = "%s+%s a %s" % [a[3], b[3], str((a[0] as Node2D).global_position.round())]
	for chiave: String in _sovrapposti.keys():
		if not viste.has(chiave):
			_sovrapposti.erase(chiave)


func _process(delta: float) -> void:
	# Le ondate restano ferme finché il bot prova enigmi e meccanismi; le affronta nella sua fase.
	if in_corso and is_instance_valid(_principale.stanza) and _principale.stanza.ondate_attive != _ondate_permesse:
		_principale.stanza.ondate_attive = _ondate_permesse
	if _in_partita and is_instance_valid(_principale.stanza):
		var qui := _g().global_position
		if Engine.get_process_frames() % 10 == 0:
			var sotto := _nav.superficie_di(qui)
			if sotto != "" and _g().is_on_floor():
				_visitate[sotto] = true   # ogni zona dove passa, non solo dove decide
		if qui.distance_to(_ultimo_posto) > 16.0 or _obiettivo_ora == "aspetta" or get_tree().paused:
			_ultimo_posto = qui
			_t_fermo = 0.0
		else:
			_t_fermo += delta
			_stallo_massimo = maxf(_stallo_massimo, _t_fermo)
			if int(_t_fermo * 60.0) == 20 * 60:
				# Fermo da 20 secondi: lo si annota (dove, mentre faceva cosa) per capire e correggere.
				_fermate.append({"obiettivo": _obiettivo_ora, "x": roundi(qui.x), "y": roundi(qui.y)})
				if Dispositivo.in_prova:
					_dica("PROVA fermo da 20 s: %s a %s, %s" % [_obiettivo_ora, str(qui.round()), Giocatore.Stato.keys()[_g().stato]])
	if in_corso and Engine.get_process_frames() % 30 == 0:
		_aggiorna_scritta()
		_controlla_pause()
	if _in_partita and Engine.get_process_frames() % 15 == 0 and not get_tree().paused:
		_controlla_sovrapposti()
		_osserva_copertura()
	if _in_livello and Engine.get_process_frames() % 10 == 0 and not get_tree().paused:
		_osserva_livello()
	if _in_partita:
		_osserva_ferite()   # a ogni fotogramma (revisione di Gemini, issue #14: ogni 15 due colpi vicini contavano uno)
	if foto_ogni > 0 and in_corso and Engine.get_physics_frames() % foto_ogni == 0 and not get_tree().paused:
		_scatta("giro_" + fase_nome)
	if Dispositivo.in_prova and in_corso and Engine.get_process_frames() % 600 == 0 and _principale.stanza != null:
		var g := _g()
		_dica("PROVA traccia: %s %s %s" % [fase_nome, str(g.global_position.round()), Giocatore.Stato.keys()[g.stato]])
	if _fase.is_empty() or (get_tree().paused and fase_nome != "menu_mosse"):
		return
	var ms := delta * 1000.0
	_fase["fotogrammi"] += 1
	_fase["tempo"] += delta
	if _principale.velo_chiuso():
		# A velo nero chiuso (stanza nuova fra una prova e l'altra) chi guarda non vede niente: contati a parte.
		_fase["a_velo_chiuso"] = int(_fase.get("a_velo_chiuso", 0)) + 1
		_fase["peggiore_a_velo_chiuso_ms"] = maxf(float(_fase.get("peggiore_a_velo_chiuso_ms", 0.0)), ms)
		return
	_fase["peggiore_ms"] = maxf(_fase["peggiore_ms"], ms)
	if ms > LENTO_MS:
		_fase["lenti"] += 1
	if ms > MOLTO_LENTO_MS:
		_fase["molto_lenti"] += 1


func _crea_scritta() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 25
	add_child(strato)
	# Meno invadente (issue #8): piccola, argento, su una striscia scura larga quanto il testo, in alto al centro.
	_etichetta = Label.new()
	_etichetta.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_etichetta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_etichetta.position.y = 4.0
	_etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etichetta.add_theme_font_size_override("font_size", 16)
	_etichetta.add_theme_color_override("font_color", Hud.ARGENTO)
	_etichetta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_etichetta.add_theme_constant_override("outline_size", 4)
	var striscia := StyleBoxFlat.new()
	striscia.bg_color = Color(0, 0, 0, 0)   # riga 48a: niente striscia scura sotto la scritta del bot
	striscia.border_color = Hud.ARGENTO_SCURO
	striscia.border_width_bottom = 1
	striscia.content_margin_left = 10
	striscia.content_margin_right = 10
	striscia.content_margin_top = 1
	striscia.content_margin_bottom = 2
	_etichetta.add_theme_stylebox_override("normal", striscia)
	_etichetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(_etichetta)


# ------------------------------------------------------------------ partita

func _esegui() -> void:
	# Si parte sempre dalla stessa stanza e dagli stessi valori: i risultati sono confrontabili.
	if _principale.menu.aperto:
		_principale.menu.chiudi()
	var dietro_il_velo := not Dispositivo.in_prova   # rapporti del Pixel 0.1.104: le impostazioni cambiano dietro il velo
	if dietro_il_velo:
		await _principale.chiudi_velo()
	Impostazioni.ripristina()
	Equipaggiamento.ripristina()
	Equipaggiamento.azzera_tesori()   # senza tesori i forzieri danno sempre qualcosa (alla fine tornano quelli di chi gioca)
	# La memoria dei nemici NON si azzera: bot e nemici imparano e crescono partita dopo partita.
	Impostazioni.scrivi("grafica/qualita", "alta")
	Impostazioni.scrivi("controlli/vibrazione", false)
	_principale.ricomincia_stanza()
	_nuova_fase("avvio")
	if dietro_il_velo:
		await _fotogrammi_in_pausa(30)   # il telefono prepara qui gli effetti nuovi, a velo chiuso
		_principale.apri_velo()
	await _fotogrammi(60)
	var g := _g()
	_verifica("avvio: giocatore a terra", g.is_on_floor() and absf(g.position.y - Stanza.PAVIMENTO) < 2.0, str(g.position))
	var coni: int = _principale.stanza.find_children("*", "PointLight2D", true, false).filter(
			func(l: PointLight2D) -> bool: return l.shadow_enabled).size()
	_verifica("avvio: qualità alta, ombre corte di muri e pilastri, niente coni neri", Dispositivo.livello == "alta"
			and _principale.stanza.torce_con_ombra() > 0 and coni == 0,
			"%s, torce con ombra %d, luci con le ombre del motore %d" % [Dispositivo.livello, _principale.stanza.torce_con_ombra(), coni])
	await _scatta("inizio")

	# Prima le prove tecniche (comandi, menu, armi, qualità...), in un ordine diverso a ogni giro e con i nemici
	# sempre svegli: MAI in pausa (decisione di Vincenzo, 27/11/2026). Se i nemici disturbano una prova, il bot
	# si difende e la rifà. Poi la partita libera, dove decide da solo cosa fare. Alla fine le prestazioni.
	var prima := true
	for nome: String in ordine_prove(_caso.seed):
		if not (solo_fasi.is_empty() or solo_fasi.has(nome)):
			continue
		if not prima and not nome in ["sotterraneo", "bottino"]:
			# Ogni prova parte dalla stanza com'era (le prove precedenti rompono barili, spostano casse...).
			await _principale.ricomincia_con_velo("Prossima prova: %s" % NOMI_PROVE[nome])
			await _fotogrammi(20)
		prima = false
		await _prova_tecnica(Callable(self, "_" + nome), nome)
	if solo_fasi.is_empty() or solo_fasi.has("partita"):
		await _partita()
	if solo_fasi.is_empty() or solo_fasi.has("prestazioni"):
		await _prestazioni()
	_verifica("i nemici non vanno mai in pausa durante il bot", _pause_viste == 0, "viste %d" % _pause_viste)
	_chiudi_fase()
	await _concludi("bot")


func _rifugio() -> void:
	# Controllo da capo (riga 47a): il ciclo del rifugio come chi gioca. Dall'altare del riposo "Torna al rifugio" (il sogno
	# finisce, passa una notte, lo zaino arriva a casa); nel rifugio si va al portale e si riparte nel primo mondo.
	_nuova_fase("rifugio")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var altare: Node2D = null
	for r: Node in get_tree().get_nodes_in_group("riposi"):
		altare = r as Node2D
	_verifica("rifugio: c'è un altare del riposo", altare != null and d != null)
	if altare == null or d == null:
		return
	var ritorni := Rapporto.contatore("ritorni_al_rifugio")
	d.prossime_scelte = [0]   # "Torna al rifugio"
	await _usa(altare)
	for i in 300:
		if _principale.in_rifugio and not bool(_principale.get("_in_transizione")):
			break
		await _fotogrammi(1)
	d.prossime_scelte = []
	await _fotogrammi(90)   # il velo si toglie
	_verifica("rifugio: dall'altare il bot torna al rifugio (il sogno finisce, lo zaino arriva a casa)",
			_principale.in_rifugio and Rapporto.contatore("ritorni_al_rifugio") > ritorni)
	if not _principale.in_rifugio:
		return
	var nav_prima := _nav
	_nav = Navigatore.new(_principale.stanza.superfici_qui(), _principale.stanza.passaggi_qui())
	_nav.condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
	var portale: Node2D = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if String(p.get("tipo")) == "portale":
			portale = p as Node2D
	var partenze := Rapporto.contatore("partenze_dal_rifugio")
	var trovato := portale != null   # salvato subito: ripartendo il portale si libera (e un nodo liberato risulta null)
	if portale != null:
		d.prossime_scelte = [0]   # il primo mondo della mappa dei sogni; la veglia prende l'ultima opzione ("Parti subito")
		await _usa(portale)
		for i in 300:
			if not _principale.in_rifugio and not bool(_principale.get("_in_transizione")):
				break
			await _fotogrammi(1)
		d.prossime_scelte = []
	_nav = nav_prima
	await _fotogrammi(40)
	_verifica("rifugio: dal portale il bot riparte nel sogno", trovato and not _principale.in_rifugio
			and Rapporto.contatore("partenze_dal_rifugio") > partenze, "portale %s" % trovato)
	if _principale.in_rifugio:
		_principale.parti_dal_rifugio(0)   # non deve restare nel rifugio: le prove dopo vogliono la stanza di prova
		await _fotogrammi(120)


func _livello() -> void:
	# Fase 14.1: un livello costruito dai dati (stanze della cripta mescolate col seme), attraversato dall'ingresso
	# all'uscita con il navigatore costruito sulle sue superfici. I nemici ci sono e si affrontano come sempre.
	_nuova_fase("livello")
	var def := Livello.carica("cripta_prova")
	var seme := _caso.randi() if seme_livello < 0 else seme_livello
	var l := Livello.costruisci(def, seme)
	var difetti := Livello.controlla(l)
	_verifica("livello: la traccia si riempie e il livello non ha difetti", difetti.is_empty(), "seme %d, %s" % [seme, difetti])
	if not difetti.is_empty():
		return
	var nav_prima := _nav
	_principale.livello_attivo = l
	await _principale.ricomincia_con_velo("Livello: " + String(l["tema"]))
	await _fotogrammi(20)
	_nav = Navigatore.new(_principale.stanza.superfici_qui(), _principale.stanza.passaggi_qui())
	_nav.condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
	var stanze_prima := Rapporto.contatore("stanze_attraversate")
	var arrivato := false
	_livello_attivo_bot = l
	_cose_livello = {}
	_in_livello = true
	# Controllo da capo (riga 21): passando accanto a una pietra veggente il bot la guarda, come chi gioca (rivela le cose
	# finte). Il livello va da sinistra a destra: le pietre si visitano in quell'ordine, poi si va all'uscita.
	var pietre: Array = (l.get("veggenti", []) as Array).duplicate()
	pietre.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for posto: Vector2 in pietre:
		await _vai_a(posto + Vector2(-14, 0), 16.0)
		for n: Node in get_tree().get_nodes_in_group("interagibili"):
			if n is Veggente and (n as Node2D).global_position.distance_to(posto) < 8.0 and (n as Veggente).puo_interagire():
				var prima := Rapporto.contatore("pietre_veggenti")
				await _usa(n as Node2D)
				if Rapporto.contatore("pietre_veggenti") > prima:
					_cose_livello["veggenti"] = true
	for giro in 4:   # morendo si riparte dall'ingresso: si riprova
		await _vai_a(l["uscita"], 16.0)
		if _g().global_position.distance_to(l["uscita"]) < 32.0:
			arrivato = true
			break
	_in_livello = false
	Input.action_release("ancora")
	# Controllo da capo (voce 8): cosa c'era nel livello e cosa il bot ha attraversato davvero.
	var presenti := {}
	for chiave: String in ["maree", "forze", "eventi", "arene", "finti"]:
		var con_posto := (l.get(chiave, []) as Array).filter(func(c: Variant) -> bool: return c is Dictionary and ((c as Dictionary).has("rett")
				or (c as Dictionary).has("pos") or (c as Dictionary).has("centro") or (c as Dictionary).has("stanza")))
		if not con_posto.is_empty():
			presenti[chiave] = bool(_cose_livello.get(chiave, false))
	if not (l.get("veggenti", []) as Array).is_empty():
		presenti["veggenti"] = bool(_cose_livello.get("veggenti", false))
	Rapporto.sezione("livello_cose", {"presenti": presenti, "uscita": _principale.stanza.uscita != null})
	_verifica("livello: attraversa le cose speciali che il livello ha (maree, forze, eventi, arene, cose finte, pietre veggenti)",
			not arrivato or presenti.values().all(func(v: bool) -> bool: return v), str(presenti))
	var stanze := Rapporto.contatore("stanze_attraversate") - stanze_prima
	_verifica("livello: il bot va dall'ingresso all'uscita attraversando le stanze", arrivato and stanze >= l["stanze"].size() - 1,
			"seme %d, stanze %s, attraversate %d, qui %s" % [seme, l["stanze"].map(func(st: Dictionary) -> String: return st["nome"]),
			stanze, str(_g().global_position.round())])
	Rapporto.sezione("livello_pezzi", _principale.stanza.misure_pezzi())   # fase 14.2: fotogrammi per stanza
	_nav = nav_prima
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("Torno alla stanza di prova")
	await _fotogrammi(20)


var _in_livello := false
var seme_livello := -1   # solo le prove sul computer (--seme-livello=N): -1 = a caso
var _livello_attivo_bot := {}
var _cose_livello := {}


func _osserva_livello() -> void:
	# Nel livello: segna le cose speciali dentro cui il bot è passato (il centro del corpo nel loro rettangolo).
	var qui := _g().global_position + Vector2(0, -16)
	for chiave: String in ["maree", "forze", "eventi", "arene", "finti"]:
		if bool(_cose_livello.get(chiave, false)):
			continue
		for c: Variant in _livello_attivo_bot.get(chiave, []):
			var r := Rect2()
			if c is Dictionary and (c as Dictionary).has("rett"):
				r = (c as Dictionary)["rett"]
			elif c is Dictionary and (c as Dictionary).has("pos"):
				r = Rect2((c as Dictionary)["pos"] - Vector2(60, 80), Vector2(120, 100))
			elif c is Dictionary and (c as Dictionary).has("centro"):
				r = Rect2((c as Dictionary)["centro"] - Vector2(160, 160), Vector2(320, 320))
			elif c is Dictionary and (c as Dictionary).has("stanza"):
				r = (c as Dictionary)["stanza"]
			if r.size != Vector2.ZERO and r.grow(24.0).has_point(qui):
				_cose_livello[chiave] = true
				break


func _movimento() -> void:
	_nuova_fase("movimento")
	await _vai_a(Stanza.INIZIO, 8.0)
	var g := _g()
	var x0 := g.position.x
	var verso := "sinistra" if _caso.randf() < 0.5 else "destra"   # non sempre dallo stesso lato
	await _tieni(verso, 20 + _caso.randi_range(0, 8))
	_verifica("corsa", (g.position.x < x0 - 20.0) if verso == "sinistra" else (g.position.x > x0 + 20.0),
			"%s %.0f -> %.0f" % [verso, x0, g.position.x])
	await _fotogrammi(20)
	Input.action_press("salta")
	var quota := g.position.y
	for i in 45:
		await _fotogrammi(1)
		quota = minf(quota, g.position.y)
	Input.action_release("salta")
	await _fotogrammi(30)
	_verifica("salto", quota < Stanza.PAVIMENTO - 60.0 and g.is_on_floor(), "apice %.0f px" % (Stanza.PAVIMENTO - quota))

	_nuova_fase("attacchi")
	var colpi := Rapporto.contatore("attacchi")
	await _tocca("attacca")
	await _fotogrammi(8)
	await _tocca("attacca")
	await _fotogrammi(12)
	await _scatta("attacco")
	await _fotogrammi(40)
	_verifica("due colpi in fila", Rapporto.contatore("attacchi") == colpi + 2 and g.stato == Giocatore.Stato.NORMALE,
			"attacchi %d" % (Rapporto.contatore("attacchi") - colpi))


func _oggetti() -> void:
	_nuova_fase("cassa_e_barili")
	var cassa := _cassa_vicina(350.0)
	await _vai_a(Vector2(cassa.position.x - 28.0, Stanza.PAVIMENTO), 4.0)
	await _guarda(1)
	if _sparita(cassa):   # revisione 62 (grave 14): morto per strada, la cassa di prima non c'è più
		return
	var cassa_x := cassa.position.x
	await _tieni("destra", 70)
	await _scatta("cassa")
	await _fotogrammi(20)
	if _sparita(cassa):
		return
	_verifica("cassa spinta", cassa.position.x > cassa_x + 12.0, "%.0f -> %.0f" % [cassa_x, cassa.position.x])

	# I barili stanno oltre la cassa: si scavalca la cassa e li si colpisce.
	var rotti := Rapporto.contatore("oggetti_rotti")
	var scavalchi := Rapporto.contatore("scavalchi")
	await _vai_a(Vector2(486, Stanza.PAVIMENTO), 6.0)
	await _guarda(-1)
	await _tocca("attacca")
	await _fotogrammi(14)
	await _scatta("barile")
	await _fotogrammi(30)
	var barili_vicini: Array = get_tree().get_nodes_in_group("rompibili").filter(func(b: Node) -> bool:
		return is_instance_valid(b) and (b as Node2D).global_position.distance_to(_g().global_position) < 120.0).map(
				func(b: Node) -> String: return str((b as Node2D).global_position.round()))
	_verifica("barile rotto", Rapporto.contatore("oggetti_rotti") > rotti, "rotti %d, io a %s, barili vicini %s" % [
			Rapporto.contatore("oggetti_rotti"), str(_g().global_position.round()), str(barili_vicini)])
	_verifica("per passare la cassa la scavalca", Rapporto.contatore("scavalchi") > scavalchi,
			"scavalchi %d" % (Rapporto.contatore("scavalchi") - scavalchi))


func _qualita() -> void:
	_nuova_fase("qualita")
	Impostazioni.scrivi("grafica/qualita", "bassa")
	await _fotogrammi(30)
	await _scatta("qualita_bassa")
	_verifica("qualità bassa: niente ombre", Dispositivo.livello == "bassa" and _principale.stanza.torce_con_ombra() == 0)
	Impostazioni.scrivi("grafica/qualita", "alta")
	Impostazioni.scrivi("grafica/palette", false)
	await _fotogrammi(30)
	await _scatta("senza_palette")
	Impostazioni.scrivi("grafica/palette", true)
	await _fotogrammi(10)
	Impostazioni.scrivi("grafica/luci_ombra", 0)
	await _fotogrammi(10)
	var spente: bool = _principale.stanza.torce_con_ombra() == 0
	Impostazioni.scrivi("grafica/luci_ombra", -1)
	await _fotogrammi(10)
	_verifica("ombre dei muri: si spengono a mano e tornano in automatico", spente and _principale.stanza.torce_con_ombra() > 0)
	# Figure dettagliate (0.1.37): in alta, su uno schermo con almeno 2 pixel per pixel di gioco, il mondo
	# si disegna al doppio e personaggio e nemici usano il doppio dei pixel; in bassa no.
	var doppia := float(_principale.get("_scala")) >= 4.0 and float(Impostazioni.leggi("grafica/risoluzione")) >= 1.0   # riga 54
	var attesa := 2 if doppia else 1
	var mondo_vp: SubViewport = _principale.mondo
	_verifica("figure dettagliate in alta (densità %d)" % attesa, SpriteAnimato.densita_figure == attesa
			and _g().sprite.densita_px == attesa and (attesa == 1 or mondo_vp.size.y == mondo_vp.size_2d_override.y * 2),
			"densità %d, mondo %s" % [SpriteAnimato.densita_figure, mondo_vp.size])
	await _scatta("figure_dettagliate")
	Impostazioni.scrivi("grafica/figure", 0)   # riga 54: in tutte le qualità le figure sono dettagliate; spente a mano no
	await _fotogrammi(10)
	var normali := SpriteAnimato.densita_figure == 1 and _g().sprite.densita_px == 1
	Impostazioni.scrivi("grafica/figure", -1)
	await _fotogrammi(10)
	_verifica("figure: spente a mano definizione normale, poi di nuovo dettagliate", normali and SpriteAnimato.densita_figure == attesa)


func _tasti_a_schermo() -> void:
	_nuova_fase("tasti_a_schermo")
	await _vai_a(Vector2(560, Stanza.PAVIMENTO), 8.0)
	await _guarda(-1)
	var area := get_viewport().get_visible_rect().size
	var leva := Vector2(area.x * 0.2, area.y * 0.75)
	_tocco_schermo(0, leva, true)
	await _fotogrammi(3)
	_verifica("i tasti a schermo compaiono al tocco", Controlli.touch and _principale.hud.tasti_a_schermo_visibili())
	var x0 := _g().position.x
	_trascina(0, leva, leva + Vector2(90.0, 0.0))
	await _fotogrammi(30)
	await _scatta("tasti_a_schermo")
	_verifica("la leva a schermo muove il giocatore", _g().position.x > x0 + 20.0, "%.0f -> %.0f" % [x0, _g().position.x])
	var colpi := Rapporto.contatore("attacchi")
	var tasto: Vector2 = _principale.hud.centro_tasto("attacca")
	_tocco_schermo(1, tasto, true)
	await _fotogrammi(4)
	_tocco_schermo(1, tasto, false)
	_tocco_schermo(0, leva + Vector2(90.0, 0.0), false)
	await _fotogrammi(40)
	_verifica("il tasto Colpo a schermo attacca", Rapporto.contatore("attacchi") == colpi + 1)
	Equipaggiamento.indossa("arma", "arco")   # riga 51: dall'arco il tasto Arma passa alla balestra (frecce -> dardi)
	_g().munizioni["dardi"] = maxi(int(_g().munizioni["dardi"]), 2)
	await _fotogrammi(3)
	var arma_prima := _g().arma_distanza
	var tasto_arma: Vector2 = _principale.hud.centro_tasto("cambia_arma")
	_tocco_schermo(1, tasto_arma, true)
	await _fotogrammi(3)
	_tocco_schermo(1, tasto_arma, false)
	await _fotogrammi(3)
	var tiri := Rapporto.contatore("tiri")
	var tasto_tiro: Vector2 = _principale.hud.centro_tasto("tira")
	_tocco_schermo(1, tasto_tiro, true)
	await _fotogrammi(3)
	_tocco_schermo(1, tasto_tiro, false)
	await _fotogrammi(40)
	_verifica("i tasti Arma e Tira a schermo cambiano arma e tirano", _g().arma_distanza != arma_prima
			and Rapporto.contatore("tiri") == tiri + 1, "%s -> %s, tiri %d" % [arma_prima, _g().arma_distanza, Rapporto.contatore("tiri") - tiri])
	var tasto_fisico := InputEventKey.new()
	tasto_fisico.keycode = KEY_J
	tasto_fisico.physical_keycode = KEY_J
	tasto_fisico.pressed = true
	Input.parse_input_event(tasto_fisico)
	await _fotogrammi(2)
	tasto_fisico.pressed = false
	Input.parse_input_event(tasto_fisico)
	await _fotogrammi(3)
	_verifica("con un tasto fisico i tasti a schermo spariscono", not Controlli.touch and not _principale.hud.tasti_a_schermo_visibili())
	# Grandezza dei tasti: adatta allo schermo finché non si sceglie a mano.
	var automatica := Dispositivo.scala_touch()
	Impostazioni.scrivi("controlli/dimensione_touch", 1.45)
	_verifica("grandezza tasti: automatica e poi scelta a mano",
			automatica >= 1.0 and automatica <= 1.6 and is_equal_approx(Dispositivo.scala_touch(), 1.45),
			"auto %.2f, scelta %.2f" % [automatica, Dispositivo.scala_touch()])
	Impostazioni.scrivi("controlli/dimensione_touch", -1.0)


func _menu_e_aspetto() -> void:
	# Pausa, aspetto scelto dal menu, anteprima animata con tutte le azioni da provare.
	_nuova_fase("menu")
	_principale._alterna_pausa()
	await _fotogrammi_in_pausa(5)
	await _scatta("menu")
	_verifica("pausa: menu aperto e gioco fermo", _principale.menu.aperto and get_tree().paused)
	var figura := _g().sprite as FiguraViva
	_verifica("aspetto: il protagonista è una figura viva", figura != null)
	if figura == null:
		return
	_verifica("aspetto: pezzi predefiniti addosso", _pezzi_figura() == _pezzi_attesi(), str(_pezzi_figura()))
	var con_immagini := DisplayServer.get_name() != "headless"
	var prima := Image.new()
	if con_immagini:
		prima = figura.immagine()
		_verifica("aspetto: la figura è disegnata", _pixel_pieni(prima) > 120, "pixel %d" % _pixel_pieni(prima))
	var menu: Menu = _principale.menu
	menu.mostra_scheda("aspetto")   # riga 62d: nel menu sviluppatore (il bot si avvia da lì)
	var scelta: OptionButton = menu.get("_scelte_oggetto")["copricapo"]
	var foto := figura.disegni
	for i in scelta.item_count:
		if scelta.get_item_metadata(i) == "elmo_cavaliere":
			scelta.select(i)
			scelta.item_selected.emit(i)
	await _fotogrammi_in_pausa(3)
	if con_immagini:
		await RenderingServer.frame_post_draw
	_verifica("aspetto: elmo scelto dal menu", Equipaggiamento.indossati["copricapo"] == "elmo_cavaliere"
			and _pezzi_figura().has("Cavaliere__Knight_Helmet"), str(_pezzi_figura()))
	_verifica("aspetto: nuova foto anche in pausa", figura.disegni > foto, "foto %d -> %d" % [foto, figura.disegni])
	if con_immagini:
		_verifica("aspetto: l'immagine cambia con l'elmo", figura.immagine().get_data() != prima.get_data())
	await _scatta("menu_aspetto")

	var colore: OptionButton = menu.get("_scelte_colore")["mantello"]
	for i in colore.item_count:
		if colore.get_item_metadata(i) == "sangue":
			colore.select(i)
			colore.item_selected.emit(i)
	await _fotogrammi_in_pausa(2)
	var mantello: String = Equipaggiamento.pezzi(Equipaggiamento.indossati["mantello"])[0]
	var mi: MeshInstance3D = figura.get("_pezzi")[mantello][0]
	var tinta: Color = (mi.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tinta")
	_verifica("aspetto: mantello color sangue", Equipaggiamento.colori["mantello"] == "sangue"
			and tinta.is_equal_approx(Equipaggiamento.COLORI["sangue"][1]), str(tinta))

	# Ogni azione da provare, sull'anteprima del menu (gioco in pausa).
	_nuova_fase("menu_mosse")
	var vetrina: FiguraViva = menu.vetrina
	_verifica("mosse: anteprima animata pronta", vetrina != null and menu.tasti_prova.size() >= 30, "tasti %d" % menu.tasti_prova.size())
	var non_partite: Array = []
	var scorri := menu.get("_scorri") as ScrollContainer   # la pagina delle schede (dalla 0.1.107 scorre anche la colonna a sinistra)
	for azione: String in menu.tasti_prova:
		scorri.ensure_control_visible(menu.tasti_prova[azione])  # come farebbe chi gioca
		(menu.tasti_prova[azione] as Button).pressed.emit()
		await _fotogrammi_in_pausa(3)
		if vetrina.animazione != azione:
			non_partite.append(azione)
		await _attendi_in_pausa(minf(vetrina.durata(azione), 2.5) + 0.1)
		if azione in ["colpo_rotante", "saluto", "attacco1", "arrampica", "appeso", "nuota", "galleggia"]:
			await _scatta("prova_" + azione)
	_verifica("mosse: ogni azione del menu si vede nell'anteprima", non_partite.is_empty(), str(non_partite))

	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	var validi := true
	for giro in 12:
		Equipaggiamento.casuale(caso)
		await _fotogrammi_in_pausa(1)
		for posto in Equipaggiamento.POSTI:
			var id: String = Equipaggiamento.indossati[posto]
			if not Equipaggiamento.OGGETTI.has(id) or Equipaggiamento.OGGETTI[id][0] != posto:
				validi = false
		if _pezzi_figura() != _pezzi_attesi():
			validi = false
	_verifica("aspetto: 12 combinazioni a caso tutte addosso", validi, str(Equipaggiamento.descrizione()))
	var cfg := ConfigFile.new()
	var salvato := cfg.load(Equipaggiamento.PERCORSO) == OK
	for posto in Equipaggiamento.POSTI:
		salvato = salvato and cfg.get_value("oggetti", posto, "") == Equipaggiamento.indossati[posto] \
				and cfg.get_value("colori", posto, "") == Equipaggiamento.colori[posto]
	_verifica("aspetto: salvato su file", salvato)
	var tutti_presenti := true
	for p: String in Equipaggiamento.tutti_i_pezzi():
		if not figura.get("_pezzi").has(p):
			tutti_presenti = false
			_dica("PROVA pezzo mancante nel manichino: ", p)
	_verifica("aspetto: ogni oggetto ha i suoi pezzi nel manichino", tutti_presenti)
	var gruppi_mancanti: Array = []
	for id: String in Equipaggiamento.MOSSE:
		if not figura.gruppi_di_mosse().has(id):
			gruppi_mancanti.append(id)
	_verifica("mosse: ogni gruppo ha le sue animazioni", gruppi_mancanti.is_empty(), str(gruppi_mancanti))
	Equipaggiamento.ripristina()
	await _fotogrammi_in_pausa(2)
	_verifica("aspetto: ripristino", Equipaggiamento.indossati == Equipaggiamento.PREDEFINITO and _pezzi_figura() == _pezzi_attesi())
	await _menu_impostazioni(menu)
	_principale._alterna_pausa()
	await _fotogrammi(5)
	_verifica("ripresa dal menu", not _principale.menu.aperto and not get_tree().paused)


func _menu_impostazioni(menu: Menu) -> void:
	# Le cinque schede delle impostazioni, usate come le userebbe chi gioca (linguette, voci, cursori).
	_nuova_fase("menu_impostazioni")
	var minimi := {"gioco": 14, "schermo": 8, "grafica": 14, "audio": 10, "accessibilita": 10}   # riga 62d: le voci tecniche nel menu sviluppatore
	for coppia: Array in Menu.SCHEDE:
		var nome: String = coppia[0]
		(menu.get("_linguette")[nome] as Button).pressed.emit()
		await _fotogrammi_in_pausa(2)
		_verifica("menu: scheda %s aperta dalla linguetta" % nome, menu.pagina_visibile(nome) and menu.scheda == nome)
		_verifica("menu: scheda %s con i suoi controlli" % nome, menu.controlli_scheda(nome) >= int(minimi[nome]), str(menu.controlli_scheda(nome)))
		await _scatta("menu_" + nome)
	var vista: TextureRect = _principale.get("_vista")
	var mondo: SubViewport = _principale.mondo
	# Schermo: le grandezze del mondo vengono dal dispositivo; "Sempre 360 righe" cambia la tela.
	menu.mostra_scheda("schermo")
	_verifica("schermo: grandezze proposte dal dispositivo", menu.opzioni_di("schermo/scala").size() >= 2, str(menu.opzioni_di("schermo/scala")))
	_verifica("schermo: limiti FPS proposti", menu.opzioni_di("grafica/limite_fps").size() >= 3, str(menu.opzioni_di("grafica/limite_fps")))
	_verifica("schermo: descrizione dello schermo", menu.testo_info("schermo").contains("Mondo di gioco"), menu.testo_info("schermo"))
	_verifica("gioco: descrizione del dispositivo", menu.testo_info("dispositivo").contains("Processore"), menu.testo_info("dispositivo"))
	if Dispositivo.plugin != null:
		# Sul telefono il plugin deve aver letto memoria, processore e stato dell'energia.
		_verifica("dispositivo: il plugin legge memoria, processore ed energia", int(Dispositivo.info.get("ram_mb", -1)) > 0
				and String(Dispositivo.info.get("processore", "")) != "" and Dispositivo.risparmio_energetico >= 0,
				"%s, %s MB, risparmio %d" % [Dispositivo.info.get("processore", ""), Dispositivo.info.get("ram_mb", -1), Dispositivo.risparmio_energetico])
	menu.scegli("schermo/adatta", "riempi")
	await _fotogrammi_in_pausa(2)
	var tela: Vector2i = mondo.size_2d_override if mondo.size_2d_override != Vector2i.ZERO else mondo.size
	var finestra := get_window().size
	_verifica("schermo: sempre 360 righe", absi(tela.y - Dispositivo.ALTEZZA_BASE) <= 1 or finestra.y < 300, str(tela))
	menu.scegli("schermo/adatta", "intera")
	menu.scegli("schermo/luminosita", 1.3)
	await _fotogrammi_in_pausa(2)
	_verifica("schermo: luminosità sull'immagine", vista.material != null)
	menu.scegli("schermo/luminosita", 1.0)
	# Grafica: risoluzione interna al 50% con SGSR, livello, dettaglio a mano, ripristino.
	menu.mostra_scheda("grafica")
	await _fotogrammi_in_pausa(1)
	# La tela (size_2d_override) non cambia; il mondo si disegna più piccolo. Con le figure dettagliate
	# (0.1.37) il mondo è al doppio della tela: si confronta con la tela, non con il disegno di prima.
	var prima: Vector2i = mondo.size_2d_override if mondo.size_2d_override != Vector2i.ZERO else mondo.size
	menu.scegli("grafica/risoluzione", 0.5)
	menu.scegli("grafica/filtro", "sgsr")
	await _fotogrammi_in_pausa(3)
	_verifica("grafica: risoluzione interna al 50%", mondo.size.y <= prima.y / 2 + 1 and mondo.size_2d_override == prima,
			"%s -> %s (%s)" % [prima, mondo.size, mondo.size_2d_override])
	var filtro_vista: int = int((vista.material as ShaderMaterial).get_shader_parameter("filtro")) if vista.material != null else -1
	_verifica("grafica: filtro SGSR sull'immagine", filtro_vista == 2, str(filtro_vista))
	await _scatta("grafica_sgsr_50")
	menu.scegli("grafica/qualita", "bassa")
	await _fotogrammi_in_pausa(2)
	_verifica("grafica: livello basso dal menu", Dispositivo.livello == "bassa" and not bool(Dispositivo.profilo.get("nebbia")))
	menu.scegli("grafica/nebbia", 1)
	await _fotogrammi_in_pausa(2)
	_verifica("grafica: il dettaglio scelto a mano vince sul livello", bool(Dispositivo.profilo.get("nebbia")) and Impostazioni.personalizzata())
	Impostazioni.ripristina_scheda("grafica")
	await _fotogrammi_in_pausa(2)
	# Dalla 0.1.36 la vista può avere sempre il materiale (bagliore, toni del livello): conta che il filtro torni "nitido".
	var filtro_dopo: int = int((vista.material as ShaderMaterial).get_shader_parameter("filtro")) if vista.material != null else 0
	var tela_dopo: Vector2i = mondo.size_2d_override if mondo.size_2d_override != Vector2i.ZERO else mondo.size
	_verifica("grafica: ripristino dei valori consigliati", tela_dopo == prima and mondo.size.x >= prima.x and filtro_dopo == 0 and not Impostazioni.personalizzata(),
			"%s -> %s, filtro %d" % [prima, mondo.size, filtro_dopo])
	Impostazioni.scrivi("grafica/qualita", "alta")   # come all'inizio del bot (misure confrontabili)
	# Audio: volumi sui canali, mono, ripristino.
	menu.mostra_scheda("audio")
	var musica := AudioServer.get_bus_index(&"Musica")
	var master := AudioServer.get_bus_index(&"Master")
	menu.scegli("audio/musica", 0.0)
	menu.scegli("audio/mono", true)
	await _fotogrammi_in_pausa(1)
	_verifica("audio: musica a zero = canale muto", AudioServer.is_bus_mute(musica))
	_verifica("audio: mono acceso", AudioServer.is_bus_effect_enabled(master, 2))
	_verifica("audio: dice dove esce il suono", menu.testo_info("audio").contains("Il suono esce da"), menu.testo_info("audio"))
	Impostazioni.ripristina_scheda("audio")
	await _fotogrammi_in_pausa(1)
	_verifica("audio: ripristino", not AudioServer.is_bus_mute(musica) and not AudioServer.is_bus_effect_enabled(master, 2))
	# Accessibilità: didascalie dei suoni e correzione dei colori.
	menu.mostra_scheda("accessibilita")
	menu.scegli("acc/didascalie", true)
	Suoni.suona("ondata")
	await _fotogrammi_in_pausa(2)
	_verifica("accessibilità: didascalia del suono", _principale.hud.didascalie_visibili() > 0)
	menu.scegli("acc/daltonismo", "deuteranopia")
	menu.scegli("acc/contorni", true)
	await _fotogrammi_in_pausa(2)
	var dalto: int = int((vista.material as ShaderMaterial).get_shader_parameter("daltonismo")) if vista.material != null else -1
	_verifica("accessibilità: correzione per il daltonismo", dalto == 2, str(dalto))
	await _scatta("accessibilita_colori")
	Impostazioni.ripristina_scheda("accessibilita")
	await _fotogrammi_in_pausa(1)
	# Dalla 0.1.36 la vista può restare col suo materiale (bagliore, colori del film): conta che la correzione sia via.
	var dalto_dopo: int = int((vista.material as ShaderMaterial).get_shader_parameter("daltonismo")) if vista.material != null else 0
	_verifica("accessibilità: ripristino", dalto_dopo == 0 and not Impostazioni.leggi("acc/contorni"))
	# Con un controller RB passa alla scheda dopo.
	menu.mostra_scheda("gioco")
	var tasto := InputEventAction.new()
	tasto.action = &"tira"
	tasto.pressed = true
	Input.parse_input_event(tasto)
	await _fotogrammi_in_pausa(2)
	var lascia := InputEventAction.new()
	lascia.action = &"tira"
	lascia.pressed = false
	Input.parse_input_event(lascia)
	await _fotogrammi_in_pausa(1)
	_verifica("menu: RB passa alla scheda dopo", menu.scheda == "schermo", menu.scheda)
	_verifica("aggiornamenti: pulsante nel menu", (menu.get("_aggiorna") as Button).text != "")


func _mosse_in_partita() -> void:
	# Ogni gruppo di mosse in partita: si corre, si attacca due volte, si rotola.
	_nuova_fase("mosse")
	var attese := {"spadone": "due_mani", "bastone": "magia", "pugnale": "affondi", "mani_nude": "mani_nude"}
	var sbagliate: Array = []
	for arma: String in attese:
		Equipaggiamento.ripristina()
		Equipaggiamento.indossa("arma", arma)
		if Equipaggiamento.mosse_automatiche() != attese[arma]:
			sbagliate.append("%s->%s" % [arma, Equipaggiamento.mosse_automatiche()])
	var attese_mano := {"scudo_torre": "scudo", "seconda_spada": "doppia"}
	for mano: String in attese_mano:
		Equipaggiamento.ripristina()
		Equipaggiamento.indossa("mano_sinistra", mano)
		if Equipaggiamento.mosse_automatiche() != attese_mano[mano]:
			sbagliate.append("%s->%s" % [mano, Equipaggiamento.mosse_automatiche()])
	_verifica("mosse: scelta automatica dall'arma e dalla mano sinistra", sbagliate.is_empty(), str(sbagliate))

	var equip := {
		"una_mano": {}, "affondi": {"arma": "pugnale"}, "due_mani": {"arma": "spadone"},
		"doppia": {"arma": "spada_cavaliere", "mano_sinistra": "seconda_spada"},
		"scudo": {"arma": "spada_cavaliere", "mano_sinistra": "scudo_stemma", "copricapo": "elmo_cavaliere"},
		"magia": {"arma": "bastone", "copricapo": "cappello_eremita"}, "mani_nude": {"arma": "mani_nude"},
		"arco": {"arma": "arco"}, "balestra": {"arma": "balestra"},   # riga 51
	}
	var non_applicate: Array = []
	var attacchi_mancati: Array = []
	for id: String in _mescola(Equipaggiamento.MOSSE.keys()):
		Equipaggiamento.ripristina()
		var pezzi: Dictionary = equip.get(id, {})
		for posto: String in pezzi:
			Equipaggiamento.indossa(posto, pezzi[posto])
		await _vai_a(Vector2(560, Stanza.PAVIMENTO), 8.0)
		await _guarda(1)
		var figura := _g().sprite as FiguraViva
		if figura.mosse != id:
			non_applicate.append("%s (%s)" % [id, figura.mosse])
		await _tieni("destra", 25)
		await _fotogrammi(6)
		var colpi := Rapporto.contatore("attacchi")
		await _tocca("attacca")
		await _fotogrammi(8)
		await _tocca("attacca")
		await _fotogrammi(10)
		if id in ["due_mani", "magia", "scudo"]:
			await _scatta("mosse_" + id)
		await _fotogrammi(30)
		if Rapporto.contatore("attacchi") != colpi + 2:
			attacchi_mancati.append(id)
		await _tocca("rotola")
		await _fotogrammi(40)
	_verifica("mosse: ogni gruppo si applica in partita", non_applicate.is_empty(), str(non_applicate))
	_verifica("mosse: due colpi con ogni gruppo", attacchi_mancati.is_empty(), str(attacchi_mancati))
	# Scelta a mano: vale anche con un'arma diversa.
	Equipaggiamento.ripristina()
	Equipaggiamento.scegli_mosse("due_mani")
	await _fotogrammi(3)
	_verifica("mosse: scelta a mano", (_g().sprite as FiguraViva).mosse == "due_mani")
	Equipaggiamento.ripristina()
	await _fotogrammi(3)


func _premi_insieme(direzione: String, azione: String) -> void:
	# Direzione e tasto nello stesso istante (come "indietro + rotola").
	Input.action_press(direzione)
	Input.action_press(azione)
	await _fotogrammi(2)
	Input.action_release(azione)
	await _fotogrammi(1)


func _cassa_vicina(x: float) -> RigidBody2D:
	var scelta: RigidBody2D = null
	for c: RigidBody2D in get_tree().get_nodes_in_group("casse"):
		if scelta == null or absf(c.position.x - x) < absf(scelta.position.x - x):
			scelta = c
	return scelta


func _ambiente() -> void:
	# Mosse per muoversi nell'ambiente: rotoli e scatti avanti/indietro, scavalcare, aggrapparsi, tirare.
	_nuova_fase("ambiente")
	await _vai_a(Vector2(600, Stanza.PAVIMENTO), 6.0)
	await _guarda(1)
	await _fotogrammi(10)
	var x0 := _g().position.x
	var indietro := Rapporto.contatore("rotolate_indietro")
	await _premi_insieme("sinistra", "rotola")
	Input.action_release("sinistra")
	await _fotogrammi(10)
	await _scatta("rotolo_indietro")
	await _fotogrammi(30)
	_verifica("rotolo all'indietro: si arretra guardando avanti", _g().position.x < x0 - 30.0 and _g().verso == 1
			and Rapporto.contatore("rotolate_indietro") == indietro + 1, "%.0f -> %.0f verso %d" % [x0, _g().position.x, _g().verso])
	x0 = _g().position.x
	await _tocca("rotola")
	await _fotogrammi(40)
	_verifica("rotolo in avanti", _g().position.x > x0 + 30.0 and _g().verso == 1, "%.0f -> %.0f" % [x0, _g().position.x])

	x0 = _g().position.x
	var avanti := Rapporto.contatore("scatti_avanti")
	await _premi_insieme("destra", "schiva")
	Input.action_release("destra")
	await _fotogrammi(45)
	_verifica("scatto in avanti a terra", _g().position.x > x0 + 20.0 and Rapporto.contatore("scatti_avanti") == avanti + 1,
			"%.0f -> %.0f" % [x0, _g().position.x])
	x0 = _g().position.x
	var dietro := Rapporto.contatore("scatti_indietro")
	await _premi_insieme("sinistra", "schiva")
	Input.action_release("sinistra")
	await _fotogrammi(45)
	_verifica("scatto all'indietro con la direzione", _g().position.x < x0 - 15.0 and _g().verso == 1
			and Rapporto.contatore("scatti_indietro") == dietro + 1, "%.0f -> %.0f verso %d" % [x0, _g().position.x, _g().verso])
	Input.action_press("salta")
	await _fotogrammi(14)
	x0 = _g().position.x
	await _premi_insieme("sinistra", "schiva")
	Input.action_release("sinistra")
	await _fotogrammi(10)
	Input.action_release("salta")
	_verifica("scatto all'indietro in aria", _g().position.x < x0 - 20.0 and _g().verso == 1, "%.0f -> %.0f" % [x0, _g().position.x])
	await _fotogrammi(40)

	# Tirare (e spingere) una cassa tenendola afferrata.
	var cassa := _cassa_vicina(770.0)
	await _vai_a(Vector2(cassa.position.x - 25.0, Stanza.PAVIMENTO), 3.0)
	await _guarda(1)
	await _fotogrammi(10)
	if _sparita(cassa):
		return
	var tasto_ok := true
	if Controlli.touch:
		tasto_ok = _principale.hud.tasto_visibile("afferra")
	var cx := cassa.position.x
	var tirate := Rapporto.contatore("tirate")
	Input.action_press("afferra")
	await _fotogrammi(4)
	var presa := _g().stato == Giocatore.Stato.PRESA
	await _tieni("sinistra", 45)
	await _scatta("tirare")
	if _sparita(cassa):
		return
	_verifica("tirare una cassa", presa and cassa.position.x < cx - 20.0 and Rapporto.contatore("tirate") == tirate + 1 and _g().verso == 1,
			"presa %s, cassa %.0f -> %.0f" % [presa, cx, cassa.position.x])
	cx = cassa.position.x
	await _tieni("destra", 30)
	if _sparita(cassa):
		return
	_verifica("spingere una cassa afferrata", cassa.position.x > cx + 12.0, "%.0f -> %.0f" % [cx, cassa.position.x])
	Input.action_release("afferra")
	await _fotogrammi(5)
	_verifica("lasciando il tasto si molla la cassa", _g().stato == Giocatore.Stato.NORMALE and tasto_ok)
	if _sparita(cassa):
		return

	# Scavalcare la cassa da terra (su + direzione) e aggrapparsi al ripiano alto saltando.
	await _vai_a(Vector2(cassa.position.x - 30.0, Stanza.PAVIMENTO), 3.0)
	await _guarda(1)
	await _fotogrammi(5)
	var scavalchi := Rapporto.contatore("scavalchi")
	Input.action_press("su")
	await _tieni("destra", 30)
	Input.action_release("su")
	await _fotogrammi(10)
	await _scatta("scavalco")
	if _sparita(cassa):
		return
	var g := _g()
	_verifica("scavalcare un ostacolo basso", Rapporto.contatore("scavalchi") == scavalchi + 1 and g.is_on_floor()
			and absf(g.position.y - (cassa.position.y - 32.0)) < 3.0, "y %.0f, cassa %.0f" % [g.position.y, cassa.position.y])
	await _vai_a(Vector2(222, Stanza.PAVIMENTO), 4.0)
	await _guarda(-1)
	await _fotogrammi(5)
	Input.action_press("sinistra")
	Input.action_press("salta")
	await _fotogrammi(50)
	Input.action_release("salta")
	Input.action_release("sinistra")
	await _fotogrammi(10)
	g = _g()
	_verifica("aggrapparsi a un bordo e salire", Rapporto.contatore("scavalchi") >= scavalchi + 2 and g.is_on_floor()
			and absf(g.position.y - 392.0) < 3.0, "y %.0f" % g.position.y)
	await _vai_a(Vector2(600, Stanza.PAVIMENTO), 10.0)


# ------------------------------------------------------------------ sotterraneo (0.1.18)

func _sotterraneo() -> void:
	# Il sotterraneo come lo scoprirebbe chi gioca: muro crepato, stanzetta, pozzo, assi e fossa, cunicolo
	# col forziere, ripiano coi dardi, la vasca sotto l'arco (respiro), la risalita con una sosta sulla
	# mensola (stamina) fino all'alcova, giù dalla botola, di nuovo a nuoto, oltre la fossa e su per il pozzo.
	_nuova_fase("sotterraneo")
	await _principale.ricomincia_con_velo("Il bot prova il sotterraneo")
	await _fotogrammi(30)
	var stanza_fase: Node = _principale.stanza
	var stanza: Stanza = _principale.stanza
	var muro := _m("muro_ripiano") as Struttura
	var rotto := await _rompi_struttura(muro)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: il muro crepato si rompe a colpi", rotto and not muro.integra)
	await _vai_a(Vector2(168, Stanza.PAVIMENTO), 6.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: dietro il muro c'è la stanza segreta", _nav.superficie_di(_g().global_position) == "stanza_segreta",
			str(_g().global_position.round()))
	await _scatta("stanza_segreta")
	await _vai_a(Vector2(220, Stanza.PAVIMENTO_SOTTO), 8.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: giù per il pozzo", _nav.superficie_di(_g().global_position) == "camera_ovest" and stanza.sotto_terra,
			str(_g().global_position.round()))
	# Assi di legno: rotte scoprono la fossa; dalla fossa si rotola nel cunicolo fino allo stanzino.
	var assi := _m("assi") as Struttura
	rotto = await _rompi_struttura(assi)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: le assi si rompono e scoprono la fossa", rotto and not assi.integra)
	var forziere := _m("forziere_sotto") as Forziere
	var rotoli := int(_passaggi.get("rotola", 0))
	var a_portata := await _usa(forziere)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: dalla fossa si rotola nel cunicolo fino allo stanzino", int(_passaggi.get("rotola", 0)) > rotoli
			and _nav.superficie_di(_g().global_position) == "stanzino", str(_g().global_position.round()))
	_verifica("sotterraneo: il forziere dello stanzino si apre", a_portata and forziere.aperto, str(forziere.contenuto))
	await _scatta("stanzino")
	# Ripiano di legno coi dardi: un tiro verso l'alto lo rompe e i dardi cadono.
	var ripiano := _m("ripiano_legno") as Struttura
	rotto = await _rompi_struttura(ripiano, "dardi")   # coi dardi: dopo c'è posto per quelli che cadono
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: un tiro verso l'alto rompe il ripiano di legno", rotto and not ripiano.integra)
	# Si contano i dardi subito dopo il tiro: se poi si raccolgono combattendo (sotto il ripiano si combatte spesso)
	# contano lo stesso. Prima si contavano dopo il combattimento e la prova risultava "disturbata" più di 40 volte.
	var dardi: int = _g().munizioni["dardi"]
	await _fotogrammi(30)
	# Prima chi viene ad attaccare (come farebbe chiunque), poi i dardi.
	await _sicurezza()
	if _interrotta(stanza_fase):
		return
	# Si va a prendere ogni dardo caduto dove è davvero (prima si andava a un punto fisso, ma rimbalzano).
	for giro in 4:
		var caduti: Array = []
		for n: Node in get_tree().get_nodes_in_group("raccoglibili"):
			var r := n as Raccoglibile
			if r != null and r.cosa == "dardi" and r.global_position.distance_to(ripiano.global_position) < 260.0:
				caduti.append(r)
		if caduti.is_empty() or int(_g().munizioni["dardi"]) > dardi:
			break
		var pacco: Raccoglibile = caduti[0]
		await _vai_a(Vector2(pacco.global_position.x, Stanza.PAVIMENTO_SOTTO), 6.0)
		if _interrotta(stanza_fase):
			return
		if is_instance_valid(pacco):
			await _cammina_verso(pacco.global_position.x, 3.0, 120)
		await _fotogrammi(10)
	_verifica("sotterraneo: i dardi del ripiano cadono e si raccolgono", int(_g().munizioni["dardi"]) > dardi,
			"dardi %d -> %d" % [dardi, _g().munizioni["dardi"]])
	# La vasca: sotto l'arco si passa solo sott'acqua, col respiro che cala.
	_respiro_minimo = Giocatore.RESPIRO_MASSIMO
	var annegamenti := Rapporto.contatore("danni_annegamento")   # i morsi del pesce e le punture della medusa non contano qui
	var nuotate := int(_passaggi.get("nuota", 0))
	await _vai_a(Vector2(1150, Stanza.PAVIMENTO_SOTTO), 8.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: a nuoto sotto l'arco fino alla camera est", int(_passaggi.get("nuota", 0)) > nuotate
			and _nav.superficie_di(_g().global_position) == "camera_est", str(_g().global_position.round()))
	_verifica("sotterraneo: sott'acqua il respiro cala, ma basta", _respiro_minimo < Giocatore.RESPIRO_MASSIMO - 10.0
			and Rapporto.contatore("danni_annegamento") == annegamenti, "respiro minimo %.0f, annegamenti %d -> %d" % [_respiro_minimo,
			annegamenti, Rapporto.contatore("danni_annegamento")])
	# Su per il pilastro fino all'alcova: la stamina non basta tutta d'un fiato, si sosta sulla mensola.
	var riposi := _riposi_mensola
	var prese_perse := Rapporto.contatore("prese_perse")
	await _vai_a(Vector2(1262, Stanza.PAVIMENTO), 6.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: si risale il pilastro fino all'alcova", _nav.superficie_di(_g().global_position) == "alcova"
			and not stanza.sotto_terra, str(_g().global_position.round()))
	_verifica("sotterraneo: a metà salita si riprende fiato sulla mensola", _riposi_mensola > riposi
			and Rapporto.contatore("prese_perse") == prese_perse,
			"soste %d, prese perse %d" % [_riposi_mensola - riposi, Rapporto.contatore("prese_perse") - prese_perse])
	await _scatta("alcova_dal_sotterraneo")
	# Giù dalla botola, di nuovo a nuoto, oltre la fossa con un salto e su per il pozzo.
	await _vai_a(Vector2(1180, Stanza.PAVIMENTO_SOTTO), 8.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: dalla botola dell'alcova si torna giù", _nav.superficie_di(_g().global_position) == "camera_est",
			str(_g().global_position.round()))
	await _vai_a(Vector2(470, Stanza.PAVIMENTO_SOTTO), 8.0)
	if _interrotta(stanza_fase):
		return
	var salti := int(_passaggi.get("salto", 0))
	await _vai_a(Vector2(200, Stanza.PAVIMENTO_SOTTO), 8.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: di nuovo a nuoto e oltre la fossa con un salto", _nav.superficie_di(_g().global_position) == "camera_ovest"
			and int(_passaggi.get("salto", 0)) > salti, "%s, passaggi %s" % [str(_g().global_position.round()), str(_passaggi)])
	riposi = _riposi_mensola
	await _vai_a(Vector2(168, Stanza.PAVIMENTO), 6.0)
	if _interrotta(stanza_fase):
		return
	_verifica("sotterraneo: su per il pozzo fino alla stanza segreta", _nav.superficie_di(_g().global_position) == "stanza_segreta"
			and _riposi_mensola > riposi, "%s, soste %d" % [str(_g().global_position.round()), _riposi_mensola - riposi])
	await _vai_a(Vector2(400, Stanza.PAVIMENTO), 8.0)
	if _interrotta(stanza_fase):   # morto all'ultimo passo: la stanza di prima non c'è più (errore "previously freed")
		return
	_verifica("sotterraneo: la telecamera torna in superficie", not stanza.sotto_terra
			and _nav.superficie_di(_g().global_position) == "pavimento", str(_g().global_position.round()))
	await _principale.ricomincia_con_velo("La stanza torna com'era")
	await _fotogrammi(30)


func _rompi_struttura(s: Struttura, arma_tiro: String = "magia") -> bool:
	# Un muro crepato o delle assi: accanto, a colpi. Un ripiano in alto: sotto, con un tiro verso l'alto.
	if not is_instance_valid(s) or not s.integra:
		return false
	var c := s.centro()
	var lato := 1.0 if _g().global_position.x > c.x else -1.0
	var in_alto := false
	var posto := Vector2(c.x + lato * (s.misura.x * 0.5 + 16.0), s.global_position.y + s.misura.y)   # muro: accanto, a terra
	if s.misura.x > s.misura.y:
		posto = Vector2(c.x + lato * (s.misura.x * 0.5 + 14.0), s.global_position.y)   # assi: di fianco, alla stessa quota
		var sotto := _nav.superficie_per(posto)
		# (0.1.54: il ripiano si rompe sempre da sotto: arrivando da est il bot trovava una superficie alla sua quota,
		# ci saliva sopra e lo colpiva con la spada da lì, senza mai romperlo.)
		if s.da_sotto or sotto == "" or absf(float(_nav.superfici[sotto]["y"]) - posto.y) > 6.0:
			in_alto = true
			sotto = _nav.superficie_per(Vector2(c.x - 22.0, s.global_position.y + 12.0))
			if sotto == "":
				return false
			posto = Vector2(c.x - 22.0, float(_nav.superfici[sotto]["y"]))
	await _vai_a(posto, 4.0)
	if not is_instance_valid(s):
		return false
	if in_alto:
		# Con l'arma chiesta se si può tirare, altrimenti con quella che ha colpi (11.3: nella partita la magia era
		# spesso scarica e il ripiano restava intero); senza niente si aspetta che la magia si ricarichi.
		for k in 300:
			if _g().puo_tirare(arma_tiro):
				break
			var altra: String = Giocatore.ORDINE_ARMI.filter(func(a: String) -> bool: return _g().puo_tirare(a)).front() \
					if Giocatore.ORDINE_ARMI.any(func(a: String) -> bool: return _g().puo_tirare(a)) else ""
			if altra != "":
				arma_tiro = altra
				break
			await _fotogrammi(1)
		await _scegli_arma_col_tasto(arma_tiro)
		# Girati verso il centro: il tiro verso l'alto va un po' in diagonale e, guardando verso il bordo vicino, usciva
		# dal ripiano (0.1.54: arrivando da est il bot lo mancava sempre).
		await _guarda(1 if c.x > _g().global_position.x else -1)
	else:
		await _guarda(1 if c.x > _g().global_position.x else -1)
	for i in 8:
		if not is_instance_valid(s) or not s.integra or _g().stato == Giocatore.Stato.MORTO:   # revisione 62 (grave 14)
			break
		if in_alto:
			Input.action_press("su")
			await _tocca("tira")
			await _fotogrammi(30)
			Input.action_release("su")
			await _fotogrammi(10)
		else:
			await _tocca("attacca")
			await _fotogrammi(24)
	await _fotogrammi(6)
	if is_instance_valid(s) and not s.integra:
		Rapporto.conta("bot_strutture_rotte")
	return is_instance_valid(s) and not s.integra


# ------------------------------------------------------------------ bottino (0.1.19)

func _bottino() -> void:
	# Forzieri con oggetti a caso, pozioni che saltano fuori e si raccolgono, un mimic da battere che
	# lascia pozioni migliori. Il bottino dei nemici forti secondo l'arma lo prova test/prova.gd (a caso).
	_nuova_fase("bottino")
	await _principale.ricomincia_con_velo("Il bot prova forzieri e bottino")
	await _fotogrammi(30)
	var stanza_fase: Node = _principale.stanza
	var cripta := _m("forziere_cripta") as Forziere
	var galleria := _m("forziere_galleria") as Forziere
	cripta.mimic = false   # prova a colpo sicuro: uno vero e uno che morde
	galleria.mimic = true
	var bevute := Rapporto.contatore("pozioni_bevute")
	var a_portata := await _usa(cripta)
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(40)
	var pozioni: Array = cripta.contenuto.get("pozioni", [])
	_verifica("bottino: il forziere a caso si apre e dà oggetti a caso", a_portata and cripta.aperto and not pozioni.is_empty()
			and not cripta.contenuto.has("frammento"), str(cripta.contenuto))
	await _scatta("forziere_pozioni")
	await _raccogli_vicini(cripta.global_position, 160.0)
	if _interrotta(stanza_fase):
		return
	_verifica("bottino: le pozioni saltate fuori si raccolgono", Rapporto.contatore("pozioni_bevute") >= bevute + pozioni.size(),
			"bevute %d su %d" % [Rapporto.contatore("pozioni_bevute") - bevute, pozioni.size()])
	# Revisione 62 (08 C-18): con un effetto in corso l'HUD lo deve mostrare (prima bastava l'effetto, anche a HUD vuoto).
	_verifica("bottino: in alto si vedono le pozioni in corso", _g().effetti.is_empty() or _principale.hud.pozioni_visibili() > 0,
			"effetti %s, in alto %d" % [_g().effetti.keys(), _principale.hud.pozioni_visibili()])
	# Il mimic: aperto, si sveglia e morde.
	var svegliati := Rapporto.contatore("mimic_svegliati")
	await _usa(galleria)
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(50)
	var mimic: Nemico = null
	for n: Nemico in _nemici_vivi("mimic"):
		mimic = n
	_verifica("bottino: un forziere era un mimic e si sveglia", mimic != null and Rapporto.contatore("mimic_svegliati") == svegliati + 1
			and not galleria.visible)
	await _scatta("mimic")
	if mimic == null:
		return
	# Contate da qui: una pozione lasciata dal mimic può finire sotto i piedi del bot e bersi prima della raccolta.
	var bevute_mimic := Rapporto.contatore("pozioni_bevute")
	await _lotta_voluta(mimic)   # revisione 62 (08 C-15): il mimic fa parte della prova, non la disturba
	for i in 6:
		if not is_instance_valid(mimic) or mimic.stato == Nemico.Stato.MORTO or _g().stato == Giocatore.Stato.MORTO:
			break
		await _lotta_voluta(mimic)
	if _interrotta(stanza_fase):
		return
	var battuto := is_instance_valid(mimic) and mimic.stato == Nemico.Stato.MORTO
	var lasciato: Array = mimic.bottino_lasciato if is_instance_valid(mimic) else []
	var migliori := lasciato.filter(func(v: Dictionary) -> bool: return v["cosa"] == "pozione" and v["taglia"] in ["media", "grande"])
	_verifica("bottino: il mimic si batte", battuto, "vita %d" % (mimic.vita if is_instance_valid(mimic) else -1))
	_verifica("bottino: il mimic lascia pozioni migliori", migliori.size() >= 2, str(lasciato))
	var punto := mimic.global_position if is_instance_valid(mimic) else _g().global_position
	await _fotogrammi(30)
	await _raccogli_vicini(punto, 200.0)
	if _interrotta(stanza_fase):
		return
	# Almeno le due promesse (una può finire vicino a una trappola, dove il bot non va a prenderla).
	_verifica("bottino: le pozioni del mimic si raccolgono", Rapporto.contatore("pozioni_bevute") >= bevute_mimic + mini(2, migliori.size()),
			"bevute %d" % (Rapporto.contatore("pozioni_bevute") - bevute_mimic))
	await _scatta("pozioni_in_corso")
	await _principale.ricomincia_con_velo("La stanza torna com'era")
	await _fotogrammi(30)


func _prima_le_pozioni(a: Node, b: Node) -> bool:
	var pa := (a as Raccoglibile).cosa == "pozione"
	var pb := (b as Raccoglibile).cosa == "pozione"
	if pa != pb:
		return pa
	return (a as Node2D).global_position.distance_to(_g().global_position) < (b as Node2D).global_position.distance_to(_g().global_position)


func _raccogli_vicini(punto: Vector2, raggio: float) -> void:
	# Passa sopra a pozioni e munizioni attorno a un punto: prima le pozioni, dalla più vicina (dalla 0.1.90 i nemici
	# lasciano anche l'essenza, che prima prendeva i giri delle pozioni del mimic).
	for giro in 10:
		await _fotogrammi(10)   # quelle appena uscite devono prima atterrare
		var vicini := get_tree().get_nodes_in_group("raccoglibili").filter(func(r: Node) -> bool:
			return is_instance_valid(r) and (r as Node2D).global_position.distance_to(punto) < raggio \
					and (r as Raccoglibile).lancio == Vector2.ZERO)
		if vicini.is_empty():
			return
		vicini.sort_custom(_prima_le_pozioni)
		var r := vicini[0] as Raccoglibile
		if r.cosa != "pozione" and int(_g().munizioni.get(r.cosa, 0)) >= int(Giocatore.MUNIZIONI_MASSIME.get(r.cosa, 99)):
			return   # munizioni già piene: restano lì
		await _vai_a(r.global_position, 3.0)


# ------------------------------------------------------------------ armi a distanza e nemici nuovi

func _scegli_arma_col_tasto(arma: String) -> bool:
	# Con i nemici svegli il tasto può cadere mentre si è colpiti o si rotola: si riprova a gioco libero.
	var in_mano: String = Equipaggiamento.indossati.get("arma", "")
	if not Armi.famiglia(in_mano) in DEBOLI_DA_VICINO:
		_arma_mischia = in_mano   # riga 51: da riprendere quando un nemico si avvicina
	for i in _g().armi_a_disposizione().size() * 2:
		if _g().arma_distanza == arma:
			return true
		for k in 60:
			if _g().stato == Giocatore.Stato.NORMALE:
				break
			await _fotogrammi(1)
		await _tocca("cambia_arma")
		await _fotogrammi(3)
	return _g().arma_distanza == arma


func _ultimo_tiro(tipo: String) -> Proiettile:
	for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
		if (t as Proiettile).tipo == tipo:
			return t as Proiettile
	return null


func _armi_da_mischia() -> void:
	# Ogni arma da mischia ha la sua combinazione: il bot le prova tutte (numero di colpi, danno dell'ultimo),
	# poi la seconda arma (un colpo in più) e lo scudo (Schiva da fermo = parata). Alla fine torna alla spada.
	_nuova_fase("armi_da_mischia")
	await _vai_a(Vector2(560, Stanza.PAVIMENTO), 8.0)
	var prove := {"spada_viandante": "mano_vuota", "ascia": "mano_vuota", "pugnale": "mano_vuota", "spadone": "mano_vuota",
			"bipenne": "mano_vuota", "bastone": "mano_vuota", "bacchetta": "mano_vuota", "mani_nude": "mano_vuota",
			"lama_sepolti": "seconda_spada"}
	var esiti := {}
	var giuste := 0
	for arma: String in _mescola(prove.keys()):   # ogni giro in un ordine diverso
		Equipaggiamento.indossa("arma", arma)
		Equipaggiamento.indossa("mano_sinistra", prove[arma])
		await _fotogrammi(8)
		await _guarda(1 if _g().global_position.x < 700.0 else -1)
		var attesi: Array = Armi.colpi(Armi.famiglia(arma), prove[arma])
		var inizio := Rapporto.contatore("attacchi")
		var danno_ultimo := -1
		var fotogrammi := 0
		await _tocca("attacca")
		while Rapporto.contatore("attacchi") - inizio < attesi.size() and fotogrammi < 300:
			await _fotogrammi(3)
			await _tocca("attacca")
			fotogrammi += 6
		for i in 90:
			if _g().stato != Giocatore.Stato.ATTACCO:
				break
			if not _g().colpo_attuale().is_empty():
				danno_ultimo = int(_g().colpo_attuale()["d"])
			await _fotogrammi(1)
		var fatti := Rapporto.contatore("attacchi") - inizio
		esiti[arma] = "%d/%d colpi, ultimo %d" % [fatti, attesi.size(), danno_ultimo]
		if fatti == attesi.size() and danno_ultimo == int((attesi[-1] as Dictionary)["d"]):
			giuste += 1
		await _fotogrammi(10)
	_verifica("ogni arma da mischia ha la sua combinazione", giuste == prove.size(), str(esiti))
	# Scudo: Schiva da fermo alza lo scudo.
	Equipaggiamento.indossa("arma", "spada_viandante")
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	await _fotogrammi(20)
	_rilascia_tutto()
	await _tocca("schiva")
	await _fotogrammi(2)
	var parata := _g().stato == Giocatore.Stato.PARATA
	await _scatta("parata")
	await _fotogrammi(40)
	_verifica("con lo scudo Schiva da fermo para", parata, Giocatore.Stato.keys()[_g().stato])
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _fotogrammi(10)


func _colpi() -> void:
	# Colpi che si sentono (0.1.43), coi nemici svegli come in ogni prova: colpo caricato, parata a tempo con lo
	# scudo contro un nemico da mischia, colpo caricato pieno e colpi su uno stordito (o esecuzione).
	# Alla fine arma e mano sinistra tornano quelle di prima.
	_nuova_fase("colpi")
	_usa_speciali = false   # qui si provano caricato e parata: la mossa dell'arma e la spinta si prendono le loro occasioni
	var stanza_fase: Node = _principale.stanza
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "spada_viandante")
	var mano_prima: String = Equipaggiamento.indossati.get("mano_sinistra", "mano_vuota")
	Equipaggiamento.indossa("arma", "spada_viandante")
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _fotogrammi(6)
	# Colpo caricato sul posto: tenendo premuto Attacca parte il primo colpo, poi si carica fino in fondo e si lascia.
	# Il bersaglio vero arriva dopo: un nemico da mischia, stordito dalla parata (con i nemici svegli è il più
	# affidabile: i barili qui vicino il bot li rompe passando o combattendo).
	var caricati := Rapporto.contatore("colpi_caricati")
	var piene := Rapporto.contatore("cariche_piene")
	var pieni := int(_colpi_bot.get("pieni_a_segno", 0))
	await _scatta("colpi_carica")
	await _colpo_caricato(null, true, false)
	# Parata a tempo con lo scudo contro un nemico da mischia (si aspetta il suo colpo davanti a lui, e se tarda
	# lo si provoca); poi, se nessuno stordito è stato ancora colpito, colpi caricati pieni finché uno resta stordito.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	await _fotogrammi(6)
	var riuscite := Rapporto.contatore("parate_riuscite")
	var perfette := Rapporto.contatore("parate_perfette")
	var storditi := Rapporto.contatore("colpi_su_storditi") + Rapporto.contatore("esecuzioni")
	var provate := int(_colpi_bot.get("parate_provate", 0))
	var tentate := 0
	var cariche := 0
	var attesa := 0
	var spinte := 0
	var ricominciata := 0
	var fine := Engine.get_physics_frames() + 60 * 80
	while Engine.get_physics_frames() < fine:
		tentate = int(_colpi_bot.get("parate_provate", 0)) - provate   # anche quelle scelte da sé combattendo
		var parate_fatte := tentate >= 8 or (Rapporto.contatore("parate_riuscite") > riuscite and Rapporto.contatore("parate_perfette") > perfette)
		var stordito_colpito := Rapporto.contatore("colpi_su_storditi") + Rapporto.contatore("esecuzioni") > storditi
		var carica_provata := int(_colpi_bot.get("pieni_a_segno", 0)) > pieni
		if parate_fatte and ((stordito_colpito and carica_provata) or cariche >= 6):
			break
		await _atterra()   # da terra si sa su che piano si è (in aria il navigatore non lo dice)
		var g := _g()
		if g.stato == Giocatore.Stato.MORTO or _interrotta(stanza_fase):
			break
		var n := _avversario_da_mischia()
		if n == null:
			if Dispositivo.in_prova:
				_dica("PROVA colpi: nessun nemico da mischia vicino (%s, piano %s)" % [str(g.global_position.round()), _nav.superficie_di(g.global_position)])
			if ricominciata >= 3:
				break
			ricominciata += 1   # nessuno qui vicino: una stanza nuova (con il velo, come fra le prove), non si va lontano
			await _principale.ricomincia_con_velo("Il bot cerca un avversario")
			await _fotogrammi(20)
			stanza_fase = _principale.stanza
			continue
		var d := n.global_position - g.global_position
		var v := 1 if d.x > 0.0 else -1
		var stesso_piano := _nav.superficie_di(g.global_position) != "" \
				and _nav.superficie_di(g.global_position) == _nav.superficie_di(n.global_position)
		if absf(d.y) > 40.0 or (absf(d.x) > 140.0 and not stesso_piano):
			_rilascia_tutto()
			if not await _vai_a(n.global_position + Vector2(-v * 48.0, 0.0), 20.0) and is_instance_valid(n):
				_ignora(n, 20)
			await _fotogrammi(2)
			continue   # per strada si difende e combatte come sempre (_vai_a): se muore, la stanza è nuova e si smette
		if n.stordito():
			# Stordito con tempo d'avanzo e colpo pieno non ancora provato su un nemico: lo si prova adesso (il primo
			# colpo e quello pieno arrivano mentre è stordito); altrimenti lo si colpisce come sempre.
			if not carica_provata and not n.eseguibile() and float(n.get("_t_stordito")) > Armi.tempo_carica(_g().famiglia_arma()) + 0.6:
				await _caricato_contro(n, "caricato_stordito")
			else:
				await _colpisci_stordito(n)
			continue
		var pericolo := _pericolo(n)
		if pericolo == "colpo" and _pericolo_da_chi == n and _puo_parare() and not parate_fatte:
			attesa = 0
			await _difenditi(n, pericolo, "parata")
			continue
		if pericolo != "":
			await _difenditi(_pericolo_da_chi if is_instance_valid(_pericolo_da_chi) else n, pericolo)
			continue
		if g.vita <= 2:
			await _combatti_contro(n, 900)   # poca vita: niente esperimenti, lo si sistema
			continue
		var giusta := Giocatore.SPAZIO + n.mezza_larghezza() + 8.0
		Input.action_release("sinistra" if v > 0 else "destra")
		if absf(d.x) > giusta:
			Input.action_press("destra" if v > 0 else "sinistra")
			if g.is_on_floor() and _cassa_davanti(v):
				Input.action_press("su")   # una cassa in mezzo si scavalca, non si spinge
			else:
				Input.action_release("su")
			await _fotogrammi(1)
			spinte = spinte + 1 if absf(_g().velocity.x) < 15.0 else 0
			if spinte > 60:   # qualcosa in mezzo (una cassa): ci pensa il combattimento di sempre, che la scavalca
				spinte = 0
				_rilascia_tutto()
				await _combatti_contro(n, 600)
			continue
		Input.action_release("destra" if v > 0 else "sinistra")
		Input.action_release("su")
		await _guarda(v)
		if parate_fatte:
			cariche += 1
			await _caricato_contro(n)   # pieno: stordisce (il prossimo giro lo colpisce)
			continue
		attesa += 1
		if attesa > 100:
			attesa = 0
			await _tocca("attacca")   # tarda a colpire: lo si provoca
		await _fotogrammi(1)
	_rilascia_tutto()
	_verifica("colpi: tenendo premuto Attacca si carica fino in fondo e lasciando parte il colpo caricato",
			Rapporto.contatore("colpi_caricati") > caricati and Rapporto.contatore("cariche_piene") > piene,
			"caricati +%d, piene +%d" % [Rapporto.contatore("colpi_caricati") - caricati, Rapporto.contatore("cariche_piene") - piene])
	_verifica("colpi: un colpo caricato pieno ferisce o stordisce un nemico", int(_colpi_bot.get("pieni_a_segno", 0)) > pieni,
			"colpi pieni a segno %d" % (int(_colpi_bot.get("pieni_a_segno", 0)) - pieni))
	var n_riuscite := Rapporto.contatore("parate_riuscite") - riuscite
	var n_perfette := Rapporto.contatore("parate_perfette") - perfette
	_verifica("colpi: con lo scudo para i colpi di un nemico da mischia", n_riuscite >= 1,
			"parate riuscite %d, perfette %d, su %d tentativi" % [n_riuscite, n_perfette, tentate])
	# La perfetta dipende dai tempi (il bot sbaglia di più da inesperto): basta che sia stata provata davvero.
	_verifica("colpi: parata a tempo provata (perfetta se riesce)", n_perfette >= 1 or tentate >= 3,
			"perfette %d su %d tentativi" % [n_perfette, tentate])
	_verifica("colpi: un nemico stordito viene colpito o giustiziato",
			Rapporto.contatore("colpi_su_storditi") + Rapporto.contatore("esecuzioni") > storditi,
			"colpi su storditi ed esecuzioni +%d, colpi caricati per stordire %d" % [
			Rapporto.contatore("colpi_su_storditi") + Rapporto.contatore("esecuzioni") - storditi, cariche])
	Equipaggiamento.indossa("arma", arma_prima)
	_usa_speciali = true
	Equipaggiamento.indossa("mano_sinistra", mano_prima)
	await _fotogrammi(6)
	_verifica("colpi: arma e mano sinistra tornano quelle di prima", Equipaggiamento.indossati.get("arma", "") == arma_prima
			and Equipaggiamento.indossati.get("mano_sinistra", "") == mano_prima, "%s, %s" % [arma_prima, mano_prima])


func _avversario_da_mischia() -> Nemico:
	# Per la parata a tempo: il più vicino che colpisce da vicino senza balzi (prima gli scheletri, poi il bestione).
	var g := _g()
	var migliore: Nemico = null
	var punti := INF
	for n: Nemico in _nemici_vivi():
		if n.tipo not in ["scheletro", "bestione"] or n.has_meta("sotterraneo") or _ignorato(n) \
				or n.global_position.distance_to(g.global_position) > 700.0:
			continue   # lontano no: per strada ci sono gli altri nemici svegli (a 420 lo scheletro in fondo alla cripta,
			# l'unico rimasto dopo la sicurezza, restava fuori e la prova "colpi" non trovava nessuno)
		var sup := _nav.superficie_per(n.global_position)
		if sup == "" or (_nav.superficie_di(g.global_position) != "" and not _raggiungibile(sup)):
			continue   # sopra una cassa il navigatore non sa dove si è: si scende verso di lui e basta
		var p := n.global_position.distance_to(g.global_position) + (400.0 if n.tipo == "bestione" else 0.0)
		if p < punti:
			punti = p
			migliore = n
	return migliore


func _tieni_tiro(fino_alla_carica: bool, massimo: int = 90) -> void:
	# Tiene premuto Tira: fino a carica piena (arco, magia) o per un po' (raffica), poi lascia.
	Input.action_press("tira")
	await _fotogrammi(3)
	for i in massimo:
		if fino_alla_carica and _g().carica_tiro() >= 1.0:
			break
		if _g().stato != Giocatore.Stato.TIRO:
			break
		await _fotogrammi(1)
	Input.action_release("tira")
	await _fotogrammi(int(float(Giocatore.ARMI_DISTANZA[_g().arma_distanza]["durata"]) * 60.0) + 4)


func _armi_a_distanza() -> void:
	# Magia, dardi e frecce: il tasto Arma le scorre e l'indicatore segue; ogni tiro consuma energia
	# o munizioni; una freccia rompe un barile da lontano; con su si tira in alto; l'energia torna da sola;
	# finite le frecce il tiro va a vuoto (le ridà il forziere dell'alcova, poi).
	_nuova_fase("armi_a_distanza")
	await _vai_a(Vector2(600, Stanza.PAVIMENTO), 8.0)
	var hud: Node = _principale.hud
	var viste := {}
	var elenco: Array = _g().armi_a_disposizione()
	for i in elenco.size():
		# Riga 51: il tasto Arma cambia l'arma in mano; l'indicatore mostra solo il tiro di quell'arma (o niente).
		var tiro: String = _g().arma_distanza
		var giusto := String(hud.testo_armi()).contains("[" + Giocatore.ARMI_DISTANZA[tiro]["nome"]) if tiro != "" \
				else not String(hud.testo_armi()).contains("[")
		viste[Equipaggiamento.indossati.get("arma", "")] = giusto
		await _tocca("cambia_arma")
		await _fotogrammi(4)
	_verifica("il tasto Arma scorre le armi in mano e l'indicatore mostra solo il tiro di quella", viste.size() == elenco.size()
			and not viste.values().has(false), "%s — %s" % [str(viste), hud.testo_armi()])

	# Una freccia rompe un barile da lontano.
	# Due tentativi: arrivando da sinistra il bot passa oltre il barile e lo rompe a spadate (_barile_davanti),
	# allora se ne sceglie un altro (prova fallita del 26/11/2026).
	var barile: Rompibile = null
	var dal_ripiano := false
	for tentativo in 2:
		barile = null
		dal_ripiano = false
		for b: Node in get_tree().get_nodes_in_group("rompibili"):
			var r := b as Rompibile
			if is_instance_valid(r) and r.vita > 0 and _nav.superficie_di(r.global_position) == "pavimento" \
					and (barile == null or r.global_position.x > barile.global_position.x):
				barile = r
		if barile == null:
			# Rotti tutti quelli a terra: ci sono quelli sul ripiano, si tira dal suo bordo.
			for b: Node in get_tree().get_nodes_in_group("rompibili"):
				if is_instance_valid(b) and (b as Rompibile).vita > 0 and _nav.superficie_di((b as Node2D).global_position) == "ripiano":
					barile = b as Rompibile
					dal_ripiano = true
		if barile == null:
			break
		if dal_ripiano:
			await _vai_a(Vector2(196.0, 392.0), 4.0)
		else:
			await _vai_a(Vector2(barile.global_position.x + 84.0, Stanza.PAVIMENTO), 4.0)
		if is_instance_valid(barile) and barile.vita > 0:
			break
		barile = null
	if barile == null:
		_verifica("c'è un barile per provare i tiri", false)
	else:
		await _sicurezza()   # i nemici sono svegli: prima si sistema chi è qui attorno, poi si prova l'arco
		if is_instance_valid(barile) and barile.vita > 0 and not dal_ripiano:
			await _vai_a(Vector2(barile.global_position.x + 84.0, Stanza.PAVIMENTO), 4.0)
		await _scegli_arma_col_tasto("frecce")
		await _guarda(-1)
		var rotti := Rapporto.contatore("oggetti_rotti")
		var frecce: int = _g().munizioni["frecce"]
		var cariche := Rapporto.contatore("tiri_carichi")
		var pronta := _g().puo_tirare("frecce")
		await _tieni_tiro(true)   # l'arco si carica tenendo premuto
		await _fotogrammi(4)
		await _scatta("tiro_freccia")
		await _fotogrammi(30)
		_verifica("una freccia caricata rompe un barile da lontano", pronta and Rapporto.contatore("oggetti_rotti") > rotti
				and int(_g().munizioni["frecce"]) == frecce - 1 and Rapporto.contatore("tiri_carichi") == cariche + 1,
				"frecce %d -> %d, rotti %d, cariche %d" % [frecce, _g().munizioni["frecce"], Rapporto.contatore("oggetti_rotti") - rotti,
				Rapporto.contatore("tiri_carichi") - cariche])

	# Dardi: veloci, uno alla volta; con su si tira in alto.
	await _scegli_arma_col_tasto("dardi")
	var dardi: int = _g().munizioni["dardi"]
	Input.action_press("su")
	await _tocca("tira")
	await _fotogrammi(9)
	Input.action_release("su")
	var dardo := _ultimo_tiro("dardo")
	var in_alto := dardo != null and dardo.velocita.y < -100.0
	await _fotogrammi(20)
	_verifica("con su il dardo parte verso l'alto", in_alto and int(_g().munizioni["dardi"]) == dardi - 1,
			"dardi %d -> %d, velocità %s" % [dardi, _g().munizioni["dardi"], "nessun dardo" if dardo == null else str(dardo.velocita.round())])
	# Tenendo premuto parte una raffica.
	dardi = _g().munizioni["dardi"]
	var in_raffica := Rapporto.contatore("dardi_in_raffica")
	Input.action_press("tira")
	await _fotogrammi(46)
	Input.action_release("tira")
	await _fotogrammi(24)
	_verifica("tenendo premuto i dardi partono a raffica", Rapporto.contatore("dardi_in_raffica") >= in_raffica + 2
			and int(_g().munizioni["dardi"]) <= dardi - 3, "dardi %d -> %d" % [dardi, _g().munizioni["dardi"]])

	# Magia: consuma energia, che torna da sola.
	await _scegli_arma_col_tasto("magia")
	for i in 400:
		if _g().energia >= Giocatore.ENERGIA_MASSIMA:
			break
		await _fotogrammi(1)
	var energia := _g().energia
	await _guarda(1)
	await _tocca("tira")
	await _fotogrammi(16)
	var sfera_partita := _ultimo_tiro("magia_eroe") != null
	await _scatta("tiro_magia")
	var dopo := _g().energia
	await _fotogrammi(150)
	_verifica("la magia consuma energia, che poi torna", sfera_partita and dopo < energia - _g().costo_magia() + 8.0
			and _g().energia >= minf(Giocatore.ENERGIA_MASSIMA - 0.5, dopo + 15.0), "energia %.0f -> %.0f -> %.0f" % [energia, dopo, _g().energia])
	# Caricata, la sfera è più grande ed esplode.
	for i in 400:
		if _g().energia >= _g().costo_magia(true) + 4.0:
			break
		await _fotogrammi(1)
	energia = _g().energia
	var esplosioni := Rapporto.contatore("esplosioni")
	var carichi := Rapporto.contatore("tiri_carichi")
	await _tieni_tiro(true)
	dopo = _g().energia
	for i in 140:
		if Rapporto.contatore("esplosioni") > esplosioni:
			break
		await _fotogrammi(1)
	# Riga 51: col bastone (si tira solo con l'arma adatta) la magia costa meno e torna più in fretta: si conta il tiro carico.
	_verifica("la magia caricata costa di più ed esplode", Rapporto.contatore("tiri_carichi") > carichi and dopo < energia - 10.0
			and Rapporto.contatore("esplosioni") > esplosioni, "energia %.0f -> %.0f, tiri di magia %d, arma %s" % [energia, dopo,
			Rapporto.contatore("tiri_magia"), Equipaggiamento.indossati.get("arma", "")])

	# Finite le frecce, il tiro va a vuoto e l'indicatore lo segnala.
	await _scegli_arma_col_tasto("frecce")
	for i in 12:
		if not _g().puo_tirare("frecce"):
			break
		await _tocca("tira")
		await _fotogrammi(int(Giocatore.ARMI_DISTANZA["frecce"]["durata"] * 60.0) + 4)
	var a_vuoto := Rapporto.contatore("tiri_a_vuoto")
	var tiri := Rapporto.contatore("tiri")
	await _tocca("tira")
	await _fotogrammi(20)
	_verifica("senza frecce il tiro va a vuoto", int(_g().munizioni["frecce"]) == 0 and Rapporto.contatore("tiri_a_vuoto") == a_vuoto + 1
			and Rapporto.contatore("tiri") == tiri and _g().stato != Giocatore.Stato.TIRO and String(hud.testo_armi()).contains("Frecce 0"),
			"%s — a vuoto %d, tiri %d, stato %s" % [hud.testo_armi(), Rapporto.contatore("tiri_a_vuoto") - a_vuoto,
			Rapporto.contatore("tiri") - tiri, Giocatore.Stato.keys()[_g().stato]])
	await _scegli_arma_col_tasto("dardi")


func _sotto_o_sopra(n: Nemico) -> Vector2:
	# Dove mettersi per svegliare un pipistrello appeso: la superficie più vicina sotto di lui (appeso,
	# da sopra lo copre il soffitto a cui è attaccato); se non c'è, la più vicina in verticale.
	var migliore := Vector2.INF
	var sotto := _nav.superfici.values().any(func(sup: Dictionary) -> bool:
		return float(sup["y"]) > n.global_position.y and absf(clampf(n.global_position.x, float(sup["x0"]), float(sup["x1"])) - n.global_position.x) < 60.0 \
				and not sup.get("isolata", false) and not sup.has("condizione"))
	for sup: Dictionary in _nav.superfici.values():
		if sup.get("isolata", false) or sup.has("condizione"):
			continue
		if sotto and float(sup["y"]) <= n.global_position.y:
			continue
		var x := clampf(n.global_position.x, float(sup["x0"]) + 10.0, float(sup["x1"]) - 10.0)
		if absf(x - n.global_position.x) > 60.0:
			continue
		var p := Vector2(x, float(sup["y"]))
		if absf(p.y - n.global_position.y) < absf(migliore.y - n.global_position.y):
			migliore = p
	return migliore


func _affronta(n: Nemico) -> void:
	# Un pipistrello appeso si va a svegliare (andandogli vicino); poi si combatte.
	if n.tipo in Nemico.VOLANTI and n.stato == Nemico.Stato.DORME:
		var posto := _sotto_o_sopra(n)
		if posto != Vector2.INF:
			await _vai_a(posto, 10.0)
			await _veglia(30)
	if is_instance_valid(n) and n.stato != Nemico.Stato.MORTO:
		await _combatti_contro(n, 2400)


# ------------------------------------------------------------------ cervello: la partita libera
# Come il bot di Minecraft: osserva (vita, nemici, forzieri, enigmi, zone da vedere), decide l'obiettivo
# che conviene di più adesso (con un carattere diverso a ogni partita e quello che ha imparato),
# agisce, verifica com'è andata e lo ricorda. Nessun copione: ogni partita va in un altro modo.

func _lascia_la_stanza_a_chi_gioca() -> void:
	# Fermato a metà (pausa) o finito: chi gioca riparte da una stanza pulita, senza i muri rotti, i mimic forzati
	# e le casse spostate dal bot. Non conta come un sogno nuovo.
	if not Dispositivo.in_prova and is_instance_valid(_principale.stanza):
		_principale.dopo_il_bot()   # senza await: il bot ha finito; si torna al titolo, da cui si riprende il proprio sogno


func _aggiorna_scritta() -> void:
	if _etichetta == null:
		return
	_etichetta.text = "Bot livello %d · %s (%d) · premi pausa per fermarlo" % [livello_medio(), fase_nome.replace("_", " "), _numero_fase]


func _partita() -> void:
	# 11.3 (issue #3): partita reale completa, come chi gioca. Dalla schermata iniziale e da un sogno nuovo, senza
	# scorciatoie (le armi si cambiano dal menu di pausa); tutti i nemici di tutte le ondate; esplora e usa tutto;
	# finisce a sogno completato (o al tetto di tempo); se muore ricomincia dal sogno nuovo, come chi gioca.
	await _misura_effetti()
	_nuova_fase("partita")
	_ondate_permesse = true
	var entrato: bool = await _entra_dal_titolo()
	_verifica("partita completa: parte dalla schermata iniziale con «Nuovo sogno»", entrato, _dal_titolo)
	if not entrato:
		await _principale.ricomincia_con_velo("Partita libera: il bot gioca da solo")
	await _fotogrammi(40)
	_in_partita = true
	_copertura = {}
	_attesi = {}
	_saltati = {}
	_contati = {}
	_posti_iniziali = {}
	_lati = {}
	_tentativi_scoperta = {}
	_sogni_giocati = 1
	_invincibile_da = -1.0
	_sogni_completati = 0
	_fine_partita = ""
	# 62e (issue #36): come un giocatore, per livelli, rifugio e portale; cosa c'era in ogni posto e cosa ha usato.
	_usati = {}
	_interazioni = {}
	_luoghi = {}
	_livelli_superati = 0
	_rifugio_raggiunto = false
	_portale_usato = false
	_segreti_cercati = 0
	_dopo_completato = -1.0
	_censisci_luogo()
	_ferite = []
	_vita_vista = _g().vita
	_colpi_visti = Rapporto.contatore("colpi_subiti")
	_tempo_inizio_partita = float(Rapporto.get("_tempo"))
	_armi_inizio.clear()
	for famiglia: String in Armi.FAMIGLIE:
		_armi_inizio["attacchi_" + famiglia] = Rapporto.contatore("attacchi_" + famiglia)
	for arma: String in Giocatore.ORDINE_ARMI:
		_armi_inizio["tiri_" + arma] = Rapporto.contatore("tiri_" + arma)
	_pozioni_inizio = {}
	for tipo: String in Bottino.TIPI_POZIONE:
		_pozioni_inizio[tipo] = Rapporto.contatore("pozioni_" + tipo)
	await _cambia_dal_menu("arma", "spada_viandante")
	await _cambia_dal_menu("mano_sinistra", "mano_vuota")
	_carica_cervello()
	_umore = {"coraggio": _caso.randf_range(0.7, 1.3), "prudenza": _caso.randf_range(0.7, 1.3),
			"curiosita": _caso.randf_range(0.7, 1.3), "avidita": _caso.randf_range(0.7, 1.3)}
	Rapporto.evento("bot_carattere", _umore)
	var uccisi_prima := Rapporto.contatore("nemici_uccisi")
	var morti_prima := Rapporto.contatore("morti")
	var ondate_prima := Rapporto.contatore("ondate")
	var colpi_prima := {}
	var fuori_prima := Rapporto.contatore("nemici_fuori_dal_mondo")
	for nome: String in CONTATORI_COLPI:
		colpi_prima[nome] = Rapporto.contatore(nome)
	var bot_prima := _colpi_bot.duplicate()
	# Revisione 62 (08 C-18): armi provate e cambi dal menu si contano in questo giro (le armi vengono dal file, e i due
	# cambi qui sopra rimettono solo spada e mano vuota).
	var armi_prima := _combattimenti_con_armi()
	var cambi_prima := _cambi_dal_menu
	var inizio := Engine.get_physics_frames()
	var ultimi: Array = []
	var completato_a := -1.0
	var stanza_ora: Node = _principale.stanza
	var morti_viste := Rapporto.contatore("morti")
	while not _fermato:
		var secondi := (Engine.get_physics_frames() - inizio) / 60.0
		if secondi >= durata_partita:
			_fine_partita = "tempo finito"
			break
		if bool(_principale.get("_in_transizione")) and Rapporto.contatore("morti") == morti_viste:
			await _fotogrammi(10)   # 62e: un cambio di livello o il rifugio, non una morte: si aspetta che il velo si apra
			continue
		if _principale.stanza != stanza_ora and is_instance_valid(_principale.stanza):
			stanza_ora = _principale.stanza
			if Rapporto.contatore("morti") > morti_viste:
				_sogni_giocati += 1   # morto: sogno nuovo, si ricomincia come chi gioca
			morti_viste = Rapporto.contatore("morti")
			completato_a = -1.0
			_dopo_completato = -1.0
			_stanza_nuova_in_partita()
			await _fotogrammi(20)
			continue
		if _portale_usato and not _principale.in_rifugio:
			_fine_partita = "giro completo (livelli, rifugio, portale)"
			break
		if is_instance_valid(_principale.stanza) and _principale.stanza.sogno_completato:
			if completato_a < 0.0:
				completato_a = secondi
				_sogni_completati += 1
				Rapporto.evento("bot_sogno_completato", {"secondi": roundi(secondi), "sogno": _principale.sogno})
			# 62e: a sogno completato non si chiude più la partita: dopo il tempo per ciò che manca si va all'uscita.
			_dopo_completato = secondi - completato_a if (secondi - completato_a > DOPO_IL_SOGNO
					or (_prossima_scoperta().is_empty() and _da_rompere() == null and _arma_da_provare() == "")) else -1.0
			if _dopo_completato >= 0.0 and secondi - completato_a > DOPO_IL_SOGNO:
				_dopo_completato = secondi - completato_a
		if not Dispositivo.bot_invincibile and (Rapporto.contatore("morti") - morti_prima >= MORTI_PER_INVINCIBILE \
				or secondi > DURATA_PARTITA * META_INDIETRO \
				or (secondi > DURATA_PARTITA * META_SENZA_ONDATE and Rapporto.contatore("ondate") - ondate_prima < 1)):
			# Riga 48a: solo per il bot, che deve arrivare in fondo per provare tutto; i nemici restano come sono.
			Dispositivo.bot_invincibile = true
			_invincibile_da = secondi
			Rapporto.evento("bot_invincibile", {"secondi": roundi(secondi), "morti": Rapporto.contatore("morti") - morti_prima})
			get_tree().call_group("hud", "messaggio", "Il bot non ce la fa: da qui è invincibile, per provare il resto.", 3.0)
		_fiasca_se_serve()   # riga 41: come chi gioca, beve quando è ferito e nessuno gli è addosso
		_osserva_ondata_ferma(secondi)
		await _riposa_se_serve()
		if _g().stato == Giocatore.Stato.MORTO or _principale._in_transizione:
			# Chi l'ha ucciso? La prossima volta ci starà più attento (e ci ripenserà prima di affrontarlo).
			var eventi: Array = Rapporto.get("_eventi")
			for i in range(eventi.size() - 1, -1, -1):
				if (eventi[i] as Dictionary).get("tipo", "") == "morte":
					var chi := String((eventi[i] as Dictionary).get("da", "")).get_slice(" ", 0)
					if chi != "" and chi != "trappola":
						_pericolosi[chi] = int(_pericolosi.get(chi, 0)) + 1
					break
			await _rinasci()
			continue
		_visitate[_nav.superficie_di(_g().global_position)] = true
		if Crescita.punti > 0 and _minaccia_vicina(300) == null:
			await _spendi_punti_dal_menu()   # controllo da capo (riga 29): il bot cresce anche con i punti, dal menu
		var scelta := _decidi(ultimi)
		_obiettivo_ora = scelta["nome"]
		_bersaglio_ora = ""   # un combattimento interrotto non lascia il bersaglio vecchio (revisione di Gemini, issue #14)
		_diario.append("%.0fs %s" % [(Engine.get_physics_frames() - inizio) / 60.0, scelta["nome"]])
		if Dispositivo.in_prova:
			_dica("PROVA cervello: %s (%.0f) vita %d" % [scelta["nome"], float(scelta["punti"]), _g().vita])
		var vita_prima := _g().vita
		var fotogramma := Engine.get_physics_frames()
		var riuscito: bool = await _agisci(scelta)
		if Engine.get_physics_frames() == fotogramma:
			await _fotogrammi(1)   # mai una scelta dopo l'altra nello stesso fotogramma: il gioco si bloccherebbe
		var c: Array = _obiettivi.get(scelta["nome"], [0, 0])
		_obiettivi[scelta["nome"]] = [int(c[0]) + 1, int(c[1]) + (1 if riuscito else 0)]
		ultimi.append([scelta["nome"], riuscito])
		if ultimi.size() > 4:
			ultimi.pop_front()
		if _g().vita < vita_prima - 2:
			Rapporto.conta("bot_ferite_gravi")
	_in_partita = false
	_obiettivo_ora = ""
	if _fermato:
		_fine_partita = "fermato da chi gioca"
	elif _principale.in_rifugio or not (_principale.stanza.livello as Dictionary).is_empty():
		# 62e: finita per tempo in un livello o nel rifugio: le fasi dopo vogliono la stanza di prova.
		if _principale.in_rifugio:
			_principale.parti_dal_rifugio(0)
			await _fotogrammi(120)
		else:
			_principale._al_primo_livello()
			await _principale.ricomincia_con_velo("Torno alla stanza di prova")
			await _fotogrammi(20)
		_nav = Navigatore.new(_principale.stanza.superfici_qui(), _principale.stanza.passaggi_qui())
		_nav.condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
	var durata := (Engine.get_physics_frames() - inizio) / 60.0
	_salva_cervello()
	_rimetti_salvataggio()
	await _scatta("partita")
	# I controlli della partita: decide da solo, combatte, esplora, non resta bloccato. Il resto (forzieri,
	# enigmi, ondate) dipende da come va: lo racconta il rapporto.
	var diversi := _obiettivi.keys().size()
	var da_vedere := _nav.superfici.keys().filter(func(id: String) -> bool:
		return not _nav.superfici[id].get("fragile", false) and not _nav.superfici[id].has("condizione"))
	var viste := da_vedere.filter(func(id: String) -> bool: return _visitate.has(id)).size()
	_verifica("partita: sceglie da solo obiettivi diversi", diversi >= 5, str(_obiettivi))
	_verifica("partita: combatte e vince", Rapporto.contatore("nemici_uccisi") - uccisi_prima >= 4,
			"uccisi %d, morti %d" % [Rapporto.contatore("nemici_uccisi") - uccisi_prima, Rapporto.contatore("morti") - morti_prima])
	_verifica("partita: esplora la stanza", viste * 2 >= da_vedere.size(), "%d su %d" % [viste, da_vedere.size()])
	_verifica("partita: non resta mai bloccato", _stallo_massimo < 90.0, "fermo al massimo %.0f s" % _stallo_massimo)
	_verifica("partita: impara quale arma usare contro chi", _combattimenti_con_armi() > armi_prima,
			"combattimenti ricordati %d -> %d %s" % [armi_prima, _combattimenti_con_armi(), _esito_armi])
	_verifica("partita: nessun corpo resta dentro un altro", _sovrapposti_massimo < 3.0,
			"%.1f s di fila (%s)" % [_sovrapposti_massimo, _sovrapposti_chi])
	_verifica("partita: nessun nemico cammina sul posto", _sul_posto_massimo < 1.5,
			"%.2f s di fila (%s)" % [_sul_posto_massimo, _sul_posto_chi])
	# Controllo dei rapporti (Pixel 0.1.133): uno scheletro uscito dal mondo teneva aperta l'ondata per 900 s. Ora torna
	# al suo posto (Nemico._torna_dal_vuoto), ma ogni uscita è un difetto da trovare: l'evento "fuori_dal_mondo" dice dove.
	var fuori := Rapporto.contatore("nemici_fuori_dal_mondo") - fuori_prima
	_verifica("partita: nessun nemico cade fuori dal mondo", fuori == 0, "%d volte" % fuori)
	# Colpi che si sentono (0.1.43): il combattimento normale usa le mosse nuove (quanto, lo decide da sé).
	var colpi_partita := {}
	for nome: String in CONTATORI_COLPI:
		colpi_partita[nome] = Rapporto.contatore(nome) - int(colpi_prima[nome])
	for nome: String in _colpi_bot:
		colpi_partita["bot_" + nome] = int(_colpi_bot[nome]) - int(bot_prima.get(nome, 0))
	_verifica("partita: usa i colpi nuovi (colpo caricato, parata a tempo o deviazione)",
			int(colpi_partita["colpi_caricati"]) + int(colpi_partita["bot_parate_provate"]) + int(colpi_partita["bot_deviazioni_provate"]) >= 1,
			str(colpi_partita))
	_aggiorna_copertura_armi()
	var copertura := _resoconto_copertura()
	_verifica("partita completa: il sogno di chi gioca resta com'era", _leggi_file(_salvataggio_di_chi_gioca) == _salvataggio_prima,
			_salvataggio_di_chi_gioca)
	# Revisione 62 (08 C-18): non basta la zona di partenza: zone, nemici e armi viste e usate, e ogni gruppo atteso nei conti.
	var visto: Dictionary = copertura["visto_e_usato"]
	_verifica("partita completa: il rapporto dice cosa ha visto, usato e saltato",
			(visto.get("zone", {}) as Dictionary).size() >= 2 and not (visto.get("nemici", {}) as Dictionary).is_empty()
			and not (visto.get("armi_da_mischia", {}) as Dictionary).is_empty()
			and _attesi.keys().all(func(k: String) -> bool: return (copertura["conti"] as Dictionary).has(k)),
			"visto %s, mancano %s" % [visto.keys(), copertura["mancano"]])
	# Controllo da capo (voce 3): ciò che il bot non raggiunge è un difetto. Le armi le sceglie lui: a sogno completato
	# deve averle provate tutte (le mosse dei nemici invece dipendono da quanto sono cresciuti: restano nel rapporto).
	var armi_mancanti: Array = (copertura["mancano"] as Dictionary).keys().filter(func(k: String) -> bool: return k.begins_with("armi_"))
	_verifica("partita completa: a sogno completato ha provato ogni arma, da mischia e da tiro", _sogni_completati == 0
			or armi_mancanti.is_empty(), str(armi_mancanti))
	# Finire un sogno senza morire dipende da come va (veterani e nemesi crescono): è un esito, non un errore. Il bot
	# però deve arrivare oltre la prima ondata, e ciò che non raggiunge resta scritto in "mancano".
	_esiti_partita["completa un sogno (tutte le ondate)"] = _sogni_completati > 0
	if _sogni_completati == 0:
		_dettagli_partita["completa un sogno (tutte le ondate)"] = "%s dopo %.0f s, sogni %d, morti %d" % [_fine_partita, durata,
				_sogni_giocati, Rapporto.contatore("morti") - morti_prima]
	var ferite := _resoconto_ferite()
	var dal_rapporto := 0
	for chiave: String in ferite["per_chi"]:
		dal_rapporto += int(ferite["per_chi"][chiave])
	_verifica("partita completa: il rapporto dice chi colpisce il bot e mentre fa cosa", dal_rapporto >= int(ferite["totale"])
			and (ferite["per_stato"] as Dictionary).size() >= (1 if dal_rapporto > 0 else 0), str(ferite))
	var raccolte := int((_obiettivi.get("raccogli", [0, 0]) as Array)[0])
	_verifica("partita completa: non va all'infinito verso oggetti che non può prendere", raccolte < 60, "raccogli scelto %d volte" % raccolte)
	_verifica("partita completa: cambia le armi dal menu di pausa, come chi gioca", _cambi_dal_menu > cambi_prima,
			"cambi riusciti %d" % (_cambi_dal_menu - cambi_prima))
	# 62e (issue #36): come un giocatore, non solo la stanza di prova.
	_verifica("partita (62e): dall'uscita passa al livello dopo", _livelli_superati >= 1, "livelli superati %d" % _livelli_superati)
	_verifica("partita (62e): usa cose di almeno quattro tipi diversi (persone, scritte, altari, meccanismi...)",
			_interazioni.size() >= 4, str(_interazioni))
	_verifica("partita (62e): cerca un segreto (muri e assi, frammenti, lapidi, scorciatoie)", _segreti_cercati >= 1,
			"segreti cercati %d" % _segreti_cercati)
	_verifica("partita (62e): arriva al rifugio e riparte dal portale", _rifugio_raggiunto and _portale_usato,
			"rifugio %s, portale %s, %s" % [_rifugio_raggiunto, _portale_usato, _fine_partita])
	_verifica("partita completa: affronta più ondate", Rapporto.contatore("ondate") - ondate_prima >= 1 or _sogni_completati > 0,
			"ondate %d, %s dopo %.0f s" % [Rapporto.contatore("ondate") - ondate_prima, _fine_partita, durata])
	_partita_finale = {
		"fine": _fine_partita, "secondi": roundi(durata), "dal_titolo": _dal_titolo, "sogni_giocati": _sogni_giocati,
		"invincibile_da_s": roundi(_invincibile_da), "colpi_da_invincibile": Rapporto.contatore("colpi_al_bot_invincibile"),
		"sogni_completati": _sogni_completati, "cambi_arma_dal_menu": _cambi_dal_menu, "copertura": copertura,
		"colpi_subiti": ferite, "mosse_nemici": _mosse_nemici_partita(),
		"carattere": _umore, "obiettivi": _obiettivi, "diario": _diario.slice(-60), "esiti": _esiti_partita, "perche_non_riusciti": _dettagli_partita,
		"zone_viste": "%d su %d" % [viste, da_vedere.size()], "uccisi": Rapporto.contatore("nemici_uccisi") - uccisi_prima,
		"morti": Rapporto.contatore("morti") - morti_prima, "ondate": Rapporto.contatore("ondate") - ondate_prima,
		"sogno_completato": _principale.stanza.sogno_completato, "armi_provate": _armi_provate.keys(),
		"esito_armi": _esito_armi, "pericolosi": _pericolosi, "fermo_massimo_s": snappedf(_stallo_massimo, 0.1),
		"fermate_lunghe": _fermate, "sovrapposti_massimo_s": snappedf(_sovrapposti_massimo, 0.25),
		"sovrapposti_chi": _sovrapposti_chi, "sul_posto_massimo_s": snappedf(_sul_posto_massimo, 0.25),
		"sul_posto_chi": _sul_posto_chi, "colpi_nuovi": colpi_partita,
		"livelli_superati": _livelli_superati, "rifugio": _rifugio_raggiunto, "portale": _portale_usato,
		"interazioni": _interazioni, "segreti_cercati": _segreti_cercati, "luoghi": _resoconto_luoghi(),
	}
	if Dispositivo.in_prova:
		_dica("PROVA partita libera: %s" % JSON.stringify(_partita_finale))


# ------------------------------------------------------------------ partita completa (11.3)

func _leggi_file(percorso: String) -> String:
	if percorso == "" or not FileAccess.file_exists(percorso):
		return ""
	return FileAccess.get_file_as_string(percorso)


func _entra_dal_titolo() -> bool:
	# Come chi gioca: schermata iniziale, tasto «Nuovo sogno» (e la conferma, se il bot ha un sogno in corso).
	# Il bot usa un salvataggio suo: il sogno di chi gioca (salvato all'avvio del bot) non si tocca mai.
	_partita_di_chi_gioca = Partita.percorso
	_salvataggio_di_chi_gioca = Partita.percorso
	_salvataggio_prima = _leggi_file(_partita_di_chi_gioca)
	Partita.attiva = false
	Partita.percorso = PARTITA_BOT
	Partita.carica()
	_rilascia_tutto()
	_principale.mostra_titolo()
	await _fotogrammi_in_pausa(70)   # il titolo compare in 0,8 s
	var titolo: Node = _principale.titolo
	var stanza_prima: Node = _principale.stanza
	await _premi_tasto_interfaccia(titolo.tasti["nuovo"])
	if titolo.in_conferma():
		await _premi_tasto_interfaccia(titolo.tasti["conferma_si"])
	for i in 300:
		if not titolo.visible and not _principale._in_transizione and not get_tree().paused:
			break
		await _fotogrammi_in_pausa(1)
	return Partita.attiva and not titolo.visible and _principale.stanza != stanza_prima   # sogno nuovo = stanza nuova


func _premi_tasto_interfaccia(tasto: Button) -> void:
	# Un tocco sul tasto, come un dito; se il tocco non arriva (finestra minuscola senza schermo) il tasto «conferma»
	# della tastiera o del controller sul tasto evidenziato.
	var premuto := [false]
	var segna := func() -> void: premuto[0] = true
	tasto.pressed.connect(segna)
	var centro := tasto.get_global_rect().get_center()
	_tocco_schermo(0, centro, true)
	await _fotogrammi_in_pausa(3)
	_tocco_schermo(0, centro, false)
	await _fotogrammi_in_pausa(4)
	if premuto[0]:
		_dal_titolo = "tocco"
	elif is_instance_valid(tasto) and tasto.is_visible_in_tree():
		tasto.grab_focus()
		await _fotogrammi_in_pausa(2)
		for giu: bool in [true, false]:
			var e := InputEventAction.new()
			e.action = "ui_accept"
			e.pressed = giu
			Input.parse_input_event(e)
			await _fotogrammi_in_pausa(3)
		if premuto[0]:
			_dal_titolo = "tasto"
	if is_instance_valid(tasto) and tasto.pressed.is_connected(segna):
		tasto.pressed.disconnect(segna)


func _rimetti_salvataggio() -> void:
	# Fine della partita del bot (o bot fermato): torna il salvataggio di chi gioca.
	if _partita_di_chi_gioca == "":
		return
	Partita.attiva = false
	Partita.percorso = _partita_di_chi_gioca
	Partita.carica()
	_partita_di_chi_gioca = ""


var _punti_spesi := 0


func _spendi_punti_dal_menu() -> void:
	# Come chi gioca: pausa, Mappa e inventario, un pulsante della crescita (una statistica a turno, ogni tanto un'abilità).
	var menu: Menu = _principale.menu
	if _principale._in_transizione or _g().stato == Giocatore.Stato.MORTO:
		return
	_rilascia_tutto()
	if not menu.aperto:
		_principale._alterna_pausa()
	await _fotogrammi_in_pausa(4)
	(menu.voci["sogno"] as Button).pressed.emit()   # riga 62d: la voce della pausa e la scheda, come chi gioca
	await _fotogrammi_in_pausa(2)
	(menu.get("_linguette_sogno")["crescita"] as Button).pressed.emit()
	await _fotogrammi_in_pausa(2)
	var prima := Crescita.punti
	var rami: Array = Crescita.ALBERO.keys()
	var pulsante: Button = null
	if _punti_spesi % 3 == 2 and not rami.is_empty():
		var ramo: String = rami[_caso.randi() % rami.size()]
		pulsante = (menu.get("_abilita_pulsanti") as Dictionary).get(ramo)
	if pulsante == null or pulsante.disabled:
		var stat: Array = (menu.get("_crescita_pulsanti") as Dictionary).keys()
		if not stat.is_empty():
			pulsante = (menu.get("_crescita_pulsanti") as Dictionary)[stat[_punti_spesi % stat.size()]]
	if pulsante != null and not pulsante.disabled:
		pulsante.pressed.emit()
	await _fotogrammi_in_pausa(3)
	if menu.aperto:
		_principale._alterna_pausa()
	await _fotogrammi(2)
	if Crescita.punti < prima:
		_punti_spesi += 1
		Rapporto.conta("punti_spesi_dal_bot")


func _cambia_dal_menu(posto: String, id: String) -> bool:
	# Nella partita completa le armi si cambiano come fa chi gioca: pausa, «Mappa e inventario», equipaggiamento, si
	# riprende (riga 62d: prima dall'aspetto, che ora è nel menu sviluppatore).
	if Equipaggiamento.indossati.get(posto, "") == id:
		return true
	if not _in_partita:
		Equipaggiamento.indossa(posto, id)   # prove tecniche: cambio diretto, come prima
		return true
	var menu: Menu = _principale.menu
	var scelta: OptionButton = (menu.get("_equip_oggetto") as Dictionary).get(posto)
	if scelta == null or _principale._in_transizione or _g().stato == Giocatore.Stato.MORTO:
		return false
	_rilascia_tutto()
	if not menu.aperto:
		_principale._alterna_pausa()
	await _fotogrammi_in_pausa(4)
	(menu.voci["sogno"] as Button).pressed.emit()
	await _fotogrammi_in_pausa(2)
	(menu.get("_linguette_sogno")["inventario"] as Button).pressed.emit()
	await _fotogrammi_in_pausa(2)
	for i in scelta.item_count:
		if scelta.get_item_metadata(i) == id:
			scelta.select(i)
			scelta.item_selected.emit(i)
	await _fotogrammi_in_pausa(3)
	if menu.aperto:
		_principale._alterna_pausa()
	await _fotogrammi(2)
	var riuscito: bool = Equipaggiamento.indossati.get(posto, "") == id
	if riuscito:
		_cambi_dal_menu += 1   # revisione 62 (08 C-18): solo i cambi riusciti
	return riuscito


func _segna(gruppo: String, nome: String) -> void:
	if not _copertura.has(gruppo):
		_copertura[gruppo] = {}
	_copertura[gruppo][nome] = int((_copertura[gruppo] as Dictionary).get(nome, 0)) + 1


func _aggiorna_copertura_armi() -> void:
	# I contatori registrano l'azione quando avviene, anche fra due osservazioni del bot.
	for famiglia: String in Armi.FAMIGLIE:
		_conta_arma_usata("armi_da_mischia", famiglia, "attacchi_" + famiglia)
	for arma: String in Giocatore.ORDINE_ARMI:
		_conta_arma_usata("armi_a_distanza", arma, "tiri_" + arma)


func _conta_arma_usata(gruppo: String, nome: String, contatore: String) -> void:
	_atteso(gruppo, nome)
	var usi := Rapporto.contatore(contatore) - int(_armi_inizio.get(contatore, 0))
	if usi > 0:
		if not _copertura.has(gruppo):
			_copertura[gruppo] = {}
		_copertura[gruppo][nome] = usi


func _atteso(gruppo: String, nome: String) -> void:
	if not _attesi.has(gruppo):
		_attesi[gruppo] = {}
	_attesi[gruppo][nome] = true


func _coperto(gruppo: String, nome: String) -> bool:
	return (_copertura.get(gruppo, {}) as Dictionary).has(nome)


var _ondata_vista := -1
var _ondata_da := 0.0
const ONDATA_FERMA := 180.0


func _osserva_ondata_ferma(secondi: float) -> void:
	# Controllo da capo (Vincenzo, 01/12): una partita su tre restava 25 minuti senza ondate. Se l'ondata non cambia per
	# 3 minuti, il rapporto dice chi resta vivo, dove e in che stato (la causa, non solo il fatto).
	var st: Stanza = _principale.stanza
	if st == null or st.sogno_completato:
		return
	if st.ondata != _ondata_vista:
		_ondata_vista = st.ondata
		_ondata_da = secondi
		return
	if secondi - _ondata_da < ONDATA_FERMA:
		return
	_ondata_da = secondi
	var vivi: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		if e != null and e.get_parent() == st and e.stato != Nemico.Stato.MORTO and not e.has_meta("sotterraneo") \
				and not e.has_meta("arena"):
			vivi.append("%s %s @%d,%d%s" % [e.tipo, Nemico.Stato.keys()[e.stato], roundi(e.global_position.x),
					roundi(e.global_position.y), " ignorato" if _ignorati.has(e.get_instance_id()) else ""])
	Rapporto.conta("ondate_ferme")
	Rapporto.evento("ondata_ferma", {"ondata": st.ondata, "secondi": roundi(secondi), "vivi": vivi})


func _osserva_copertura() -> void:
	# Ogni quarto di secondo: dove è, cosa ha mosso, chi ha battuto, cosa ha usato.
	var stanza: Stanza = _principale.stanza
	var g := _g()
	if not is_instance_valid(stanza) or not is_instance_valid(g):
		return
	var qui := g.global_position
	for z: Array in stanza.zone_foto():   # 62e: anche le stanze dei livelli
		_atteso("zone", z[0])
		var vicino := qui.distance_to(z[1]) < (200.0 if z[0] == "sott_acqua" else 150.0)
		if vicino and (z[0] != "sott_acqua" or g.stato == Giocatore.Stato.NUOTO):
			if not _coperto("zone", z[0]):
				_segna("zone", z[0])
	for nome: String in stanza.meccanismi:
		var m: Variant = stanza.meccanismi[nome]
		if not is_instance_valid(m):
			continue
		var usato := false
		if m is Leva:
			usato = (m as Leva).accesa
		elif m is Piastra:
			usato = (m as Piastra).giu
		elif m is Porta:
			usato = (m as Porta).aperta
		elif m is Forziere:
			usato = (m as Forziere).aperto
		elif m is PiattaformaFragile:
			usato = not (m as PiattaformaFragile).presente
		elif m is Struttura:
			usato = not (m as Struttura).integra
		elif m is EnigmaBracieri:
			usato = (m as EnigmaBracieri).soluzione
		elif m is PiattaformaMobile:
			for i in g.get_slide_collision_count():
				usato = usato or g.get_slide_collision(i).get_collider() == m
		elif m is RigidBody2D:
			var id := (m as Node).get_instance_id()
			if not _posti_iniziali.has(id):
				_posti_iniziali[id] = (m as Node2D).global_position
			usato = (m as Node2D).global_position.distance_to(_posti_iniziali[id]) > 24.0
		elif m is Spuntoni or m is Pendolo or m is Balestra:
			var cx: float = (m as Node).call("zona").get_center().x if (m as Node).has_method("zona") else (m as Node2D).global_position.x
			var lati: Array = _lati.get(nome, [false, false])
			lati[0] = lati[0] or qui.x < cx - 60.0
			lati[1] = lati[1] or qui.x > cx + 60.0
			_lati[nome] = lati
			usato = lati[0] and lati[1]   # superata: vista da tutti e due i lati
		else:
			continue
		_atteso("meccanismi", nome)
		if usato and not _coperto("meccanismi", nome):
			_segna("meccanismi", nome)
	for f: Node in get_tree().get_nodes_in_group("forzieri"):
		var forziere := f as Forziere
		if forziere.casuale:
			_atteso("forzieri_a_caso", "forziere a caso")
			if forziere.aperto:
				_segna_una_volta("forzieri_a_caso", "forziere a caso", forziere)
			if forziere.mimic:
				_atteso("nemici", "mimic")
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		_atteso("nemici", nemico.tipo)
		if nemico.stato == Nemico.Stato.MORTO and not _contati.has(nemico.get_instance_id()):
			_contati[nemico.get_instance_id()] = true
			_segna("nemici", nemico.tipo)
			var ultima := String(nemico.get("_ultima_arma")) if nemico.get("_ultima_arma") != null else ""
			if ultima in Giocatore.ORDINE_ARMI:
				_segna("colpi_finali_a_distanza", ultima)
			else:
				_segna("uccisi_con", g.famiglia_arma())
	_aggiorna_copertura_armi()
	for tipo: String in Bottino.TIPI_POZIONE:
		_atteso("pozioni", tipo)
		if Rapporto.contatore("pozioni_" + tipo) > int(_pozioni_inizio.get(tipo, 0)) and not _coperto("pozioni", tipo):
			_segna("pozioni", tipo)
	for mossa: String in MOSSE_DA_USARE:
		_atteso("mosse", mossa.to_lower())
	var stato := String(Giocatore.Stato.keys()[g.stato])
	if stato in MOSSE_DA_USARE and not _coperto("mosse", stato.to_lower()):
		_segna("mosse", stato.to_lower())
	_atteso("mosse", "sott'acqua")
	if g.respiro < Giocatore.RESPIRO_MASSIMO - 0.5 and not _coperto("mosse", "sott'acqua"):
		_segna("mosse", "sott'acqua")
	for o in range(1, Stanza.ONDATE + 1):
		_atteso("ondate", str(o))
	if not _coperto("ondate", str(stanza.ondata)):
		_segna("ondate", str(stanza.ondata))
	_atteso("ondate", "sogno completato")
	if stanza.sogno_completato and not _coperto("ondate", "sogno completato"):
		_segna("ondate", "sogno completato")
	# Mosse dei nemici viste (scheda MosseNemici): crescono con veterani e ondate, quindi alcune arrivano tardi.
	for nome: String in CONTATORI_MOSSE_NEMICI:
		_atteso("mosse_nemici", nome)
		if not _coperto("mosse_nemici", nome) and Rapporto.contatore(CONTATORI_MOSSE_NEMICI[nome]) > 0:
			_segna("mosse_nemici", nome)


func _segna_una_volta(gruppo: String, nome: String, cosa: Node) -> void:
	if not _contati.has(cosa.get_instance_id()):
		_contati[cosa.get_instance_id()] = true
		_segna(gruppo, nome)


func _osserva_ferite() -> void:
	# Ogni colpo subito nella partita: cosa stava facendo il bot e chi stava combattendo (chi ha colpito lo dice il
	# rapporto, evento "colpito"). Serve a capire se muore per errori suoi o per l'equilibrio dei nemici (fase 11.6).
	# Si contano i colpi dal contatore del rapporto, non dalla vita: una cura nello stesso istante non nasconde il colpo.
	var g := _g()
	if not is_instance_valid(g):
		return
	var nuovi := Rapporto.contatore("colpi_subiti") - _colpi_visti
	_colpi_visti += maxi(0, nuovi)
	for k in nuovi:
		var chi: Variant = g.get("_colpito_da")
		if is_instance_valid(chi) and chi is Nemico and (chi as Nemico).tipo in Nemico.TIRATORI:
			_sotto_tiro = [chi, Engine.get_physics_frames()]   # riga 46: chi ti tira addosso da lontano, e quando
		_ferite.append({"obiettivo": _obiettivo_ora, "bersaglio": _bersaglio_ora,
				"da": (chi as Nemico).tipo if is_instance_valid(chi) and chi is Nemico else "trappola",
				"vicini": _nemici_vivi().filter(func(n: Nemico) -> bool:
					return n.global_position.distance_to(g.global_position) < 260.0).size()})
	_vita_vista = g.vita


func _mosse_nemici_partita() -> Dictionary:
	# Issue #17: quante volte ogni mossa nuova è stata sbloccata (nemici nati con quella mossa) e quante usata.
	var esito := {}
	for chiave: String in Rapporto.chiavi_contatori():
		if chiave.begins_with("sbloccata_"):
			var nome := chiave.trim_prefix("sbloccata_")
			esito[nome] = {"sbloccata": Rapporto.contatore(chiave), "usata": Rapporto.contatore("mossa_" + nome)}
	return esito


func _resoconto_ferite() -> Dictionary:
	# Colpi subiti nella partita, contati per chi li ha dati, come (mischia, tiro), cosa faceva il bot (stato del
	# personaggio e obiettivo), se arrivavano da un nemico diverso da quello che combatteva e quanti nemici aveva vicini.
	var per_chi := {}
	var per_stato := {}
	var per_obiettivo := {}
	var da_altri := 0
	var in_gruppo := 0
	for e: Dictionary in Rapporto.get("_eventi"):
		if e.get("tipo", "") != "colpito" or float(e.get("t", 0.0)) < _tempo_inizio_partita:
			continue
		var chiave := "%s %s" % [e.get("da", "?"), e.get("modo", "?")]
		per_chi[chiave] = int(per_chi.get(chiave, 0)) + 1
		per_stato[e.get("stato", "?")] = int(per_stato.get(e.get("stato", "?"), 0)) + 1
	for f: Dictionary in _ferite:
		per_obiettivo[f["obiettivo"]] = int(per_obiettivo.get(f["obiettivo"], 0)) + 1
		if f["bersaglio"] != "" and f["da"] != f["bersaglio"]:
			da_altri += 1
		if int(f["vicini"]) >= 2:
			in_gruppo += 1
	return {"totale": _ferite.size(), "per_chi": per_chi, "per_stato": per_stato, "per_obiettivo": per_obiettivo,
			"da_un_altro_nemico": da_altri, "con_due_o_piu_nemici_vicini": in_gruppo}


func _prossima_scoperta() -> Dictionary:
	# La zona più vicina non ancora vista dove il navigatore sa arrivare (ne lascia stare una dopo due tentativi falliti).
	var g := _g()
	var da := _nav.superficie_di(g.global_position)
	var migliore := {}
	var meglio := INF
	for z: Array in _principale.stanza.zone_foto():   # 62e: anche le stanze dei livelli
		var nome: String = z[0]
		if _coperto("zone", nome) or nome == "sott_acqua" or int(_tentativi_scoperta.get(nome, 0)) >= 2:
			continue
		# La meta è il punto di una superficie più vicino a quello della zona (il punto della foto può stare sopra l'acqua).
		var meta := Vector2.INF
		var sup := ""
		for id: String in _nav.superfici:
			var s: Dictionary = _nav.superfici[id]
			if s.get("isolata", false) or s.has("condizione") or s.get("fragile", false):
				continue
			var p := Vector2(clampf((z[1] as Vector2).x, float(s["x0"]) + 10.0, float(s["x1"]) - 10.0), float(s["y"]))
			if p.distance_to(z[1]) < meta.distance_to(z[1]):
				meta = p
				sup = id
		if sup == "" or meta.distance_to(z[1]) > 140.0 or da == "" or (sup != da and _nav.percorso(da, sup).is_empty()):
			_saltati["zone/" + nome] = "il navigatore non trova la strada (da %s a %s)" % [da, sup]
			continue
		var d := g.global_position.distance_to(meta)
		if d < meglio:
			meglio = d
			migliore = {"zona": nome, "dove": meta}
	return migliore


func _da_rompere() -> Struttura:
	# Il muro crepato o le assi intere più vicine: dietro ci può essere un segreto.
	var g := _g()
	var migliore: Struttura = null
	for st: Node in get_tree().get_nodes_in_group("strutture"):
		var s := st as Struttura
		if s.integra and int(_tentativi_scoperta.get("rompi:" + s.nome, 0)) < 2 \
				and (migliore == null or s.centro().distance_to(g.global_position) < migliore.centro().distance_to(g.global_position)):
			migliore = s
	return migliore


func _arma_da_provare(solo_mai_provate: bool = false) -> String:
	# Un'arma della famiglia che nella partita non ha ancora colpito (copertura), oppure l'arma che permette un tiro mai fatto
	# (l'ascia da lancio si tira solo con un'ascia in mano). Prima quelle mai provate, poi a caso fra le altre.
	var mai: Array = []
	for id: String in Armi.FAMIGLIA_DI:
		var fam := Armi.famiglia(id)
		if not _coperto("armi_da_mischia", fam) and not mai.any(func(x: String) -> bool: return Armi.famiglia(x) == fam):
			mai.append(id)
	for tiro: String in Armi.ARMA_PER_TIRO:
		if not _coperto("armi_a_distanza", tiro) and not mai.has(Armi.ARMA_PER_TIRO[tiro]):
			mai.append(Armi.ARMA_PER_TIRO[tiro])
	mai = mai.filter(func(id: String) -> bool: return int(_tentativi_scoperta.get("arma:" + id, 0)) < 3)
	if mai.is_empty():
		return ""
	var nuove := mai.filter(func(id: String) -> bool: return not _armi_provate.has(Armi.famiglia(id)))
	if solo_mai_provate and nuove.is_empty():
		return ""   # prima del sogno completato ogni arma una volta sola: con quelle deboli in mano il sogno non finiva
	return String((nuove if not nuove.is_empty() else mai)[_caso.randi() % (nuove if not nuove.is_empty() else mai).size()])


func _tiro_da_provare() -> String:
	# Un'arma a distanza mai usata in questa partita, se ci sono munizioni (o energia).
	for arma: String in Giocatore.ORDINE_ARMI:
		if not _coperto("armi_a_distanza", arma) and _g().puo_tirare(arma):
			return arma
	return ""


func _resoconto_copertura() -> Dictionary:
	# Per il rapporto: cosa ha visto e usato (quante volte) e cosa manca, con il perché quando lo si sa.
	var mancano := {}
	for gruppo: String in _attesi:
		for nome: String in _attesi[gruppo]:
			if _coperto(gruppo, nome):
				continue
			var perche: String = _saltati.get(gruppo + "/" + nome, "")
			if perche == "":
				if gruppo == "nemici" and nome == "mimic":
					perche = "il mimic non è comparso o non è stato battuto"
				elif gruppo == "pozioni":
					perche = "nessuna pozione di questo tipo trovata"
				elif gruppo == "zone" and nome == "sott_acqua":
					perche = "non è mai sceso sott'acqua"
				else:
					perche = "mai usato"
			mancano[gruppo + "/" + nome] = perche
	var conti := {}
	for gruppo: String in _attesi:
		var visti := 0
		for nome: String in _attesi[gruppo]:
			if _coperto(gruppo, nome):
				visti += 1
		conti[gruppo] = "%d su %d" % [visti, (_attesi[gruppo] as Dictionary).size()]
	return {"conti": conti, "visto_e_usato": _copertura, "mancano": mancano}


func _decidi(ultimi: Array) -> Dictionary:
	# Osserva e dà un punteggio a ogni obiettivo possibile; vince il più conveniente.
	var g := _g()
	var candidati: Array = []
	var minaccia := _minaccia()
	if minaccia == null:
		# 11.6: anche chi viene verso di te (entro 260 px) o tira da lontano, come prima delle prove tecniche. Prima
		# il bot cominciava un enigma con un nemico che gli correva incontro: 34 colpi su 45 presi mentre camminava,
		# 13 nella salita alla torre.
		minaccia = _minaccia_vicina(260.0)
	var vita := g.vita
	var poca_vita := vita <= 3
	var munizioni_basse := int(g.munizioni["dardi"]) + int(g.munizioni["frecce"]) < 5
	if minaccia != null:
		var paura := 1.0 + 0.3 * float(_pericolosi.get(minaccia.tipo, 0))
		if poca_vita and minaccia.stato not in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO]:   # da chi dorme non si scappa
			candidati.append({"nome": "ritirata", "punti": 130.0 * _umore["prudenza"] * paura, "nemico": minaccia})
		candidati.append({"nome": "combatti", "punti": 100.0 * _umore["coraggio"] / (paura if poca_vita else 1.0),
				"nemico": minaccia})
	# Forzieri ed enigmi (ogni obiettivo sa da sé come arrivarci e cosa fare).
	var stanza: Stanza = _principale.stanza
	var mecc := stanza.meccanismi
	var cura: float = 95.0 * float(_umore["prudenza"]) if vita <= 4 else 0.0
	# Issue #19: prima di un enigma ci si guarda intorno. Con nemici svegli vicini o un tiratore che ti vede, prima si
	# pensa a loro (o ci si ritira se sono più d'uno e la vita è poca); gli enigmi aspettano.
	# Un tiratore su un altro piano non si va a inseguire (0.1.67: sotto le sue sfere andava peggio): rende solo più cauti.
	var insidie := _insidie()
	# Un tiratore che si può raggiungere (il mago della cripta sulla sua piattaforma) si va a prendere: lasciato lì tirava
	# addosso a chi faceva gli enigmi (63 colpi su 153 in una partita della 0.1.69 in prova).
	var affrontabili := insidie.filter(func(n: Nemico) -> bool:
		if n.tipo not in Nemico.TIRATORI or absf(n.global_position.y - g.global_position.y) < 50.0:
			return true
		var sup := _nav.superficie_per(n.global_position)
		return sup != "" and _raggiungibile(sup))
	var calma := 1.0
	if not affrontabili.is_empty():
		calma = 0.25
	elif not insidie.is_empty():
		calma = 0.6
	# Prova completa della 0.1.105 (e della 0.1.104 una volta su due): il bot faceva l'enigma dell'alcova sotto le sfere
	# del mago della terrazza (un altro piano, quindi né minaccia né affrontabile): 126-154 colpi dal mago, 28-33 morti,
	# veterani sempre più forti a ogni morte. Chi ti ha appena colpito da lontano e ti vede ancora: prima al riparo.
	var tiratore := _tiratore_che_colpisce()
	if tiratore != null and minaccia == null and affrontabili.is_empty():
		candidati.append({"nome": "ritirata", "punti": 150.0 * _umore["prudenza"], "nemico": tiratore})
		calma = 0.15
	if affrontabili.size() >= 2 and vita <= 5:
		candidati.append({"nome": "ritirata", "punti": 115.0 * _umore["prudenza"], "nemico": affrontabili[0]})
	elif not affrontabili.is_empty() and minaccia == null:
		candidati.append({"nome": "combatti", "punti": 70.0 * _umore["coraggio"], "nemico": affrontabili[0]})
	if mecc.has("forziere_alcova"):   # 62e: i quattro enigmi ci sono solo nella stanza di prova (non nei livelli né nel rifugio)
		if not (mecc["forziere_alcova"] as Forziere).aperto or not (mecc["leva_alcova"] as Leva).accesa:
			candidati.append({"nome": "alcova", "punti": (45.0 * _umore["curiosita"] + cura) * calma})
		if not (mecc["forziere_torre"] as Forziere).aperto:
			candidati.append({"nome": "torre", "punti": (42.0 * _umore["avidita"] + cura * 0.8) * calma})
		if not (mecc["forziere_tesoro"] as Forziere).aperto:
			candidati.append({"nome": "cassa", "punti": (40.0 * _umore["curiosita"] + (cura * 0.5 if (mecc["piastra_tesoro"] as Piastra).da_cassa else 0.0)) * calma})
		if not (mecc["forziere_oro"] as Forziere).aperto:
			candidati.append({"nome": "bracieri", "punti": 40.0 * _umore["avidita"] * calma})
	var vivi := _nemici_vivi().filter(func(n: Nemico) -> bool: return not _ignorato(n) and _conosciuto(n))
	if not stanza.livello.is_empty():
		# 62e: nei livelli i nemici dietro una porta chiusa o in una stanza senza strada non si inseguono (nel Cuore della
		# cripta il bot ha cacciato per 700 s un gigante e un mago che non poteva raggiungere).
		vivi = vivi.filter(func(n: Nemico) -> bool:
			var sup := _nav.superficie_per(n.global_position)
			return n.tipo in Nemico.VOLANTI or sup == "" or _raggiungibile(sup))
	var qui := g.global_position
	vivi.sort_custom(func(a: Nemico, b: Nemico) -> bool:   # il più vicino (un'altra zona conta come più lontano)
		return a.global_position.distance_to(qui) + (600.0 if a.has_meta("sotterraneo") != (qui.y > Stanza.SOTTO) else 0.0) \
				< b.global_position.distance_to(qui) + (600.0 if b.has_meta("sotterraneo") != (qui.y > Stanza.SOTTO) else 0.0))
	if not vivi.is_empty():
		var bonus_ondate := 25.0 if vivi.size() <= 3 and not stanza.sogno_completato else 0.0
		candidati.append({"nome": "caccia", "punti": 38.0 * _umore["coraggio"] + bonus_ondate - (25.0 if poca_vita else 0.0),
				"nemico": vivi[0]})
	elif not stanza.sogno_completato and stanza.nemici_vivi() == 0 and stanza.livello.is_empty() and not _principale.in_rifugio:
		candidati.append({"nome": "aspetta", "punti": 22.0})   # la prossima ondata (quelli del sotterraneo non contano; nei livelli niente ondate)
	var da_vedere := _nav.superfici.keys().filter(func(id: String) -> bool:
		return not _visitate.has(id) and not _nav.superfici[id].get("fragile", false) and not _nav.superfici[id].has("condizione"))
	if not da_vedere.is_empty():
		candidati.append({"nome": "esplora", "punti": 32.0 * _umore["curiosita"]})
	# Solo quel che si può raggiungere e che non si è appena provato a prendere invano
	# (una pozione caduta dove il navigatore non arriva faceva scegliere "raccogli" all'infinito).
	# (11.6: niente munizioni che non si possono prendere perché già piene: nella partita completa il bot ci andava
	# 124 volte di fila.)
	var pacchi := get_tree().get_nodes_in_group("raccoglibili").filter(func(r: Node) -> bool:
		return (r as Node2D).global_position.distance_to(g.global_position) < 400.0 \
				and _nav.superficie_per((r as Node2D).global_position) != "" \
				and int(_pacchi_ignorati.get(r.get_instance_id(), 0)) < Engine.get_physics_frames() \
				and not ((r as Raccoglibile).cosa in Giocatore.MUNIZIONI_MASSIME \
						and int(g.munizioni[(r as Raccoglibile).cosa]) >= int(Giocatore.MUNIZIONI_MASSIME[(r as Raccoglibile).cosa])))
	if not pacchi.is_empty():
		var pozione := pacchi.any(func(r: Node) -> bool: return (r as Raccoglibile).cosa == "pozione")
		candidati.append({"nome": "raccogli", "punti": 60.0 if munizioni_basse else (40.0 + cura * 0.3 if pozione else 26.0),
				"dove": (pacchi[0] as Node2D).global_position, "pacco": pacchi[0]})
	# Forzieri senza storia ancora chiusi (qualcuno può essere un mimic).
	# 11.3: anche quelli con la storia che nessun enigma apre (il forziere dello stanzino del sotterraneo restava chiuso).
	for f: Node in get_tree().get_nodes_in_group("forzieri"):
		var forziere := f as Forziere
		if forziere.aperto or not forziere.visible or forziere.nome in ["forziere_alcova", "forziere_torre", "forziere_tesoro", "forziere_oro"]:
			continue
		var sup_forziere := _nav.superficie_per(forziere.global_position)
		if not forziere.casuale and (int(_tentativi_scoperta.get("forziere:" + forziere.nome, 0)) >= 2
				or sup_forziere == "" or not _raggiungibile(sup_forziere)):
			continue   # (il forziere dello stanzino si raggiunge solo dopo aver rotto le assi della fossa)
		candidati.append({"nome": "forziere", "punti": (36.0 * _umore["avidita"] + cura * 0.5) * calma, "forziere": forziere})
		break
	if munizioni_basse:
		var barili := get_tree().get_nodes_in_group("rompibili").filter(func(b: Node) -> bool:
			return is_instance_valid(b) and (b as Node2D).global_position.distance_to(g.global_position) < 300.0)
		if not barili.is_empty():
			candidati.append({"nome": "rompi", "punti": 30.0, "barile": barili[0]})
	# Un muro crepato o delle assi qui vicino: la curiosità di vedere cosa nascondono.
	# 11.3: anche quelli lontani (prima solo entro 240 px: il muro del ripiano e le assi del sotterraneo restavano interi).
	var da_rompere := _da_rompere()
	if da_rompere != null:
		var vicina := da_rompere.centro().distance_to(g.global_position) < 240.0
		var nuova := not _coperto("meccanismi", da_rompere.nome)   # mai rotta in questa partita: più curiosità
		candidati.append({"nome": "rompi", "punti": (28.0 if vicina else 20.0) * _umore["curiosita"] + (14.0 if nuova else 0.0),
				"struttura": da_rompere})
	# 11.3: le zone mai viste (sotterraneo, acqua, cima della torre...) e le armi a distanza mai usate.
	var scoperta := _prossima_scoperta()
	if not scoperta.is_empty():
		candidati.append({"nome": "scopri", "punti": (30.0 + (20.0 if stanza.sogno_completato else 0.0)) * _umore["curiosita"],
				"zona": scoperta["zona"], "dove": scoperta["dove"]})
	var tiro := _tiro_da_provare()
	if tiro != "" and minaccia != null and _visibile(minaccia) and not poca_vita:
		candidati.append({"nome": "prova_tiro", "punti": 70.0, "arma": tiro, "nemico": minaccia})
	# 11.6: le mosse che nella partita non capitano da sole (parata con lo scudo, presa di una cassa) si provano apposta.
	if minaccia == null and (not _coperto("mosse", "parata") or not _coperto("mosse", "presa")) \
			and int(_tentativi_scoperta.get("mosse", 0)) < 3:
		candidati.append({"nome": "prova_mossa", "punti": 30.0 * _umore["curiosita"]})
	if minaccia == null and _arma_da_provare(not stanza.sogno_completato) != "":
		# Controllo da capo (voce 3): a sogno completato le armi mai usate diventano la cosa da fare (prima restavano
		# arco, balestra, bacchetta, pugnale e mani nude mai provati: la partita finiva senza).
		candidati.append({"nome": "prova_arma", "punti": 34.0 - 2.5 * _armi_provate.size() + (70.0 if stanza.sogno_completato else 0.0)})
	_candidati_da_giocatore(candidati, minaccia, calma, cura, da_vedere.is_empty() and scoperta.is_empty() and da_rompere == null)
	# Quello che ha imparato, un po' di caso, e niente ostinazione su ciò che è appena fallito.
	var migliore: Dictionary = {"nome": "aspetta", "punti": 0.0}
	for c: Dictionary in candidati:
		var vecchia: Array = _obiettivi_storici.get(c["nome"], [0, 0])
		var nuova: Array = _obiettivi.get(c["nome"], [0, 0])
		var riuscita := (1.0 + float(vecchia[1]) + float(nuova[1])) / (2.0 + float(vecchia[0]) + float(nuova[0]))
		var punti := float(c["punti"]) * (0.6 + 0.8 * riuscita) * _caso.randf_range(0.8, 1.2)
		var falliti_di_fila := 0
		var ripetute := 0
		for u: Array in ultimi.slice(-3):
			if u[0] == c["nome"]:
				ripetute += 1
		for u: Array in ultimi:
			if u[0] == c["nome"] and not u[1]:
				falliti_di_fila += 1
		if falliti_di_fila >= 2:
			punti *= 0.3
		# Noia (regola di Vincenzo: il bot non fa sempre le stesse cose): meno voglia di rifare subito la stessa
		# scelta. Combattere e scappare no: rispondono a un nemico che arriva, non a un capriccio.
		if c["nome"] not in ["combatti", "ritirata"]:
			punti *= pow(BOT_NOIA, ripetute)
		if Dispositivo.bot_invincibile and is_instance_valid(_principale.stanza) and not _principale.stanza.sogno_completato:
			# Riga 48 (prova completa): invincibile, il bot va dritto a finire il sogno (ondate e mid boss) invece di
			# raccogliere e provare armi; il resto lo vede dopo, nel tempo che resta a sogno completato.
			punti *= 4.0 if c["nome"] in ["combatti", "caccia", "aspetta"] else 0.25
		c["punti"] = punti
		if punti > float(migliore["punti"]):
			migliore = c
	return migliore


func _agisci(scelta: Dictionary) -> bool:
	var stanza_prima: Node = _principale.stanza
	var mecc: Dictionary = (stanza_prima as Stanza).meccanismi
	match String(scelta["nome"]):
		"combatti", "caccia":
			var n: Nemico = scelta["nemico"]
			if not is_instance_valid(n):
				return false
			if Dispositivo.in_prova:
				_dica("PROVA %s: %s a %s %s" % [scelta["nome"], n.tipo, str(n.global_position.round()), Nemico.Stato.keys()[n.stato]])
			await _arma_adatta(n)
			var famiglia := _g().famiglia_arma()
			var morti := Rapporto.contatore("morti")
			await _affronta(n)
			var vinto := not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO
			_ricorda_arma(n.tipo if is_instance_valid(n) else String(scelta.get("tipo", "?")), famiglia, vinto)
			return vinto and Rapporto.contatore("morti") == morti
		"ritirata":
			return await _ritirata(scelta["nemico"])
		"alcova":
			await _galleria()
			return _principale.stanza == stanza_prima and (mecc["forziere_alcova"] as Forziere).aperto
		"torre":
			await _torre()
			return _principale.stanza == stanza_prima and (mecc["forziere_torre"] as Forziere).aperto
		"cassa":
			await _enigma_cassa()
			return _principale.stanza == stanza_prima and (mecc["forziere_tesoro"] as Forziere).aperto
		"bracieri":
			await _enigma_bracieri()
			return _principale.stanza == stanza_prima and (mecc["forziere_oro"] as Forziere).aperto
		"esplora":
			var qui := _g().global_position
			var da_vedere := _nav.superfici.keys().filter(func(id: String) -> bool:
				return not _visitate.has(id) and not _nav.superfici[id].get("fragile", false) and not _nav.superfici[id].has("condizione"))
			da_vedere.sort_custom(func(a: String, b: String) -> bool:
				return _distanza_superficie(a, qui) < _distanza_superficie(b, qui))
			# Non sempre la più vicina: un po' di curiosità per quelle lontane.
			var id: String = da_vedere[mini(da_vedere.size() - 1, _caso.randi() % 2)]
			await _vai_a(_meta_sicura(_nav.superfici[id]), 12.0)
			var arrivato := _nav.superficie_di(_g().global_position) == id
			if arrivato or not _raggiungibile(id):
				_visitate[id] = true   # vista, oppure ora non ci si arriva (grata chiusa)
			return arrivato
		"raccogli":
			var arrivato: bool = await _vai_a(scelta["dove"], 8.0)
			await _fotogrammi(6)
			var pacco: Variant = scelta.get("pacco")   # senza tipo: se è stato preso è già liberato
			var preso: bool = not is_instance_valid(pacco) or bool((pacco as Raccoglibile).get("_preso"))
			if not preso and is_instance_valid(pacco):
				_pacchi_ignorati[(pacco as Node).get_instance_id()] = Engine.get_physics_frames() + 60 * 20
			return arrivato and preso
		"forziere":
			var forziere: Forziere = scelta["forziere"]
			if not is_instance_valid(forziere):
				return false
			var nome_forziere := forziere.nome
			await _usa(forziere)
			if is_instance_valid(forziere) and forziere.mimic and forziere.aperto:
				_esiti_partita["un forziere era un mimic"] = true
			var aperto := is_instance_valid(forziere) and forziere.aperto
			if not aperto:
				var chiave := "forziere:" + nome_forziere
				_tentativi_scoperta[chiave] = int(_tentativi_scoperta.get(chiave, 0)) + 1
				if int(_tentativi_scoperta[chiave]) >= 2:
					_saltati["meccanismi/" + nome_forziere] = "due tentativi di aprirlo falliti"
			return aperto
		"rompi":
			if scelta.has("struttura"):
				var s_rompi: Struttura = scelta["struttura"]
				var rotta: bool = await _rompi_struttura(s_rompi)
				if rotta:
					_segreti_cercati += 1   # 62e: dietro muri crepati e assi ci sono le stanze segrete
				if not rotta and is_instance_valid(s_rompi):
					var chiave := "rompi:" + s_rompi.nome
					_tentativi_scoperta[chiave] = int(_tentativi_scoperta.get(chiave, 0)) + 1
					# Com'è andato l'ultimo tentativo: da dove, con quale arma, se poteva tirare, chi c'era vicino.
					var vicini := _nemici_vivi().filter(func(n: Nemico) -> bool:
						return n.global_position.distance_to(_g().global_position) < 260.0).map(func(n: Nemico) -> String:
							return "%s %s" % [n.tipo, Nemico.Stato.keys()[n.stato]])
					var come := "fermo a %s, arma %s (può tirare: %s), magia %.0f, vita %d, nemici vicini %s" % [
							str(_g().global_position.round()), _g().arma_distanza, _g().puo_tirare(), _g().energia, _g().vita, str(vicini)]
					if int(_tentativi_scoperta[chiave]) >= 2:
						_saltati["meccanismi/" + s_rompi.nome] = "due tentativi di romperla falliti; l'ultimo: " + come
					elif Dispositivo.in_prova:
						_dica("PROVA rompi %s non riuscito: %s" % [s_rompi.nome, come])
				return rotta
			var barile: Node2D = scelta["barile"]
			if not is_instance_valid(barile):
				return false
			await _vai_a(barile.global_position + Vector2(-20.0 * signf(barile.global_position.x - _g().global_position.x), 0.0), 6.0)
			if not is_instance_valid(barile):
				return true
			await _guarda(1 if barile.global_position.x > _g().global_position.x else -1)
			await _tocca("attacca")
			await _fotogrammi(20)
			return not is_instance_valid(barile)
		"prova_arma":
			var arma := _arma_da_provare(not (stanza_prima as Stanza).sogno_completato)
			if arma == "":
				return false
			_tentativi_scoperta["arma:" + arma] = int(_tentativi_scoperta.get("arma:" + arma, 0)) + 1
			if int(_tentativi_scoperta["arma:" + arma]) >= 3:
				_saltati["armi_da_mischia/" + Armi.famiglia(arma)] = "tre prove dal menu senza colpire"
			var cambiata: bool = await _cambia_dal_menu("arma", arma)
			_armi_provate[Armi.famiglia(arma)] = true
			await _fotogrammi(10)
			if cambiata and _minaccia() == null:
				await _tocca("attacca")   # come chi prova un'arma nuova: un colpo a vuoto per sentirla
				await _fotogrammi(30)
				# E il suo tiro, se non l'ha mai fatto (a sogno completato può non restare nessuno a cui tirarlo).
				var tiro_nuovo: String = _g().arma_distanza
				if tiro_nuovo != "" and not _coperto("armi_a_distanza", tiro_nuovo) and _g().puo_tirare(tiro_nuovo):
					Input.action_press("tira")
					await _fotogrammi(40)
					Input.action_release("tira")
					await _fotogrammi(50)   # l'ascia torna in mano
			return cambiata
		"prova_mossa":
			_tentativi_scoperta["mosse"] = int(_tentativi_scoperta.get("mosse", 0)) + 1
			if not _coperto("mosse", "parata"):
				# Scudo dal menu, poi lo si alza una volta (tasto Schiva da fermi), come chi lo prova.
				if not await _cambia_dal_menu("mano_sinistra", "scudo_tondo"):
					return false
				await _atterra()
				_rilascia_tutto()
				var tentate := Rapporto.contatore("parate_tentate")
				await _tocca("schiva")
				await _fotogrammi(20)
				# revisione 62 (08 C-18): la parata di questo tentativo, non una qualunque della sessione
				return _g().stato == Giocatore.Stato.PARATA or Rapporto.contatore("parate_tentate") > tentate
			# Una cassa (non quella dell'enigma della balconata): la si afferra e la si tira un po'.
			var casse := get_tree().get_nodes_in_group("casse").filter(func(c: Node) -> bool:
				return c != (stanza_prima as Stanza).meccanismi.get("cassa_enigma") and _nav.superficie_per((c as Node2D).global_position) != "")
			if casse.is_empty():
				_saltati["mosse/presa"] = "nessuna cassa raggiungibile"
				return false
			casse.sort_custom(func(a: Node, b: Node) -> bool:
				return (a as Node2D).global_position.distance_to(_g().global_position) < (b as Node2D).global_position.distance_to(_g().global_position))
			var cassa: RigidBody2D = casse[0]
			var lato := -26.0 if _g().global_position.x < cassa.global_position.x else 26.0
			await _vai_a(Vector2(cassa.global_position.x + lato, cassa.global_position.y), 3.0)
			if not is_instance_valid(cassa):
				return false
			await _guarda(1 if cassa.global_position.x > _g().global_position.x else -1)
			Input.action_press("afferra")
			await _fotogrammi(4)
			var presa := _g().stato == Giocatore.Stato.PRESA
			await _tieni("destra" if lato > 0.0 else "sinistra", 25)   # tira verso di sé
			Input.action_release("afferra")
			await _fotogrammi(6)
			return presa
		"interagisci":
			return await _interagisci(scelta["cosa"] as Node2D)
		"prosegui":
			return await _prosegui()
		"rifugio":
			return await _al_rifugio(scelta["altare"] as Node2D)
		"scopri":
			# Una zona mai vista: ci va. Dopo due tentativi falliti la lascia stare e lo scrive nel rapporto.
			var zona: String = scelta["zona"]
			await _vai_a(scelta["dove"], 14.0)
			if _g().global_position.distance_to(scelta["dove"]) < 40.0 or _coperto("zone", zona):
				if not _coperto("zone", zona):
					_segna("zone", zona)   # arrivato sulla superficie più vicina alla zona
				return true
			_tentativi_scoperta[zona] = int(_tentativi_scoperta.get(zona, 0)) + 1
			if int(_tentativi_scoperta[zona]) >= 2:
				_saltati["zone/" + zona] = "due tentativi di arrivarci falliti (fermo a %s)" % str(_g().global_position.round())
			return false
		"prova_tiro":
			var bersaglio: Nemico = scelta["nemico"]
			var arma_tiro: String = scelta["arma"]
			if not is_instance_valid(bersaglio) or not await _scegli_arma_col_tasto(arma_tiro):
				_saltati["armi_a_distanza/" + arma_tiro] = "non è riuscito a sceglierla col tasto"
				return false
			return await _tira_contro(bersaglio, arma_tiro)
		_:
			await _veglia(60)
			return true
	return false


func _conosciuto(n: Nemico) -> bool:
	# Chi dorme nel sotterraneo non si sa che c'è finché non ci si scende (o non si sveglia da sé).
	if not n.has_meta("sotterraneo"):
		return true
	return (_principale.stanza as Stanza).sotto_terra or n.stato not in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO]


func _raggiungibile(id: String) -> bool:
	var da := _nav.superficie_di(_g().global_position)
	return da != "" and (da == id or not _nav.percorso(da, id).is_empty())


func _riparo_da(n: Nemico) -> float:
	# Contro chi tira da lontano allontanarsi non basta (le sfere arrivano lo stesso): si cerca sullo stesso piano un
	# punto che lui non vede (dietro un pilastro o un muro). NAN se non c'è.
	var g := _g()
	var spazio := g.get_world_2d().direct_space_state
	var piano := _nav.superficie_di(g.global_position)
	for scarto: float in [-110.0, 110.0, -170.0, 170.0, -230.0, 230.0]:
		var x := clampf(g.global_position.x + scarto, 60.0, Stanza.LARGHEZZA - 60.0)
		var punto := Vector2(x, g.global_position.y)
		if piano != "" and _nav.superficie_di(punto) != piano:
			continue
		var raggio := PhysicsRayQueryParameters2D.create(n.centro(), punto + Vector2(0, -22), Effetti.S_MONDO)
		if not spazio.intersect_ray(raggio).is_empty():
			return x
	return NAN


func _ritirata(n: Nemico) -> bool:
	# Poca vita: ci si allontana da chi minaccia (tirandogli contro, se si può) e si prende fiato. Da chi tira da
	# lontano (mago, arciere) ci si ripara dove non vede: il bot moriva contro il mago della cripta mentre si
	# allontanava allo scoperto (rapporto del Pixel 0.1.49, due volte a x 654-670).
	var vita := _g().vita
	var x0 := _g().global_position.x
	var d0 := n.global_position.distance_to(_g().global_position) if is_instance_valid(n) else 0.0
	if is_instance_valid(n) and n.tipo in ["mago", "arciere"] and _visibile(n):
		var riparo := _riparo_da(n)
		if not is_nan(riparo):
			Rapporto.conta("bot_ripari")
			await _cammina_verso(riparo, 8.0, 120)
			await _fotogrammi(40)
			return _g().vita >= vita
	for passo in 3:
		if not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO:
			break
		var via := -1 if n.global_position.x > _g().global_position.x else 1
		var arma := _scegli_arma(n)
		if arma != "" and _a_tiro(n) != 0 and absf(n.global_position.x - _g().global_position.x) > 90.0:
			await _tira_contro(n, arma)
			continue
		await _cammina_verso(clampf(_g().global_position.x + via * 140.0, 60.0, Stanza.LARGHEZZA - 60.0), 10.0, 70)
	# 0.1.72: chiuso contro il bordo, il passo indietro non lo spostava e la ritirata "riusciva" lo stesso: il bot l'ha
	# scelta 87854 volte di fila (1481 s fermo con 1 di vita). Se non ci si è allontanati né si è tirato, è fallita.
	var lontano := not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO \
			or absf(_g().global_position.x - x0) > 20.0 or n.global_position.distance_to(_g().global_position) > d0 + 20.0
	return _g().vita >= vita and lontano


func _arma_adatta(n: Nemico) -> void:
	# Sceglie l'arma (come farebbe una persona dal menu): quella che contro questo nemico ha vinto di più;
	# contro chi para (bestione, scheletro) all'inizio prova un'arma che rompe le parate.
	# 0.1.43: contro chi combatte da vicino a volte prende lo scudo (parata a tempo), più spesso se le parate gli
	# riescono; ogni tanto lo rimette via.
	var con_scudo := _scudo_in_mano()
	var parate: Array = _difese.get("parata", [0, 0, 0])
	var bene := (1.0 + 0.5 * float(parate[1]) + 0.5 * float(parate[2] if parate.size() > 2 else 0)) / (2.0 + float(parate[0]))
	if _in_partita and is_instance_valid(n) and n.global_position.distance_to(_g().global_position) < 140.0:
		return   # troppo vicino per fermarsi al menu: si combatte con quel che si ha
	if not con_scudo and n.tipo in Nemico.CORPO_A_CORPO and _caso.randf() < 0.1 + 0.3 * bene:
		await _cambia_dal_menu("mano_sinistra", "scudo_tondo")
		await _fotogrammi(4)
	elif con_scudo and _caso.randf() < 0.15:
		await _cambia_dal_menu("mano_sinistra", "mano_vuota")
		await _fotogrammi(4)
	var conti: Dictionary = _esito_armi.get(n.tipo, {})
	var migliore := ""
	var punti := -1.0
	for famiglia: String in conti:
		var c: Array = conti[famiglia]
		var p := (1.0 + float(c[1])) / (2.0 + float(c[0]))
		if p > punti:
			punti = p
			migliore = famiglia
	if (migliore == "" or _caso.randf() < 0.2) and n.tipo in ["bestione", "scheletro"]:
		migliore = ["ascia", "spadone", "bipenne"][_caso.randi() % 3]
	if migliore == "" or migliore == _g().famiglia_arma():
		return
	for arma: String in Armi.FAMIGLIA_DI:
		if Armi.famiglia(arma) == migliore:
			await _cambia_dal_menu("arma", arma)
			_armi_provate[migliore] = true
			await _fotogrammi(6)
			return


func _combattimenti_con_armi() -> int:
	# Revisione 62 (08 C-18): quanti combattimenti il cervello ricorda, arma per arma (per vedere se in questo giro impara).
	var n := 0
	for tipo: String in _esito_armi:
		for famiglia: String in _esito_armi[tipo]:
			n += int((_esito_armi[tipo][famiglia] as Array)[0])
	return n


func _ricorda_arma(tipo: String, famiglia: String, vinto: bool) -> void:
	if not _esito_armi.has(tipo):
		_esito_armi[tipo] = {}
	var c: Array = (_esito_armi[tipo] as Dictionary).get(famiglia, [0, 0])
	_esito_armi[tipo][famiglia] = [int(c[0]) + 1, int(c[1]) + (1 if vinto else 0)]


# ------------------------------------------------------------------ crescita (come il bot di Minecraft)

func _carica_crescita() -> void:
	var cfg := ConfigFile.new()
	Salvataggio.leggi_cfg(cfg, ESPERIENZA_CERVELLO)
	_abilita = cfg.get_value("crescita", "abilita", {})
	_difese = cfg.get_value("crescita", "difese", {})
	_cronologia = cfg.get_value("crescita", "cronologia", [])
	_mosse = cfg.get_value("cervello", "mosse", {})   # 0.1.43: chiave nuova, i file vecchi non ce l'hanno
	for a: String in ABILITA:
		if not _abilita.has(a):
			_abilita[a] = 0.0


func _salva_crescita() -> void:
	var cfg := ConfigFile.new()
	Salvataggio.leggi_cfg(cfg, ESPERIENZA_CERVELLO)
	cfg.set_value("crescita", "abilita", _abilita)
	cfg.set_value("crescita", "difese", _difese)
	cfg.set_value("crescita", "cronologia", _cronologia)
	cfg.set_value("cervello", "mosse", _mosse)
	Salvataggio.scrivi_cfg(cfg, ESPERIENZA_CERVELLO)


static func livello_da_xp(xp: float) -> int:
	return mini(10, floori(sqrt(maxf(0.0, xp) / XP_LIVELLO)))


func livello(abilita: String) -> int:
	return livello_da_xp(float(_abilita.get(abilita, 0.0)))


func livello_medio() -> int:
	var somma := 0
	for a: String in ABILITA:
		somma += livello(a)
	return roundi(float(somma) / ABILITA.size())


func livelli() -> Dictionary:
	var l := {}
	for a: String in ABILITA:
		l[a] = livello(a)
	return l


func _differenza(nome: String) -> int:
	return Rapporto.contatore(nome) - int(_contatori_inizio.get(nome, 0))


func _cresci() -> void:
	# Fine giro: l'esperienza di questo giro si aggiunge a quella di sempre e finisce nella cronologia.
	var schivate := 0
	for mossa: String in _difese:
		schivate += int((_difese[mossa] as Array)[1])
	var schivate_giro := schivate - _schivate_inizio
	var passaggi := 0
	for tipo: String in _passaggi:
		passaggi += int(_passaggi[tipo])
	var guadagno := {
		# 0.1.43: esecuzioni e colpi caricati a segno insegnano a combattere; parate perfette e deviazioni a difendersi.
		"combattere": _differenza("nemici_uccisi") * 3.0 + _lotte * 0.5 + _differenza("esecuzioni") * 2.0
				+ int(_colpi_bot.get("caricati_a_segno", 0)) * 0.5,
		"schivare": maxf(0.0, schivate_giro) * 1.0 + _differenza("parate_perfette") * 1.0 + _differenza("deviazioni") * 1.5,
		"muoversi": passaggi * 0.3 + _arrampicate * 1.0 + _differenza("scavalchi") * 0.2,
		"enigmi": _differenza("enigmi_risolti") * 5.0 + _differenza("forzieri_aperti") * 1.0,
		"tirare": _differenza("tiri_a_segno") * 0.5,
	}
	var prima := livelli()
	for a: String in ABILITA:
		_abilita[a] = snappedf(float(_abilita.get(a, 0.0)) + float(guadagno[a]), 0.1)
	_crescita_giro = {"guadagno": guadagno, "livelli_prima": prima, "livelli_dopo": livelli()}
	var nemici := Memoria.crescita()
	_cronologia.append({
		"quando": Time.get_datetime_string_from_system(), "versione": String(ProjectSettings.get_setting("application/config/version", "?")),
		"bot": livelli(), "xp": _abilita.duplicate(), "uccisi": _differenza("nemici_uccisi"), "colpi_subiti": _differenza("colpi_subiti"),
		"morti": _differenza("morti"), "prove_ripetute": _prove_ripetute.duplicate(), "nemici": nemici,
		"colpi_nuovi": _colpi_nuovi_giro(),
	})
	_salva_crescita()


func _colpi_nuovi_giro() -> Dictionary:
	# Mosse nuove (0.1.43) in questo giro: contatori del gioco e tentativi del bot.
	var conti := {}
	for nome: String in CONTATORI_COLPI:
		conti[nome] = Rapporto.contatore(nome) - int(_contatori_inizio.get(nome, 0))
	conti["bot"] = _colpi_bot.duplicate()
	return conti


func crescita() -> Dictionary:
	return {
		"bot_livello": livello_medio(), "bot": livelli(), "xp": _abilita, "questo_giro": _crescita_giro,
		"nemici_inizio": _crescita_inizio, "nemici_fine": Memoria.crescita(),
		"giri_ricordati": _cronologia.size(), "ultimi_giri": _cronologia.slice(-10),
	}


# ------------------------------------------------------------------ prove tecniche con i nemici svegli

static func ordine_prove(s: int) -> Array:
	# Ordine delle prove per questo giro: dal seme (a caso sul telefono). Due semi diversi, due ordini diversi.
	var caso := RandomNumberGenerator.new()
	caso.seed = s * 7919 + 13
	var elenco := PROVE.duplicate()
	for i in range(elenco.size() - 1, 0, -1):
		var j := caso.randi_range(0, i)
		var t: Variant = elenco[i]
		elenco[i] = elenco[j]
		elenco[j] = t
	return elenco


func _mescola(elenco: Array) -> Array:
	var copia := elenco.duplicate()
	for i in range(copia.size() - 1, 0, -1):
		var j := _caso.randi_range(0, i)
		var t: Variant = copia[i]
		copia[i] = copia[j]
		copia[j] = t
	return copia


func _prova_tecnica(fase: Callable, nome: String) -> void:
	# I nemici restano svegli e attaccano: prima ci si difende (_sicurezza), poi si fa la prova. Se qualcosa
	# non riesce perché un nemico ha colpito o interrotto, la prova si rifà (fino a 3 volte) dalla stanza com'era.
	# Le prove che si muovono in un'area larga (combattono, tirano, scendono sotto) si preparano su un raggio più
	# ampio: erano le più disturbate (prove ripetute nei rapporti e compilazione 48 fallita con 3 disturbate).
	var raggio := 460.0 if nome in ["colpi", "armi_a_distanza", "sotterraneo", "ambiente"] else 300.0
	_caduti_prova = {}
	# La prova dei colpi ha bisogno dei nemici da mischia: lì si affronta solo chi viene addosso e i battuti tornano con la
	# stanza (0.1.104: ripulendo tutta la zona non restava nessuno con cui provare parate e colpi caricati).
	var con_nemici := nome == "colpi"
	for tentativo in TENTATIVI_PROVA:
		if not con_nemici:
			_togli_caduti()
		# Ripulire la zona può rompere barili e spostare casse (0.1.93: la prova dei barili trovava i barili già rotti
		# dallo scontro col mago): se è successo, la stanza riparte com'era, senza i nemici già battuti.
		for pulizia in 3:
			var prima := _posti_vivi()
			var lotte_prima := _lotte
			var oggetti_prima := get_tree().get_nodes_in_group("rompibili").size()
			await _sicurezza(raggio, not con_nemici)
			if nome == "sotterraneo" and not con_nemici:
				await _ripulisci_sotterraneo()
			for id: String in prima:
				var n: Variant = prima[id]   # non tipizzato: chi è morto e già liberato non si può assegnare a un Nemico
				if not is_instance_valid(n) or (n as Nemico).stato == Nemico.Stato.MORTO:
					_caduti_prova[id] = true
			if _lotte == lotte_prima or get_tree().get_nodes_in_group("rompibili").size() == oggetti_prima:
				break
			Rapporto.conta("stanza_rimessa_dopo_la_pulizia")
			await _principale.ricomincia_con_velo("La stanza torna com'era")
			await _fotogrammi(30)
			_togli_caduti()
		var inizio := _contatori_disturbo()
		_tentativo = []
		_usa_speciali = true   # ogni prova riparte con la mossa dell'arma (la prova dei colpi la spegne per sé)
		_in_tentativo = true
		await fase.call()
		_in_tentativo = false
		var fallite := _tentativo.filter(func(c: Dictionary) -> bool: return not c["ok"])
		# Revisione 62 (08 C-15): disturbato è il controllo fallito dopo un colpo, una morte o un combattimento, non prima
		# (prima bastava un combattimento in qualunque momento della prova per nascondere ogni controllo fallito).
		var disturbata := fallite.any(func(c: Dictionary) -> bool: return _disturbata_prima(c, inizio))
		if fallite.is_empty() or not disturbata or tentativo == TENTATIVI_PROVA - 1:
			for c: Dictionary in _tentativo:
				if not c["ok"] and _disturbata_prima(c, inizio):
					# Anche all'ultimo tentativo un nemico l'ha rovinata: non si sa se funziona, lo si dice così
					# (nel rapporto "disturbate"), senza contarla come un errore del gioco.
					c["disturbata"] = true
					c.erase("disturbo")
					disturbate.append(c)
					_dica("PROVA DISTURBATA: %s %s" % [c["nome"], c["dettaglio"]])
					continue
				_registra(c)
			_tentativo = []
			return
		_prove_ripetute[nome] = int(_prove_ripetute.get(nome, 0)) + 1
		Rapporto.conta("prove_ripetute")
		if Dispositivo.in_prova:
			_dica("PROVA ripeto %s: disturbata dai nemici (%s)" % [nome, ", ".join(PackedStringArray(fallite.map(func(c: Dictionary) -> String: return c["nome"])))])
		_tentativo = []
		_rilascia_tutto()
		if _principale.menu.aperto:
			_principale.menu.chiudi()
		await _principale.ricomincia_con_velo("Il bot riprova: %s" % NOMI_PROVE.get(nome, nome))
		await _fotogrammi(20)


var _caduti_prova := {}   # id_posto dei nemici battuti in questa prova tecnica: nei tentativi dopo non tornano


func _posti_vivi() -> Dictionary:
	var d := {}
	for n: Nemico in _nemici_vivi():
		if n.id_posto != "" and n.stato != Nemico.Stato.MORTO:
			d[n.id_posto] = n
	return d


func _togli_caduti() -> void:
	# Dopo che la stanza è ripartita (per rimettere casse, barili e meccanismi), chi era già stato battuto in questa
	# prova non c'è più: non è una pausa né una tregua, è un nemico morto che resta morto.
	if _caduti_prova.is_empty():
		return
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nem := n as Nemico
		if nem != null and _caduti_prova.has(nem.id_posto):
			nem.remove_from_group("nemici")
			nem.queue_free()
	Rapporto.conta("caduti_tolti_nelle_prove")


func _ripulisci_sotterraneo() -> void:
	# Controllo da capo (prova completa 133a): la prova del sotterraneo parte dalla cripta e gira tutto il sotterraneo; la
	# pulizia della zona guardava solo attorno alla partenza, e lo scheletro e il granchio di sotto (con le ronde ora lunghe
	# come devono) la disturbavano a metà. Come farebbe chi gioca: prima si scende e si affronta chi si raggiunge a piedi.
	var fino := Engine.get_physics_frames() + 60 * 90
	while Engine.get_physics_frames() < fino:
		var bersaglio: Nemico = null
		for n: Nemico in _nemici_vivi():
			if n.has_meta("sotterraneo") and n.tipo not in Nemico.ACQUATICI and n.tipo not in Nemico.VOLANTI \
					and not _ignorato(n) and n.bersagliabile() and _nav.superficie_per(n.global_position) != "":
				bersaglio = n
				break
		if bersaglio == null:
			return
		if _g().stato == Giocatore.Stato.MORTO:
			await _rinasci()
			continue
		await _vai_a(bersaglio.global_position + Vector2(-30.0 if bersaglio.global_position.x > _g().global_position.x else 30.0, 0.0), 24.0)
		if is_instance_valid(bersaglio) and bersaglio.stato != Nemico.Stato.MORTO:
			await _combatti_contro(bersaglio, 3600)
		if is_instance_valid(bersaglio) and bersaglio.stato != Nemico.Stato.MORTO:
			_ignora(bersaglio, 30)   # non ci si arriva: si va avanti
		Rapporto.conta("bot_ripulisce_sotterraneo")


func _sicurezza(raggio: float = 300.0, zona: bool = false) -> void:
	# Prima di una prova (come farebbe chiunque): chi è sveglio e viene verso di te si affronta, e chi dorme
	# proprio lì accanto si sistema prima, invece di farsi sorprendere a metà prova.
	var fino := Engine.get_physics_frames() + 60 * 60
	while Engine.get_physics_frames() < fino:
		await _atterra()
		if _g().stato == Giocatore.Stato.MORTO:
			await _rinasci()
			continue
		var m := _minaccia_vicina(raggio, zona)
		if m == null:
			return
		await _combatti_contro(m, 3600)
		if is_instance_valid(m) and m.stato != Nemico.Stato.MORTO and not (m.tipo == "pipistrello" and m.stato == Nemico.Stato.DORME):
			_ignorati.erase(m.get_instance_id())   # qui non si lascia perdere: o lui o la prova
		await _fotogrammi(10)


func _affrontabile(n: Nemico) -> bool:
	# Nella partita un tiratore che non si può raggiungere non si va a cercare dentro un enigma (0.1.70: il Balestriere
	# della sala, che dalla 0.1.69 resta in balconata a tirare, teneva il bot fermo 141 s davanti alla terrazza).
	if not _in_partita or n.tipo not in Nemico.TIRATORI:
		return true
	var sup := _nav.superficie_per(n.global_position)
	return sup != "" and _raggiungibile(sup)


func _insidie() -> Array:
	# Issue #19: i nemici che renderebbero pericoloso cominciare un enigma adesso, il più vicino per primo: svegli entro
	# 320 px sullo stesso piano o quasi, pipistrelli in volo entro 260, tiratori svegli che ti vedono entro 480 (anche da
	# un altro piano: tirano lo stesso). Solo chi si può affrontare (non ignorato, colpibile).
	var g := _g()
	var elenco: Array = []
	for n: Nemico in _nemici_vivi():
		if n.stato in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO] or _ignorato(n) or not n.bersagliabile():
			continue
		var d := n.global_position - g.global_position
		var vicino := absf(d.x) < 320.0 and absf(d.y) < 90.0
		if n.tipo in Nemico.VOLANTI:
			vicino = d.length() < 260.0
		elif n.tipo in Nemico.TIRATORI:
			vicino = d.length() < 480.0 and _visibile(n)
		if vicino:
			elenco.append(n)
	elenco.sort_custom(func(a: Nemico, b: Nemico) -> bool:
		return a.global_position.distance_to(g.global_position) < b.global_position.distance_to(g.global_position))
	return elenco


func _minaccia_vicina(raggio: float, zona: bool = false) -> Nemico:
	# zona: prima di una prova tecnica si ripulisce tutta la zona (chi è di ronda e chi dorme entro il raggio sullo stesso
	# piano), non solo chi sta già venendo: chi arrivava a prova cominciata la disturbava (0.1.72, cinque prove disturbate).
	var g := _g()
	for n: Nemico in _nemici_vivi():
		var d0 := n.global_position - g.global_position
		var dorme_vicino := absf(d0.x) < (raggio if zona else 200.0) and absf(d0.y) < 60.0
		if n.stato == Nemico.Stato.DORME and dorme_vicino and not _ignorato(n) \
				and n.tipo != "pipistrello" and _visibile(n):
			return n   # dorme qui accanto: si sveglierebbe a metà prova
		if zona and n.stato in [Nemico.Stato.PATTUGLIA, Nemico.Stato.FERMO] and not _ignorato(n) and n.bersagliabile() \
				and absf(d0.x) < raggio and absf(d0.y) < 90.0 and n.tipo not in Nemico.VOLANTI and _visibile(n):
			return n   # di ronda lì vicino: arriverebbe a prova cominciata
		if zona and n.tipo in Nemico.TIRATORI and not _ignorato(n) and n.bersagliabile() and d0.length() < 450.0 and _visibile(n):
			return n   # tiratore da un altro piano (mago in balconata), anche fermo o addormentato: a prova cominciata
			           # ti vedrebbe e tirerebbe (0.1.92: la prova "ambiente" disturbata quattro volte dalle sfere)
		if n.stato in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO] or _ignorato(n) or not n.bersagliabile():
			continue
		var d := n.global_position - g.global_position
		var vicino := absf(d.x) < raggio and absf(d.y) < 90.0
		if n.tipo in Nemico.VOLANTI:
			vicino = d.length() < 200.0
		var viene := n.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO, Nemico.Stato.LANCIA] or absf(d.x) < 140.0
		if vicino and viene and _visibile(n):
			return n
		# Chi tira da lontano (mago dalla balconata, arciere) disturberebbe ogni prova: si sistema anche lui.
		if n.tipo in ["mago", "arciere"] and d.length() < 450.0 and n.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.LANCIA, Nemico.Stato.ATTACCO] \
				and _visibile(n):
			return n
	return null


func _carica_cervello() -> void:
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, ESPERIENZA_CERVELLO) == OK:
		_esito_armi = cfg.get_value("cervello", "armi", {})
		_obiettivi_storici = cfg.get_value("cervello", "obiettivi", {})
		_pericolosi = cfg.get_value("cervello", "pericolosi", {})
	# Si ricorda il passato (quanto gli riesce ogni obiettivo), ma ogni partita conta i suoi da capo.
	_obiettivi = {}


func _salva_cervello() -> void:
	var cfg := ConfigFile.new()
	Salvataggio.leggi_cfg(cfg, ESPERIENZA_CERVELLO)   # si aggiunge a quello che c'è: crescita e cronologia restano
	var tutti := _obiettivi_storici.duplicate(true)
	for nome: String in _obiettivi:
		var a: Array = tutti.get(nome, [0, 0])
		var b: Array = _obiettivi[nome]
		tutti[nome] = [int(a[0]) + int(b[0]), int(a[1]) + int(b[1])]
	cfg.set_value("cervello", "armi", _esito_armi)
	cfg.set_value("cervello", "obiettivi", tutti)
	cfg.set_value("cervello", "pericolosi", _pericolosi)
	Salvataggio.scrivi_cfg(cfg, ESPERIENZA_CERVELLO)


# ------------------------------------------------------------------ galleria

func _sparita(cosa: Variant) -> bool:
	# Morto a metà prova: la stanza è ricominciata e l'oggetto di prima non c'è più. Un controllo fallito ferma la
	# prova senza toccarlo; con la morte di mezzo _prova_tecnica la rifà (prima: errore "previously freed").
	if is_instance_valid(cosa):
		return false
	_rilascia_tutto()
	_verifica("%s: la stanza resta la stessa per tutta la prova" % fase_nome, false, "morto a metà")
	return true


func _interrotta(stanza_fase: Variant) -> bool:
	# Morto davvero a metà fase: la stanza è ricominciata e i meccanismi di prima non ci sono più.
	# La fase si ferma (senza toccare oggetti spariti) e _esegui la rifà.
	if is_instance_valid(stanza_fase) and _principale.stanza == stanza_fase:
		return false
	if not _fase_interrotta and Dispositivo.in_prova:
		_dica("PROVA fase interrotta: %s (morto davvero)" % fase_nome)
	_fase_interrotta = true
	return true


func _m(nome: String) -> Node:
	return _principale.stanza.meccanismi[nome]


func _galleria() -> void:
	# Dalla terrazza si scende nella galleria; la leva apre la grata dell'alcova (scorciatoia);
	# il forziere dell'alcova si apre.
	_nuova_fase("galleria")
	var stanza_fase: Node = _principale.stanza
	await _vai_a(Vector2(1440, Stanza.PAVIMENTO), 10.0)
	if _interrotta(stanza_fase):
		return
	_verifica("dalla terrazza si scende nella galleria", _nav.superficie_di(_g().global_position) == "galleria",
			"%s" % str(_g().global_position))
	await _scatta("galleria")
	if _interrotta(stanza_fase):
		return
	var leva := _m("leva_alcova") as Leva
	var grata := _m("porta_alcova") as Porta
	await _vai_a(leva.global_position + Vector2(14.0, 0.0), 5.0)
	if _interrotta(stanza_fase):
		return
	await _guarda(-1)
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(3)
	if _interrotta(stanza_fase):
		return
	var etichetta := _g().cosa_vicina()
	await _tocca("afferra")
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(70)
	if _interrotta(stanza_fase):
		return
	_verifica("accanto alla leva il tasto dice «Leva»", etichetta == "Leva", etichetta)
	_verifica("la leva apre la grata dell'alcova", leva.accesa and grata.del_tutto_aperta())
	await _scatta("leva")
	if _interrotta(stanza_fase):
		return
	var passati := int(_passaggi.get("passa", 0))
	var forziere := _m("forziere_alcova") as Forziere
	var vita_prima := _g().vita
	var frecce_prima := int(_g().munizioni["frecce"])
	var a_portata := await _usa(forziere)
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(30)
	if _interrotta(stanza_fase):
		return
	_verifica("dalla grata aperta si entra nell'alcova", int(_passaggi.get("passa", 0)) > passati
			and _nav.superficie_di(_g().global_position) == "alcova", str(_passaggi))
	_verifica("il forziere si apre col tasto, accanto", a_portata and forziere.aperto, str(forziere.contenuto))
	# (Finiti i frammenti della storia, il forziere non ne dà altri: nella partita completa, dopo una morte, è giusto così.)
	_verifica("dentro c'è un frammento della storia", Equipaggiamento.frammenti.size() >= 1 and (forziere.contenuto.has("frammento")
			or Equipaggiamento.frammenti.size() >= Equipaggiamento.FRAMMENTI.size()), "frammenti %d" % Equipaggiamento.frammenti.size())
	# Il forziere ridà le frecce solo a chi le ha finite: nella partita libera il bot spesso ne ha ancora (rapporti del
	# Pixel 0.1.41 e 0.1.49: il controllo risultava falso senza un difetto del gioco).
	if frecce_prima == 0:
		_verifica("il forziere ridà le frecce finite", forziere.contenuto.has("frecce") and int(_g().munizioni["frecce"]) > 0,
				str(forziere.contenuto))
	_verifica("il forziere cura chi è ferito", vita_prima >= _g().vita_massima() or _g().vita > vita_prima,   # revisione 62 (08 C-18)
			"vita %d -> %d" % [vita_prima, _g().vita])
	await _scatta("forziere")
	if _interrotta(stanza_fase):
		return
	await _vai_a(Vector2(1500, Stanza.PAVIMENTO), 8.0)
	if _interrotta(stanza_fase):
		return


func _torre() -> void:
	# Ci si aggrappa allo zoccolo; le lastre fragili portano alla torre ovest (forziere) e crollano;
	# il montacarichi porta al salone.
	_nuova_fase("torre")
	var stanza_fase: Node = _principale.stanza
	await _vai_a(Vector2(2165, 384), 8.0)
	if _interrotta(stanza_fase):
		return
	_verifica("si aggrappa allo zoccolo della torre", _nav.superficie_di(_g().global_position) == "zoccolo",
			str(_g().global_position))
	var crolli := Rapporto.contatore("piattaforme_crollate")
	var forziere := _m("forziere_torre") as Forziere
	await _usa(forziere)
	if _interrotta(stanza_fase):
		return
	await _scatta("torre_ovest")
	if _interrotta(stanza_fase):
		return
	_verifica("sale per le lastre fragili fino alla torre ovest", _nav.superficie_di(_g().global_position) == "torre_ovest",
			str(_g().global_position))
	if Rapporto.contatore("piattaforme_crollate") == crolli and _nav.superficie_di(_g().global_position) == "torre_ovest":
		# Ci è arrivato con un salto lungo aggrappandosi al bordo, senza le lastre: ci si scende sopra apposta.
		await _vai_a(Vector2(2049, 184), 8.0)
		if _interrotta(stanza_fase):
			return
		await _fotogrammi(90)
		if _interrotta(stanza_fase):
			return
	_verifica("le lastre fragili crollano dopo che ci si è saliti", Rapporto.contatore("piattaforme_crollate") > crolli,
			str(_passaggi))
	_verifica("il forziere della torre si apre", forziere.aperto)
	if _in_partita and not _coperto("meccanismi", "crollo1"):
		# Controllo da capo (voce 4): la lastra più bassa non serviva mai (si salta dritti sulla seconda); ci si scende
		# sopra apposta, come chi gioca che prova dove mette i piedi.
		var lastra := _m("crollo1") as PiattaformaFragile
		if lastra != null and lastra.presente:
			await _vai_a(Vector2(lastra.global_position.x, lastra.global_position.y), 10.0)
			if _interrotta(stanza_fase):
				return
			await _fotogrammi(90)
			if _interrotta(stanza_fase):
				return
	await _fotogrammi(260)
	if _interrotta(stanza_fase):
		return
	var tutte := true
	for f: Node in get_tree().get_nodes_in_group("fragili"):
		tutte = tutte and (f as PiattaformaFragile).presente
	_verifica("le lastre crollate tornano al loro posto", tutte)
	var montacarichi := int(_passaggi.get("ascensore", 0))
	await _vai_a(Vector2(2420, 120), 10.0)
	if _interrotta(stanza_fase):
		return
	_verifica("arriva al salone (col montacarichi o per un'altra strada)", _nav.superficie_di(_g().global_position) == "salone",
			"%s, montacarichi %s, passaggi %s" % [str(_g().global_position), int(_passaggi.get("ascensore", 0)) > montacarichi, str(_passaggi)])
	await _scatta("salone")
	if _interrotta(stanza_fase):
		return


func _enigma_cassa() -> void:
	# La cassa sulla balconata va spinta giù, poi sulla piastra: la grata del tesoro resta alzata.
	_nuova_fase("enigma_cassa")
	var stanza_fase: Node = _principale.stanza
	var cassa := _m("cassa_enigma") as RigidBody2D
	var piastra := _m("piastra_tesoro") as Piastra
	var grata := _m("porta_tesoro") as Porta
	# Prima si sistema chi c'è nella sala.
	for giro in 8:
		var nella_sala := _nemici_vivi().filter(func(n: Nemico) -> bool:
			return n.global_position.x > 2208.0 and n.global_position.y > 300.0 and not _ignorato(n) and _affrontabile(n))
		if nella_sala.is_empty():
			break
		await _combatti_contro(nella_sala[0], 1800)
		if _interrotta(stanza_fase):
			return
		if _g().stato == Giocatore.Stato.MORTO:
			await _rinasci()
			if _interrotta(stanza_fase):
				return
	# Sulla balconata, si scavalca la cassa per mettersi dalla parte giusta e la si spinge giù.
	await _vai_a(Vector2(2510.0, 352.0), 6.0)
	if _interrotta(stanza_fase):
		return
	Input.action_press("destra")
	Input.action_press("su")
	for i in 240:
		await _fotogrammi(1)
		if _interrotta(stanza_fase):
			return
		var g := _g()
		if g.global_position.x > 2626.0 or (g.is_on_floor() and g.global_position.x > cassa.global_position.x + 26.0
				and absf(g.global_position.y - 352.0) < 3.0):
			break
	_rilascia_tutto()
	await _fotogrammi(10)
	if _interrotta(stanza_fase):
		return
	await _guarda(-1)
	if _interrotta(stanza_fase):
		return
	Input.action_press("sinistra")
	var x_balconata := cassa.global_position.x
	var liberata := false
	for i in 420:
		await _fotogrammi(1)
		if _interrotta(stanza_fase):
			return
		if cassa.global_position.y > 420.0 or _g().global_position.x < 2484.0:
			break
		if i % 60 == 59:
			if absf(cassa.global_position.x - x_balconata) < 2.0 and not liberata:
				# La cassa non va: qualcuno dall'altra parte la blocca (un nemico la trattiene). Prima lui.
				liberata = true
				for n: Nemico in _nemici_vivi():
					if n.global_position.distance_to(cassa.global_position) < 140.0:
						_rilascia_tutto()
						await _combatti_contro(n, 900)
						break
				if _interrotta(stanza_fase):
					return
				await _cammina_verso(cassa.global_position.x + 26.0, 3.0, 200, false)
				await _guarda(-1)
				Input.action_press("sinistra")
			x_balconata = cassa.global_position.x
	_rilascia_tutto()
	await _fotogrammi(60)
	if _interrotta(stanza_fase):
		return
	_verifica("spinge la cassa giù dalla balconata", cassa.global_position.y > 470.0, "%s, nemici vicini %s" % [
			str(cassa.global_position), str(_nemici_vivi().filter(func(n: Nemico) -> bool: return n.global_position.x > 2208.0)
			.map(func(n: Nemico) -> String: return "%s %s %s" % [n.tipo, str(n.global_position.round()), Nemico.Stato.keys()[n.stato]]))])
	await _scatta("cassa_giu")
	if _interrotta(stanza_fase):
		return
	# Si scende dall'altra parte e la si spinge sulla piastra, senza scavalcarla.
	if _nav.superficie_di(_g().global_position) == "balconata":
		Input.action_press("destra")
		for i in 120:
			await _fotogrammi(1)
			if _interrotta(stanza_fase):
				return
			if not _g().is_on_floor():
				break
		_rilascia_tutto()
		await _atterra()
		if _interrotta(stanza_fase):
			return
	for tentativo in 4:
		if piastra.da_cassa:
			break
		var lato := 1.0 if cassa.global_position.x > piastra.global_position.x else -1.0
		if lato > 0.0 and cassa.global_position.x > 2630.0 or tentativo >= 2:
			# Incastrata contro la grata (non c'è posto per spingerla): la si afferra e la si tira.
			var dalla := -lato
			await _cammina_verso(cassa.global_position.x + 26.0 * dalla, 3.0, 600, false)
			if _interrotta(stanza_fase):
				return
			await _guarda(int(lato))
			Input.action_press("afferra")
			await _fotogrammi(4)
			Input.action_press("sinistra" if lato > 0.0 else "destra")
			for i in 300:
				await _fotogrammi(1)
				if _interrotta(stanza_fase):
					return
				if piastra.da_cassa or _g().stato != Giocatore.Stato.PRESA:
					break
			_rilascia_tutto()
			Rapporto.conta("bot_cassa_tirata")
			await _fotogrammi(30)
			continue
		await _cammina_verso(cassa.global_position.x + 26.0 * lato, 3.0, 600, false)
		if _interrotta(stanza_fase):
			return
		await _guarda(-1)
		if _interrotta(stanza_fase):
			return
		Input.action_press("sinistra" if lato > 0.0 else "destra")
		var x_cassa := cassa.global_position.x
		for i in 360:
			await _fotogrammi(1)
			if _interrotta(stanza_fase):
				return
			if piastra.da_cassa or _g().stato != Giocatore.Stato.NORMALE:
				break
			if i % 60 == 59:
				if absf(cassa.global_position.x - x_cassa) < 3.0:
					break   # la cassa non si muove (incastrata o non la si sta spingendo): si riprova da capo
				x_cassa = cassa.global_position.x
		_rilascia_tutto()
		await _fotogrammi(30)
		if _interrotta(stanza_fase):
			return
	await _fotogrammi(60)
	if _interrotta(stanza_fase):
		return
	_verifica("la cassa sulla piastra tiene alzata la grata", piastra.da_cassa and grata.del_tutto_aperta(),
			"cassa %s, piastra %s" % [str(cassa.global_position), str(piastra.giu)])
	await _scatta("cassa_piastra")
	if _interrotta(stanza_fase):
		return
	var forziere := _m("forziere_tesoro") as Forziere
	await _usa(forziere)
	if _interrotta(stanza_fase):
		return
	_verifica("oltre la grata si apre il forziere del tesoro", forziere.aperto and _nav.superficie_di(_g().global_position) == "tesoro")


func _accendi_braciere(b: Node2D) -> void:
	var stanza_fase: Node = _principale.stanza
	# Ci si mette accanto e lo si colpisce; se qualcosa va storto (un nemico, un colpo a vuoto) si riprova.
	var enigma := b.get_parent() as EnigmaBracieri
	for tentativo in 3:
		var accesi := enigma.accesi.size()
		var sbagli := Rapporto.contatore("enigmi_sbagliati")
		var lato := -20.0 if _g().global_position.x < b.global_position.x else 20.0
		await _vai_a(b.global_position + Vector2(lato, 0.0), 5.0)
		if _interrotta(stanza_fase):
			return
		await _guarda(1 if b.global_position.x > _g().global_position.x else -1)
		if _interrotta(stanza_fase):
			return
		await _tocca("attacca")
		if _interrotta(stanza_fase):
			return
		await _fotogrammi(24)
		if _interrotta(stanza_fase):
			return
		if enigma.accesi.size() != accesi or Rapporto.contatore("enigmi_sbagliati") != sbagli or enigma.soluzione:
			return


func _enigma_bracieri() -> void:
	# Bracieri da accendere nell'ordine della tavoletta: prima apposta in un ordine sbagliato,
	# poi in quello giusto. Si alza il gradino verso la nicchia e il forziere d'oro dà un colore nuovo.
	_nuova_fase("enigma_bracieri")
	var stanza_fase: Node = _principale.stanza
	var enigma := _m("bracieri") as EnigmaBracieri
	var gradino := _m("gradino") as Porta
	await _vai_a(Vector2(2440, 120), 10.0)
	if _interrotta(stanza_fase):
		return
	for giro in 6:
		var nel_salone := _nemici_vivi().filter(func(n: Nemico) -> bool:
			return n.global_position.y < 200.0 and n.global_position.x > 2340.0 and not _ignorato(n) and _affrontabile(n))
		if nel_salone.is_empty():
			break
		await _combatti_contro(nel_salone[0], 1800)
		if _interrotta(stanza_fase):
			return
	# Combattendo se ne può accendere qualcuno per caso: l'errore voluto tiene conto di quelli già accesi.
	var sbagli := Rapporto.contatore("enigmi_sbagliati")
	var sbagliato := -1
	if not enigma.soluzione and not _in_partita:
		var atteso: int = enigma.ordine[enigma.accesi.size()]
		for i in enigma.bracieri.size():
			if i != atteso and not enigma.accesi.has(i):
				sbagliato = i
	if sbagliato >= 0:
		await _accendi_braciere(enigma.bracieri[sbagliato])
		if _interrotta(stanza_fase):
			return
		await _fotogrammi(70)
		if _interrotta(stanza_fase):
			return
		var spenti := enigma.bracieri.all(func(b: Node) -> bool: return not b.get("acceso"))
		_verifica("ordine sbagliato: i bracieri si spengono", spenti and Rapporto.contatore("enigmi_sbagliati") > sbagli)
	for i: int in enigma.ordine:
		if not enigma.accesi.has(i):
			await _accendi_braciere(enigma.bracieri[i])
			if _interrotta(stanza_fase):
				return
	await _scatta("bracieri")
	if _interrotta(stanza_fase):
		return
	await _fotogrammi(120)
	if _interrotta(stanza_fase):
		return
	_verifica("nell'ordine della tavoletta si alza il gradino segreto", enigma.soluzione and gradino.del_tutto_aperta(),
			"accesi %s, ordine %s" % [str(enigma.accesi), str(enigma.ordine)])
	var forziere := _m("forziere_oro") as Forziere
	var colori := Equipaggiamento.trovati.size()
	await _usa(forziere)
	if _interrotta(stanza_fase):
		return
	await _scatta("nicchia")
	if _interrotta(stanza_fase):
		return
	_verifica("dal gradino si sale alla nicchia segreta", _nav.superficie_di(_g().global_position) == "nicchia",
			str(_g().global_position))
	var colore: String = forziere.contenuto.get("colore", "")
	_verifica("il forziere d'oro dà un colore nuovo", forziere.aperto and colore != "" and Equipaggiamento.trovati.size() == colori + 1,
			str(forziere.contenuto))
	_verifica("il colore trovato si può indossare", Equipaggiamento.disponibile(colore))
	if colore != "":
		Equipaggiamento.colora("mantello", colore)
		await _fotogrammi(3)
		if _interrotta(stanza_fase):
			return
		_verifica("il mantello prende il colore trovato", Equipaggiamento.colori["mantello"] == colore)
		await _scatta("colore_nuovo")
		if _interrotta(stanza_fase):
			return
		Equipaggiamento.ripristina()


func _distanza_superficie(id: String, da: Vector2) -> float:
	var s: Dictionary = _nav.superfici[id]
	var x := clampf(da.x, float(s["x0"]), float(s["x1"]))
	return da.distance_to(Vector2(x, float(s["y"])))


func _meta_sicura(sup: Dictionary) -> Vector2:
	# Un punto a caso sulla superficie, ma non dentro una trappola.
	for prova in 8:
		var meta := Vector2(lerpf(float(sup["x0"]) + 14.0, float(sup["x1"]) - 14.0, _caso.randf()), float(sup["y"]))
		var libera := true
		for t: Node in get_tree().get_nodes_in_group("trappole"):
			var z: Rect2 = t.call("zona")
			if meta.x > z.position.x - 16.0 and meta.x < z.end.x + 16.0 and absf(meta.y - z.end.y) < 8.0:
				libera = false
		if libera:
			return meta
	return Vector2((float(sup["x0"]) + float(sup["x1"])) * 0.5, float(sup["y"]))


# Issue #27 (Vincenzo, 01/12/2026, "Prima misuro"): prima della partita il bot misura quanto costa ogni effetto pesante,
# con la stessa stanza appena rifatta e chi gioca fermo all'inizio. Sul Pixel la 0.1.121 giocava a circa 45 FPS invece
# di 60: questi numeri dicono quale effetto pesa. Un caso con una chiave che non esiste si salta.
const EFFETTI_DA_MISURARE := [
	["consigliato", {}],
	["con_sfondo_3d", {"grafica/sfondo_3d": 1}],   # dal 01/12/2026 sera di serie solo in ultra: qui si misura acceso
	["con_hdr", {"grafica/hdr": 1}],
	["senza_sfondo_3d", {"grafica/sfondo_3d": 0}],
	["senza_hdr", {"grafica/hdr": 0}],
	["senza_bagliore", {"grafica/bagliore": 0}],
	["senza_nebbia", {"grafica/nebbia": 0}],
	["meno_particelle", {"grafica/particelle": 0.4}],
	["senza_figure_dettagliate", {"grafica/figure": 0}],
]
const SECONDI_PER_EFFETTO := 5.0
var effetti_misurati := {}


func _misura_effetti() -> void:
	effetti_misurati = {}
	var attesi: Array = []
	var rimesse_male: Array = []
	for caso: Array in EFFETTI_DA_MISURARE:
		var nome: String = caso[0]
		var cambi: Dictionary = caso[1]
		if cambi.keys().any(func(k: String) -> bool: return not Impostazioni.PREDEFINITE.has(k)):
			continue
		attesi.append(nome)
		var prima := {}
		# Controllo da capo (rapporto del Pixel 0.1.126): le impostazioni si cambiano a velo già chiuso, altrimenti la
		# preparazione degli effetti nuovi (scatti di 60-80 ms) si vedeva prima che il velo coprisse lo schermo.
		await _principale.chiudi_velo()
		if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
			await _mai
		for k: String in cambi:
			prima[k] = Impostazioni.leggi(k)
			Impostazioni.scrivi(k, cambi[k])
		await _principale.ricomincia_con_velo("Misura: " + nome.replace("_", " "))   # lo sfondo 3D cambia solo con la stanza
		if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
			await _mai
		await get_tree().create_timer(1.0).timeout
		if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
			await _mai
		var misura := await _campiona_fotogrammi()
		effetti_misurati[nome] = {"fps": misura.fps, "peggiore_ms": misura.peggiore_ms, "fotogrammi": misura.fotogrammi,
				"secondi": snappedf(misura.secondi, 0.01),
				"qualita": String(Dispositivo.livello),
				"stato_termico": Dispositivo.stato_termico}
		await _principale.chiudi_velo()
		if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
			await _mai
		for k: String in prima:
			Impostazioni.scrivi(k, prima[k])
			if Impostazioni.leggi(k) != prima[k]:
				rimesse_male.append(k)   # revisione 62 (08 C-18)
	await _misura_molti_nemici()
	Rapporto.evento("effetti_misurati", effetti_misurati)
	# Revisione 62 (08 C-18): "fps > 0" era vero per forza. Ogni caso misurato davvero (tutta la finestra, abbastanza
	# fotogrammi per una media) e le impostazioni rimesse com'erano dopo ogni caso.
	var corte: Array = []
	for k: String in attesi:
		if not effetti_misurati.has(k) or float(effetti_misurati[k]["secondi"]) < SECONDI_PER_EFFETTO \
				or int(effetti_misurati[k]["fotogrammi"]) < 10:
			corte.append(k)
	_verifica("misura degli effetti: ogni caso ha i suoi FPS", not attesi.is_empty() and corte.is_empty() and rimesse_male.is_empty(),
			"misure corte o mancanti %s, impostazioni non rimesse %s" % [corte, rimesse_male])


const MOLTI_NEMICI := 14


func _misura_molti_nemici() -> void:
	# Controllo da capo (issue #16): FPS sul telefono con tanti nemici svegli insieme (quanti un'arena o un'ondata grossa
	# ne mettono in campo). Sono evocati (niente esperienza, bottino né memoria) e il bot per la misura non può morire.
	await _principale.ricomincia_con_velo("Misura: %d nemici svegli" % MOLTI_NEMICI)
	if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
		await _mai
	var invincibile_prima := Dispositivo.bot_invincibile
	Dispositivo.bot_invincibile = true
	var tipi := ["scheletro", "saltatore", "bestione", "mago", "arciere", "scheletro", "saltatore"]
	var g := _g()
	for i in MOLTI_NEMICI:
		var n := Nemico.new()
		n.tipo = tipi[i % tipi.size()]
		n.evocato = true
		n.position = Vector2(420.0 + i * 55.0, Stanza.PAVIMENTO)
		n.add_to_group("nemici")
		_principale.stanza.add_child(n)
		n.call("_cambia", Nemico.Stato.INSEGUE)
		n.set("_ultimo_visto", g.global_position)
		n.set("_ha_ricordo", true)
	await get_tree().create_timer(1.0).timeout
	if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
		await _mai
	var misura := await _campiona_fotogrammi()
	var svegli := get_tree().get_nodes_in_group("nemici").filter(func(n: Node) -> bool:
		return (n as Nemico).stato not in [Nemico.Stato.DORME, Nemico.Stato.RISVEGLIO, Nemico.Stato.MORTO]).size()   # anche di ronda
	effetti_misurati["molti_nemici"] = {"fps": misura.fps,
			"peggiore_ms": misura.peggiore_ms, "nemici_svegli": svegli, "qualita": String(Dispositivo.livello),
			"stato_termico": Dispositivo.stato_termico}
	Dispositivo.bot_invincibile = invincibile_prima
	_verifica("misura: FPS con %d nemici svegli insieme (issue #16)" % MOLTI_NEMICI, svegli >= MOLTI_NEMICI / 2
			and float(effetti_misurati["molti_nemici"]["fps"]) > 0.0, str(effetti_misurati["molti_nemici"]))
	await _principale.ricomincia_con_velo("Fine della misura")
	if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
		await _mai


func _campiona_fotogrammi() -> Dictionary:
	var inizio := Time.get_ticks_usec()
	var ultimo := inizio
	var fotogrammi := 0
	var peggiore := 0.0
	while ultimo - inizio < int(SECONDI_PER_EFFETTO * 1000000.0):
		await get_tree().process_frame
		if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
			await _mai
		var ora := Time.get_ticks_usec()
		peggiore = maxf(peggiore, (ora - ultimo) / 1000.0)
		ultimo = ora
		fotogrammi += 1
	var secondi := (ultimo - inizio) / 1000000.0
	return {"fps": snappedf(fotogrammi / secondi, 0.1), "peggiore_ms": snappedf(peggiore, 0.1),
			"fotogrammi": fotogrammi, "secondi": secondi}


func _prestazioni() -> void:
	# La stessa corsa con colpi per ogni qualità: dice quanto regge il telefono.
	for q in ["bassa", "media", "alta", "ultra"]:   # ultra (0.1.36): per i telefoni più potenti del Pixel
		Impostazioni.scrivi("grafica/qualita", q)
		await _vai_a(Vector2(560, Stanza.PAVIMENTO), 10.0)
		await _fotogrammi(20)
		_nuova_fase("prestazioni_" + q)
		await _corsa_prestazioni()
	_chiudi_fase()
	await _prova_limite_utente()
	Impostazioni.scrivi("grafica/qualita", "auto")
	await _fotogrammi(10)


func _corsa_prestazioni() -> void:
	for giro in 3:
		for verso in ["destra", "sinistra"]:
			Input.action_press(verso)
			for i in 5:
				await _tocca("attacca")
				await _fotogrammi(9)
			Input.action_release(verso)
			await _tocca("rotola")
			await _fotogrammi(20)
	_rilascia_tutto()


func _prova_limite_utente() -> void:
	# Se chi gioca ha scelto più di 60 FPS, il bot gioca anche con quel limite e controlla che li raggiunga.
	var limite := int((_stato_utente.get("impostazioni", {}) as Dictionary).get("grafica/limite_fps", 0))
	if limite <= 60:
		return
	Impostazioni.scrivi("grafica/limite_fps", limite)
	await get_tree().create_timer(3.5).timeout   # la richiesta della frequenza allo schermo dura 2,5 s
	if _fermato:   # revisione 62 (grave 11): fermato a metà misura, il bot non tocca più niente
		await _mai
	_nuova_fase("prestazioni_%dfps" % limite)
	await _corsa_prestazioni()
	var t: float = _fase["tempo"]
	var fps := float(_fase["fotogrammi"]) / t if t > 0.0 else 0.0
	_chiudi_fase()
	var hz := float(Dispositivo.info.get("hz", 60.0))
	# Sul computer di prova il limite non si applica: il controllo vale solo sul telefono.
	if Dispositivo.letture_android and hz > 61.0:
		_verifica("con limite %d il gioco supera i 60 FPS" % limite, fps > 66.0,
				"%.1f FPS, schermo %.0f Hz" % [fps, hz])
	Impostazioni.scrivi("grafica/limite_fps", 0)


# ------------------------------------------------------------------ fine

func _concludi(motivo: String) -> void:
	spettatore = false
	Dispositivo.bot_invincibile = false
	Effetti.applica_velocita()
	_rilascia_tutto()
	_bersaglio_ora = ""
	_ondate_permesse = true
	if is_instance_valid(_principale.stanza):
		_principale.stanza.ondate_attive = true
	_rimetti_salvataggio()   # bot fermato a metà della partita completa: torna il salvataggio di chi gioca
	_memoria_bot = Memoria.descrizione()
	_cresci()
	_tesori_bot = {"colori": Equipaggiamento.trovati.duplicate(), "frammenti": Equipaggiamento.frammenti.size()}
	if get_tree().paused and _principale.menu.aperto:
		_principale.menu.chiudi()
	# Impostazioni e aspetto tornano come li aveva chi gioca (dietro il velo: rapporti del Pixel 0.1.104).
	if not Dispositivo.in_prova and is_instance_valid(_principale.stanza):
		await _principale.chiudi_velo()
	if not _stato_utente.is_empty():
		_rimetti(_stato_utente)
	_lascia_la_stanza_a_chi_gioca()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SEGNO))
	Dispositivo.bot_attivo = false
	Effetti.applica_velocita()
	Rapporto.sezione("bot", _esito(motivo))
	Rapporto.evento("bot_fine", {"falliti": falliti, "controlli": controlli.size()})
	var testo := Rapporto.salva(motivo)
	var dati: Variant = JSON.parse_string(testo)
	_verifica("rapporto salvato e leggibile", typeof(dati) == TYPE_DICTIONARY and dati.has("bot") and dati.has("aspetto")
			and FileAccess.file_exists(Rapporto.ultimo_percorso), "%d caratteri" % testo.length())
	if typeof(dati) == TYPE_DICTIONARY:
		var persi := int(dati.get("errori_motore_schermo_perso", 0))
		_verifica("nessun errore del motore", int(dati["errori_motore"]) - persi == 0,
				"errori: %d (più %d di schermo tolto da Android, contati a parte)" % [int(dati["errori_motore"]) - persi, persi])
		for riga: String in dati["registro_motore"]:
			_dica("PROVA registro: ", riga)
	# Il rapporto definitivo contiene anche questi ultimi due controlli.
	Rapporto.sezione("bot", _esito(motivo))
	var rapporto_finale := Rapporto.salva(motivo)
	in_corso = false
	var android := Dispositivo.plugin
	if is_instance_valid(android) and android.has_method("chiudiGameLoop"):
		android.call("chiudiGameLoop", rapporto_finale, motivo == "bot" and falliti == 0)
	if _etichetta != null:
		_etichetta.text = "Bot finito: %d controlli, %d non riusciti. Rapporto salvato." % [controlli.size(), falliti]
	finito.emit(falliti)
	if chiudi_alla_fine and motivo == "bot":
		await get_tree().create_timer(3.0).timeout
		get_tree().quit()
	elif _etichetta != null:
		await get_tree().create_timer(4.0).timeout
		_etichetta.get_parent().queue_free()


func _esito(motivo: String) -> Dictionary:
	return {
		"motivo": motivo,
		"durata_s": snappedf((Time.get_ticks_msec() - _inizio_ms) / 1000.0, 0.1),
		"controlli_totali": controlli.size(),
		"falliti": falliti,
		"elenco_falliti": controlli.filter(func(c: Dictionary) -> bool: return not c["ok"]),
		"fasi": fasi,
		"controlli": controlli,
		"gruppi_di_mosse": Equipaggiamento.MOSSE.keys(),
		"azioni_provate": (_principale.menu.tasti_prova as Dictionary).keys(),
		"muoversi": _passaggi,
		"difese": _difese,
		"esperienza": _nav.riassunto() if _nav != null else {},
		"morti_impreviste": _morti_impreviste,
		"morti_vere": Rapporto.contatore("morti"),
		"memoria_nemici": _memoria_bot,
		"crescita": crescita(),
		"ordine_prove": ordine_prove(_caso.seed),
		"solo_fasi": solo_fasi,   # ["partita"] = giro "solo partita" (issue #13); vuoto = giro intero
		# Issue #22: da dove è partito il bot, per non confondere il suo rapporto con una partita di chi gioca.
		"origine": "prova" if Dispositivo.in_prova else String(_principale.get("_origine_bot")) if _principale != null else "",
		"solo_partita": solo_fasi == ["partita"],
		"spettatore": spettatore,
		"prove_ripetute": _prove_ripetute,
		"disturbate_dai_nemici": disturbate,
		"colpi_nuovi": {
			"giro": _colpi_nuovi_giro(),
			"difese_nuove": {"parata": _difese.get("parata", [0, 0, 0]), "deviazione": _difese.get("deviazione", [0, 0, 0])},
			"mosse_imparate": _mosse,
		},
		"galleria": {
			"attese_davanti_alle_trappole": _attese_trappole,
			"colpi_schivati_camminando": _difese_in_cammino,
			"piastre_saltate": _piastre_saltate,
			"forzieri_aperti": Rapporto.contatore("forzieri_aperti"),
			"enigmi_risolti": Rapporto.contatore("enigmi_risolti"),
			"enigmi_sbagliati": Rapporto.contatore("enigmi_sbagliati"),
			"trappole_subite": Rapporto.contatore("trappole_subite"),
			"lastre_crollate": Rapporto.contatore("piattaforme_crollate"),
			"tesori": _tesori_bot,
		},
		"partita_libera": _partita_finale,
		"armi_e_nemici_nuovi": {
			"tiri": Rapporto.contatore("tiri"),
			"tiri_a_segno": Rapporto.contatore("tiri_a_segno"),
			"tiri_a_vuoto": Rapporto.contatore("tiri_a_vuoto"),
			"tiri_per_arma": {"magia": Rapporto.contatore("tiri_magia"), "dardi": Rapporto.contatore("tiri_dardi"),
					"frecce": Rapporto.contatore("tiri_frecce")},
			"munizioni_raccolte": Rapporto.contatore("munizioni_raccolte"),
			"alle_spalle_del_bestione": _alle_spalle,
			"contro_mosse_nemici": _contro_mosse,
			"effetti_misurati": effetti_misurati,
			"parate_bestione": Rapporto.contatore("parate_bestione"),
			"cariche_bestione": Rapporto.contatore("cariche_bestione"),
			"picchiate_pipistrello": Rapporto.contatore("picchiate_pipistrello"),
			"balzi_saltatore": Rapporto.contatore("balzi_saltatore"),
			"dardi_nemici": Rapporto.contatore("dardi_nemici"),
			"tiri_schivati_dai_nemici": Rapporto.contatore("tiri_schivati_dai_nemici"),
			"ondate": _esito_ondate,
			"parate_nemici": Rapporto.contatore("parate_nemici"),
			"combo_nemici": Rapporto.contatore("combo_nemici"),
			"accerchiamenti": Rapporto.contatore("accerchiamenti"),
			"richiami": Rapporto.contatore("richiami"),
			"letture_arma": Rapporto.contatore("letture_arma"),
			"guardie_rotte": Rapporto.contatore("guardie_rotte"),
			"tiri_carichi": Rapporto.contatore("tiri_carichi"),
			"esplosioni": Rapporto.contatore("esplosioni"),
			"veterani": Memoria.descrizione()["veterani"],
			"uccisi": {"arciere": Rapporto.contatore("uccisi_arciere"), "pipistrello": Rapporto.contatore("uccisi_pipistrello"),
					"saltatore": Rapporto.contatore("uccisi_saltatore"), "bestione": Rapporto.contatore("uccisi_bestione")},
		},
	}


# ------------------------------------------------------------------ il bot gioca come un giocatore (62e, issue #36)

const VOGLIA_INTERAZIONE := {"npc": 40.0, "ospite": 36.0, "viandante": 36.0, "ricordo": 38.0, "segreto_lapide": 34.0,
		"segreto_frammento": 48.0, "segreto_porta": 30.0, "scorciatoia": 30.0, "veggente": 28.0, "resto": 44.0,
		"riposo": 16.0, "altare": 16.0, "leva": 30.0, "postazione_banco": 32.0, "postazione_leggio": 30.0,
		"postazione_focolare": 24.0, "postazione_tavolo": 22.0}
const NON_DA_USARE := ["forziere", "uscita", "soglia", "postazione_portale"]   # forzieri e uscite hanno obiettivi loro; la soglia chiude il sogno
const SEGRETI := ["segreto_lapide", "segreto_frammento", "segreto_porta", "scorciatoia"]

var _usati := {}               # id dell'interagibile -> true (in questa partita)
var _interazioni := {}         # tipo -> volte
var _luoghi := {}              # posto -> {"presenti": {tipo: n}, "usati": {tipo: n}}
var _livelli_superati := 0
var _rifugio_raggiunto := false
var _portale_usato := false
var _segreti_cercati := 0
var _dopo_completato := -1.0   # secondi passati dal sogno completato, quando è ora di proseguire (-1 = non ancora)
var _arrivo_qui := 0           # fotogramma d'arrivo nel posto di adesso (livello, rifugio, stanza di prova)


func _tipo_interagibile(n: Node) -> String:
	if n is Forziere: return "forziere"
	if n is Leva: return "leva"
	if n is Npc: return "npc"
	if n is Ospite: return "ospite"
	if n is Viandante: return "viandante"
	if n is Ricordo: return "ricordo"
	if n is Riposo: return "riposo"
	if n is Altare: return "altare"
	if n is Veggente: return "veggente"
	if n is Scorciatoia: return "scorciatoia"
	if n is RestoEssenza: return "resto"
	if n is Uscita: return "uscita"
	if n is Soglia: return "soglia"
	if n is Segreto: return "segreto_" + String(n.get("tipo"))
	if n is Postazione: return "postazione_" + (String(n.get("tipo")) if (n as Postazione).id_riparazione() == "" else "ripara")
	return n.get_class().to_lower()


func _luogo_attuale() -> String:
	if _principale.in_rifugio:
		return "rifugio"
	var nome := String(Percorso.livello(_principale.mondo_attuale, _principale.livello_attuale).get("nome", "?"))
	if bool(_principale.get("in_area_segreta")):
		nome = "area segreta"
	return "sogno %d · %s" % [_principale.sogno, nome]


func _censisci_luogo() -> void:
	# Cosa c'è di interagibile qui, una volta per posto: il resoconto dice poi cosa è rimasto mai toccato.
	var luogo := _luogo_attuale()
	if _luoghi.has(luogo):
		return
	var presenti := {}
	for n: Node in get_tree().get_nodes_in_group("interagibili"):
		if (n as CanvasItem).visible:   # (nei livelli le stanze lontane sono nascoste: le loro cose contano lo stesso)
			var tipo := _tipo_interagibile(n)
			presenti[tipo] = int(presenti.get(tipo, 0)) + 1
	_luoghi[luogo] = {"presenti": presenti, "usati": {}}


func _segna_uso(tipo: String, luogo: String = "") -> void:
	_interazioni[tipo] = int(_interazioni.get(tipo, 0)) + 1
	_censisci_luogo()
	if luogo == "" or not _luoghi.has(luogo):
		luogo = _luogo_attuale()
	var usati: Dictionary = (_luoghi[luogo] as Dictionary)["usati"]
	usati[tipo] = int(usati.get(tipo, 0)) + 1


func _resoconto_luoghi() -> Dictionary:
	var r := {}
	for luogo: String in _luoghi:
		var l: Dictionary = _luoghi[luogo]
		var mai: Array = (l["presenti"] as Dictionary).keys().filter(func(t: String) -> bool:
			return not (l["usati"] as Dictionary).has(t) and t not in ["soglia"])
		r[luogo] = {"presenti": l["presenti"], "usati": l["usati"], "mai_toccati": mai}
	return r


func _stanza_nuova_in_partita() -> void:
	# Livello nuovo, rifugio o sogno nuovo: un navigatore per le superfici di qui, e il censimento di cosa c'è.
	_nav = Navigatore.new(_principale.stanza.superfici_qui(), _principale.stanza.passaggi_qui())
	_nav.condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
	_arrivo_qui = Engine.get_physics_frames()
	_censisci_luogo()   # (_visitate resta: gli id delle superfici sono diversi per ogni stanza e uguali fra un sogno e l'altro)
	Rapporto.evento("bot_luogo", {"luogo": _luogo_attuale(), "livelli_superati": _livelli_superati})


func _candidati_da_giocatore(candidati: Array, minaccia: Nemico, calma: float, cura: float, niente_da_vedere: bool) -> void:
	var g := _g()
	var stanza: Stanza = _principale.stanza
	var mecc: Dictionary = stanza.meccanismi
	# Persone, scritte, altari, postazioni, segreti: il più vicino non ancora usato che si può raggiungere.
	var scelto: Node2D = null
	var meglio := INF
	for n: Node in get_tree().get_nodes_in_group("interagibili"):
		var nodo := n as Node2D
		if nodo == null or not nodo.visible or _usati.has(nodo.get_instance_id()) or mecc.values().has(nodo):
			continue   # (leve e forzieri della stanza di prova li usano gli enigmi)
		var tipo := _tipo_interagibile(nodo)
		if tipo in NON_DA_USARE or not bool(nodo.call("puo_interagire")) \
				or int(_tentativi_scoperta.get("usa:%d" % nodo.get_instance_id(), 0)) >= 2:
			continue
		var sup := _nav.superficie_per(nodo.global_position)
		if sup == "" or not _raggiungibile(sup):
			continue
		var d := nodo.global_position.distance_to(g.global_position)
		if d < meglio:
			meglio = d
			scelto = nodo
	var niente_da_usare := scelto == null
	if scelto != null and minaccia == null:
		var tipo := _tipo_interagibile(scelto)
		var punti := float(VOGLIA_INTERAZIONE.get(tipo, 24.0)) * float(_umore["curiosita"]) * calma
		if tipo == "riposo":
			punti += cura
		candidati.append({"nome": "interagisci", "punti": punti, "cosa": scelto})
	# L'uscita del livello (o il portale nel rifugio): poca voglia finché c'è altro, tanta quando non resta niente.
	var tutto_fatto := niente_da_usare and niente_da_vedere
	var portale: Node2D = null
	if _principale.in_rifugio:
		for p: Node in get_tree().get_nodes_in_group("postazioni"):
			if String(p.get("tipo")) == "portale":
				portale = p as Node2D
	var uscita := stanza.uscita as Node2D
	var aperta := portale != null or (is_instance_valid(uscita) and uscita.is_visible_in_tree() and bool(uscita.call("puo_interagire")))
	if aperta and minaccia == null:
		# Nei livelli e nel rifugio prima si usa e si esplora; più si resta in un posto, più viene voglia di andare avanti.
		var qui_da := (Engine.get_physics_frames() - _arrivo_qui) / 60.0
		var punti_uscita := 8.0 + (90.0 if tutto_fatto else 0.0) + clampf((qui_da - 90.0) / 3.0, 0.0, 120.0)
		if stanza.livello.is_empty() and not _principale.in_rifugio:
			# Stanza di prova: prima il sogno, poi ciò che resta da usare, poi via (al più tardi dopo DOPO_IL_SOGNO).
			punti_uscita = 140.0 if _dopo_completato > DOPO_IL_SOGNO or (_dopo_completato >= 0.0 and niente_da_usare) else 8.0
		else:
			punti_uscita *= float(_umore["coraggio"])
		candidati.append({"nome": "prosegui", "punti": punti_uscita})
	# Il rifugio: dopo almeno un livello, da un altare del riposo ("Torna al rifugio"), una volta per partita.
	if not _principale.in_rifugio and not _rifugio_raggiunto and _livelli_superati >= 1 and minaccia == null:
		var altare: Node2D = null
		for r: Node in get_tree().get_nodes_in_group("riposi"):
			var sup := _nav.superficie_per((r as Node2D).global_position)
			if (r as Node2D).is_visible_in_tree() and sup != "" and _raggiungibile(sup):
				altare = r as Node2D
		if altare != null and int(_tentativi_scoperta.get("rifugio", 0)) < 3:
			var qui_da_r := (Engine.get_physics_frames() - _arrivo_qui) / 60.0
			candidati.append({"nome": "rifugio", "punti": (14.0 + 12.0 * float(_livelli_superati - 1) + (90.0 if tutto_fatto else 0.0)
					+ clampf((qui_da_r - 90.0) / 3.0, 0.0, 120.0)) * float(_umore["prudenza"]), "altare": altare})


func _aspetta_dialogo(massimo: int = 900) -> void:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	for i in massimo:
		if d == null or not d.in_corso():
			return
		await _fotogrammi(1)


func _scelta_dal_banco(g: Giocatore) -> int:
	# Compra quando ha senso: la fiasca se ne manca una, poi una pozione, poi i materiali; altrimenti "Niente".
	var merce: Array = Postazione.MERCE
	var ordine := ["fiasca", "pozione", "materiali"]
	for cosa: String in ordine:
		for i in merce.size():
			var m: Array = merce[i]
			if String(m[2]) != cosa or Postazione.scorta(cosa) <= 0 or g.monete < int(m[1]):
				continue
			if cosa == "fiasca" and g.fiasche >= g.fiasche_massime():
				continue
			return i
	return merce.size()   # "Niente"


func _interagisci(nodo: Node2D) -> bool:
	if not is_instance_valid(nodo):
		return false
	var id := nodo.get_instance_id()
	var tipo := _tipo_interagibile(nodo)
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if tipo == "postazione_banco" and d != null:
		d.prossime_scelte = [_scelta_dal_banco(_g())]
		Rapporto.conta("bot_compere_pensate")
	elif tipo == "postazione_ripara" and d != null:
		var rip := (nodo as Postazione).id_riparazione()   # ripara se ha i materiali (l'ultima opzione è "Non ora")
		if Rifugio.riparabile(rip) and Crescita.materiali >= Rifugio.costo(rip):
			d.prossime_scelte = [0]
	var riuscito: bool = await _usa(nodo)
	await _aspetta_dialogo()
	if d != null:
		d.prossime_scelte = []
	if riuscito:
		_usati[id] = true
		if tipo in SEGRETI:
			_segreti_cercati += 1
		Rapporto.evento("bot_usa", {"tipo": tipo, "luogo": _luogo_attuale()})
	else:
		var chiave := "usa:%d" % id
		_tentativi_scoperta[chiave] = int(_tentativi_scoperta.get(chiave, 0)) + 1
	return riuscito


func _prosegui() -> bool:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if _principale.in_rifugio:
		var portale: Node2D = null
		for p: Node in get_tree().get_nodes_in_group("postazioni"):
			if String(p.get("tipo")) == "portale":
				portale = p as Node2D
		if portale == null:
			return false
		var partenze := Rapporto.contatore("partenze_dal_rifugio")
		if d != null:
			d.prossime_scelte = [0]   # il primo mondo della mappa dei sogni; la veglia prende l'ultima opzione ("Parti subito")
		await _usa(portale)
		for i in 600:
			if not _principale.in_rifugio and not bool(_principale.get("_in_transizione")):
				break
			await _fotogrammi(1)
		if d != null:
			d.prossime_scelte = []
		_portale_usato = Rapporto.contatore("partenze_dal_rifugio") > partenze
		return _portale_usato
	var uscita := _principale.stanza.uscita as Node2D
	if not is_instance_valid(uscita):
		return false
	var passati := Rapporto.contatore("livelli_passati")
	var ritorni := Rapporto.contatore("ritorni_al_rifugio")
	await _usa(uscita)
	for i in 600:
		if (Rapporto.contatore("livelli_passati") > passati or Rapporto.contatore("ritorni_al_rifugio") > ritorni) \
				and not bool(_principale.get("_in_transizione")):
			break
		await _fotogrammi(1)
	if Rapporto.contatore("ritorni_al_rifugio") > ritorni:
		_rifugio_raggiunto = true   # l'uscita di una spedizione porta a casa
		return true
	if Rapporto.contatore("livelli_passati") > passati:
		_livelli_superati += 1
		return true
	return false


func _al_rifugio(altare: Node2D) -> bool:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if d == null or not is_instance_valid(altare):
		return false
	var ritorni := Rapporto.contatore("ritorni_al_rifugio")
	d.prossime_scelte = [0]   # "Torna al rifugio" (l'ultima, "Riposa qui", è quella di sempre)
	await _usa(altare)
	for i in 600:
		if _principale.in_rifugio and not bool(_principale.get("_in_transizione")):
			break
		await _fotogrammi(1)
	d.prossime_scelte = []
	_rifugio_raggiunto = _rifugio_raggiunto or (_principale.in_rifugio and Rapporto.contatore("ritorni_al_rifugio") > ritorni)
	if not _rifugio_raggiunto:
		_tentativi_scoperta["rifugio"] = int(_tentativi_scoperta.get("rifugio", 0)) + 1
	return _rifugio_raggiunto
