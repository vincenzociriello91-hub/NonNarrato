class_name Scelte
extends RefCounted
# Riga 46c (spunti da This War of Mine, Vincenzo 01/12/2026): scelte morali senza punti né premi dichiarati.
# - Chi scappa ferito (Nemico.in_fuga) si può lasciare andare (tornerà coi compagni) o finire (crudeltà).
# - I viandanti feriti nel sogno chiedono un sorso: aiutarli, ignorarli o derubarli; la memoria li ricorda.
# - Le leggende da salvare si possono anche derubare (Ospite).
# La crudeltà lascia il segno: frasi del risveglio, diario (riga 46d), umore degli ospiti, una pagina del finale.
# Niente numeri a schermo: chi gioca vede solo le conseguenze. Col bot niente (la storia è di chi gioca).

const CRUDELTA_SOGLIE := [2, 5, 10]   # livelli 1, 2, 3
const UMORE_PER_CRUDELTA := -8
const VIANDANTE_PROBABILITA := 0.5     # in un sogno su due un viandante ferito nella stanza di prova
const POSTI_VIANDANTE := [Vector2(250, 480), Vector2(2785, 480), Vector2(960, 480)]
const MONETE_RUBATE := 8
const DONO_VIANDANTE := 4              # materiali che il viandante aiutato lascia nel rifugio (il sogno dopo)


static func attive() -> bool:
	return not Dispositivo.bot_attivo


static func livello() -> int:
	Crescita.carica()
	var l := 0
	for s: int in CRUDELTA_SOGLIE:
		if Crescita.crudelta >= s:
			l += 1
	return l


static func crudele(quanto: int, perche: String) -> void:
	if not attive():
		return
	var prima := livello()
	Crescita.crudelta += quanto
	Ospiti.a_tutti(UMORE_PER_CRUDELTA * quanto)
	Rapporto.conta("scelte_crudeli")
	Rapporto.conta("crudelta_" + perche)
	if livello() > prima:
		Crescita.momento_cupo = true   # riga 46d: il primo passo di un nuovo gradino si vede a carboncino
	Crescita.salva()


static func pietosa(perche: String) -> void:
	if not attive():
		return
	Crescita.misericordia += 1
	Rapporto.conta("scelte_pietose")
	Rapporto.conta("pieta_" + perche)
	Crescita.salva()


static func ucciso_chi_scappava() -> void:
	crudele(1, "fuggiasco")


static func risparmiato() -> void:
	pietosa("fuggiasco")


static func frase_del_risveglio() -> String:
	# Il Non Narrato si sveglia e ricorda quello che ha fatto (dati/testi.json "risvegli", per livello).
	var righe: Array = Dialogo.testi().get("risvegli", [])
	var l := livello()
	return String(righe[l]) if l < righe.size() else ""


static func pagina_del_finale() -> String:
	var righe: Array = Dialogo.testi().get("finale_crudelta", [])
	var l := livello()
	return String(righe[l]) if l < righe.size() else ""


# ------------------------------------------------------------------ viandanti

static func quaderno_viandanti() -> Dictionary:
	return Memoria.quaderno("viandanti")


static func viandante_in_questo_sogno(numero_sogno: int) -> bool:
	return absi(hash(numero_sogno * 4271 + 9)) % 1000 < int(VIANDANTE_PROBABILITA * 1000.0)


static func posto_viandante(numero_sogno: int) -> Vector2:
	return POSTI_VIANDANTE[absi(hash(numero_sogno * 31 + 5)) % POSTI_VIANDANTE.size()]


static func viandanti_hanno_paura() -> bool:
	# Chi deruba i viandanti si fa una fama: quelli dopo non si fidano.
	return int(quaderno_viandanti().get("derubati", 0)) > int(quaderno_viandanti().get("aiutati", 0))


static func aiuta_viandante(g: Giocatore) -> bool:
	if g == null or g.fiasche <= 0:
		return false
	g.fiasche -= 1
	g.armi_cambiate.emit()
	var q := quaderno_viandanti()
	q["aiutati"] = int(q.get("aiutati", 0)) + 1
	Crescita.dono_in_arrivo += DONO_VIANDANTE
	pietosa("viandante")
	Crescita.salva()
	Memoria.salva()   # revisione 62 (02 C-03): il quaderno dei viandanti
	return true


static func deruba_viandante(g: Giocatore) -> void:
	if g != null:
		g.monete += MONETE_RUBATE
		g.armi_cambiate.emit()
	var q := quaderno_viandanti()
	q["derubati"] = int(q.get("derubati", 0)) + 1
	crudele(2, "viandante")
	Memoria.salva()


static func ritira_dono() -> int:
	# Nel rifugio: quello che i viandanti aiutati hanno lasciato davanti alla porta.
	Crescita.carica()
	var n := Crescita.dono_in_arrivo
	if n > 0:
		Crescita.materiali += n
		Crescita.dono_in_arrivo = 0
		Crescita.salva()
	return n
