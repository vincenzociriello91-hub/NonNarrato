extends "res://test/prove/storia.gd"
# Prove dei contatori usati dal bot e della consegna del rapporto al plugin Android.

# Il gioco vero produce i contatori. Il bot li legge dopo che attacco e proiettile sono già finiti.
func _prova_contatori_armi() -> void:
	var g := _g()
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")
	var munizioni_prima := g.munizioni.duplicate()
	var b := Bot.new()
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _sposta(Vector2(600, Stanza.PAVIMENTO))
	# Anche una partita che comincia con contatori già popolati deve partire da copertura zero.
	await _tocca("attacca")
	await _fotogrammi(60)
	Equipaggiamento.indossa("arma", "balestra")
	g.munizioni["dardi"] = 6
	await _tocca("tira")
	await _fotogrammi(60)
	var inizio := {}
	for famiglia: String in Armi.FAMIGLIE:
		inizio["attacchi_" + famiglia] = Rapporto.contatore("attacchi_" + famiglia)
	for arma: String in Giocatore.ORDINE_ARMI:
		inizio["tiri_" + arma] = Rapporto.contatore("tiri_" + arma)
	b.set("_armi_inizio", inizio)
	b.call("_aggiorna_copertura_armi")
	var zero: bool = inizio["attacchi_spada"] > 0 and inizio["tiri_dardi"] > 0 \
			and (b.get("_copertura") as Dictionary).is_empty()
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _tocca("attacca")
	await _fotogrammi(60)
	Equipaggiamento.indossa("arma", "balestra")
	await _tocca("tira")
	await _fotogrammi(60)
	b.call("_aggiorna_copertura_armi")
	b.call("_aggiorna_copertura_armi")
	var copertura: Dictionary = b.get("_copertura")
	_verifica("copertura armi: un attacco e un tiro registrati una volta, esclusi gli usi precedenti",
			zero and copertura == {"armi_da_mischia": {"spada": 1}, "armi_a_distanza": {"dardi": 1}},
			"inizio senza copertura %s, copertura %s" % [zero, copertura])
	b.free()
	Equipaggiamento.indossa("arma", arma_prima)
	g.munizioni = munizioni_prima


class PluginGameLoopDiProva extends RefCounted:
	var chiamate: Array[Dictionary] = []

	func chiudiGameLoop(rapporto: String, riuscito: bool) -> void:
		chiamate.append({"rapporto": rapporto, "riuscito": riuscito})


class BotGameLoopDiProva extends Bot:
	func _cresci() -> void:
		# La prova non completa una partita vera e non aggiunge una voce alla cronologia.
		pass


func _prova_chiudi_game_loop() -> void:
	# Sostituisce solo il destinatario Android. Usa la conclusione e il rapporto veri del bot.
	var plugin_prima := Dispositivo.plugin
	var nome_prima: String = Rapporto.get("_nome_file")
	var percorso_prima := Rapporto.ultimo_percorso
	var sezioni_prima: Dictionary = (Rapporto.get("_sezioni") as Dictionary).duplicate()
	Rapporto.set("_nome_file", "prova_game_loop.json")
	var plugin := PluginGameLoopDiProva.new()
	Dispositivo.plugin = plugin
	for caso: Array in [["bot", 0, true], ["bot", 1, false], ["bot_fermato", 0, false]]:
		var b := BotGameLoopDiProva.new()
		b.chiudi_alla_fine = false
		_principale.add_child(b)
		var motivo: String = caso[0]
		b.falliti = caso[1]
		plugin.chiamate.clear()
		await b.call("_concludi", motivo)
		var finale := FileAccess.get_file_as_string(Rapporto.ultimo_percorso)
		var dati: Variant = JSON.parse_string(finale)
		var consegna := plugin.chiamate[0] if plugin.chiamate.size() == 1 else {}
		_verifica("Game Loop: consegna il rapporto finale (%s, falliti %d)" % [motivo, caso[1]],
				dati is Dictionary and dati.get("bot", {}).get("motivo") == motivo and b.falliti == caso[1]
				and consegna.get("rapporto") == finale and consegna.get("riuscito") == caso[2],
				"chiamate %d, riuscito %s, falliti %d" % [plugin.chiamate.size(), consegna.get("riuscito"), b.falliti])
		b.free()
	Dispositivo.plugin = plugin_prima
	DirAccess.remove_absolute(Rapporto.CARTELLA.path_join("prova_game_loop.json"))
	Rapporto.ultimo_percorso = percorso_prima
	Rapporto.set("_nome_file", nome_prima)
	Rapporto.set("_sezioni", sezioni_prima)
