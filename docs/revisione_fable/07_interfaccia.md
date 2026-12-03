# Revisione 07 — interfaccia e disegno

STATO: COMPLETA (sola lettura; Godot non lanciato; nessun file del repository toccato).

## File

- Letti per intero: script/menu.gd, script/hud.gd, script/titolo.gd, script/avvio.gd, script/dialogo.gd, script/stile.gd,
  script/occhio.gd, script/mappa_sogni.gd, script/consigli.gd, script/lingua.gd, script/figura_viva.gd,
  script/sprite_animato.gd, script/effetti.gd, script/ombra.gd, script/profondita.gd, script/sfondo_3d.gd, script/npc.gd,
  script/ospite.gd, script/viandante.gd, shader/bagliore.gdshader, foschia.gdshader, luce_hdr.gdshader, nebbia.gdshader,
  palette.gdshader, vista.gdshader, dati/testi.json (struttura e chiavi, con uno script), dati/lingue/en.json (tutte le
  518 chiavi confrontate col codice con uno script).
- Letti in parte: script/principale.gd (solo pausa, titolo, `_entra`, finale, testo, collegamento HUD), script/impostazioni.gd (chiavi e
  ripristini), script/controlli.gd (riassegnazione, modo tocco), script/crescita.gd, script/postazione.gd, script/soglia.gd,
  script/giocatore.gd, script/nemico.gd, script/stanza.gd, script/bot.gd, test/prova.gd (solo i punti citati).
- Non letti: il resto del repository.

Numeri: 21 voci C (2 gravi, 5 medie, 14 minori), 22 voci P.

---

## Da correggere

### C-01  "Sposta i tasti a schermo" fa ripartire il gioco, e "Fatto" riapre il menu a gioco non in pausa
- Dove: script/menu.gd:228-231 (`_sposta_tasti`), script/hud.gd:710-715 (tasto "Fatto"), script/principale.gd:736-743 (`_riprendi`)
- Cosa: `_sposta_tasti` chiama `chiudi()`, che emette `chiuso`; `Principale._riprendi` toglie la pausa. Mentre si
  trascinano i tasti il gioco gira. "Fatto" chiama `menu.apri()` direttamente (non `_alterna_pausa`): il menu si apre ma
  `get_tree().paused` resta falso.
- Scenario / prova: in partita, pausa → Gioco → "Sposta i tasti a schermo": i nemici riprendono a muoversi e colpiscono
  mentre chi gioca trascina i tasti; premuto "Fatto" il menu copre lo schermo e la stanza continua dietro (si può morire
  col menu aperto). `HUD.process_mode = ALWAYS` nella modifica mostra che l'autore dava il gioco per fermo.
- Gravità: grave
- Certezza: certa (letti `chiudi`, `_riprendi`, `modifica_tasti`, `apri`)
- Proposta: in `_sposta_tasti` nascondere il menu senza emettere `chiuso` (un flag come `_al_titolo`), lasciando la
  pausa; "Fatto" riapre il menu com'è. Meglio un segnale `modifica_finita` dell'HUD collegato da Principale.

### C-02  Sul telefono ogni tocco vale due volte: dialoghi che saltano, pagine dell'introduzione e dei finali perse, tasti trascinati al doppio
- Dove: script/dialogo.gd:334-342 (`_input`), script/hud.gd:753-756 (`_unhandled_input`); project.godot non spegne
  `input_devices/pointing/emulate_mouse_from_touch` (di serie acceso: il bot ci conta per premere i pulsanti con
  `InputEventScreenTouch`, script/bot.gd:338-342)
- Cosa: su Android ogni tocco arriva due volte: come `InputEventScreenTouch` e come `InputEventMouseButton` simulato
  (e ogni trascinamento come `ScreenDrag` e come `MouseMotion` col tasto sinistro). `Dialogo._input` accetta tutti e
  due e chiama `avanza()` due volte; l'HUD chiama `sposta_tasto` due volte.
- Scenario / prova: (a) introduzione del primo avvio (7 pagine) e finali (`mostra_pagine`): un tocco = due pagine; le
  pagine 2, 4 e 6 non si vedono mai. (b) dialoghi: "primo tocco = riga intera, secondo = prossima" non vale: un tocco
  mentre il testo scorre completa la riga e passa subito alla seguente; su una battuta sola (quasi tutte le risposte
  della Velata) il tocco per finire la riga chiude il dialogo. (c) modifica dei tasti: il tasto si sposta del doppio del
  dito. Sul computer (solo mouse) e nelle prove non succede: la prova dei dialoghi chiama `d.avanza()` a mano.
- Gravità: grave
- Certezza: probabile (comportamento noto del motore, letto il codice; da vedere una volta sul telefono: contare le
  pagine dell'introduzione)
- Proposta: in tutti e due i punti ignorare gli eventi simulati (`event.device == InputEvent.DEVICE_ID_EMULATION`),
  oppure trattare solo `InputEventScreenTouch`/`ScreenDrag` quando `Controlli.touch` e solo il mouse altrimenti.

### C-03  La pausa non sa dei dialoghi: il menu si apre sopra un dialogo e chiudendolo il gioco riparte col dialogo aperto
- Dove: script/principale.gd:726-743 (`_alterna_pausa`, `_riprendi`), script/dialogo.gd:259-262, 291-300, 324-342; lo
  stesso per script/mappa_sogni.gd:29-35 e per l'introduzione (principale.gd:250)
- Cosa: `_alterna_pausa` e `_riprendi` non guardano `dialogo.in_corso()`, la scelta in corso o la mappa dei sogni:
  `_riprendi` mette sempre `paused = false`. In più `Dialogo._input` consuma ogni tocco anche quando sopra c'è il menu.
- Scenario / prova: (a) si parla con la Velata (gioco fermo), si preme Indietro/Esc/Start: si apre il menu; lo si chiude:
  la pausa sparisce, il dialogo è ancora a schermo, i nemici si muovono e colpiscono mentre Colpo/Salto/Afferra li
  consuma il dialogo. (b) col menu aperto sopra il dialogo ogni tocco sui pulsanti del menu lo prende il dialogo (lo fa
  avanzare): col tocco il menu non si usa; finite le battute `_chiudi` toglie la pausa col menu aperto. (c) primo avvio,
  durante l'introduzione: Indietro due volte = gioco che gira sotto il velo nero. (d) mappa dei sogni: uguale.
- Gravità: media
- Certezza: certa (nessun controllo di `dialogo` in `_pausa_da_utente`/`_alterna_pausa`)
- Proposta: in `_pausa_da_utente` non aprire il menu se c'è un dialogo, una scelta o la mappa (Indietro = `avanza()` o
  niente); in più `_riprendi` rimette la pausa com'era prima dell'apertura (ricordarla in `_alterna_pausa`).

### C-04  Riassegnazione dei tasti: l'ascolto non si annulla mai e accetta anche Esc, Start e i tasti di movimento
- Dove: script/menu.gd:249-268 (`_ascolta`, `riassegna_in_ascolto`), 900-908 (`chiudi`), 911-914 (`_input`); script/controlli.gd:237-267
- Cosa: `_ascolto` si azzera solo quando arriva un tasto o un pulsante. Non c'è modo di annullare: Esc (pausa), Start,
  F3, WASD, frecce e croce del controller vengono assegnati all'azione (non sono in `RIASSEGNABILI`, quindi niente
  scambio: il tasto fa due cose). Chiudendo il menu `_ascolto` resta pieno.
- Scenario / prova: (a) si tocca "Salto: …" e per annullare si preme Esc: Esc diventa anche Salto. (b) sul telefono
  senza tastiera si tocca una voce per sbaglio e si chiude il menu con Indietro; più avanti, col controller, si riapre
  il menu e il primo pulsante premuto (croce giù per scorrere, A per confermare) viene assegnato in silenzio a
  quell'azione e salvato in `user://comandi.cfg`. (c) toccando una seconda voce la prima resta scritta "premi il tasto…".
- Gravità: media
- Certezza: certa
- Proposta: azzerare `_ascolto` (e `_aggiorna_tasti()`) in `chiudi()`, `mostra_scheda()` e all'inizio di `_ascolta`;
  in `riassegna_in_ascolto` trattare `pausa`/`ui_cancel` come "annulla" e rifiutare i tasti già usati da azioni non
  riassegnabili (movimento, pausa, debug).

### C-05  "Sposta i tasti" dalla schermata iniziale: pannello invisibile e modo di modifica che resta acceso
- Dove: script/menu.gd:228-231, script/hud.gd:698-726, script/principale.gd:193 (`hud.visible = false` nel titolo)
- Cosa: dal titolo l'HUD è nascosto, quindi il pannello "+ − Ripristina Fatto" non si vede e "Fatto" non si può
  premere: `modifica` resta vero, `process_mode` resta ALWAYS, `_touch.visible` resta vero.
- Scenario / prova: titolo → Impostazioni → "Sposta i tasti a schermo": il menu si chiude e si torna al titolo senza
  niente. Poi "Continua": l'HUD torna visibile col pannello di modifica in mezzo allo schermo durante il gioco, i tasti a
  schermo visibili anche col controller, e ogni tocco sposta un tasto.
- Gravità: media
- Certezza: certa
- Proposta: dal titolo mostrare l'HUD per la durata della modifica e rinasconderlo a "Fatto" (o spegnere il pulsante
  quando `dal_titolo`); in ogni caso `modifica_tasti(false)` in `Principale._entra`.

### C-06  Nella modifica i tasti a schermo eseguono ancora la loro azione
- Dove: script/hud.gd:658-659 (`_aggiorna_touch`), 734-756 (`_unhandled_input`)
- Cosa: durante la modifica `TouchScreenButton` e leva restano attivi: il tocco che sceglie e trascina un tasto preme
  anche la sua azione.
- Scenario / prova: nella modifica si tocca "II" per spostarlo: parte l'azione `pausa`, `Principale._unhandled_input`
  apre il menu sopra la modifica. Toccando "Colpo" il personaggio attacca, trascinando a sinistra cammina.
- Gravità: media
- Certezza: probabile (`TouchScreenButton` non consuma l'evento; non provato sul telefono)
- Proposta: nella modifica togliere l'azione ai tasti (`p.action = ""`, rimessa a "Fatto") e nascondere la leva.

### C-07  Testi dei dialoghi ingranditi due volte con "Grandezza di testi e interfaccia"
- Dove: script/dialogo.gd:137-144 e 215-220 (`* k`, k = acc/testo), script/principale.gd:758-761 (`content_scale_factor = acc/testo`)
- Cosa: `acc/testo` ingrandisce già tutta l'interfaccia con `content_scale_factor`; il dialogo moltiplica un'altra volta
  i suoi caratteri (unico punto del gioco: grep di "acc/testo"). A 150% il testo è 2,25 volte, in un riquadro che in
  unità dell'interfaccia è diventato più piccolo.
- Scenario / prova: Accessibilità → 150%: carattere 37 in un riquadro alto circa 120 unità, di cui 66 sopra il testo:
  entra una riga, il resto esce sotto lo schermo. Nelle prove non si vede: `_applica_testo` non fa niente con `in_prova`.
- Gravità: media
- Certezza: probabile (letto il codice; non visto a schermo)
- Proposta: togliere `* k` da `_grandezze()` e dai pulsanti delle scelte (basta `content_scale_factor`).

### C-08  Il bot cancella i consigli imparati da chi gioca, e poi li segna imparati al suo posto
- Dove: script/consigli.gd:78-80 (`_su_impostazione` → `ricomincia`), 171-177 (contatori); script/bot.gd:2378
  (`Impostazioni.ripristina()`); script/impostazioni.gd:140-144; script/rapporto.gd:65, 177-182
- Cosa: `Impostazioni.ripristina()` emette `cambiata` per ogni chiave, anche "gioco/consigli" (già vera): `Consigli` la
  prende per "riaccesi" e azzera `user://consigli.cfg`. Il bot rimette impostazioni e aspetto, non i consigli. I contatori
  del rapporto valgono per tutta la sessione (bot compreso): al primo fotogramma di chi gioca le lezioni con un contatore
  (salti, attacchi, rotolate, tiri…) risultano "imparate".
- Scenario / prova: (a) chi ha imparato tutto lancia il bot: alla fine rivede "Trascina la leva…", "Tocca «Afferra»…".
  (b) installazione nuova, prima il bot poi si gioca: 10 lezioni su 13 non compaiono mai. (c) "Ripristina tutte le
  impostazioni" fa ricominciare i consigli anche se non erano spenti.
- Gravità: minore
- Certezza: certa
- Proposta: `ricomincia()` solo se il valore passa davvero da falso a vero; il bot salva e rimette `consigli.cfg`; i
  contatori si confrontano col valore che avevano all'uscita del bot.

### C-09  "Livello" della grafica: " + personalizzata" si accumula e non va più via
- Dove: script/menu.gd:1041-1044 (`_etichette_automatiche`)
- Cosa: a ogni `_carica_valori` la voce scelta riceve in coda " + personalizzata"; solo la voce 0 viene riscritta prima.
- Scenario / prova: "Alta", poi "Nebbia: No": la tendina dice "Alta + personalizzata"; a ogni altra impostazione (o
  cambio di profilo per il caldo, o arma cambiata) diventa "Alta + personalizzata + personalizzata…". Riscegliendo il
  livello i dettagli tornano automatici ma la voce resta sporca.
- Gravità: minore
- Certezza: certa
- Proposta: all'inizio di `_etichette_automatiche` `_riempi_scelta(_controlli["grafica/qualita"])`, poi la coda una volta.

### C-10  "Velocità del testo dei dialoghi" ha una casella "Auto" che non significa niente
- Dove: script/menu.gd:354 (`con_auto = true`), 1004-1012; script/dialogo.gd:313-318
- Cosa: "Auto" scrive -1; il dialogo moltiplica per -1: la riga resta vuota un attimo e poi compare tutta. Il cursore va
  al minimo e dice "×0.00". Copiato dalla riga di `gioco/dimensione_hud` (dove -1 è davvero "consigliata").
- Scenario / prova: Gioco → Interfaccia → spunta "Auto" accanto alla velocità del testo.
- Gravità: minore
- Certezza: certa
- Proposta: togliere `true` da quella chiamata; in `Dialogo` `maxf(0.25, velocita)` per chi ha già -1 salvato.

### C-11  La percentuale della "Modalità che aiuta" è quella dell'avvio del gioco
- Dove: script/menu.gd:472-473
- Cosa: il testo si calcola una volta alla nascita del menu; `Memoria.morti_con_aiuto` cresce a ogni morte.
- Scenario / prova: con l'aiuto acceso si muore cinque volte: il menu dice ancora "20%" (quella vera è 30%).
- Gravità: minore
- Certezza: certa
- Proposta: tenere il `CheckButton` e riscriverne il testo in `_testi_informativi()`.

### C-12  LB dalla pagina Aspetto, Mappa o Licenze salta alla scheda sbagliata
- Dove: script/menu.gd:925-927
- Cosa: lì `nomi.find(scheda)` vale -1: LB porta a `wrapi(-2, 0, 5)` = "Audio" invece dell'ultima scheda.
- Scenario / prova: controller, pagina "Aspetto e mosse", LB.
- Gravità: minore
- Certezza: certa
- Proposta: se `i < 0` partire da 0 per RB e dall'ultima per LB.

### C-13  I messaggi dell'HUD non hanno coda: quello nuovo cancella quello di prima
- Dove: script/hud.gd:964-982 (`messaggio`), script/principale.gd:180-181
- Cosa: `messaggio()` sostituisce testo e tween.
- Scenario / prova: due traguardi nello stesso controllo: il ciclo chiama `hud.messaggio` due volte, il primo non si vede
  mai. Lo stesso per "Un sigillo si spezza" del boss seguito dalla frase di una nemesi.
- Gravità: minore
- Certezza: certa
- Proposta: una coda corta in `Hud` (il prossimo parte quando il tween finisce), tetto 3-4 voci.

### C-14  Tasto trascinato oltre il bordo: lo spostamento salvato continua a crescere
- Dove: script/hud.gd:674-678 (`sposta_tasto`), 622-626
- Cosa: `sposta` si somma senza limiti; il limite c'è solo sulla posizione disegnata.
- Scenario / prova: si trascina contro il bordo per altri 300 px: per riportarlo indietro bisogna prima "recuperarli".
- Gravità: minore
- Certezza: certa
- Proposta: dopo `_disponi()` ricalcolare `sposta` dalla posizione effettiva.

### C-15  Didascalie: la riga vecchia in uscita conta ancora e ne fa togliere una buona
- Dove: script/hud.gd:885-907
- Cosa: `queue_free` lascia la didascalia figlia fino a fine fotogramma; il ciclo "al massimo 3" la conta.
- Scenario / prova: [A, B, C] a schermo, torna il suono di C: restano B e C' invece di A, B, C'.
- Gravità: minore
- Certezza: certa
- Proposta: `_didascalie.remove_child(vecchia)` prima di `queue_free()`.

### C-16  Il tavolo del rifugio apre il menu senza mettere in pausa
- Dove: script/postazione.gd:126-127, script/principale.gd:726-734
- Cosa: `menu.apri()` senza `paused = true` e senza `hud.in_pausa(true)`: il gioco gira dietro il menu e i tasti a
  schermo restano attivi sotto (leggono i tocchi in `_input`, non dalla GUI).
- Scenario / prova: rifugio, tavolo, col tocco: premendo le voci del menu nella zona dei tasti il personaggio salta,
  colpisce o cammina via dietro il menu.
- Gravità: minore
- Certezza: probabile (fuori dalla mia zona: letta solo quella riga)
- Proposta: un solo ingresso in Principale (`apri_menu()`: pausa + `hud.in_pausa` + `menu.apri`) per tavolo, "Fatto" e pausa.

### C-17  La frase sopra la testa dell'NPC resta a schermo per tutto il dialogo
- Dove: script/npc.gd:441-450 (`Vita._process`), 408-419 (`di`)
- Cosa: il codice che spegne la frase quando si apre un dialogo sta in `_process`, ma con chi gioca il dialogo mette in
  pausa l'albero: `Vita` (e il tween della scritta, figlia dell'HUD) si fermano. Funziona solo col bot e nelle prove.
- Scenario / prova: la Velata dice una frase, entro 3,5 s si preme "Parla": la frase resta ferma sopra la sua testa
  finché il dialogo non finisce.
- Gravità: minore
- Certezza: certa
- Proposta: `vita.zitto()` (uccide il tween e mette alfa 0) chiamato da `interagisci` di Npc, Ospite e Viandante.

### C-18  Cambiare posto di salvataggio fa sparire il titolo e sposta la selezione
- Dove: script/titolo.gd:200-202, 209-223
- Cosa: `_cambia_posto` richiama `mostra()`: colonna a trasparenza 0 e nuova dissolvenza di 0,8 s (tween non fermato),
  `riprendi_focus()` porta la selezione su Continua/Nuovo sogno.
- Scenario / prova: col controller, per arrivare al posto 3 bisogna tornare giù alla voce "Posto" dopo ogni pressione,
  e a ogni pressione il titolo lampeggia.
- Gravità: minore
- Certezza: certa
- Proposta: una funzione `_aggiorna_voci()` (testi, Continua, descrizione, occhio) usata da `mostra()` e da `_cambia_posto`.

### C-19  Inglese a metà: scritte costruite a pezzi che non si traducono
- Dove: script/consigli.gd:151-159 (i testi con `{azione}` sono chiavi di en.json ma vengono mostrati dopo `replace`,
  senza `tr()`); script/menu.gd:1018-1044 ("Automatico (%s)" sovrascrive la voce "Automatico" di 18 tendine), 251-257,
  271-333, 1055-1113, 1194-1227; script/npc.gd:143-268 e script/ospite.gd:145-184, script/viandante.gd:63-93 (nomi, scelte
  e battute scritte nel codice e assenti da en.json: "La Velata", "Niente", "Vieni al rifugio", "Derubalo"…);
  script/principale.gd:181 ("Traguardo: %s")
- Cosa: il motore traduce solo le scritte uguali a una chiave. Introduzione, primo risveglio e finali sono tradotti; i
  dialoghi degli NPC, i consigli con tastiera e controller, le voci "Automatico (…)" e tutti i testi informativi no.
- Scenario / prova: lingua English: i consigli col tocco sono in inglese, con tastiera o controller in italiano; le
  tendine della grafica dicono "Automatico (sì)"; la Velata parla italiano.
- Gravità: minore
- Certezza: certa (le 518 chiavi di en.json esistono tutte nel codice o nei dati; il difetto è l'altro verso)
- Proposta: `tr()` sui pezzi prima di comporli (Consigli: `tr(l[1])` poi `replace`; menu: `tr("Automatico (%s)") % …`);
  portare le battute degli NPC in dati/testi.json e in en.json.

### C-20  La ricompensa della Velata non fa salire di livello
- Dove: script/npc.gd:274-275
- Cosa: `Crescita.essenza += 50` invece di `Crescita.raccogli_essenza(50)`: il livello si calcola solo lì.
- Scenario / prova: missione compiuta con 30 essenza su 50: il menu mostra "essenza 80 su 50" e nessun punto finché non
  si raccoglie un'altra scheggia.
- Gravità: minore
- Certezza: certa
- Proposta: `Crescita.raccogli_essenza(50)` (salva già).

### C-21  Prove che non possono fallire sui difetti qui sopra
- Dove: test/prova.gd:8379-8390 (dialoghi: chiama `d.avanza()` a mano, mai un tocco vero: non vede C-02);
  test/prova.gd:10232-10236 (modifica dei tasti: chiama `hud.modifica_tasti` direttamente, mai dal menu: non vede C-01,
  C-05, C-06); script/principale.gd:760 (`acc/testo` non applicato nelle prove: non vede C-07)
- Cosa: le prove controllano la funzione, non il percorso di chi gioca.
- Scenario / prova: vedi le voci citate.
- Gravità: minore
- Certezza: certa
- Proposta: dialoghi con `Input.parse_input_event` (tocco e mouse simulato insieme); modifica dei tasti aperta dal
  pulsante del menu controllando `get_tree().paused`; una prova con `content_scale_factor` applicato.

---

## Da pulire

### P-01  Il menu si ricarica tutto anche da chiuso, a ogni impostazione o arma cambiata
- Dove: script/menu.gd:65-68 (segnali), 965-1001 (`_carica_valori`), 1055-1113 (`_testi_informativi`)
- Cosa: `_carica_valori` non guarda `aperto`: rifà tutti i controlli, bestiario, diario, inventario, traguardi, testi di
  ogni oggetto delle tendine.
- Scenario / prova: il tasto Arma in combattimento (`cambia_arma` → `Equipaggiamento.indossa` → `cambiato`) rifà tutto
  il menu; "Ripristina tutte le impostazioni" = 73 ricariche; ogni passo di un cursore = una ricarica completa.
- Proposta: uscire subito se `not aperto`; rifare i testi lunghi solo per la pagina visibile.

### P-02  Due dizionari con le stesse tendine degli oggetti
- Dove: script/menu.gd:38 (`_scelte_oggetto`), 1151 (`_oggetti_menu`), 536 e 550
- Proposta: tenerne uno.

### P-03  Codice morto nei file dell'interfaccia
- Dove: script/menu.gd:15 (`QUALITA`, mai letta), 1221 (`fatte`, calcolata e mai usata); script/lingua.gd:43
  (`traduci`, nessuna chiamata); script/figura_viva.gd:309 (`immagine_normali`, nessuna chiamata);
  script/mappa_sogni.gd:10-12 (`CARTA`, `INCHIOSTRO`, `ACCENTO`); script/hud.gd:353, 380-396, 585-586 (`_velo`: creato,
  messo in posizione, mai visibile), 345 e 827 (`_sogno`: scritto e mai letto), 425 (`outline_size` impostato due volte
  di fila); script/consigli.gd:52 (`font_color` sovrascritto alla riga dopo); script/occhio.gd:654-656 (`return` in fondo
  alla funzione)
- Scenario / prova: grep di ogni nome in script/, test/, strumenti/ (script con conteggio delle occorrenze).
- Proposta: togliere.

### P-04  Usate solo dalle prove (da tenere, ma segnate)
- Dove: script/hud.gd `raggio_tasto`, `testo_tasto`, `vita_pulsa`, `fiato_visibile`, `qualcuno_sotto_i_tasti`,
  `tasto_trasparenza`, `rettangoli`, `sovrapposizioni`, `fuori_schermo`, `scritte_tagliate`, `barre_scia`,
  `scelta_evidenziata`; script/dialogo.gd `riga_attuale`, `riga_completa`; script/occhio.gd `ingombro`, `forma_occhio`,
  `velo_bordo`, `riflessi_visti` (cresce senza limite: tenerne le ultime 8); script/npc.gd `frase_su_schermo`
- Proposta: raggrupparle in fondo a ogni file sotto un titolo "per le prove".

### P-05  Etichette e commenti vecchi
- Dove: script/menu.gd:445 e script/impostazioni.gd:64 ("Nitidezza di SGSR", "solo per sgsr": dalla riga 61 regola
  anche RCAS di FSR 1); script/menu.gd:1226 ("(%d/3)" fisso: usare la lunghezza del ramo); script/hud.gd:555
  (`SCALA_HUD_CONSIGLIATA` 1,45 mentre CLAUDE.md dice 1,3); script/stile.gd:5 ("colori presi dall'HUD": non sono più gli stessi)
- Proposta: allineare.

### P-06  `_scopri_sotto_i_tasti` a ogni fotogramma
- Dove: script/hud.gd:1007-1055, 1073-1074
- Cosa: col tocco, ogni fotogramma scorre nemici, interagibili (con `puo_interagire`), casse, rompibili e porte e
  converte ogni punto sullo schermo. Lo sbiadire avanza di 0,12 a fotogramma (a 120 FPS va al doppio).
- Proposta: ogni 4 fotogrammi e passo legato a `delta`.

### P-07  Il tasto "Fatto" cerca il gioco con `current_scene`
- Dove: script/hud.gd:713-715 (anche script/mappa_sogni.gd:28)
- Cosa: altrove l'HUD usa `get_parent()` (riga 1011) e CLAUDE.md vieta `current_scene` per trovare il gioco.
- Proposta: segnale `modifica_finita` (vedi C-01); la mappa come figlia del nodo che ha `schermo_da_mondo`.

### P-08  Colori e stili ripetuti fuori da `Stile`, con nomi uguali e valori diversi
- Dove: script/hud.gd:10-16 (`ARGENTO`, `TESTO`, `ACCENTO`, `OSSO`, `FONDO`) contro script/stile.gd:8-16 (`ARGENTO`
  0.6/0.58/0.64 contro 0.72/0.7/0.78; `TESTO` diverso; `CREMISI` contro `ACCENTO`); script/dialogo.gd:132 usa
  `Hud.ACCENTO`; script/menu.gd:134-138 (linguetta), 660-662 e 687-688 (interruttori); script/titolo.gd:138-147 (uno
  stile nuovo per ognuno dei 6 pulsanti); script/principale.gd:111
- Cosa: `0.2, 0.05, 0.07` (fondo della voce scelta) è scritto a mano in tre file.
- Proposta: l'HUD prende i colori da `Stile` (o `Stile.HUD_*`); un `Stile.voce_accesa()` condiviso.

### P-09  L'occhio compila 15 shader per 5 sorgenti
- Dove: script/occhio.gd:205-208, 224-227, 246-254
- Cosa: ogni `Occhio` (avvio, menu, titolo) crea i suoi `Shader.new()` con lo stesso codice: 15 compilazioni all'avvio.
- Proposta: cinque `static var` (come `FiguraViva._prepara_shader`), un `ShaderMaterial` per istanza.

### P-10  `Occhio.poligono` triangola due volte ogni forma a ogni fotogramma
- Dove: script/occhio.gd:794-799
- Cosa: `Geometry2D.triangulate_polygon` solo per sapere se riesce, poi `draw_colored_polygon` la rifà (circa otto
  poligoni da 26-64 punti per fotogramma per occhio visibile).
- Proposta: saltare la prova quando `_alto()` è sopra una soglia sicura, o disegnare coi triangoli già trovati.

### P-11  `Consigli._process` rifà tutto a ogni fotogramma
- Dove: script/consigli.gd:162-194
- Cosa: contatori del rapporto per ogni lezione non imparata, `_serve` (per "afferra" `g.cosa_vicina()`, già chiamata
  dall'HUD nello stesso fotogramma: hud.gd:1105; per "arrampica" `zona_scalabile`), `testo_di` con dieci `tasto_di`.
- Proposta: scelta della lezione ogni 0,25 s; `cosa_vicina()` calcolata una volta per fotogramma dal giocatore.

### P-12  Ombre dei corpi fermi ricalcolate a ogni fotogramma
- Dove: script/ombra.gd:156-220, 131-143
- Cosa: per ogni corpo (anche casse, barili, forzieri fermi) a ogni fotogramma: giro di tutte le luci accese con
  `is_ancestor_of`, ordinamento con una lambda, riscrittura di texture, regione, trasformazione e colore delle sagome.
  I `Raccoglibile` lanciano un raggio a ogni passo di fisica anche fermi a terra (righe 136-137).
- Proposta: per chi è "fermo" (stessa regola di `_physics_process`) rifare le sagome ogni `OGNI_FERMO`.

### P-13  Sfondo 3D sempre ridisegnato, anche in pausa e col menu aperto
- Dove: script/sfondo_3d.gd:40 (`UPDATE_ALWAYS`), 86-100
- Cosa: nebbia volumetrica, SSAO, bagliore (SDFGI in ultra) a ogni fotogramma anche col gioco in pausa dietro menu e
  titolo (immagine identica). Sul Pixel lo sfondo 3D costa 14 FPS: in pausa è solo calore.
- Proposta: `UPDATE_DISABLED` su `NOTIFICATION_PAUSED`, `UPDATE_ALWAYS` su `NOTIFICATION_UNPAUSED`.

### P-14  Sfondo 3D: modelli istanziati per ogni piano, una sfera e un materiale per ogni torcia
- Dove: script/sfondo_3d.gd:135-143 (`_modello`), 146-244, 213-223, 234-243
- Cosa: cinque `_modello` per piano (istanzia la scena, cerca la mesh, libera); ogni torcia e lanterna ha la sua
  `SphereMesh` e il suo `StandardMaterial3D` uguali agli altri (decine).
- Proposta: mesh in un dizionario `static`; una sfera/materiale per le torce e una per le lanterne.

### P-15  Profondità: materiale doppio e commento contrario al codice
- Dove: script/profondita.gd:127-130 (un `CanvasItemMaterial` additivo nuovo per raggio: è `Effetti.materiale_luminoso()`),
  170 e 178-184 ("cinque campioni, solo con raggio > 0": lo shader ne fa sempre cinque)
- Proposta: usare il materiale condiviso; `if (raggio > 0.0)` attorno ai quattro campioni in più.

### P-16  Vento delle braci di menu e titolo che gira per sempre
- Dove: script/stile.gd:266-268
- Cosa: tween a ciclo infinito su un nodo `PROCESS_MODE_ALWAYS`: cambia `gravity` del materiale a ogni fotogramma per
  tutta la partita, per menu e titolo, anche nascosti.
- Proposta: fermarlo e riprenderlo su `visibility_changed`.

### P-17  La vetrina del menu si ridisegna a menu chiuso
- Dove: script/figura_viva.gd:217-220, 595-623, 626-637; script/menu.gd:848-857
- Cosa: la figura dell'anteprima è collegata a `Equipaggiamento.cambiato` e `profilo_cambiato`: a ogni cambio d'arma in
  gioco rifà l'aspetto e chiede una foto 3D (192 px con SSAO) anche a menu chiuso.
- Proposta: a menu chiuso segnare "da rifare" e farlo in `Menu.apri()`.

### P-18  Uniform degli shader mai impostati dal codice
- Dove: shader/nebbia.gdshader:10 (`verso_il_basso`), shader/bagliore.gdshader:7 (`soglia`), shader/luce_hdr.gdshader:9-10
  (`soglia`, `forza`), shader/palette.gdshader:8-9 (`forza`, `retino`)
- Scenario / prova: grep di `set_shader_parameter("nome"` in script/: nessuna chiamata (valgono i valori di serie).
- Proposta: costanti, oppure lasciarli ma scriverlo nel commento.

### P-19  Uno shader del contorno per ogni colore
- Dove: script/effetti.gd:353-391 (`materiale_contorno`)
- Cosa: per ogni coppia colore/spessore un `Shader.new()` con lo stesso codice (oggi 2 colori × 2 spessori).
- Proposta: uno shader `static`, un materiale per chiave.

### P-20  `Npc.Vita` dentro npc.gd, battute scritte nel codice
- Dove: script/npc.gd:287-638 (classe usata anche da ospite.gd e viandante.gd); npc.gd:143-268, viandante.gd:93,
  ospite.gd:169 e 184 (battute nel codice mentre `Dialogo` dice "i testi stanno in dati/testi.json"; "dialoghi" ha solo
  "primo_risveglio")
- Proposta: `script/vita_npc.gd` (`class_name VitaNpc`); le battute in dati/testi.json (serve anche a C-19).

### P-21  Dove tagliare menu.gd (1308 righe)
- Tagli naturali (le variabili dichiarate a metà file, righe 234, 1116, 1151, 1167, 1182, segnano le aggiunte):
  1. mattoni e icone (`_sezione`, `_nota`, `_pulsante`, `_riga`, `_scelta`, `_cursore`, `_interruttore`,
     `_disegna_interruttore`, `_disegna_casella`: righe 584-780) → `menu_mattoni.gd`;
  2. pagina Aspetto e vetrina (493-580, 841-877, 1154-1164, 1266-1289) → `menu_aspetto.gd`;
  3. pagina Sogno: mappa, inventario, bestiario (195-212, 271-333, 1120-1148) → `menu_sogno.gd`;
  4. crescita, abilità, migliorie (1170-1227) e tasti riassegnabili (234-268) → `menu_crescita.gd`, `menu_tasti.gd`;
  5. testi informativi e dispositivo (1055-1113, 1230-1263) → `menu_info.gd`.

### P-22  Dove tagliare hud.gd (1221 righe)
- Tagli naturali:
  1. icone e classi `Barre`, `Risorse`, `Pozioni` (righe 19-325) → `hud_barre.gd`;
  2. tasti a schermo: `_crea_touch`, `_cerchio`, disposizione salvata, modifica, `_scopri_sotto_i_tasti`, `tasto_*`
     (463-530, 593-626 e 648-655 di `_disponi`, 658-821, 1007-1070) → nodo `TastiSchermo`;
  3. barra del boss (918-957) e messaggi/didascalie (881-915, 960-996) → `hud_messaggi.gd`;
  4. controlli per le prove (1134-1221) in fondo o in un file a parte.

---

## Dubbi (non messi fra i difetti)

- script/effetti.gd:255-256: `Engine.time_scale = 0.05` prima di `nodo.get_tree()`: se il nodo non fosse nell'albero
  l'errore lascerebbe il gioco al 5% (e `fermo_immagine` non si riattiva più perché `time_scale < base`). I tre chiamanti
  passano `self` dentro l'albero: non ho trovato uno scenario. Costa niente prendere l'albero prima.
- script/dialogo.gd:213-229: i pulsanti della scelta di prima si liberano con `queue_free` e restano figli fino a fine
  fotogramma; `get_child(0)` potrebbe dare il fuoco a uno di loro se `scegli` parte fuori da un passo di fisica (120 Hz).
  Chiamata oggi solo da `interagisci` (fisica) o in catena dopo un'altra scelta: non riproducibile leggendo.
  `scegli` con zero opzioni si bloccherebbe per sempre, ma tutti i dieci chiamanti ne passano almeno una.
- script/menu.gd:1201: `Crescita.RELIQUIE[Crescita.reliquia]` senza `get`: con una reliquia sconosciuta (salvataggio
  vecchio) errore; `testo_inventario` (riga 274) usa `get`. Non so se una reliquia può sparire dall'elenco.
- script/figura_viva.gd: a ogni stanza nuova il protagonista rifà manichino, due viewport e un materiale per superficie
  di ogni pezzo (dietro il velo). Non ho misurato quanto pesa.
- shader/palette.gdshader:6: `hint_screen_texture` obbliga a una copia dello schermo; lo stesso lavoro si potrebbe fare
  in vista.gdshader, ma cambierebbe l'ordine con bagliore e toni (non è più "comportamento invariato").
- shader/vista.gdshader:173-186: FSR 1 rifà l'affilatura RCAS (5 letture) per ognuno dei 12 campioni: 60 letture per
  pixel dello schermo. Un passaggio RCAS a parte sulla tela piccola ne costerebbe 5 per pixel di gioco, ma è un
  cambio di struttura (un viewport in più), non una pulizia. Vale solo per chi sceglie "FSR 1".
- shader/vista.gdshader: con HDR acceso SGSR e FSR lavorano su valori lineari (soglie pensate per sRGB) e SGSR taglia a 1:
  possibile perdita di qualità, non verificabile senza immagini.
- script/principale.gd:676-686 (fuori zona): `finale()` non mette in pausa mentre scorrono le pagine sul nero.

## Non controllato

- Niente è stato eseguito: nessuna voce è stata vista a schermo o sul telefono (C-02, C-06, C-07 sono da confermare lì).
- Aspetto vero di menu, HUD e dialoghi (sovrapposizioni, testi tagliati): servono foto.
- Traduzione: controllato che le chiavi di en.json esistano; non la qualità dei testi né ogni scritta del gioco.
- dati/testi.json: controllate le chiavi usate dal codice (tutte presenti e tutte usate), non la lunghezza di ogni testo.
- Prove in test/prova.gd della mia zona: lette solo quelle citate.
