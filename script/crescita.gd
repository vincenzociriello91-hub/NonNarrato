class_name Crescita
# Riga 28 (fase 7.1): essenza, livelli e statistiche di chi gioca. Livelli e statistiche restano dopo la morte (file a
# parte, mai azzerato); l'essenza non ancora diventata livello si perde morendo e resta dove si è morti (RestoEssenza):
# ritrovata si riprende tutta, oppure si libera il fantasma del Non Narrato, da chiamare quando serve (Fantasma).

const PERCORSO := "user://crescita.cfg"
const STATISTICHE := ["vita", "forza", "agilita", "resistenza", "mente"]
const NOMI := {"vita": "Vita", "forza": "Forza", "agilita": "Agilità", "resistenza": "Resistenza", "mente": "Mente"}
const SPIEGA := {"vita": "un cuore in più ogni due punti", "forza": "colpi più forti", "agilita": "più veloce",
	"resistenza": "meno stamina per arrampicarsi e ancorarsi", "mente": "la magia costa meno"}
const MORTI_RICORDATE := 6
# Riga 29: albero delle abilità. Quattro rami, tre abilità ciascuno in fila (si sblocca la successiva dopo la precedente);
# ogni abilità costa un punto (gli stessi dei livelli: statistiche o abilità, a scelta). I rami si mescolano.
const ALBERO := {
	"guerriero": [["portata", "Colpi più lunghi", "+20% di portata da vicino"], ["furia", "Furia", "dopo un nemico battuto il colpo seguente fa +1"],
		["spaccascudi", "Spaccascudi", "anche il colpo caricato a metà rompe le parate"]],
	"cacciatore": [["faretra", "Faretra capiente", "+3 dardi e frecce"], ["mira_ferma", "Mira ferma", "l'arco si carica il 30% prima"],
		["tiro_doppio", "Tiro doppio", "a carica piena partono due frecce"]],
	"mistico": [["riserva", "Riserva", "la magia torna il 30% più in fretta"], ["esplosione", "Esplosione larga", "la magia caricata esplode il 40% più larga"],
		["sfera_veloce", "Sfera veloce", "la magia vola il 30% più veloce"]],
	"acrobata": [["rotolata_lunga", "Rotolata lunga", "si rotola più lontano"], ["scatto_rapido", "Scatto rapido", "la schivata torna pronta prima"],
		["contrattacco", "Contrattacco", "dopo aver evitato un colpo, il seguente fa +1"]],
}
const EVOLUZIONE := [120, 400]       # attacchi con una famiglia d'arma: colpo finale, poi carica più rapida
const EVOLUZIONE_MAGIA := [60, 200]  # riga 30b: magie lanciate: costano meno, poi esplodono più larghe
const COSTO_MIGLIORIA := [5, 10, 20] # riga 30b: materiali per migliorare un'arma (tre livelli, +10% di danno ciascuno)
const MATERIALI_BOSS := {"mid": 5, "boss": 10, "segreto": 15}
const NOMI_EVOLUZIONE := ["colpo finale nella combinazione", "colpo caricato più rapido"]
# Riga 30: ciò che si ha all'inizio (il resto si trova nel sogno e poi resta sbloccato, come i progetti di Dead Cells).
const BASE_SBLOCCATI := ["cappuccio_viandante", "volto_ladro", "volto_cavaliere", "volto_barbaro", "volto_mago", "nessun_copricapo",
	"giubba_viandante", "maniche_viandante", "brache_viandante", "nessun_mantello", "mantello_viandante", "spada_viandante",
	"mani_nude", "mano_vuota", "bacchetta", "balestra", "arco"]   # riga 51: si tira solo con queste in mano
# Reliquie: una alla volta per sogno (la dà il forziere d'oro), cambiano le regole finché non si muore.
const RELIQUIE := {
	"dente_lupo": ["Dente di lupo", "+1 ai colpi su chi non è ancora ferito"],
	"piuma_corvo": ["Piuma di corvo", "si salta un po' più in alto"],
	"cuore_cenere": ["Cuore di cenere", "ogni otto nemici battuti torna un cuore"],
	"occhio_chiuso": ["Occhio chiuso", "i nemici ti vedono meno da lontano"],
	"moneta_sogno": ["Moneta del sogno", "metà essenza in più"],
	"sale_lume": ["Sale del lume", "le pozioni durano la metà in più"],
	"giuramento": ["Giuramento", "la prima morte del sogno non arriva (riga 31)"],
}

static var livello := 1
static var punti := 0                 # punti da assegnare
static var stat := {"vita": 0, "forza": 0, "agilita": 0, "resistenza": 0, "mente": 0}
static var essenza := 0               # verso il prossimo livello: si perde morendo
static var resto := {}                # l'essenza persa: {"x", "y", "quante", "sogno"} ({} = nessuna)
static var fantasma := 0              # forza del fantasma del Non Narrato tenuto da parte (0 = nessuno)
static var morti_passate: Array = []  # dove si è morti nelle partite passate (per i fantasmi pallidi)
static var abilita: Array = []        # riga 29: abilità sbloccate
static var materiali := 0            # riga 30b: ossa e ceneri dei nemici forti (restano)
static var migliorie := {}           # riga 30b: famiglia d'arma -> livello di miglioria (0-3)
static var riparate: Array = []      # riga 46a: stanze del rifugio riparate (per sempre)
static var zaino := 0                # riga 46a: materiali raccolti in questo sogno, non ancora al sicuro
static var veglia := ""              # riga 46a: la preparazione scelta al portale (vale un sogno)
static var ospiti := {}              # riga 46b: le leggende del rifugio (Ospiti: stato, umore, bisogno)
static var momento_cupo := false     # riga 46d: qualcosa di grave da mostrare a carboncino (non si salva)
static var crudelta := 0             # riga 46c: le scelte crudeli (non si mostrano: si vedono le conseguenze)
static var misericordia := 0         # riga 46c: chi si è lasciato andare, chi si è aiutato
static var dono_in_arrivo := 0       # riga 46c: materiali che i viandanti aiutati lasciano al rifugio
static var ricordi: Array = []        # riga 46d: i ricordi trovati nel sogno (si rileggono al leggio)
static var notti := 0                 # riga 47a: notti passate al rifugio (come i giorni di This War of Mine)
static var luoghi := {}               # riga 47b: le spedizioni fatte ({id: {"visite": n}})
static var pagina_segreta := ""       # riga 38: la pagina del diario che lascia il Custode del Nome
static var in_tasca: Array = []         # riga 30: oggetti trovati ma non ancora portati a un altare (si perdono morendo)
const OGGETTI_UNICI := ["lama_del_nome"]   # riga 38: non escono dai forzieri, solo dal loro boss
static var usi_armi := {}             # riga 29: attacchi per famiglia d'arma (le armi si evolvono con l'uso)
static var sbloccati: Array = []      # riga 30: armi, armature ed elmi trovati (restano per sempre)
static var reliquia := ""             # riga 30: la reliquia di questo sogno
static var patti_sogno := 0           # riga 30: patti accettati in questo sogno (un cuore in meno, +1 da vicino ciascuno)
static var sigilli: Array = []        # riga 33: frammenti di sigillo trovati (per sempre)
static var ultimo_sogno := 0            # revisione 62 (scelta 3): il numero del sogno è di ogni posto di salvataggio
static var introduzione_vista := false   # revisione 62 (scelta 3): un posto mai giocato comincia con l'introduzione
static var sigilli_ciclo: Array = []  # revisione 62 (scelta 4): i sigilli presi in questo ciclo (la soglia si riapre solo con questi)
static var mappa: Array = []          # riga 33: celle della stanza di prova già viste ("cx,cy", da 96 px)
const CELLA_MAPPA := 96.0
static var scorciatoie: Array = []    # riga 41: scorciatoie aperte (restano per sempre)
static var finali: Array = []         # riga 40: i finali visti
static var ciclo := 0                 # riga 40: quante volte il gioco è finito (ogni ciclo i nemici sono più duri)
static var diario: Array = []         # riga 34: il diario del Non Narrato, si scrive da solo (ultime DIARIO_MASSIMO pagine)
const DIARIO_MASSIMO := 40
static var percorso := PERCORSO       # le prove ne usano uno a parte
static var _caricata := false


static func costo_livello() -> int:
	return 10 + 6 * (livello - 1)


static func essenza_di(tipo: String, nemesi: bool) -> int:
	# Quanta essenza lascia un nemico: di più i forti e le nemesi (i boss avranno la loro).
	if nemesi:
		return 8
	if tipo in ["bestione", "gigante", "mago", "arpia", "mimic"]:
		return 3
	if tipo in ["pipistrello", "medusa"]:
		return 1
	return 2


static func carica() -> void:
	if _caricata:
		return
	_caricata = true
	if percorso == PERCORSO:
		percorso = Salvataggio.nel_posto("crescita.cfg")   # riga 45b: il posto scelto (posto 1 = il file di sempre)
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, percorso) != OK:
		return
	ripristina_stato(cfg.get_value("crescita", "stato", {}), false)


static func salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("crescita", "stato", stato())
	Salvataggio.scrivi_cfg(cfg, percorso)


static func stato() -> Dictionary:
	carica()
	return {"livello": livello, "punti": punti, "stat": stat.duplicate(), "essenza": essenza, "resto": resto.duplicate(),
			"fantasma": fantasma, "morti_passate": morti_passate.duplicate(true), "abilita": abilita.duplicate(),
			"usi_armi": usi_armi.duplicate(), "sbloccati": sbloccati.duplicate(), "reliquia": reliquia, "patti_sogno": patti_sogno,
			"sigilli": sigilli.duplicate(), "sigilli_ciclo": sigilli_ciclo.duplicate(), "mappa": mappa.duplicate(), "diario": diario.duplicate(), "finali": finali.duplicate(),
			"ciclo": ciclo, "scorciatoie": scorciatoie.duplicate(), "materiali": materiali, "migliorie": migliorie.duplicate(),
			"riparate": riparate.duplicate(), "zaino": zaino, "veglia": veglia, "ospiti": ospiti.duplicate(true),
			"crudelta": crudelta, "misericordia": misericordia, "dono_in_arrivo": dono_in_arrivo, "ricordi": ricordi.duplicate(), "notti": notti, "luoghi": luoghi.duplicate(true), "pagina_segreta": pagina_segreta, "in_tasca": in_tasca.duplicate(),
			"ultimo_sogno": ultimo_sogno, "introduzione_vista": introduzione_vista}


static func ripristina_stato(s: Dictionary, salva_dopo: bool = true) -> void:
	_caricata = true
	livello = int(s.get("livello", 1))
	punti = int(s.get("punti", 0))
	stat = {"vita": 0, "forza": 0, "agilita": 0, "resistenza": 0, "mente": 0}
	for k: String in (s.get("stat", {}) as Dictionary):
		if stat.has(k):
			stat[k] = int(s["stat"][k])
	essenza = int(s.get("essenza", 0))
	resto = (s.get("resto", {}) as Dictionary).duplicate()
	fantasma = int(s.get("fantasma", 0))
	morti_passate = (s.get("morti_passate", []) as Array).duplicate(true)
	abilita = (s.get("abilita", []) as Array).duplicate()
	usi_armi = (s.get("usi_armi", {}) as Dictionary).duplicate()
	sbloccati = (s.get("sbloccati", []) as Array).duplicate()
	reliquia = String(s.get("reliquia", ""))
	patti_sogno = int(s.get("patti_sogno", 0))
	sigilli = (s.get("sigilli", []) as Array).duplicate()
	sigilli_ciclo = (s.get("sigilli_ciclo", sigilli) as Array).duplicate()   # salvataggi di prima: quelli presi finora
	mappa = (s.get("mappa", []) as Array).duplicate()
	diario = (s.get("diario", []) as Array).duplicate()
	finali = (s.get("finali", []) as Array).duplicate()
	ciclo = int(s.get("ciclo", 0))
	scorciatoie = (s.get("scorciatoie", []) as Array).duplicate()
	materiali = int(s.get("materiali", 0))
	migliorie = (s.get("migliorie", {}) as Dictionary).duplicate()
	riparate = (s.get("riparate", []) as Array).duplicate()
	zaino = int(s.get("zaino", 0))
	veglia = String(s.get("veglia", ""))
	ospiti = (s.get("ospiti", {}) as Dictionary).duplicate(true)
	crudelta = int(s.get("crudelta", 0))
	misericordia = int(s.get("misericordia", 0))
	dono_in_arrivo = int(s.get("dono_in_arrivo", 0))
	ricordi = (s.get("ricordi", []) as Array).duplicate()
	notti = int(s.get("notti", 0))
	luoghi = (s.get("luoghi", {}) as Dictionary).duplicate(true)
	pagina_segreta = String(s.get("pagina_segreta", ""))
	in_tasca = (s.get("in_tasca", []) as Array).duplicate()
	# Salvataggi di prima della scelta 3: un posto già giocato ha visto l'introduzione e contava i sogni della memoria.
	introduzione_vista = bool(s.get("introduzione_vista", not s.is_empty()))
	ultimo_sogno = int(s.get("ultimo_sogno", Memoria.sogni if not s.is_empty() else 0))
	if salva_dopo:
		salva()   # senza, ciò che bot e prove hanno scritto nel file (un resto finto) restava fino al salvataggio dopo


static func raccogli_essenza(n: int) -> int:
	# Restituisce quanti livelli si sono guadagnati.
	carica()
	essenza += n
	var nuovi := 0
	while essenza >= costo_livello():
		essenza -= costo_livello()
		livello += 1
		punti += 1
		nuovi += 1
	salva()
	return nuovi


static func assegna(chiave: String) -> bool:
	carica()
	if punti <= 0 or not stat.has(chiave):
		return false
	punti -= 1
	stat[chiave] = int(stat[chiave]) + 1
	salva()
	return true


static func morte(dove: Vector2, sogno: int, nella_stanza_di_prova: bool, luogo: Dictionary = {}) -> void:
	# L'essenza non spesa resta lì (una sola alla volta, come nei Souls: la vecchia si perde); il punto si ricorda.
	# Controllo da capo (02/12/2026): anche nei livelli. Le stanze si rimescolano a ogni sogno, quindi il punto si ricorda
	# come livello + stanza + posizione dentro la stanza (`luogo`: {"livello", "stanza", "locale"}); la stanza di prova
	# (fissa) usa le coordinate del mondo come prima.
	carica()
	if nella_stanza_di_prova or not luogo.is_empty():
		var voce: Array = [dove.x, dove.y]
		var r := {"x": dove.x, "y": dove.y, "quante": essenza, "sogno": sogno}
		if not nella_stanza_di_prova:
			var loc: Vector2 = luogo["locale"]
			voce.append_array([String(luogo["livello"]), String(luogo["stanza"]), loc.x, loc.y])
			r.merge({"livello": String(luogo["livello"]), "stanza": String(luogo["stanza"]), "lx": loc.x, "ly": loc.y})
		morti_passate.append(voce)
		while morti_passate.size() > MORTI_RICORDATE:
			morti_passate.pop_front()
		resto = r if essenza > 0 else {}
	essenza = 0
	salva()


static func riprendi_resto() -> int:
	var q := int(resto.get("quante", 0))
	resto = {}
	raccogli_essenza(q)
	return q


static func libera_fantasma() -> int:
	var q := int(resto.get("quante", 0))
	resto = {}
	fantasma = maxi(fantasma, q)
	salva()
	return q


static func chiama_fantasma() -> int:
	var q := fantasma
	fantasma = 0
	salva()
	return q


# Effetti delle statistiche (piccoli: la crescita è lenta).
static func bonus_vita() -> int:
	carica()
	return int(stat["vita"]) / 2 - patti_sogno   # riga 30: ogni patto toglie un cuore


static func moltiplicatore_danno() -> float:
	carica()
	return (1.0 + 0.1 * int(stat["forza"])) * Rifugio.moltiplicatore_danno()


static func moltiplicatore_velocita() -> float:
	carica()
	return 1.0 + 0.03 * int(stat["agilita"])


static func risparmio_stamina() -> float:
	carica()
	return clampf(1.0 - 0.05 * int(stat["resistenza"]), 0.5, 1.0)


static func risparmio_magia() -> float:
	carica()
	return clampf(1.0 - 0.05 * int(stat["mente"]), 0.5, 1.0)


# ------------------------------------------------------------------ abilità e armi (riga 29)

static func ha(id: String) -> bool:
	carica()
	return abilita.has(id)


static func prossima(ramo: String) -> Array:
	# La prossima abilità del ramo ([id, nome, effetto]) o [] se il ramo è completo.
	carica()
	for voce: Array in ALBERO[ramo]:
		if not abilita.has(voce[0]):
			return voce
	return []


static func sblocca(id: String) -> bool:
	carica()
	if punti <= 0 or abilita.has(id):
		return false
	for ramo: String in ALBERO:
		var p := prossima(ramo)
		if not p.is_empty() and p[0] == id:
			punti -= 1
			abilita.append(id)
			salva()
			return true
	return false   # non è la prossima del suo ramo


static func evoluzione(famiglia: String) -> int:
	carica()
	var n := int(usi_armi.get(famiglia, 0))
	var l := 0
	for s: int in (EVOLUZIONE_MAGIA if famiglia == "magia" else EVOLUZIONE):
		if n >= s:
			l += 1
	return l


static func registra_uso(famiglia: String, anche_in_prova: bool = false) -> int:
	# Un attacco con quella famiglia; se l'arma si evolve restituisce il livello nuovo (0 altrimenti). Salva ogni tanto.
	# Le armi sono di chi gioca: col bot e nelle prove non si evolvono (cambierebbero le combinazioni a metà prova).
	if (Dispositivo.bot_attivo or Dispositivo.in_prova) and not anche_in_prova:
		return 0
	carica()
	var prima := evoluzione(famiglia)
	usi_armi[famiglia] = int(usi_armi.get(famiglia, 0)) + 1
	var dopo := evoluzione(famiglia)
	if dopo > prima or int(usi_armi[famiglia]) % 20 == 0:
		salva()
	return dopo if dopo > prima else 0


# ------------------------------------------------------------------ oggetti, reliquie, patti (riga 30)

static func sbloccato(id: String) -> bool:
	carica()
	return BASE_SBLOCCATI.has(id) or sbloccati.has(id)


static func trova_oggetto(caso: RandomNumberGenerator) -> String:
	# Un'arma, un'armatura o un elmo non ancora trovato (\"\" se ormai si ha tutto); resta sbloccato per sempre.
	carica()
	var mancano: Array = []
	for id: String in Equipaggiamento.OGGETTI:
		if not sbloccato(id) and id not in OGGETTI_UNICI and id not in in_tasca:
			mancano.append(id)
	if mancano.is_empty():
		return ""
	var id: String = mancano[caso.randi() % mancano.size()]
	# Controllo da capo (riga 30, come i progetti di Dead Cells): resta in tasca finché non lo porti a un altare (o al
	# livello dopo); morendo prima si perde nel sogno.
	in_tasca.append(id)
	salva()
	return id


static func nuova_reliquia(caso: RandomNumberGenerator) -> String:
	carica()
	var altre: Array = RELIQUIE.keys().filter(func(k: String) -> bool: return k != reliquia)
	reliquia = altre[caso.randi() % altre.size()]
	salva()
	return reliquia


static func nuovo_sogno() -> void:
	# Reliquia e patti valgono un sogno solo.
	carica()
	reliquia = ""
	patti_sogno = 0
	veglia = ""
	if not Dispositivo.bot_attivo:
		Ospiti.nuovo_sogno(Sogno.agitazione())   # riga 46b: bisogni nuovi, umore che cala se trascurati o spaventati
	salva()


static func essenza_con_reliquia(n: int) -> int:
	return Rifugio.essenza(roundi(n * 1.5) if reliquia == "moneta_sogno" else n)


# ------------------------------------------------------------------ segreti (riga 33)

static func prendi_sigillo(id: String) -> void:
	carica()
	if not sigilli.has(id) or not sigilli_ciclo.has(id):
		if not sigilli.has(id):
			sigilli.append(id)
		if not sigilli_ciclo.has(id):
			sigilli_ciclo.append(id)
		salva()


static func esplora(punto: Vector2, luogo: String = "") -> bool:
	# Segna la cella dove si trova chi gioca; vero se è nuova (si salva ogni tanto). Controllo da capo: `luogo` = ""
	# per la stanza di prova (chiavi "cx,cy" come prima), "livello@seme" per un livello: le stanze si rimescolano a ogni
	# sogno, quindi la mappa di un livello vale per la sua disposizione di adesso e quella vecchia si dimentica.
	carica()
	var chiave := chiave_mappa(punto, luogo)
	if mappa.has(chiave):
		return false
	if luogo != "":
		var nome := luogo.get_slice("@", 0) + "@"
		var vecchie: Array = []
		for c: String in mappa:
			if c.begins_with(nome) and not c.begins_with(luogo + "|"):
				vecchie.append(c)
		for c: String in vecchie:
			mappa.erase(c)
	mappa.append(chiave)
	if mappa.size() % 5 == 0:
		salva()
	return true


static func chiave_mappa(punto: Vector2, luogo: String = "") -> String:
	var cella := "%d,%d" % [floori(punto.x / CELLA_MAPPA), floori(punto.y / CELLA_MAPPA)]
	return cella if luogo == "" else luogo + "|" + cella


static func celle_mappa(luogo: String = "") -> Array:
	# Le celle viste di un luogo, come Vector2i.
	var celle: Array = []
	for c: String in mappa:
		var parti := c.split("|")
		if (parti.size() == 1 and luogo == "") or (parti.size() == 2 and parti[0] == luogo):
			var xy := parti[parti.size() - 1].split(",")
			celle.append(Vector2i(int(xy[0]), int(xy[1])))
	return celle


static func vista(punto: Vector2, luogo: String = "") -> bool:
	carica()
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if mappa.has(chiave_mappa(punto + Vector2(dx, dy) * CELLA_MAPPA, luogo)):
				return true
	return false


static func scrivi_diario(testo: String) -> void:
	# Riga 34: una pagina del diario (col bot e nelle prove no: è la storia di chi gioca).
	if Dispositivo.bot_attivo or Dispositivo.in_prova:
		return
	carica()
	diario.append("Sogno %d. %s" % [Sogno.numero, voce_diario(testo, diario.size())])
	while diario.size() > DIARIO_MASSIMO:
		diario.pop_front()
	salva()


static func voce_diario(testo: String, indice: int) -> String:
	# Riga 46d: il diario è un racconto in prima persona; una pagina su tre il Non Narrato aggiunge cosa sta diventando
	# (secondo la crudeltà, riga 46c).
	var coda: Array = Dialogo.testi().get("diario_coda", [])
	var l := Scelte.livello()
	if l > 0 and l < coda.size() and indice % 3 == 0:
		return testo + " " + String(coda[l])
	return testo


static func insegna(id: String) -> bool:
	# Riga 39: una magia (abilità del ramo mistico) insegnata da un NPC: senza punti, una volta sola.
	carica()
	if abilita.has(id):
		return false
	abilita.append(id)
	salva()
	return true


# ------------------------------------------------------------------ materiali e migliorie (riga 30b)

static func livello_miglioria(famiglia: String) -> int:
	carica()
	return int(migliorie.get(famiglia, 0))


static func costo_miglioria(famiglia: String) -> int:
	var l := livello_miglioria(famiglia)
	return COSTO_MIGLIORIA[l] if l < COSTO_MIGLIORIA.size() else -1


static func migliora(famiglia: String) -> bool:
	var c := costo_miglioria(famiglia)
	if c < 0 or materiali < c:
		return false
	materiali -= c
	migliorie[famiglia] = livello_miglioria(famiglia) + 1
	salva()
	return true


static func moltiplicatore_arma(famiglia: String) -> float:
	return 1.0 + 0.1 * livello_miglioria(famiglia)
