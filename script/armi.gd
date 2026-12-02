class_name Armi
extends RefCounted
# Ogni arma da mischia ha i suoi attacchi: quanti colpi nella combinazione, danno, portata, tempi
# (da quando fa male a quando smette), passo in avanti, spinta, e una dote propria.
# La mano sinistra aggiunge qualcosa: lo scudo para, la seconda arma allunga e accelera la combinazione.
# L'aspetto (gruppo di mosse e animazioni) resta in Equipaggiamento; qui ci sono solo i numeri del combattimento.
#
# Un colpo: d = danno, t = durata, da/a = finestra in cui fa male, p = portata, h = altezza della zona,
# passo = slancio in avanti, spinta = quanto sposta il nemico.

const FAMIGLIE := {
	"spada": {
		"nome": "Spada", "dote": "Equilibrata: tre colpi, l'ultimo più forte.",
		"colpi": [
			{"d": 1, "t": 0.34, "da": 0.09, "a": 0.22, "p": 40.0, "h": 48.0, "passo": 80.0, "spinta": 150.0},
			{"d": 1, "t": 0.34, "da": 0.09, "a": 0.22, "p": 40.0, "h": 48.0, "passo": 80.0, "spinta": 150.0},
			{"d": 2, "t": 0.46, "da": 0.15, "a": 0.28, "p": 48.0, "h": 50.0, "passo": 130.0, "spinta": 230.0},
		],
	},
	"ascia": {
		"nome": "Ascia", "dote": "Lenta ma spacca: il secondo colpo rompe le parate.",
		"colpi": [
			{"d": 1, "t": 0.42, "da": 0.16, "a": 0.28, "p": 40.0, "h": 48.0, "passo": 60.0, "spinta": 180.0},
			{"d": 2, "t": 0.52, "da": 0.2, "a": 0.32, "p": 44.0, "h": 52.0, "passo": 90.0, "spinta": 260.0, "rompe": true},
		],
	},
	"pugnale": {
		"nome": "Pugnale", "dote": "Velocissimo, corto: alle spalle fa il doppio del danno.",
		"alle_spalle": 2,
		"colpi": [
			{"d": 1, "t": 0.24, "da": 0.06, "a": 0.14, "p": 30.0, "h": 40.0, "passo": 70.0, "spinta": 80.0},
			{"d": 1, "t": 0.24, "da": 0.06, "a": 0.14, "p": 30.0, "h": 40.0, "passo": 70.0, "spinta": 80.0},
			{"d": 1, "t": 0.24, "da": 0.06, "a": 0.14, "p": 30.0, "h": 40.0, "passo": 70.0, "spinta": 80.0},
			{"d": 1, "t": 0.3, "da": 0.08, "a": 0.18, "p": 34.0, "h": 40.0, "passo": 110.0, "spinta": 140.0},
		],
	},
	"spadone": {
		"nome": "Spadone", "dote": "Ampio e pesante: lunga portata, rompe le parate.",
		"colpi": [
			{"d": 2, "t": 0.58, "da": 0.24, "a": 0.38, "p": 58.0, "h": 60.0, "passo": 90.0, "spinta": 280.0, "rompe": true},
			{"d": 3, "t": 0.66, "da": 0.26, "a": 0.42, "p": 62.0, "h": 62.0, "passo": 140.0, "spinta": 340.0, "rompe": true},
		],
	},
	"bipenne": {
		"nome": "Ascia bipenne", "dote": "La più forte: rompe le parate e fa barcollare.",
		"colpi": [
			{"d": 3, "t": 0.66, "da": 0.3, "a": 0.44, "p": 52.0, "h": 56.0, "passo": 80.0, "spinta": 320.0, "rompe": true},
			{"d": 3, "t": 0.72, "da": 0.3, "a": 0.46, "p": 56.0, "h": 58.0, "passo": 120.0, "spinta": 360.0, "rompe": true,
					"stordisce": 0.7},
		],
	},
	"bastone": {
		"nome": "Bastone", "dote": "Colpi deboli e lunghi; la magia costa meno e torna prima.",
		"magia_costo": 0.6, "magia_ricarica": 1.5,
		"colpi": [
			{"d": 1, "t": 0.36, "da": 0.1, "a": 0.24, "p": 48.0, "h": 52.0, "passo": 60.0, "spinta": 200.0},
			{"d": 1, "t": 0.4, "da": 0.12, "a": 0.26, "p": 52.0, "h": 52.0, "passo": 60.0, "spinta": 240.0},
		],
	},
	"bacchetta": {
		"nome": "Bacchetta", "dote": "Colpi deboli; la magia parte più in fretta e costa meno.",
		"magia_costo": 0.75, "magia_veloce": 0.65,
		"colpi": [
			{"d": 1, "t": 0.3, "da": 0.08, "a": 0.2, "p": 34.0, "h": 44.0, "passo": 60.0, "spinta": 120.0},
			{"d": 1, "t": 0.3, "da": 0.08, "a": 0.2, "p": 34.0, "h": 44.0, "passo": 60.0, "spinta": 120.0},
		],
	},
	# Riga 51 (issue #25): arco e balestra si impugnano. Da vicino colpiscono col legno o col calcio, deboli.
	"arco": {
		"nome": "Arco", "dote": "Tira frecce da caricare (Tira); da vicino colpisce col legno, debole.",
		"colpi": [
			{"d": 1, "t": 0.34, "da": 0.1, "a": 0.22, "p": 34.0, "h": 44.0, "passo": 40.0, "spinta": 160.0},
			{"d": 1, "t": 0.34, "da": 0.1, "a": 0.22, "p": 34.0, "h": 44.0, "passo": 50.0, "spinta": 200.0},
		],
	},
	"balestra": {
		"nome": "Balestra", "dote": "Tira dardi a raffica (Tira); da vicino colpisce col calcio, debole.",
		"colpi": [
			{"d": 1, "t": 0.36, "da": 0.1, "a": 0.24, "p": 32.0, "h": 44.0, "passo": 40.0, "spinta": 200.0},
			{"d": 1, "t": 0.36, "da": 0.1, "a": 0.24, "p": 32.0, "h": 44.0, "passo": 50.0, "spinta": 240.0},
		],
	},
	"mani_nude": {
		"nome": "Pugni", "dote": "Rapidissimi; l'ultimo colpo stordisce e interrompe gli attacchi.",
		"colpi": [
			{"d": 1, "t": 0.22, "da": 0.06, "a": 0.14, "p": 28.0, "h": 40.0, "passo": 50.0, "spinta": 100.0},
			{"d": 1, "t": 0.22, "da": 0.06, "a": 0.14, "p": 28.0, "h": 40.0, "passo": 50.0, "spinta": 100.0},
			{"d": 1, "t": 0.32, "da": 0.1, "a": 0.2, "p": 32.0, "h": 44.0, "passo": 90.0, "spinta": 200.0, "stordisce": 0.5},
		],
	},
}

# Arma indossata -> famiglia.
const FAMIGLIA_DI := {
	"spada_viandante": "spada", "spada_cavaliere": "spada", "lama_sepolti": "spada", "lama_del_nome": "spada",
	"ascia": "ascia", "ascia_sepolti": "ascia", "pugnale": "pugnale",
	"spadone": "spadone", "bipenne": "bipenne",
	"bastone": "bastone", "bastone_sepolti": "bastone", "bacchetta": "bacchetta",
	"mani_nude": "mani_nude", "arco": "arco", "balestra": "balestra",
}
# Riga 51 (issue #25): si tira solo con l'arma giusta in mano. Famiglia -> arma a distanza ("" = non si tira).
# L'ascia da lancio solo con l'ascia a una mano (con la bipenne servono tutte e due le mani: scelta di Claude).
# Anche la bipenne lancia (Vincenzo, 02/12/2026: "entrambi"): un'ascia più grande e pesante (Giocatore._spara).
const TIRO_DI := {"bastone": "magia", "bacchetta": "magia", "balestra": "dardi", "arco": "frecce", "ascia": "ascia",
		"bipenne": "ascia"}
# Nome corto sul tasto Arma (revisione della riga 51: "Ascia bipenne" usciva grande la metà delle altre scritte).
const NOMI_TASTO := {"spada": "Spada", "ascia": "Ascia", "pugnale": "Pugnale", "spadone": "Spadone", "bipenne": "Bipenne",
		"bastone": "Bastone", "bacchetta": "Bacchetta", "mani_nude": "Pugni", "arco": "Arco", "balestra": "Balestra"}
# Per chi sceglie un tiro (bot, prove): l'arma da impugnare.
const ARMA_PER_TIRO := {"magia": "bacchetta", "dardi": "balestra", "frecce": "arco", "ascia": "ascia"}
# Armi lente e veloci: i nemici imparano a riconoscerle.
const LENTE := ["ascia", "spadone", "bipenne"]
const RAPIDE := ["pugnale", "mani_nude"]

# Mano sinistra -> dote.
const MANO := {
	"scudo_tondo": "scudo", "scudo_stemma": "scudo", "scudo_torre": "scudo", "scudo_chiodato": "scudo",
	"scudo_barbaro": "scudo", "seconda_spada": "doppia", "seconda_ascia": "doppia", "secondo_pugnale": "doppia",
}
const PARATA_DURATA := 0.42          # con lo scudo: Schiva senza direzione
const PARATA_FINESTRA := 0.3         # i colpi da davanti in questo tempo sono parati
const PARATA_PERFETTA := 0.14        # ...e in questo (all'inizio della parata) la parata è perfetta: guardia aperta
const PARATA_PAUSA := 0.45
const DOPPIA_VELOCITA := 0.85        # con la seconda arma la combinazione è più svelta...

# Colpo caricato (0.1.43): tenendo premuto Attacca dopo un colpo si carica un colpo pesante.
const CARICA_RAPIDE := 0.5           # secondi per la carica piena: armi rapide, medie, lente
const CARICA_MEDIE := 0.7
const CARICA_LENTE := 0.9
const CARICA_MINIMA := 0.6           # lasciando prima di tanto (frazione) il colpo non parte
const CARICA_TENUTA := 2.5           # carica piena tenuta al massimo tanti secondi: poi il colpo parte da solo
const CARICA_PASSO := 0.4            # caricando si cammina piano
# Peso del colpo (quanto fa barcollare chi lo prende): leggero, medio o pesante.
const LEGGERE := ["pugnale", "mani_nude", "bacchetta"]
const PESANTI := ["spadone", "bipenne"]


static func famiglia(arma: String) -> String:
	return FAMIGLIA_DI.get(arma, "spada")


static func dote_mano(mano: String) -> String:
	return MANO.get(mano, "")


static func colpi(fam: String, mano: String) -> Array:
	# ...e ha un colpo in più (lo stesso del primo).
	var lista: Array = (FAMIGLIE[fam]["colpi"] as Array).duplicate(true)
	if dote_mano(mano) == "doppia":
		lista.insert(1, (lista[0] as Dictionary).duplicate())
		for c: Dictionary in lista:
			for chiave: String in ["t", "da", "a"]:
				c[chiave] = float(c[chiave]) * DOPPIA_VELOCITA
	return lista


# Controllo da capo (riga 29: "altre mosse per arma, una per famiglia, vengono con le armi trovate nel sogno"): giù +
# Attacca da terra. Si sblocca trovando un'arma di quella famiglia (oltre a quelle di partenza); col bot e nelle prove c'è
# sempre. Stesso colpo di sempre (stessa finestra e stesso _colpisci) con numeri suoi; costa stamina.
const SPECIALI := {
	"spada": {"nome": "Affondo", "d": 2, "t": 0.44, "da": 0.14, "a": 0.26, "p": 66.0, "h": 30.0, "passo": 260.0, "spinta": 200.0},
	"ascia": {"nome": "Spaccaguardia", "d": 2, "t": 0.52, "da": 0.2, "a": 0.32, "p": 44.0, "h": 52.0, "passo": 80.0, "spinta": 260.0,
			"rompe": true, "stordisce": 0.5},
	"pugnale": {"nome": "Passo dell'ombra", "d": 1, "t": 0.26, "da": 0.04, "a": 0.18, "p": 36.0, "h": 40.0, "passo": 320.0,
			"spinta": 60.0, "stordisce": 0.3},
	"spadone": {"nome": "Mulinello", "d": 2, "t": 0.62, "da": 0.18, "a": 0.44, "p": 72.0, "h": 70.0, "passo": 60.0, "spinta": 420.0,
			"rompe": true},
	"bipenne": {"nome": "Schianto", "d": 3, "t": 0.74, "da": 0.34, "a": 0.46, "p": 60.0, "h": 50.0, "passo": 40.0, "spinta": 300.0,
			"rompe": true, "stordisce": 1.0},
	"bastone": {"nome": "Spinta", "d": 1, "t": 0.4, "da": 0.12, "a": 0.26, "p": 54.0, "h": 52.0, "passo": 40.0, "spinta": 520.0,
			"stordisce": 0.4},
	"bacchetta": {"nome": "Scintilla", "d": 1, "t": 0.32, "da": 0.08, "a": 0.22, "p": 40.0, "h": 46.0, "passo": 40.0, "spinta": 160.0,
			"stordisce": 0.7},
	"mani_nude": {"nome": "Calcio", "d": 1, "t": 0.36, "da": 0.1, "a": 0.24, "p": 38.0, "h": 40.0, "passo": 60.0, "spinta": 380.0},
	"arco": {"nome": "Colpo di legno", "d": 1, "t": 0.36, "da": 0.1, "a": 0.24, "p": 38.0, "h": 44.0, "passo": 40.0, "spinta": 400.0},
	"balestra": {"nome": "Colpo di calcio", "d": 1, "t": 0.38, "da": 0.1, "a": 0.26, "p": 36.0, "h": 44.0, "passo": 40.0, "spinta": 420.0},
}
const STAMINA_SPECIALE := 22.0


static func speciale(fam: String) -> Dictionary:
	# La mossa speciale della famiglia, se è sbloccata (vuoto altrimenti).
	if not SPECIALI.has(fam) or not speciale_sbloccata(fam):
		return {}
	var c: Dictionary = (SPECIALI[fam] as Dictionary).duplicate()
	c["speciale"] = String(c["nome"])
	return c


static func speciale_sbloccata(fam: String) -> bool:
	if Dispositivo.bot_attivo or Dispositivo.in_prova:
		return true
	for id: String in Crescita.sbloccati:
		if famiglia(id) == fam and not Crescita.BASE_SBLOCCATI.has(id):
			return true
	return false


static func attuali() -> Dictionary:
	# L'arma che si ha in mano adesso, con tutto quello che serve per combattere.
	var arma: String = Equipaggiamento.indossati.get("arma", "spada_viandante")
	var mano: String = Equipaggiamento.mano_sinistra()
	var fam := famiglia(arma)
	var dati: Dictionary = (FAMIGLIE[fam] as Dictionary).duplicate()
	dati["famiglia"] = fam
	dati["mano"] = dote_mano(mano)
	dati["colpi"] = colpi(fam, mano)
	if Crescita.evoluzione(fam) >= 1:
		# Riga 29: arma evoluta con l'uso: un colpo finale in fondo alla combinazione, più forte e un po' più lento.
		var finale: Dictionary = ((dati["colpi"] as Array)[-1] as Dictionary).duplicate()
		finale["d"] = int(finale["d"]) + 1
		finale["t"] = float(finale["t"]) + 0.06
		finale["spinta"] = float(finale.get("spinta", 80.0)) * 1.5
		finale["finale"] = true
		(dati["colpi"] as Array).append(finale)
	return dati


static func tempo_carica(fam: String) -> float:
	var t := CARICA_RAPIDE if RAPIDE.has(fam) else (CARICA_LENTE if LENTE.has(fam) else CARICA_MEDIE)
	return t * (0.75 if Crescita.evoluzione(fam) >= 2 else 1.0)   # riga 29: evoluta due volte carica prima


static func colpo_caricato(dati: Dictionary, k: float) -> Dictionary:
	# Il colpo pesante: l'ultimo colpo della famiglia, più lungo e più forte; a carica piena +1 danno, stordisce
	# e rompe le parate (a metà carica le rompe solo se l'arma lo fa già: tenere il tasto un attimo non basta).
	var lista: Array = dati.get("colpi", FAMIGLIE["spada"]["colpi"])
	var c: Dictionary = (lista[-1] as Dictionary).duplicate()
	var piena := k >= 1.0
	if piena:
		c["d"] = int(c["d"]) + 1
		c["stordisce"] = maxf(0.8, float(c.get("stordisce", 0.0)))
		c["rompe"] = true
	c["passo"] = float(c["passo"]) * 1.4
	c["spinta"] = float(c["spinta"]) * 1.4
	c["p"] = float(c["p"]) + 6.0
	c["caricato"] = true
	c["piena"] = piena
	return c


static func peso(fam: String, caricato: bool = false) -> String:
	if caricato or PESANTI.has(fam):
		return "pesante"
	return "leggero" if LEGGERE.has(fam) else "medio"


static func descrizione(arma: String, mano: String) -> String:
	var fam := famiglia(arma)
	var testo := "%s — %s Tieni premuto Attacca per un colpo caricato." % [FAMIGLIE[fam]["nome"], FAMIGLIE[fam]["dote"]]
	match dote_mano(mano):
		"scudo":
			testo += " Scudo: Schiva da fermo para i colpi da davanti."
		"doppia":
			testo += " Seconda arma: un colpo in più, più veloce."
	return testo
