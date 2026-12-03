class_name Finale
extends RefCounted
# Riga 40 (fase 9.5): lo scheletro dei due finali. Il Sogno (finale normale) chiede i sigilli dei boss (mid boss e boss
# dei mondi), Il Dormiente (finale vero) anche quelli dei boss segreti. I sigilli richiesti si leggono da dati/boss.json:
# un boss nuovo col suo sigillo entra da solo nel conto. Finire il gioco apre il ciclo dopo (più difficile) e un aspetto.

const FINALI := {"sogno": "Il Sogno", "dormiente": "Il Dormiente"}
const VITA_PER_CICLO := 0.5     # nemici: +50% di vita a ogni ciclo
const CORSA_PER_CICLO := 0.08


static func sigilli_per(gradi: Array) -> Array:
	var elenco: Array = []
	var tutti := Boss.tutti()
	for tipo: String in tutti:
		var d: Dictionary = tutti[tipo]
		if String(d.get("grado", "")) in gradi and d.has("sigillo"):
			elenco.append(String(d["sigillo"]))
	return elenco


static func mancano(gradi: Array) -> Array:
	# Revisione 62 (scelta 4 di Vincenzo): contano i sigilli di questo ciclo: dopo un finale i boss vanno ribattuti.
	return sigilli_per(gradi).filter(func(s: String) -> bool: return not Crescita.sigilli_ciclo.has(s))


static func disponibili() -> Array:
	var elenco: Array = []
	if mancano(["mid", "boss"]).is_empty():
		elenco.append("sogno")
		if mancano(["segreto"]).is_empty():
			elenco.append("dormiente")
	return elenco


static func pagine(nome: String) -> Array:
	var t := Dialogo.testi()
	# Riga 46b: prima dei titoli di coda, una pagina per ogni leggenda incontrata (come è andata a finire).
	# Riga 46c: una pagina su quello che sei stato (la crudeltà, senza numeri).
	var tu: Array = [Scelte.pagina_del_finale()] if Scelte.pagina_del_finale() != "" else []
	return ((t.get("finali", {}) as Dictionary).get(nome, []) as Array) + tu + Ospiti.epiloghi() + (t.get("titoli_di_coda", []) as Array)


static func conclude(nome: String) -> void:
	# Il finale è visto: si ricorda, il ciclo dopo è più difficile, il colore del finale si può indossare.
	Crescita.carica()
	if not Crescita.finali.has(nome):
		Crescita.finali.append(nome)
	Crescita.ciclo += 1
	Crescita.sigilli_ciclo = []   # la soglia resta chiusa finché non si ribattono i boss del ciclo nuovo
	Crescita.salva()
	Equipaggiamento.sblocca_colore(Equipaggiamento.COLORE_FINALE)
	Rapporto.conta("finali_" + nome)


static func moltiplicatore_vita() -> float:
	return 1.0 + VITA_PER_CICLO * float(Crescita.ciclo)


static func moltiplicatore_corsa() -> float:
	return 1.0 + CORSA_PER_CICLO * float(Crescita.ciclo)
