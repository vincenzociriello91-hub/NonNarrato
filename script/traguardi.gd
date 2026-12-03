class_name Traguardi
extends RefCounted
# Riga 45 (fase 14.7): traguardi e statistiche senza rete. Ogni traguardo si legge da ciò che il gioco già ricorda
# (Memoria, Crescita); quelli raggiunti restano in user://traguardi.cfg. Principale li controlla ogni tanto.

const ELENCO := [
	["primo_sangue", "Primo sangue", "Batti il primo nemico"],
	["cento_ossa", "Cento ossa", "Riporta a dormire cento Sepolti"],
	["fede_infranta", "La Fede infranta", "Batti La Penitenza"],
	["tre_sigilli", "Tre simboli", "Trova i tre frammenti della porta"],
	["il_nome", "Il Nome", "Batti il Custode del Nome"],
	["fine_del_sogno", "Fine del sogno", "Vedi un finale"],
	["leggenda", "Leggenda", "Fai parlare di te i nemici"],
	["nemesi_a_riposo", "Riposa in pace", "Manda una nemesi a riposo per sempre"],
	["esecutore", "Giustiziere", "Trenta esecuzioni"],
	["cresciuto", "Cresciuto", "Arriva al livello 10"],
]

static var raggiunti: Array = []
static var _caricati := false


static func carica() -> void:
	if _caricati:
		return
	_caricati = true
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, Salvataggio.file("traguardi.cfg")) == OK:
		raggiunti = cfg.get_value("traguardi", "raggiunti", [])


static func _salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("traguardi", "raggiunti", raggiunti)
	Salvataggio.scrivi_cfg(cfg, Salvataggio.file("traguardi.cfg"))


static func battuti_totali() -> int:
	var n := 0
	for t: String in Memoria.battuti_per_tipo:
		n += int(Memoria.battuti_per_tipo[t])
	return n


static func vale(id: String) -> bool:
	match id:
		"primo_sangue":
			return battuti_totali() >= 1
		"cento_ossa":
			return int(Memoria.battuti_per_tipo.get("scheletro", 0)) >= 100
		"fede_infranta":
			return Crescita.sigilli.has("penitenza")
		"tre_sigilli":
			return Crescita.sigilli.has("sigillo_cripta") and Crescita.sigilli.has("sigillo_sotto") and Crescita.sigilli.has("sigillo_torre")
		"il_nome":
			return Crescita.sigilli.has("custode")
		"fine_del_sogno":
			return not Crescita.finali.is_empty()
		"leggenda":
			return Memoria.leggenda() >= 1
		"nemesi_a_riposo":
			return not Memoria.cronaca.is_empty()
		"esecutore":
			return Memoria.esecuzioni_totali >= 30
		"cresciuto":
			return Crescita.livello >= 10
	return false


static func controlla() -> Array:
	# I traguardi appena raggiunti (si segnano una volta sola). Col bot e nelle prove no: sono di chi gioca.
	carica()
	var nuovi: Array = []
	if Dispositivo.bot_attivo or Dispositivo.in_prova:
		return nuovi
	for v: Array in ELENCO:
		if not raggiunti.has(v[0]) and vale(String(v[0])):
			raggiunti.append(v[0])
			nuovi.append(v[1])
	if not nuovi.is_empty():
		_salva()
	return nuovi


static func statistiche() -> String:
	carica()
	return "Sogni vissuti: %d · Nemici battuti: %d · Nemesi a riposo: %d · Esecuzioni: %d\nLivello: %d · Sigilli: %d · Finali visti: %d · Traguardi: %d di %d" % [
			Memoria.sogni, battuti_totali(), Memoria.cronaca.size(), Memoria.esecuzioni_totali, Crescita.livello,
			Crescita.sigilli.size(), Crescita.finali.size(), raggiunti.size(), ELENCO.size()]


static func elenco_testo() -> String:
	carica()
	var righe: Array = []
	for v: Array in ELENCO:
		# Revisione 62d: quelli non ancora presi non svelano nomi e segreti.
		righe.append(("◆ %s: %s" % [String(v[1]), String(v[2])]) if raggiunti.has(v[0]) else "◇ ???")
	return "\n".join(righe)
