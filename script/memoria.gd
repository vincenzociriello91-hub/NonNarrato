extends Node
# Il Dormiente ricorda. Tre memorie, salvate fra un sogno e l'altro in user://memoria.cfg:
#  - le NEMESI: chi ti uccide torna più forte e superbo, con un titolo; chi batti può tornare
#    sfregiato e in cerca di vendetta. Ognuna ricorda com'è finita l'ultima volta e lo dice.
#  - le ABITUDINI di chi gioca (rotola spesso? scatta indietro? salta?): i nemici le studiano.
#  - le TATTICHE: ogni tipo di nemico tiene il conto di quali tattiche vanno a segno contro di te
#    (osserva, decide, agisce, verifica, ricorda) e usa più spesso quelle che funzionano.
#  - l'ARMA preferita di chi gioca: contro le armi lente i nemici arretrano e rispondono, contro
#    quelle rapide parano di più.
#  - i VETERANI: ogni posto della stanza ha un nemico che accumula esperienza a ogni morte e a ogni
#    ondata; sale di livello piano piano (in mesi di gioco) e diventa più forte e più furbo.
# Le nemesi, a ogni ritorno, guadagnano una capacità nuova e resistono all'arma che le ha battute.
# Idea nata dal bot di Minecraft (ciclo osserva-decidi-agisci-verifica, non ripetere gli errori)
# e dalle nemesi delle Cronache dei Varchi; scritto da zero per questo gioco.

signal cambiata

const MAX_NEMESI := 3
const POTERE_MAX := 4
const SCONFITTE_PER_RIPOSARE := 3
const PROBABILITA_VENDETTA := 0.3        # un nemico normale battuto può tornare come nemesi
const ESPLORAZIONE := 0.2                # ogni tanto si prova una tattica diversa dalla migliore
const DECADIMENTO := 0.85                # a ogni nuovo sogno le abitudini vecchie pesano meno
const XP_PER_LIVELLO := 12.0             # livello = radice(xp / 12): livello 1 a 12, 5 a 300, 10 a 1200 (mesi)
const LIVELLO_MAX := 10
const CAPACITA := ["parata", "combo", "rinforzi", "pelle_dura", "furia"]
const SPIEGA_CAPACITA := {
	"parata": "Ha imparato a parare.",
	"combo": "Ora colpisce due volte di fila.",
	"rinforzi": "Non viene più da solo.",
	"pelle_dura": "La sua pelle si è indurita.",
	"furia": "Ferito, diventa furioso.",
}
const LEZIONI_ARMA := {"lente": "punisce_lente", "rapide": "para_rapide"}
const SPIEGA_LEZIONE_ARMA := {
	"punisce_lente": "I nemici conoscono le armi pesanti: arretrano quando carichi e rispondono subito.",
	"para_rapide": "I nemici conoscono le armi rapide: parano più spesso.",
}

const TITOLI_VINCITORE := ["il Trionfante", "il Tiranno", "l'Invitto", "il Flagello"]
const TITOLI_VINTO := ["lo Sfregiato", "il Redivivo", "il Rancoroso", "l'Implacabile"]
const NOMI_A := ["Ossa", "Cenere", "Lume", "Sale", "Ruggine", "Silenzio", "Brace", "Polvere", "Vespro", "Calce"]
const NOMI_B := ["di Fossa", "senza Luce", "del Pozzo", "senza Nome", "di Cripta", "senza Voce", "del Sonno", "d'Altri Tempi"]   # niente aggettivi: "Lume Spenta" non si accordava

const TATTICHE := {
	"scheletro": ["diretto", "attesa", "affondo", "finta"],
	"mago": ["dritto", "anticipo", "raffica"],
	"arciere": ["dritto", "anticipo", "doppio"],
	"pipistrello": ["picchiata", "aggira", "attesa"],
	"bestione": ["diretto", "carica", "attesa"],
	"saltatore": ["balzo", "zig", "agguato"],
	"granchio": ["diretto", "attesa"],
	"gigante": ["diretto", "attesa"],
	"arpia": ["picchiata", "aggira", "attesa"],
}
# Abitudine di chi gioca -> cosa impara il nemico.
const LEZIONI := {
	"rotolate": "aspetta", "scatti_indietro": "affondo", "salti": "anticipa",
	"attacchi": "arretra", "scatti_avanti": "arretra", "tiri": "schiva_tiri",
	"colpi_caricati": "arretra",   # chi carica spesso: si arretra mentre carica e si risponde
}
const LEZIONE_TATTICA := {
	"scheletro": {"aspetta": "attesa", "affondo": "affondo", "anticipa": "attesa", "arretra": "finta", "schiva_tiri": "affondo"},
	"mago": {"aspetta": "anticipo", "affondo": "raffica", "anticipa": "anticipo", "arretra": "raffica", "schiva_tiri": "raffica"},
	"arciere": {"aspetta": "anticipo", "affondo": "doppio", "anticipa": "anticipo", "arretra": "doppio", "schiva_tiri": "dritto"},
	"pipistrello": {"aspetta": "attesa", "affondo": "picchiata", "anticipa": "aggira", "arretra": "aggira", "schiva_tiri": "aggira"},
	"bestione": {"aspetta": "attesa", "affondo": "carica", "anticipa": "attesa", "arretra": "carica", "schiva_tiri": "carica"},
	"saltatore": {"aspetta": "agguato", "affondo": "balzo", "anticipa": "zig", "arretra": "zig", "schiva_tiri": "zig"},
	"granchio": {"aspetta": "attesa", "affondo": "diretto", "anticipa": "attesa", "arretra": "attesa", "schiva_tiri": "diretto"},
	"gigante": {"aspetta": "attesa", "affondo": "diretto", "anticipa": "attesa", "arretra": "attesa", "schiva_tiri": "diretto"},
	"arpia": {"aspetta": "attesa", "affondo": "picchiata", "anticipa": "aggira", "arretra": "aggira", "schiva_tiri": "aggira"},
}
const SPIEGA_LEZIONE := {
	"aspetta": "Sa che rotoli spesso: aspetta che tu finisca.",
	"affondo": "Sa che scatti all'indietro: ti raggiunge anche più lontano.",
	"anticipa": "Sa che salti spesso: mira dove atterrerai.",
	"arretra": "Sa che attacchi per primo: fa un passo indietro e risponde.",
	"schiva_tiri": "Sa che colpisci da lontano: schiva i tuoi tiri.",
}
# Pesi: gli attacchi sono sempre tanti, contano meno nel capire "che tipo di giocatore sei".
# Le esecuzioni si contano (storico) ma non decidono la lezione: peso 0.
const PESI := {"attacchi": 0.3, "rotolate": 1.0, "scatti_indietro": 1.2, "scatti_avanti": 0.8, "salti": 0.5, "tiri": 0.7,
		"colpi_caricati": 1.0, "esecuzioni": 0.0}

# Riga 52: brevi (al massimo 36 lettere, la prova lo controlla), in prima persona, cinque per tipo e per esito.
const FRASI := {
	"vittoria": {
		"scheletro": ["Ancora tu? Eri già nella polvere.", "Ti ho già spezzato.", "Torni a cadere?", "Le mie ossa ricordano le tue.",
			"La polvere ti aspetta."],
		"mago": ["La mia luce ti ha già spento.", "Scrivo io la tua fine.", "Torni a farti bruciare.", "Ti ho già visto cenere.",
			"Il buio è mio. Anche stavolta."],
		"arciere": ["Il mio dardo ti ha già trovato.", "Da lontano, come l'ultima volta.", "Ti vedo anche nel buio.",
			"Un dardo basta. Lo sai.", "Ho ancora la tua mira addosso."],
		"pipistrello": ["Ho già bevuto il tuo sangue.", "Ero sopra di te, quando cadesti.", "Scendo dall'alto. Come allora.",
			"Ho fame di te, ancora.", "Le mie ali ricordano."],
		"bestione": ["Ti ho già schiacciato. Ancora.", "Il ferro non dimentica.", "Pesante come la tua caduta.",
			"La mia scure ricorda il tuo collo.", "Inginocchiati. Come allora."],
		"saltatore": ["Ricordi il mio balzo?", "Più in alto di te. Più veloce.", "Ti sono già piombato addosso.",
			"Sento ancora il tuo odore.", "Un balzo, e sei mio."],
	},
	"sconfitta": {
		"scheletro": ["Mi hai crepato le ossa. Ricambio.", "Dalla polvere sono tornato.", "Il sogno mi ha ricomposto.",
			"Ho contato le tue mosse.", "Stavolta resto in piedi."],
		"mago": ["Mi hai spento. Il buio insegna.", "Ricordo il tuo colpo. Tutto.", "Torno dal fondo del sogno.",
			"La mia luce è più nera, ora.", "Non brucerò due volte."],
		"arciere": ["Mi hai spezzato la balestra.", "Stavolta non mancherò.", "Il sogno mi ha ridato la mira.",
			"Ho una balestra nuova. E rancore.", "Ti seguo da lontano."],
		"pipistrello": ["Mi hai strappato le ali. Ricucite.", "Torno più affamato.", "Il buio mi ha rimandato da te.",
			"Le mie ali ora tagliano.", "Non cadrò di nuovo."],
		"bestione": ["Mi hai aperto la corazza. Rancore.", "Ricordo dove mi hai colpito.", "Il ferro torna, più duro.",
			"La mia scure è più pesante, ora.", "Non mi fermerai due volte."],
		"saltatore": ["Mi hai fermato a metà balzo.", "Ho imparato ad atterrarti addosso.", "Il sogno mi ha dato gambe nuove.",
			"Salto più lontano, adesso.", "Stavolta non sbaglio il balzo."],
	},
}

var nemesi: Array = []          # record: vedi _nuova_nemesi()
var abitudini := {}             # azione -> conteggio (con decadimento)
var tattiche := {}              # tipo -> {tattica: [prove, riuscite]}
var sogni := 0
var armi := {}                  # famiglia d'arma di chi gioca -> quanto la usa (con decadimento)
var veterani := {}              # posto nella stanza -> {xp, morti, uccisioni, ondate}
var sogni_completati := 0       # sogni finiti superando tutte le ondate
var morti_con_aiuto := 0        # riga 23: morti con la modalità che aiuta accesa (fanno crescere l'aiuto)
const AIUTO_BASE := 0.2
const AIUTO_PER_MORTE := 0.02
const AIUTO_MASSIMO := 0.8
# Niente si cancella mai (decisione di Vincenzo, 27/11/2026): le abitudini recenti pesano di più nelle scelte,
# ma lo storico completo resta; le nemesi che non tornano più finiscono nella cronaca, non spariscono.
var abitudini_totali := {}      # azione -> conteggio di sempre (senza decadimento)
var armi_totali := {}           # famiglia d'arma -> colpi di sempre
var cronaca: Array = []         # nemesi che riposano o hanno lasciato il posto, con come è finita
# Riga 24: quaderno di ogni personaggio (chi = tipo di nemico, "nemesi:<id>", "protagonista"; poi boss, Sogno, Dormiente,
# NPC). "regole": "situazione|scelta" -> [prove, riuscite] (le situazioni sono le abitudini di chi gioca); "storia": gli
# ultimi STORIA_MASSIMA fatti con chi gioca; "incontri": quante volte si sono incrociati.
var quaderni := {}
const STORIA_MASSIMA := 40
# Riga 26: gradi e ferite delle nemesi, leggende di chi gioca.
const VITTORIE_CAPOBANDA := 3   # chi ti uccide tante volte sale di grado: capobanda (mini-boss con nome e cicatrice)
const FERITE := {"mischia": "braccio", "tiro": "occhio", "magia": "ustione"}
var esecuzioni_totali := 0
# Riga 27: quanti nemici di ogni tipo chi gioca ha battuto (mai azzerato): la sua esperienza contro di loro.
var battuti_per_tipo := {}
const MAESTRIA_SOGLIE := [10, 30, 80]
const NOMI_ABITUDINI := {"rotolate": "Rotoli spesso", "scatti_indietro": "Ti allontani con uno scatto",
	"scatti_avanti": "Ti lanci in avanti", "salti": "Salti molto", "attacchi": "Attacchi per primo",
	"tiri": "Tiri da lontano", "colpi_caricati": "Carichi i colpi"}
const PROVE_PER_REGOLA := 3     # una regola vale quando è stata provata almeno tanto in quella situazione
var _caso := RandomNumberGenerator.new()
var _contatore_id := 0


func _ready() -> void:
	_caso.seed = 7331
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, Salvataggio.file("memoria.cfg")) != OK:
		return
	nemesi = cfg.get_value("memoria", "nemesi", [])
	abitudini = cfg.get_value("memoria", "abitudini", {})
	tattiche = cfg.get_value("memoria", "tattiche", {})
	sogni = int(cfg.get_value("memoria", "sogni", 0))
	armi = cfg.get_value("memoria", "armi", {})
	veterani = cfg.get_value("memoria", "veterani", {})
	sogni_completati = int(cfg.get_value("memoria", "sogni_completati", 0))
	morti_con_aiuto = int(cfg.get_value("memoria", "morti_con_aiuto", 0))
	_contatore_id = int(cfg.get_value("memoria", "contatore", 0))
	abitudini_totali = cfg.get_value("memoria", "abitudini_totali", {})
	armi_totali = cfg.get_value("memoria", "armi_totali", {})
	cronaca = cfg.get_value("memoria", "cronaca", [])
	quaderni = cfg.get_value("memoria", "quaderni", {})
	esecuzioni_totali = int(cfg.get_value("memoria", "esecuzioni_totali", 0))
	battuti_per_tipo = cfg.get_value("memoria", "battuti_per_tipo", {})


# ------------------------------------------------------------------ abitudini

func registra(azione: String) -> void:
	if not PESI.has(azione):
		return
	abitudini[azione] = float(abitudini.get(azione, 0.0)) + 1.0
	abitudini_totali[azione] = int(abitudini_totali.get(azione, 0)) + 1


func abitudine_principale() -> String:
	var migliore := ""
	var punti := 0.0
	for azione: String in PESI:
		var p: float = float(abitudini.get(azione, 0.0)) * float(PESI[azione])
		if p > punti:
			punti = p
			migliore = azione
	return migliore if punti >= 3.0 else ""


func lezione_attuale() -> String:
	return LEZIONI.get(abitudine_principale(), "")


func registra_arma(famiglia: String) -> void:
	armi[famiglia] = float(armi.get(famiglia, 0.0)) + 1.0
	armi_totali[famiglia] = int(armi_totali.get(famiglia, 0)) + 1


func arma_preferita() -> String:
	var migliore := ""
	var punti := 4.0   # servono un po' di colpi prima che i nemici se ne accorgano
	for f: String in armi:
		if float(armi[f]) > punti:
			punti = float(armi[f])
			migliore = f
	return migliore


func lezione_arma() -> String:
	var f := arma_preferita()
	if Armi.LENTE.has(f):
		return LEZIONI_ARMA["lente"]
	if Armi.RAPIDE.has(f):
		return LEZIONI_ARMA["rapide"]
	return ""


func nuovo_sogno() -> void:
	sogni += 1
	Crescita.nuovo_sogno()   # riga 30: reliquia e patti finiscono col sogno
	for azione: String in abitudini.keys():
		abitudini[azione] = float(abitudini[azione]) * DECADIMENTO
	for f: String in armi.keys():
		armi[f] = float(armi[f]) * DECADIMENTO
	_salva()


# ------------------------------------------------------------------ tattiche

func scegli_tattica(tipo: String, lezione: String, caso: RandomNumberGenerator) -> String:
	# Osserva (cosa ha funzionato finora), decide (la migliore, a volte una nuova), agisce.
	var elenco: Array = TATTICHE.get(tipo, ["diretto"])
	var da_lezione: String = (LEZIONE_TATTICA.get(tipo, {}) as Dictionary).get(lezione, "")
	var conti_lezione: Array = (tattiche.get(tipo, {}) as Dictionary).get(da_lezione, [0, 0])
	# Una lezione che non funziona mai (almeno 4 prove, meno di 1 su 6 riuscite) viene messa da parte.
	var lezione_fallita := int(conti_lezione[0]) >= 4 and float(conti_lezione[1]) / float(conti_lezione[0]) < 0.17
	if da_lezione != "" and not lezione_fallita and caso.randf() < 0.5:
		return da_lezione
	if caso.randf() < ESPLORAZIONE:
		return elenco[caso.randi() % elenco.size()]
	var migliore: String = elenco[0]
	var punti := -1.0
	var conti: Dictionary = tattiche.get(tipo, {})
	for t: String in elenco:
		var c: Array = conti.get(t, [0, 0])
		var p := (1.0 + float(c[1])) / (2.0 + float(c[0]))   # chi non è mai stata provata parte da metà
		if p > punti:
			punti = p
			migliore = t
	return migliore


func esito_tattica(tipo: String, tattica: String, riuscita: bool) -> void:
	# Verifica e ricorda: la prossima volta la scelta terrà conto di com'è andata.
	if Dispositivo.bot_attivo and Dispositivo.bot_invincibile:
		return   # revisione 62 (02 C-05): contro il bot invincibile ogni esito è falso; la memoria è anche di chi gioca
	if not tattiche.has(tipo):
		tattiche[tipo] = {}
	var c: Array = (tattiche[tipo] as Dictionary).get(tattica, [0, 0])
	c = [int(c[0]) + 1, int(c[1]) + (1 if riuscita else 0)]
	tattiche[tipo][tattica] = c
	scrivi_regola(tipo, situazione(), tattica, riuscita)   # riga 24: anche nel quaderno, per la situazione di adesso


# ------------------------------------------------------------------ quaderni (riga 24)

func situazione() -> String:
	# Com'è chi gioca adesso, per le regole: la sua abitudine principale (o "solito" se non ne ha una).
	var a := abitudine_principale()
	return a if a != "" else "solito"


func quaderno(chi: String) -> Dictionary:
	if not quaderni.has(chi):
		quaderni[chi] = {"regole": {}, "storia": [], "incontri": 0}
	return quaderni[chi]


func scrivi_regola(chi: String, quando: String, scelta: String, riuscita: bool) -> void:
	var q := quaderno(chi)
	var chiave := "%s|%s" % [quando, scelta]
	var c: Array = (q["regole"] as Dictionary).get(chiave, [0, 0])
	q["regole"][chiave] = [int(c[0]) + 1, int(c[1]) + (1 if riuscita else 0)]


func regola(chi: String, quando: String, scelta: String) -> Array:
	# [prove, riuscite] di quella scelta in quella situazione ([0, 0] se mai provata).
	if not quaderni.has(chi):
		return [0, 0]
	return (quaderni[chi]["regole"] as Dictionary).get("%s|%s" % [quando, scelta], [0, 0])


func racconta(chi: String, fatto: Dictionary) -> void:
	# Un fatto nella storia del personaggio con chi gioca (si tengono gli ultimi STORIA_MASSIMA).
	var q := quaderno(chi)
	fatto["sogno"] = sogni
	(q["storia"] as Array).append(fatto)
	while (q["storia"] as Array).size() > STORIA_MASSIMA:
		(q["storia"] as Array).pop_front()
	q["incontri"] = int(q["incontri"]) + 1


func regole_lette(chi: String) -> Array:
	# Il quaderno in parole (per il rapporto e, più avanti, per il bestiario): le regole provate abbastanza.
	var righe: Array = []
	if not quaderni.has(chi):
		return righe
	var regole: Dictionary = quaderni[chi]["regole"]
	for chiave: String in regole:
		var c: Array = regole[chiave]
		if int(c[0]) < PROVE_PER_REGOLA:
			continue
		var parti := chiave.split("|")
		righe.append("con chi gioca %s: %s riesce %d su %d" % [parti[0], parti[1].trim_prefix("mossa:"), int(c[1]), int(c[0])])
	return righe


func regola_in_parole(chi: String) -> String:
	# Controllo da capo (riga 24): la regola che ha funzionato meglio, detta come la direbbe chi gioca, per il bestiario.
	if not quaderni.has(chi):
		return ""
	var regole: Dictionary = quaderni[chi]["regole"]
	var migliore := ""
	var quota := -1.0
	for chiave: String in regole:
		var c: Array = regole[chiave]
		if int(c[0]) < PROVE_PER_REGOLA:
			continue
		var q := float(c[1]) / float(c[0])
		if q > quota:
			quota = q
			migliore = chiave
	if migliore == "":
		return ""
	var parti := migliore.split("|")
	var quando := "di solito" if parti[0] == "solito" else "quando %s" % String(NOMI_ABITUDINI.get(parti[0], parti[0])).to_lower()
	var mossa := parti[1].trim_prefix("mossa:").replace("_", " ")
	var c2: Array = regole[migliore]
	return "Ha capito che %s gli conviene «%s» (riuscito %d volte su %d)" % [quando, mossa, int(c2[1]), int(c2[0])]


# ------------------------------------------------------------------ nemesi

func nemesi_per(tipo: String) -> Array:
	return nemesi.filter(func(n: Dictionary) -> bool: return n["tipo"] == tipo)


func nemico_ha_ucciso(n: Node) -> void:
	# Chi ti uccide se lo ricorda: diventa (o resta) una nemesi, più forte.
	if n == null or not is_instance_valid(n) or not ("tipo" in n) or Nemico.SENZA_NEMESI.has(n.get("tipo")):
		return
	var rec: Dictionary = n.get("nemesi")
	if not rec.is_empty():
		rec = _trova(rec["id"])
	if rec.is_empty():
		rec = _nuova_nemesi(n.get("tipo"))
		_metti(rec)
		Rapporto.evento("nemesi_nasce", {"nome": nome_completo(rec), "motivo": "vittoria"})
	racconta(String(n.get("tipo")), {"esito": "ha ucciso chi gioca", "abitudine": situazione()})
	racconta("protagonista", {"esito": "ucciso da", "chi": String(n.get("tipo"))})
	racconta("nemesi:" + String(rec["id"]), {"esito": "vittoria"})
	rec["vittorie"] = int(rec["vittorie"]) + 1
	if int(rec["vittorie"]) >= VITTORIE_CAPOBANDA and String(rec.get("grado", "")) == "":
		rec["grado"] = "capobanda"   # preda diventata predatore
		Rapporto.evento("nemesi_capobanda", {"nome": nome_completo(rec)})
	rec["potere"] = mini(POTERE_MAX, int(rec["potere"]) + (1 if int(rec["vittorie"]) > 1 else 0))
	rec["titolo"] = TITOLI_VINCITORE[clampi(int(rec["vittorie"]) - 1, 0, TITOLI_VINCITORE.size() - 1)]
	rec["esito"] = "vittoria"
	rec["lezione"] = lezione_attuale()
	if int(rec["vittorie"]) > 1:
		_nuova_capacita(rec)
	Rapporto.evento("nemesi_vince", {"nome": nome_completo(rec), "potere": rec["potere"], "capacita": rec.get("capacita", [])})
	var posto: String = String(n.get("id_posto")) if "id_posto" in n else ""
	if posto != "":
		var v := veterano(posto)
		v["uccisioni"] = int(v["uccisioni"]) + 1
		v["xp"] = float(v["xp"]) + 4.0
		veterani[posto] = v
	_salva()


func nemico_sconfitto(n: Node, famiglia_arma: String = "") -> String:
	# Restituisce una frase da mostrare, se c'è qualcosa da dire. famiglia_arma = con che cosa l'hai battuto
	# (la nemesi impara a difendersene).
	if n != null and "tipo" in n:
		racconta(String(n.get("tipo")), {"esito": "battuto da chi gioca", "arma": famiglia_arma, "abitudine": situazione()})
		var tipo_n := String(n.get("tipo"))
		battuti_per_tipo[tipo_n] = int(battuti_per_tipo.get(tipo_n, 0)) + 1   # riga 27
	if n == null or not ("tipo" in n) or Nemico.SENZA_NEMESI.has(n.get("tipo")):
		return ""
	var rec: Dictionary = n.get("nemesi")
	if not rec.is_empty():
		rec = _trova(rec["id"])
		if rec.is_empty():
			return ""
		rec["sconfitte"] = int(rec["sconfitte"]) + 1
		if int(rec["sconfitte"]) >= SCONFITTE_PER_RIPOSARE:
			_archivia(rec, "riposa per sempre")
			nemesi.erase(rec)
			Rapporto.evento("nemesi_riposa", {"nome": nome_completo(rec)})
			_salva()
			_al_diario("%s riposa per sempre. %s" % [nome_completo(rec).strip_edges(), dettagli_nemesi(rec)])
			return "%s non tornerà più." % nome_completo(rec).strip_edges()
		rec["esito"] = "sconfitta"
		rec["cicatrice"] = true
		# Ferita che resta: dove l'hai colpito l'ultima volta (braccio, occhio, ustione); ognuna una volta sola.
		var ferita := String(FERITE.get(String(n.get("_ultimo_colpo")) if "_ultimo_colpo" in n else "", ""))
		if ferita != "" and not (rec.get("ferite", []) as Array).has(ferita):
			if not rec.has("ferite"):
				rec["ferite"] = []
			(rec["ferite"] as Array).append(ferita)
		rec["potere"] = mini(POTERE_MAX, int(rec["potere"]) + 1)
		rec["titolo"] = TITOLI_VINTO[clampi(int(rec["sconfitte"]) - 1, 0, TITOLI_VINTO.size() - 1)]
		rec["lezione"] = lezione_attuale()
		if famiglia_arma != "":
			rec["arma_nemica"] = famiglia_arma
		# Controllo da capo (riga 26, "evita il fuoco se l'hai bruciato"): battuta spingendola in una trappola, in acqua
		# o giù di sotto, torna e non ci ricasca più (il colpo dell'ambiente non è più critico per lei).
		var causa := String(n.get("_causa_ambiente")) if "_causa_ambiente" in n else ""
		if causa != "":
			rec["evita"] = causa
		_nuova_capacita(rec)
		Rapporto.evento("nemesi_sconfitta", {"nome": nome_completo(rec), "capacita": rec.get("capacita", []),
				"resiste_a": rec.get("arma_nemica", "")})
		_salva()
		_al_diario("%s è caduto, ma tornerà. %s" % [nome_completo(rec).strip_edges(), dettagli_nemesi(rec)])
		return "%s cade. Tornerà." % nome_completo(rec).strip_edges()
	# Revisione 62 (02 C-06): una vendetta prende un posto libero o quello di una nemesi debole, mai di una forte.
	if _caso.randf() < PROBABILITA_VENDETTA and (nemesi.size() < MAX_NEMESI or nemesi.any(func(r: Dictionary) -> bool: return int(r["potere"]) <= 1)):
		var nuova := _nuova_nemesi(n.get("tipo"))
		nuova["esito"] = "sconfitta"
		nuova["cicatrice"] = true
		nuova["titolo"] = TITOLI_VINTO[0]
		nuova["lezione"] = lezione_attuale()
		if famiglia_arma != "":
			nuova["arma_nemica"] = famiglia_arma
		_metti(nuova)
		Rapporto.evento("nemesi_nasce", {"nome": nome_completo(nuova), "motivo": "vendetta"})
		_salva()
		# Con il nome: la stessa frase ripetuta a ogni vendetta stancava (controllo da giocatore, 0.1.23).
		_al_diario("Un nemico battuto giura vendetta: tornerà come %s. %s" % [nome_completo(nuova).strip_edges(), dettagli_nemesi(nuova)])
		return "Vendetta: tornerà come %s." % nome_completo(nuova).strip_edges()
	return ""


# Riga 52 (issue #25): le scritte sui nemici sono una riga breve ("sembrano dei temini"); i dettagli restano nel bestiario,
# nel diario e nel riepilogo del sogno (dettagli_nemesi).
const IMPARATO_BREVE := {
	"aspetta": "aspetta le rotolate", "affondo": "ti segue se arretri", "anticipa": "mira dove atterri",
	"arretra": "arretra e risponde", "schiva_tiri": "schiva i tiri",
	"parata": "para i colpi", "combo": "colpisce due volte", "rinforzi": "porta rinforzi", "pelle_dura": "ha la pelle più dura",
	"furia": "ferito, s'infuria",
}


func imparato_breve(rec: Dictionary) -> String:
	# La cosa più nuova che una nemesi ha imparato, in poche parole ("" se niente).
	var capacita: Array = rec.get("capacita", [])
	if not capacita.is_empty() and IMPARATO_BREVE.has(capacita[-1]):
		return IMPARATO_BREVE[capacita[-1]]
	return String(IMPARATO_BREVE.get(String(rec.get("lezione", "")), ""))


func dettagli_nemesi(rec: Dictionary) -> String:
	# Tutto quello che una nemesi sa di te, in frasi intere: per il bestiario e il diario.
	var righe: Array = []
	var lezione: String = rec.get("lezione", "")
	if SPIEGA_LEZIONE.has(lezione):
		righe.append(SPIEGA_LEZIONE[lezione])
	var arma_nemica: String = rec.get("arma_nemica", "")
	if Armi.FAMIGLIE.has(arma_nemica):
		righe.append("Si difende meglio da: %s." % String(Armi.FAMIGLIE[arma_nemica]["nome"]).to_lower())
	for c: String in rec.get("capacita", []):
		righe.append(String(SPIEGA_CAPACITA.get(c, "")))
	var evita: String = rec.get("evita", "")
	if SPIEGA_EVITA.has(evita):
		righe.append(SPIEGA_EVITA[evita])
	return " ".join(righe.filter(func(r: String) -> bool: return r != ""))


const SPIEGA_EVITA := {"spuntoni": "Non si fa più spingere sugli spuntoni.", "pendolo": "Sta alla larga dal pendolo.",
	"acqua": "Non si fa più buttare in acqua.", "caduta": "Non si fa più buttare giù di sotto.",
	"detriti": "Sa quando il soffitto sta per crollare."}


func incontro(rec: Dictionary) -> String:
	# La frase con cui una nemesi ti accoglie e, in poche parole, l'ultima cosa che ha imparato: una riga sola.
	rec = _trova(rec.get("id", ""))
	if rec.is_empty():
		return ""
	rec["incontri"] = int(rec["incontri"]) + 1
	var frasi: Array = (FRASI.get(rec["esito"], FRASI["vittoria"]) as Dictionary).get(rec["tipo"], ["..."])
	var frase: String = frasi[(int(rec["incontri"]) - 1) % frasi.size()]
	var testo := "%s: «%s»" % [String(rec.get("nome", "?")), frase]   # il titolo è nel bestiario
	var breve := imparato_breve(rec)
	if breve != "":
		testo += " — " + breve
	Rapporto.evento("nemesi_incontro", {"nome": nome_completo(rec)})
	_salva()
	return testo


func _al_diario(testo: String) -> void:
	# I dettagli delle nemesi vanno nel diario (Crescita non scrive col bot né nelle prove).
	Crescita.scrivi_diario(testo.strip_edges())


func leggenda() -> int:
	# Riga 26: quanto è famoso chi gioca nel sogno (0-3): tanti nemici battuti, nemesi messe a riposo, esecuzioni.
	var battuti := 0
	for p: String in veterani:
		battuti += int((veterani[p] as Dictionary).get("morti", 0))
	# Revisione 62 (02 C-08): _archivia scrive il motivo in "fine" (prima si cercava "come" e non si trovava mai).
	var riposate := cronaca.filter(func(r: Dictionary) -> bool: return String(r.get("fine", r.get("come", ""))) == "riposa per sempre").size()
	return int(battuti >= 300) + int(riposate >= 2) + int(esecuzioni_totali >= 30)


func maestria(tipo: String) -> int:
	# 0-3: quanto chi gioca conosce quel tipo di nemico (soglie di nemici battuti).
	var n := int(battuti_per_tipo.get(tipo, 0))
	var l := 0
	for s: int in MAESTRIA_SOGLIE:
		if n >= s:
			l += 1
	return l


func abitudini_lette() -> Array:
	# Le abitudini di chi gioca che i nemici hanno capito, in parole e senza numeri (per il menu): le più forti prima.
	var voci: Array = []
	for azione: String in PESI:
		if not NOMI_ABITUDINI.has(azione):
			continue
		var p := float(abitudini.get(azione, 0.0)) * float(PESI[azione])
		if p >= 3.0:
			voci.append([p, azione])
	voci.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var righe: Array = []
	for v: Array in voci:
		var quanto := "e lo sanno bene" if float(v[0]) >= 12.0 else ("e se ne sono accorti" if float(v[0]) >= 6.0 else "e cominciano a notarlo")
		righe.append("%s %s." % [NOMI_ABITUDINI[v[1]], quanto])
	return righe


func esecuzione_fatta() -> void:
	esecuzioni_totali += 1


func nome_completo(rec: Dictionary) -> String:
	return "%s %s" % [rec.get("nome", "?"), rec.get("titolo", "")]


func _nuova_nemesi(tipo: String) -> Dictionary:
	if nemesi.size() >= MAX_NEMESI:
		# Il posto lo prende chi ha più da raccontare: esce la nemesi più debole.
		var debole: Dictionary = nemesi[0]
		for r: Dictionary in nemesi:
			if int(r["potere"]) < int(debole["potere"]):
				debole = r
		_archivia(debole, "ha lasciato il posto a una nemesi nuova")
		nemesi.erase(debole)
	_contatore_id += 1
	var nome := ""
	for prova in 8:  # niente due nemesi con lo stesso nome
		nome = "%s %s" % [NOMI_A[_caso.randi() % NOMI_A.size()], NOMI_B[_caso.randi() % NOMI_B.size()]]
		if not nemesi.any(func(r: Dictionary) -> bool: return r["nome"] == nome):
			break
	return {"id": "n%d" % _contatore_id, "tipo": tipo, "nome": nome, "titolo": TITOLI_VINCITORE[0], "potere": 1,
			"vittorie": 0, "sconfitte": 0, "esito": "vittoria", "lezione": "", "cicatrice": false, "incontri": 0,
			"capacita": [], "arma_nemica": ""}


func _nuova_capacita(rec: Dictionary) -> void:
	# A ogni ritorno la nemesi impara qualcosa di nuovo (finché ne restano).
	var ha: Array = rec.get("capacita", [])
	var restano := CAPACITA.filter(func(c: String) -> bool: return not ha.has(c))
	if restano.is_empty():
		return
	ha.append(restano[_caso.randi() % restano.size()])
	rec["capacita"] = ha


# ------------------------------------------------------------------ veterani

func veterano(posto: String) -> Dictionary:
	return (veterani.get(posto, {"xp": 0.0, "morti": 0, "uccisioni": 0, "ondate": 0}) as Dictionary).duplicate()


func livello_veterano(posto: String) -> int:
	if posto == "":
		return 0
	return mini(LIVELLO_MAX, int(sqrt(float(veterano(posto)["xp"]) / XP_PER_LIVELLO)))


func veterano_morto(posto: String, xp: float, ondata: int) -> void:
	# Ogni morte insegna: più ha fatto (colpi a segno, schivate, quanto ha resistito), più impara.
	if posto == "":
		return
	var v := veterano(posto)
	var prima := livello_veterano(posto)
	v["xp"] = float(v["xp"]) + xp
	v["morti"] = int(v["morti"]) + 1
	v["ondate"] = maxi(int(v["ondate"]), ondata)
	veterani[posto] = v
	var dopo := livello_veterano(posto)
	if dopo > prima:
		Rapporto.evento("veterano_cresce", {"posto": posto, "livello": dopo})
		Rapporto.conta("veterani_saliti")
	_salva()


static func aiuto_per(morti: int) -> float:
	# Quanto si toglie ai danni ricevuti: 20% subito, +2% a ogni morte, al massimo 80% (come la modalità di Hades).
	return minf(AIUTO_MASSIMO, AIUTO_BASE + AIUTO_PER_MORTE * morti)


func riduzione_aiuto() -> float:
	return aiuto_per(morti_con_aiuto) if bool(Impostazioni.leggi("acc/aiuto")) else 0.0


func morte_con_aiuto() -> void:
	morti_con_aiuto += 1
	_salva()


func sogno_completato() -> void:
	sogni_completati += 1
	_salva()


func _archivia(rec: Dictionary, come: String) -> void:
	var r := rec.duplicate(true)
	r["fine"] = come
	r["sogno_fine"] = sogni
	cronaca.append(r)


func _trova(id: String) -> Dictionary:
	for r: Dictionary in nemesi:
		if r["id"] == id:
			return r
	return {}


func _metti(rec: Dictionary) -> void:
	if _trova(rec["id"]).is_empty():
		nemesi.append(rec)


# ------------------------------------------------------------------ stato e salvataggio

func stato() -> Dictionary:
	return {"nemesi": nemesi.duplicate(true), "abitudini": abitudini.duplicate(), "tattiche": tattiche.duplicate(true),
			"sogni": sogni, "contatore": _contatore_id, "armi": armi.duplicate(), "veterani": veterani.duplicate(true),
			"sogni_completati": sogni_completati, "abitudini_totali": abitudini_totali.duplicate(), "morti_con_aiuto": morti_con_aiuto,
			"armi_totali": armi_totali.duplicate(), "cronaca": cronaca.duplicate(true), "quaderni": quaderni.duplicate(true),
			"esecuzioni_totali": esecuzioni_totali, "battuti_per_tipo": battuti_per_tipo.duplicate()}


func ripristina_stato(s: Dictionary) -> void:
	nemesi = (s.get("nemesi", []) as Array).duplicate(true)
	abitudini = (s.get("abitudini", {}) as Dictionary).duplicate()
	tattiche = (s.get("tattiche", {}) as Dictionary).duplicate(true)
	sogni = int(s.get("sogni", 0))
	_contatore_id = int(s.get("contatore", 0))
	armi = (s.get("armi", {}) as Dictionary).duplicate()
	veterani = (s.get("veterani", {}) as Dictionary).duplicate(true)
	sogni_completati = int(s.get("sogni_completati", 0))
	morti_con_aiuto = int(s.get("morti_con_aiuto", 0))
	abitudini_totali = (s.get("abitudini_totali", {}) as Dictionary).duplicate()
	armi_totali = (s.get("armi_totali", {}) as Dictionary).duplicate()
	quaderni = (s.get("quaderni", {}) as Dictionary).duplicate(true)
	esecuzioni_totali = int(s.get("esecuzioni_totali", 0))
	battuti_per_tipo = (s.get("battuti_per_tipo", {}) as Dictionary).duplicate()
	cronaca = (s.get("cronaca", []) as Array).duplicate(true)
	_salva()


func descrizione() -> Dictionary:
	var tat := {}
	for tipo: String in tattiche:
		tat[tipo] = {}
		for t: String in tattiche[tipo]:
			var c: Array = tattiche[tipo][t]
			tat[tipo][t] = "%d/%d" % [int(c[1]), int(c[0])]
	return {
		"nemesi": nemesi.map(func(r: Dictionary) -> String:
			return "%s (%s, potere %d, vinte %d, perse %d, lezione %s, capacità %s, resiste a %s)" % [
				nome_completo(r), r["tipo"], r["potere"], r["vittorie"], r["sconfitte"], r.get("lezione", ""),
				",".join(PackedStringArray(r.get("capacita", []))), r.get("arma_nemica", "")]),
		"abitudine": abitudine_principale(),
		"arma_preferita": arma_preferita(),
		"lezione_arma": lezione_arma(),
		"veterani": _riassunto_veterani(),
		"sogni_completati": sogni_completati,
		"tattiche": tat,
		"sogni": sogni,
		"abitudini_di_sempre": abitudini_totali,
		"armi_di_sempre": armi_totali,
		"cronaca": cronaca.map(func(r: Dictionary) -> String:
			return "%s (%s, potere %d): %s al sogno %d" % [nome_completo(r), r["tipo"], int(r["potere"]), r.get("fine", ""), int(r.get("sogno_fine", 0))]),
	}


func crescita() -> Dictionary:
	# Quanto sono cresciuti i nemici (per il rapporto e la cronologia del bot): numeri piccoli e confrontabili.
	var livelli: Array = veterani.keys().map(func(p: String) -> int: return livello_veterano(p))
	var somma := 0
	var massimo := 0
	for l: int in livelli:
		somma += l
		massimo = maxi(massimo, l)
	var prove := 0
	var riuscite := 0
	for tipo: String in tattiche:
		for t: String in tattiche[tipo]:
			prove += int(tattiche[tipo][t][0])
			riuscite += int(tattiche[tipo][t][1])
	var xp := 0.0
	for p: String in veterani:
		xp += float((veterani[p] as Dictionary).get("xp", 0.0))
	return {
		"sogni": sogni, "veterani": veterani.size(), "xp_veterani": snappedf(xp, 0.1),
		"livello_medio": snappedf(float(somma) / maxf(1.0, livelli.size()), 0.01), "livello_massimo": massimo,
		"nemesi": nemesi.size(), "potere_massimo": nemesi.reduce(func(m: int, r: Dictionary) -> int: return maxi(m, int(r["potere"])), 0),
		"tattiche_provate": prove, "tattiche_riuscite": riuscite, "nemesi_in_cronaca": cronaca.size(),
		"quaderni": quaderni.size(), "regole_valide": _regole_valide(),
	}


func _regole_valide() -> int:
	var n := 0
	for chi: String in quaderni:
		n += regole_lette(chi).size()
	return n


func _riassunto_veterani() -> Dictionary:
	var livelli := {}
	for posto: String in veterani:
		var v: Dictionary = veterani[posto]
		livelli[posto] = "livello %d (xp %.0f, morti %d, uccisioni %d)" % [livello_veterano(posto), float(v["xp"]),
				int(v["morti"]), int(v["uccisioni"])]
	return livelli


func salva() -> void:
	# Per chi cambia la memoria fuori dai nemici (la Velata, i viandanti): subito sul disco.
	_salva()


func _notification(cosa: int) -> void:
	# Revisione 62 (02 C-03): su Android uscire è quasi sempre "in secondo piano, poi chiuso dal sistema".
	if cosa in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST] and is_inside_tree():
		_salva()


func _salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("memoria", "armi", armi)
	cfg.set_value("memoria", "veterani", veterani)
	cfg.set_value("memoria", "sogni_completati", sogni_completati)
	cfg.set_value("memoria", "morti_con_aiuto", morti_con_aiuto)
	cfg.set_value("memoria", "nemesi", nemesi)
	cfg.set_value("memoria", "abitudini", abitudini)
	cfg.set_value("memoria", "tattiche", tattiche)
	cfg.set_value("memoria", "sogni", sogni)
	cfg.set_value("memoria", "contatore", _contatore_id)
	cfg.set_value("memoria", "abitudini_totali", abitudini_totali)
	cfg.set_value("memoria", "armi_totali", armi_totali)
	cfg.set_value("memoria", "cronaca", cronaca)
	cfg.set_value("memoria", "quaderni", quaderni)
	cfg.set_value("memoria", "esecuzioni_totali", esecuzioni_totali)
	cfg.set_value("memoria", "battuti_per_tipo", battuti_per_tipo)
	Salvataggio.scrivi_cfg(cfg, Salvataggio.file("memoria.cfg"))
	cambiata.emit()
