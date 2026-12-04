extends Node
# Prove automatiche, parte comune (riga 63, passo 4: test/prova.gd diviso in file; ogni file estende il precedente,
# quindi i controlli si chiamano fra loro per nome come prima). Qui: aiuti comuni e dati condivisi.

const AZIONI: Array[String] = ["sinistra", "destra", "su", "giu", "salta", "attacca", "rotola", "schiva", "tira", "cambia_arma"]

var _falliti := 0
var _saltati := 0   # revisione 62 (10 C-11): controlli che senza lo schermo vero (o senza Forward+) non si possono fare
var _cartella := ""
var _scatti := 0
var _principale: Node


func _g() -> Giocatore:
	return _principale.stanza.giocatore


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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
	for azione in AZIONI:
		Input.action_release(azione)


func _sposta(dove: Vector2, verso: int = 1) -> void:
	_rilascia_tutto()
	var g := _g()
	g.position = dove
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(4)
	await _tieni("destra" if verso > 0 else "sinistra", 2)
	await _fotogrammi(3)


func _verifica(nome: String, riuscita: bool, dettaglio: String = "") -> void:
	print("PROVA %s: %s %s" % ["ok" if riuscita else "FALLITA", nome, dettaglio])
	if not riuscita:
		_falliti += 1


func _salta(nome: String, motivo: String = "serve lo schermo vero") -> void:
	# Revisione 62 (10 C-11): un controllo che qui non si può fare lo si dice, e si conta nella riga finale.
	print("PROVA saltata (%s): %s" % [motivo, nome])
	_saltati += 1


func _scatta(nome: String) -> void:
	if _cartella == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_scatti += 1
	var immagine := get_viewport().get_texture().get_image()
	immagine.save_png(_cartella.path_join("%02d_%s.png" % [_scatti, nome]))


# ------------------------------------------------------------------ prova

func _aspetta_transizione(massimo: int = 400) -> void:
	for i in massimo:
		await get_tree().process_frame
		if not bool(_principale.get("_in_transizione")):
			return


func _bersaglio_colpi(tipo: String, dx: float) -> Nemico:
	# Un nemico fermo (senza cervello ma col suo corpo e la sua zona da colpire) davanti a chi gioca, rivolto verso di lui.
	var n := Nemico.new()
	n.tipo = tipo
	n.evocato = true   # niente esperienza né bottino: è solo un controllo
	n.position = _g().global_position + Vector2(dx, 0.0)
	n.verso = -1 if dx > 0.0 else 1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	n.set_physics_process(false)
	return n


func _prova_posti_propri(posto_vero: int) -> void:
	# Revisione 62 (scelta 3): ogni posto ha la sua introduzione e il suo numero del sogno, e ciò che il posto nuovo non
	# ha trovato (armi, armature) torna quello di partenza. La memoria dei nemici resta una sola.
	var aspetto := Equipaggiamento.stato()
	var arma_trovata := ""
	for id: String in Equipaggiamento.oggetti_del_posto("arma"):
		if not Crescita.BASE_SBLOCCATI.has(id):
			arma_trovata = id
			break
	if not Crescita.sbloccati.has(arma_trovata):
		Crescita.sbloccati.append(arma_trovata)
	Crescita.ultimo_sogno = 9
	Crescita.introduzione_vista = true
	Crescita.salva()
	Equipaggiamento.indossa("arma", arma_trovata)
	var sogni_memoria := Memoria.sogni
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Salvataggio.cambia_posto(3)
	var arma_base := String(Equipaggiamento.indossati["arma"]) == String(Equipaggiamento.PREDEFINITO["arma"])
	var nuovo := Crescita.ultimo_sogno == 0 and not Crescita.introduzione_vista and Memoria.sogni == sogni_memoria
	# Il numero del sogno del posto 3 cresce col suo salvataggio e resta anche se la partita si cancella.
	var attiva := Partita.attiva
	Partita.attiva = true
	var sogno_vero: int = _principale.sogno
	_principale.sogno = 4
	Partita.salva(_principale)
	_principale.sogno = sogno_vero
	Partita.attiva = attiva
	Partita.cancella()
	Crescita._caricata = false
	Crescita.carica()
	var contato := Crescita.ultimo_sogno == 4
	Salvataggio.cambia_posto(posto_vero)
	var tornato := Crescita.ultimo_sogno == 9 and Crescita.introduzione_vista
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Equipaggiamento.ripristina_stato(aspetto)
	_verifica("posti di salvataggio: introduzione, numero del sogno e armi trovate sono del posto (scelta 3)",
			arma_trovata != "" and arma_base and nuovo and contato and tornato,
			"arma %s base %s nuovo %s contato %s tornato %s" % [arma_trovata, arma_base, nuovo, contato, tornato])
