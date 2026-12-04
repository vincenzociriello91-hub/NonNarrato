extends "res://script/principale/vista.gd"
# Principale: viaggio: rifugio, spedizioni, livelli, area segreta, morte, finale.

var stanza: Stanza
var sogno := 1
var titolo: Titolo
var dialogo: Dialogo   # riga 35: riquadro dei dialoghi e introduzione

var _velo: ColorRect
var _scritta_velo: Label
var _in_transizione := false
var _ultima_ondata := -1
func mostra_titolo() -> void:
	# Il gioco resta in pausa dietro, in penombra; la musica continua a pieno volume.
	Partita.attiva = false
	get_tree().paused = true
	Suoni.imposta_tensione(0)
	hud.visible = false
	hud.in_pausa(true)
	titolo.mostra()
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 0.45, 0.8)
	Rapporto.evento("titolo", {"partita": Partita.descrizione()})


func nuovo_sogno() -> void:
	await _entra(false)


func _entra(riprendi: bool) -> void:
	if _in_transizione:
		return
	_in_transizione = true
	titolo.nascondi()
	await _vela(0.3)
	var frase := "Il Dormiente ti sogna."
	var prima_volta := false   # riga 35: il primissimo sogno comincia con l'introduzione
	# Revisione 62 (grave 2): entrando dal titolo la scena riparte pulita; rifugio e altare li rimette il salvataggio.
	in_rifugio = false
	in_area_segreta = false
	_ritorno = {}
	punto_riposo = null
	# Revisione 62 (01 C-06): anche a ondate finite si riprende lo stesso sogno (prima ne partiva uno nuovo).
	if riprendi and Partita.esiste():
		sogno = int(Partita.dati.get("sogno", 1))
		# Riga 36: si riprende dal livello raggiunto (salvataggio a metà mondo).
		mondo_attuale = int(Partita.dati.get("mondo", 0))
		livello_attuale = int(Partita.dati.get("livello", 0))
		if not Percorso.esiste(mondo_attuale, livello_attuale):
			mondo_attuale = 0
			livello_attuale = 0
		seme_livello = int(Partita.dati.get("seme", 0))
		livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
		var spedizione := String(Partita.dati.get("spedizione", ""))   # revisione 62 (01 C-05): si era in spedizione
		if spedizione != "":
			var l := Luoghi.costruisci(spedizione, sogno * 100 + 7, true)
			if not l.is_empty():
				livello_attivo = l
		if bool(Partita.dati.get("rifugio", false)):
			vai_al_rifugio(false)   # riga 42: si era nel rifugio (grave 1: riprendere non fa passare un'altra notte)
		else:
			_nuova_stanza(clampi(int(Partita.dati.get("ondata", 1)), 1, Stanza.ONDATE))
			if livello_attivo.has("spedizione"):
				stanza.ondate_attive = false
			if bool(Partita.dati.get("completato", false)):
				stanza.sogno_completato = true
				stanza.set("_penitenza_chiamata", true)
		area_finita_nel_sogno = int(Partita.dati.get("area_finita", -1))
		var r: Variant = Partita.dati.get("riposo", [])
		if r is Array and (r as Array).size() == 2:
			punto_riposo = Vector2(float(r[0]), float(r[1]))   # riga 41: l'altare resta anche dopo un'altra ripresa
		Partita.applica(stanza)
		frase = "Il Dormiente ti sogna ancora."
	else:
		# Nuovo sogno (o quello salvato era già finito): come rinascere, i nemici ricordano.
		# Revisione 62 (scelta 3): introduzione e numero del sogno sono del posto di salvataggio; la memoria dei nemici è una sola.
		prima_volta = not Partita.esiste() and not Crescita.introduzione_vista and not Dispositivo.bot_attivo and not Dispositivo.in_prova
		_al_primo_livello()
		if Partita.esiste() or Memoria.sogni > 0:
			Memoria.nuovo_sogno()
		sogno = int(Partita.dati.get("sogno", Crescita.ultimo_sogno)) + 1 if Partita.esiste() or Crescita.ultimo_sogno > 0 else 1
		_nuova_stanza()
		var sussurri: Array = Dialogo.testi().get("sussurri", [])
		if not sussurri.is_empty() and not prima_volta:
			frase = String(sussurri[sogno % sussurri.size()])   # riga 52: più storia, una frase diversa a ogni sogno
	if prima_volta:
		Crescita.introduzione_vista = true
		Crescita.salva()
		await dialogo.introduzione()
	Rapporto.evento("partita", {"riprende": riprendi, "sogno": sogno, "ondata": stanza.ondata})
	get_tree().paused = false
	hud.visible = true
	hud.in_pausa(false)
	Partita.attiva = true
	_ultima_ondata = stanza.ondata
	Partita.salva(self)
	var tw2 := create_tween()
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	hud.messaggio(frase, 2.4)
	await tw2.finished
	if prima_volta:
		await dialogo.mostra(Dialogo.dialogo("primo_risveglio"))
	_in_transizione = false


func _scena_di_partenza() -> void:
	_al_primo_livello()
	in_rifugio = false
	in_area_segreta = false
	_ritorno = {}
	punto_riposo = null


func _al_primo_livello() -> void:
	mondo_attuale = 0
	livello_attuale = 0
	seme_livello = 0
	livello_attivo = {}


func vai_al_rifugio(passa_la_notte: bool = true, come: String = "morte") -> void:
	# Riga 42: il rifugio fra un sogno e l'altro (dopo una morte di chi gioca). Niente ondate: si cresce, si legge il
	# diario, si parla con chi è stato salvato, e dal portale si sceglie il mondo da cui ripartire.
	in_rifugio = true
	in_area_segreta = false
	_ritorno = {}
	var notizie: Array = []
	var notte := {}
	if passa_la_notte and not Dispositivo.in_prova:   # le prove chiamano Rifugio.notte_passata da sé (a caso cambierebbe i materiali)
		notte = Rifugio.notte_passata()   # riga 47a: passa una notte; a volte qualcosa visita il rifugio
		notizie.append("Notte %d al rifugio." % int(notte["notte"]))
		if String(notte["testo"]) != "":
			notizie.append(String(notte["testo"]))
	# Riga 62c: l'ora dell'arrivo e ciò che è successo (giornata e frasi degli ospiti); la notte prima della stanza, così
	# il rifugio si costruisce com'è dopo la notte (letti, ragnatele).
	Rifugio.entra(come if passa_la_notte else "", notte)
	livello_attivo = Livello.costruisci(Rifugio.definizione(), 0)   # riga 46a: com'è adesso (riparazioni)
	_nuova_stanza()
	stanza.ondate_attive = false
	var dono := Scelte.ritira_dono()   # riga 46c: i viandanti aiutati lasciano qualcosa davanti alla porta
	if dono > 0:
		notizie.append("Davanti alla porta qualcuno ha lasciato %d materiali. Un viandante ricorda." % dono)
	if not notizie.is_empty():
		get_tree().call_group("hud", "messaggio", " ".join(notizie), 4.0)


func parti_in_spedizione(id: String) -> void:
	# Riga 47b: una spedizione breve dalla mappa dei sogni. L'uscita in fondo riporta al rifugio (torna_al_rifugio).
	if _in_transizione or not in_rifugio:
		return
	var l := Luoghi.costruisci(id, sogno * 100 + 7)
	if l.is_empty():
		return
	_in_transizione = true
	await _vela(0.5)
	in_rifugio = false
	punto_riposo = null   # revisione 62 (05 C-03)
	Luoghi.visita(id)
	livello_attivo = l
	_scritta(String(Luoghi.cerca(id).get("nome", "")))
	_nuova_stanza(Luoghi.ondata_iniziale())   # più notti sono passate, più forti partono i nemici
	stanza.ondate_attive = false
	Crescita.scrivi_diario("Sono sceso in %s." % String(Luoghi.cerca(id).get("nome", "")).to_lower())
	await _togli_velo(1.0)


func torna_al_rifugio() -> void:
	# Riga 47a: da un altare del riposo si torna al rifugio senza morire. Lo zaino arriva a casa, le monete restano;
	# il sogno finisce (come una morte: bisogni nuovi degli ospiti, reliquia e patti sciolti, una notte che passa).
	if _in_transizione or in_rifugio or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var monete := stanza.giocatore.monete
	Rifugio.deposita()
	await _vela(0.6)
	Crescita.scrivi_diario("Sono tornato al rifugio con le mie gambe, prima che il sogno mi prendesse.")
	sogno += 1
	Memoria.nuovo_sogno()
	punto_riposo = null
	_riparti_dal_primo_livello()
	_scritta("Torni al rifugio prima dell'alba.")
	vai_al_rifugio(true, "ritorno")
	stanza.giocatore.monete = monete
	stanza.giocatore.armi_cambiate.emit()
	if Partita.attiva:
		Partita.salva(self)
	Rapporto.conta("ritorni_al_rifugio")
	await _togli_velo(1.2)


func rifai_rifugio() -> void:
	# Riga 46a: una stanza riparata: il rifugio si rifà com'è adesso, chi gioca resta dov'era (con quello che aveva).
	if not in_rifugio or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	var g := stanza.giocatore
	var dove := g.global_position
	var verso := g.verso
	var porta := _cosa_porta(g)
	livello_attivo = Livello.costruisci(Rifugio.definizione(), 0)
	_nuova_stanza()
	stanza.ondate_attive = false
	var nuovo := stanza.giocatore
	nuovo.global_position = dove
	nuovo.verso = verso
	_porta_con_te(porta)


func parti_dal_rifugio(mondo: int) -> void:
	if _in_transizione or not in_rifugio:
		return
	_in_transizione = true
	var porta := _cosa_porta(stanza.giocatore) if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore) else {}
	await _vela(0.5)
	in_rifugio = false
	punto_riposo = null   # revisione 62 (05 C-03): gli altari valgono per il loro livello
	mondo_attuale = clampi(mondo, 0, maxi(0, Percorso.mondi().size() - 1))
	livello_attuale = 0
	seme_livello = sogno * 100
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_scritta(Percorso.nome(mondo_attuale, livello_attuale))
	_nuova_stanza()
	_porta_con_te(porta)   # scelta 1 di Vincenzo: le monete del rifugio partono con te
	Rapporto.conta("partenze_dal_rifugio")
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	await _togli_velo()


func passa_livello() -> void:
	# Riga 36: dal varco al livello dopo, dietro il velo col nome del livello. Chi gioca porta con sé vita, energia,
	# munizioni e arma; la memoria dei nemici segue da sola (Memoria). Dopo l'ultimo livello il sogno è finito: si
	# ricomincia dal primo, un sogno più avanti.
	if _in_transizione or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var g := stanza.giocatore
	var porta := _cosa_porta(g)
	var dopo := Percorso.prossimo(mondo_attuale, livello_attuale)
	Rifugio.deposita()   # riga 46a: superato un livello, i materiali dello zaino sono al sicuro
	await _vela(0.5)
	if dopo.x < 0:
		dopo = Vector2i(0, 0)
		sogno += 1
		Memoria.sogno_completato()
		Memoria.nuovo_sogno()
		porta = {"monete": porta["monete"]}   # sogno nuovo: si riparte da capo, le monete restano (si perdono solo morendo)
	mondo_attuale = dopo.x
	livello_attuale = dopo.y
	seme_livello = sogno * 100 + livello_attuale
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_scritta(Percorso.nome(mondo_attuale, livello_attuale), 0.0)
	var tw1 := create_tween()
	tw1.tween_property(_scritta_velo, "modulate:a", 1.0, 0.5)
	_nuova_stanza()
	_porta_con_te(porta)
	hud.messaggio(String(Percorso.livello(mondo_attuale, livello_attuale).get("nome", "")), 2.5)   # copre quello del varco
	punto_riposo = null   # gli altari valgono per il loro livello
	livelli_passati += 1
	Rapporto.conta("livelli_passati")
	Rapporto.evento("livello", {"mondo": mondo_attuale, "livello": livello_attuale, "sogno": sogno})
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	await tw1.finished
	await _togli_velo(1.2)


func entra_area_segreta(nome: String, porta: Vector2) -> void:
	# Riga 38: oltre la porta dei sigilli, un livello a parte (area segreta). Si ricorda da dove si viene per tornarci.
	if _in_transizione or in_area_segreta or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var g := stanza.giocatore
	_ritorno = {"mondo": mondo_attuale, "livello": livello_attuale, "seme": seme_livello, "porta": porta, "ondata": stanza.ondata,
			"completato": stanza.sogno_completato}
	_ritorno.merge(_cosa_porta(g))
	await _vela(0.5)
	_scritta("Oltre la porta dei sigilli")
	livello_attivo = Livello.costruisci(Livello.carica(nome), sogno * 100 + 77)
	livello_attivo["ritorno"] = true
	in_area_segreta = true
	_nuova_stanza()
	_porta_con_te(_ritorno)
	Rapporto.evento("area_segreta", {"nome": nome, "sogno": sogno})
	await _togli_velo()


func torna_dall_area_segreta() -> void:
	if _in_transizione or not in_area_segreta:
		return
	_in_transizione = true
	var porta := _cosa_porta(stanza.giocatore)
	await _vela(0.5)
	_scritta_velo.text = ""
	in_area_segreta = false
	mondo_attuale = int(_ritorno.get("mondo", 0))
	livello_attuale = int(_ritorno.get("livello", 0))
	seme_livello = int(_ritorno.get("seme", 0))
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_nuova_stanza(int(_ritorno.get("ondata", 1)))
	if bool(_ritorno.get("completato", false)):
		stanza.sogno_completato = true
		stanza.set("_penitenza_chiamata", true)
	if _ritorno.has("porta"):
		stanza.giocatore.position = (_ritorno["porta"] as Vector2) + Vector2(40, 0)
		stanza.giocatore.camera.reset_smoothing()
	_porta_con_te(porta)
	_ritorno = {}
	area_finita_nel_sogno = sogno   # si esce solo col boss battuto (l'uscita resta chiusa finché è vivo)
	await _togli_velo()


# Revisione 62 (grave 3, scelta 1 di Vincenzo): fra una stanza e l'altra dello stesso sogno si porta tutto ciò che chi
# gioca ha addosso: vita, energia, munizioni, monete, fiasche (si riempiono solo all'altare), pozioni in corso, rinascita.
func _cosa_porta(g: Giocatore) -> Dictionary:
	return {"vita": g.vita, "energia": g.energia, "munizioni": g.munizioni.duplicate(), "monete": g.monete, "fiasche": g.fiasche,
			"effetti": g.effetti.duplicate(true), "rinascita_usata": bool(g.get("_rinascita_usata")),
			"uccisi_reliquia": int(g.get("_uccisi_reliquia"))}   # revisione 62 (04 C-05): la reliquia conta per tutto il sogno


func _porta_con_te(d: Dictionary) -> void:
	if d.is_empty() or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	var nuovo := stanza.giocatore
	if d.has("vita"):
		nuovo.vita = clampi(int(d["vita"]), 1, nuovo.vita_massima())
		nuovo.energia = float(d["energia"])
		nuovo.munizioni = (d["munizioni"] as Dictionary).duplicate()
		nuovo.fiasche = clampi(int(d["fiasche"]), 0, nuovo.fiasche_massime())
		nuovo.effetti = (d["effetti"] as Dictionary).duplicate(true)
		nuovo.set("_rinascita_usata", bool(d["rinascita_usata"]))
	if d.has("uccisi_reliquia"):
		nuovo.set("_uccisi_reliquia", int(d["uccisi_reliquia"]))
	nuovo.monete = int(d.get("monete", nuovo.monete))
	nuovo.armi_cambiate.emit()


# I pezzi in comune dei cambi di stanza (la sequenza di ognuno resta scritta nella sua funzione): velo che si chiude,
# scritta sul nero, velo che si apre (con la scritta che sfuma) e fine del cambio.
func _vela(secondi: float) -> void:
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, secondi)
	await tw.finished


func _scritta(testo: String, alfa: float = 1.0) -> void:
	_scritta_velo.text = testo
	_scritta_velo.modulate.a = alfa


# Morendo o tornando al rifugio si ricomincia dal primo livello (a stanza di prova e primo livello non si tocca niente).
func _riparti_dal_primo_livello() -> void:
	if mondo_attuale != 0 or livello_attuale != 0 or in_area_segreta:
		in_area_segreta = false
		_ritorno = {}
		_al_primo_livello()


func _togli_velo(attesa: float = 0.8) -> void:
	var tw2 := create_tween()
	tw2.tween_interval(attesa)
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	await tw2.finished
	_in_transizione = false


func finale(nome: String, al_titolo: bool = true) -> void:
	# Riga 40: il finale scelto alla soglia: pagine sul nero, titoli di coda, poi il ciclo dopo (più duro) dal titolo.
	if _in_transizione:
		return
	_in_transizione = true
	await _vela(1.2)
	Rapporto.evento("finale", {"nome": nome, "sogno": sogno})
	await dialogo.mostra_pagine(Finale.pagine(nome))
	Finale.conclude(nome)
	Crescita.scrivi_diario("Ho visto un finale: %s." % String(Finale.FINALI.get(nome, nome)))
	_in_transizione = false
	if al_titolo:
		Partita.cancella()
		_al_primo_livello()
		mostra_titolo()
	else:
		var tw2 := create_tween()
		tw2.tween_property(_velo, "color:a", 0.0, 0.6)
		await tw2.finished


func ricomincia_stanza() -> void:
	# Stessa stanza da capo (per il bot), senza contare un nuovo sogno.
	_nuova_stanza()


func ricomincia_con_velo(testo: String = "") -> void:
	# Come ricomincia_stanza, ma dietro il velo nero con una scritta: senza, chi guardava il bot lo vedeva
	# "teletrasportarsi" all'inizio della stanza a ogni prova (segnalazione di Vincenzo del 26/11/2026).
	if _in_transizione:
		ricomincia_stanza()
		return
	_in_transizione = true
	await _vela(0.35)
	_scritta(testo, 1.0 if testo != "" else 0.0)
	ricomincia_stanza()
	await get_tree().create_timer(0.7).timeout
	var tw2 := create_tween()
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.3)
	tw2.parallel().tween_property(_velo, "color:a", 0.0, 0.4)
	await tw2.finished
	_in_transizione = false


func _nuova_stanza(ondata_iniziale: int = 1) -> void:
	if stanza != null:
		Suoni.stanza_tolta()
		stanza.queue_free()
	stanza = Stanza.new()
	Sogno.continua(sogno)   # riga 34; revisione 62 (01 C-09): riparte solo quando cambia il numero del sogno
	stanza.livello = livello_attivo
	stanza.ondata = ondata_iniziale   # riprendendo un sogno: i caduti tornano già con l'esperienza di quell'ondata
	mondo.add_child(stanza)
	stanza.giocatore.morto.connect(_su_morte)
	hud.collega(stanza, sogno)


var livello_attivo: Dictionary = {}   # livello costruito dai dati (fase 14.1); vuoto = la stanza di prova
var mondo_attuale := 0     # riga 36: dove si è nella strada della partita (Percorso)
var livello_attuale := 0
var seme_livello := 0
var livelli_passati := 0
var in_area_segreta := false   # riga 38
var in_rifugio := false   # riga 42
var punto_riposo: Variant = null   # riga 41: l'ultimo altare del riposo (Continua riparte da lì); morendo si perde
var _ritorno: Dictionary = {}
var area_finita_nel_sogno := -1   # revisione 62, scelta 7: battuto il Custode, la porta dei sigilli dorme fino al sogno dopo
func _su_morte() -> void:
	if _in_transizione:
		# Revisione 62 (06 C-07): morti durante un'altra transizione (dietro il velo): si aspetta che finisca, poi si
		# rinasce se è ancora quel giocatore e se è ancora a terra. Prima la morte si perdeva e restava a terra per sempre.
		var caduto: Giocatore = stanza.giocatore if is_instance_valid(stanza) else null
		while _in_transizione:
			await get_tree().process_frame
		if caduto == null or not is_instance_valid(caduto) or not is_instance_valid(stanza) or stanza.giocatore != caduto \
				or caduto.stato != Giocatore.Stato.MORTO:
			return
	_in_transizione = true
	var chi := ""
	if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore):
		var c: Variant = stanza.giocatore.get("_colpito_da")
		if c is Nemico and is_instance_valid(c):
			chi = (c as Nemico).nome_da_mostrare()
	var riassunto := Sogno.riassunto(chi)   # riga 34: le statistiche di fine sogno
	var del_bot := Dispositivo.bot_attivo or Dispositivo.in_prova   # revisione 62 (grave 10): deciso adesso, non dopo il velo
	# Riga 46d: la pagina della morte raccontata (chi, quanto, com'era il sogno).
	var com_era := {"nebbia": " C'era una nebbia che non lasciava vedere le mani.", "pioggia": " Pioveva, dentro la pietra.",
		"sangue": " Il cielo sanguinava.", "silenzio": " Non si sentiva niente, nemmeno il mio cuore."}
	Crescita.scrivi_diario("Sono caduto%s, dopo %d minuti.%s" % [" per mano di " + chi if chi != "" else "", int(Sogno.secondi() / 60.0),
			String(com_era.get(Sogno.meteo, ""))])
	sogno += 1
	Rapporto.evento("nuovo_sogno", {"sogno": sogno})
	await _vela(0.6)
	_scritta_velo.text = riassunto + "\n\nIl Dormiente ti sogna di nuovo."
	Memoria.nuovo_sogno()
	var frase := Scelte.frase_del_risveglio() if Scelte.attive() else ""   # riga 46c: il Non Narrato ricorda quello che ha fatto
	if frase != "":
		_scritta_velo.text += "\n" + frase
	var persi := 0 if del_bot and not Dispositivo.bot_attivo and not Dispositivo.in_prova else Rifugio.perdi_zaino()   # riga 46a (bot fermato nel velo: lo zaino di chi gioca non si tocca)
	if persi > 0:
		_scritta_velo.text += "\nNello zaino avevi %d materiali: sono rimasti laggiù." % persi
	var al_rifugio := not del_bot   # riga 42: chi gioca si risveglia nel rifugio
	punto_riposo = null   # riga 41: morendo si rinasce all'inizio del mondo, non all'altare
	_riparti_dal_primo_livello()   # riga 36: morendo si ricomincia dal primo livello (le prove e il bot non passano di qui)
	if al_rifugio:
		vai_al_rifugio()
	else:
		_nuova_stanza()
	stanza.giocatore.inginocchia(3.2)   # riga 13b: ci si risveglia in ginocchio, appoggiati alla spada; al primo comando ci si alza
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	var tw2 := create_tween()
	tw2.tween_property(_scritta_velo, "modulate:a", 1.0, 0.4)
	tw2.tween_interval(2.6)   # riga 34: il tempo di leggere le statistiche
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.7)
	await tw2.finished
	_in_transizione = false
