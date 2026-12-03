# Revisione 09 — prove automatiche, prima metà (test/prova.gd righe 1-5200)

## File letti
- Per intero: test/prova.gd righe 1-5275 (fino alla fine di `_prova_modo_colpo`).
- In parte (solo i punti che servono a verificare le voci): script/memoria.gd (224-232, 386-445, 654-678, 749-767),
  script/crescita.gd (80-114, 348-356), script/ospiti.gd (79-91), script/nemico.gd (1183-1195, 3973-4070),
  script/stanza.gd (485-547, 2703-2715), script/rapporto.gd (155-175), script/sprite_animato.gd (9, 41-52),
  script/aggiornatore.gd (388-400), script/suoni.gd (332-336), script/impostazioni.gd (140-145),
  script/principale.gd (228-246, 312-322, 390-395, 1096-1104), script/dispositivo.gd (98-108, 403-410, 648-656),
  script/traguardi.gd (71-80), script/bot.gd (1625-1635, 1884-1894, 2207-2211, 3821-3825, cerca di `tregua` e
  `_salva_cervello`), .github/workflows/android.yml (83-107).
- Non letti: test/prova.gd righe 5276-10345 (altro revisore); il resto di script/.
- Non fatto: nessuna prova lanciata (vietato dal compito). Le voci "probabile" sono catene lette nel codice, non misurate.

## Controlli che valgono solo con lo schermo vero (senza schermo passano senza guardare niente)
- 1547-1550 `_prova_hud`: "nessuna scritta tagliata", "nessuna parte ne copre un'altra", "tutto dentro lo schermo" (×4 giri).
  Sono gli unici che la compilazione rifà con lo schermo (android.yml:98-107, 1496×672).
- 3949-4000 `_prova_disposizione`: "un nemico sotto un tasto lo rende trasparente", "un forziere chiuso sotto un tasto".
- 4005-4045 `_prova_disposizione`: "nessun rettangolo nero pieno in nessuna zona", "la fessura del montacarichi non è una striscia nera".
- 4269-4283 `_prova_figure`: la densità 2 si controlla solo se `_scala >= 4` (finestra da 2992×1344); altrimenti i due giri
  controllano tutti e due la densità 1 (vedi C-13).
- 75-81 `_scatta`: senza schermo o senza `--schermate` non fa niente (giusto: sono foto, non controlli).
- Nessuno di questi (tranne l'HUD) gira nella compilazione: valgono solo quando qualcuno lancia la prova con lo schermo.

## Da correggere

### C-01  La memoria vera dei nemici sta sul disco azzerata per tutta la durata dei controlli
- Dove: test/prova.gd:217-218, 239-240, 358-359, 410; script/memoria.gd:662-678 (ripristina_stato chiama _salva), 749-766
- Cosa: `Memoria.ripristina_stato({})` scrive subito su `user://memoria.cfg` la memoria vuota; la memoria vera resta solo in una variabile della prova (`memoria_vera`) e torna sul disco solo alla riga 410 (o 232/271). Ogni `_salva` successivo sovrascrive anche la copia `.bak`.
- Scenario / prova: la prova completa si blocca o viene chiusa a metà dei controlli (casi già successi e scritti in CLAUDE.md: prova ferma per un errore di lettura, crash rifacendo il manichino, prova fermata a mano): su disco restano memoria vuota e `.bak` vuota; veterani, nemesi e quaderni cresciuti in mesi sono persi. Regola violata: "la memoria non si azzera mai".
- Gravità: grave (solo sul computer delle prove, ma è proprio la memoria che deve crescere)
- Certezza: certa (letti ripristina_stato e _salva)
- Proposta: percorso della memoria cambiabile come `Partita.percorso` (PERCORSO -> var `percorso`): la prova punta a `user://prova_memoria.cfg` prima di azzerare e rimette il percorso vero alla fine; così il file vero non viene mai toccato dai controlli.

### C-02  Controllo del muro di fondo dei livelli che non guarda più niente
- Dove: test/prova.gd:1433-1448; script/stanza.gd:485-517 (`_costruisci_pezzo` sposta tutti i nodi nuovi dentro `Pezzo_<i>`), 2703-2715
- Cosa: la prova scorre `_principale.stanza.get_children()` cercando sprite `muro_colonna`/`muro_grata`, ma dalla 0.1.60 i riquadri del muro sono figli dei nodi `Pezzo_<i>`, non della stanza: il ciclo non trova nessuno sprite e `muro_sbagliato` resta sempre vuoto.
- Scenario / prova: se `_muro_della_stanza` tornasse a mettere una grata a terra o dietro una torcia, "livelli: muro di fondo senza colonne a metà, grate né a terra né dietro le torce" passerebbe lo stesso. Verificato leggendo `_costruisci_pezzo` (righe 511-514: `nodo.reparent(pezzo, false)` per tutti i figli nuovi).
- Gravità: media
- Certezza: certa
- Proposta: scorrere `get_tree().get_nodes_in_group(Stanza.MURO_FONDO)` filtrati con `stanza.is_ancestor_of(n)` (e usare `global_position`), e fallire se non se ne trova nessuno.

### C-03  "Tutti i fogli sono preparati dietro il velo" nel giro completo guarda una cache già riempita dall'uso
- Dove: test/prova.gd:1330-1340; script/sprite_animato.gd:9, 41-52 (`_fogli` statica, riempita alla prima richiesta, mai svuotata)
- Cosa: il controllo legge `SpriteAnimato._fogli` dopo 25-40 minuti di bot e una decina di prove: ogni foglio usato in quel tempo è nella cache anche se la preparazione all'avvio (`_riscalda`) non lo ha caricato.
- Scenario / prova: si aggiunge un nemico nuovo senza metterlo in `_riscalda`; il bot lo incontra nella partita (scatto alla prima comparsa, proprio il difetto dell'issue #22) e poi il controllo passa perché il foglio ormai è in cache. Il controllo è vero solo con `--solo-prova=_prova_riscaldo`.
- Gravità: media
- Certezza: certa (meccanismo); il caso dipende dal foglio
- Proposta: `Principale` salva l'elenco dei fogli pronti alla fine di `_riscalda` (es. `fogli_all_avvio = SpriteAnimato._fogli.keys()`) e la prova confronta con quello, non con la cache di adesso.

### C-04  "Interrotto, il tasto resta Aggiorna" non può fallire
- Dove: test/prova.gd:983-987; script/aggiornatore.gd:388-400
- Cosa: sul computer `versione_nuova` è vuota, quindi `testo_pulsante()` dà "Cerca aggiornamenti" sia nel ramo di "interrotto" sia nel ritorno di serie; la prova accetta `begins_with("Aggiorna") or begins_with("Cerca")`.
- Scenario / prova: togliendo "interrotto" dal `match` (il tasto resterebbe "Cerca aggiornamenti" anche con una versione pronta, cioè il difetto dell'issue #28) la prova passa uguale.
- Gravità: minore
- Certezza: certa
- Proposta: durante il controllo mettere `Aggiornatore.versione_nuova = "9.9.9"` (e rimetterla) e pretendere "Aggiorna alla 9.9.9".

### C-05  Dopo 3000 eventi il rapporto non registra più: i controlli che leggono l'ultimo evento possono fallire a torto
- Dove: script/rapporto.gd:166-169 (oltre `MASSIMO_EVENTI` l'evento si scarta, l'elenco non si svuota mai); test/prova.gd:306-312, 2970-2975 (e 5259-5262)
- Cosa: dopo il giro completo del bot (prove tecniche + partita di 1500 s) l'elenco può essere pieno; da lì "scatto registrato con il contesto" e "il colpo dei chiodi si chiama chiodi" leggono l'ultimo evento vecchio, non quello appena provocato.
- Scenario / prova: partita lunga e combattuta del bot (CLAUDE.md: il tetto è stato alzato a 3000 proprio perché la partita lo riempiva) -> `Rapporto.call("_registra_scatto", 0.12, 3)` viene scartato -> `ultimo` è uno scatto vero del bot (ms diverso da 120) -> controllo FALLITO senza un difetto nel gioco.
- Gravità: minore
- Certezza: probabile (logica certa; quanto spesso si arriva a 3000 non misurato)
- Proposta: dopo `await bot.finito` la prova mette da parte gli eventi del bot (`var eventi_bot = Rapporto._eventi.duplicate(); Rapporto._eventi.clear()`), oppure i controlli usano un contatore invece dell'ultimo evento.

### C-06  La memoria "di base" dei controlli si sporca da una prova all'altra (nemesi nate dai fantocci)
- Dove: test/prova.gd:2284-2291 (`_prova_sensazioni` uccide tutti i nemici dell'ondata e non rimette la memoria), 2394-2404 (`_bersaglio_colpi`: `evocato = true`); script/nemico.gd:4035-4038 (`Memoria.nemico_sconfitto` vale anche per gli evocati); script/memoria.gd:392, 432-445 (30% di vendetta, `battuti_per_tipo`)
- Cosa: ogni nemico ucciso nei controlli (anche i fantocci "senza esperienza") aggiunge `battuti_per_tipo` e col 30% fa nascere una nemesi nella memoria di base; solo alcune prove rimettono la memoria com'era. Le stanze ricominciate dopo hanno nemesi al posto dei nemici normali, e la maestria cambia i danni.
- Scenario / prova: `_prova_colpi` (riga 3269) azzera a mano `Memoria.battuti_per_tipo` proprio perché "falliva girando da sola"; i controlli a danno esatto (`vita0 - g.vita == 2`, `bersaglio.vita == ... - 1`) e quelli che cercano "il mago della cripta" o "uno scheletro a terra" dipendono da quante uccisioni hanno fatto le prove prima: cambiare l'ordine o aggiungere una prova può farne fallire un'altra.
- Gravità: media
- Certezza: probabile (catena letta; non misurato quante nemesi nascono in un giro)
- Proposta: un aiuto `_memoria_di_base()` chiamato in testa a ogni prova (rimette `{}` senza scrivere su disco, vedi C-01), invece di salvare/rimettere a mano in alcune sì e in altre no.

### C-07  Una prova che sbaglia (nodo nullo) non conta come fallita: o sparisce in silenzio o ferma tutto
- Dove: test/prova.gd:69-72 (solo `_verifica` conta), 229-233, 413; .github/workflows/android.yml:95-96, 105-107 (si guarda solo "PROVA FINE falliti: 0"); esempi: 1039-1047 (`_principale.bot` nullo con `--solo-prova`), 1580-1586 (`mago` nullo), 2812-2813 (`nata` nulla), 2839-2845 (`segno` nullo)
- Cosa: un errore di script dentro una prova la interrompe. Se succede prima del primo `await`, la funzione torna subito, i suoi `_verifica` non girano e il conto dei falliti resta 0; se succede dopo, chi aspetta non riparte più e la prova resta ferma fino al tempo massimo.
- Scenario / prova: `--prova --solo-prova=_prova_riparo_bot` (o `_prova_trappole_bot`, `_prova_ritirata_bot`): `_principale.bot` è nullo, errore alla riga 1047 prima di ogni await, nessun controllo eseguito, stampa "PROVA FINE falliti: 0". Lo stesso se una regressione del gioco rende nullo `m.get("_segno")`: invece di "FALLITA" la prova completa si blocca.
- Gravità: media
- Certezza: certa per `_prova_riparo_bot` da sola (letto: solo `_prova_bot_ambiente` e `_prova_bot_contro_tiratore` creano un bot di ripiego); probabile per il comportamento dopo un await
- Proposta: (1) ogni prova dichiara quanti controlli fa oppure `_esegui` conta i `_verifica` per prova e fallisce se sono zero; (2) la compilazione cerca anche "SCRIPT ERROR" nel registro; (3) un aiuto `_bot_di_prova()` comune (oggi copiato in due prove) usato da tutte le prove del bot.

### C-08  La prova completa cambia la crescita vera (reliquia, patti, veglia, umore degli ospiti)
- Dove: test/prova.gd:505-513 (`_prova_titolo_e_salvataggi`, «Nuovo sogno»); script/principale.gd:240-242 e 1102; script/memoria.gd:226; script/crescita.gd:348-356 (nessun riparo "in prova"), 80 (commento "le prove ne usano uno a parte": nessuna prova imposta `Crescita.percorso`, cercato in test/)
- Cosa: «Nuovo sogno» dal titolo (e ogni morte di chi gioca durante i controlli) chiama `Memoria.nuovo_sogno()` -> `Crescita.nuovo_sogno()`, che lavora sul file vero `user://crescita.cfg`: toglie reliquia, patti e veglia e chiama `Ospiti.nuovo_sogno` (bisogni trascurati, umore che cala, con un caso non seminato). In questa prova la crescita non è messa da parte.
- Scenario / prova: sul computer c'è una crescita con una reliquia e un ospite salvato; si lancia la prova completa; alla fine la reliquia non c'è più e l'umore dell'ospite è sceso (a zero se ne va). Catena letta riga per riga.
- Gravità: media (solo il computer delle prove)
- Certezza: certa
- Proposta: come per `Partita.percorso` (riga 449): in testa ai controlli `Crescita.percorso = "user://prova_crescita.cfg"` e alla fine il percorso vero; lo stesso aiuto di C-01 per tutti i file di `user://` (memoria, crescita, traguardi, consigli).

### C-09  `--solo-prova=` con un nome che non esiste stampa "falliti: 0"
- Dove: test/prova.gd:223-234; .github/workflows/android.yml:105-107 (`--solo-prova=_prova_hud`)
- Cosa: `get_method_argument_count(nome)` di un metodo che non c'è vale 0, `call(nome)` dà errore e torna nullo, e la prova chiude con "PROVA FINE falliti: 0".
- Scenario / prova: nella Grande Pulizia `_prova_hud` cambia nome o file; il passo "Prova con lo schermo (HUD)" della compilazione continua a passare senza eseguire nessun controllo, e i tre controlli dell'HUD che valgono solo con lo schermo spariscono in silenzio.
- Gravità: media
- Certezza: certa (letto il ramo; `has_method` non è mai controllato)
- Proposta: `if not has_method(nome): _verifica("la prova %s esiste" % nome, false)`; e contare i `_verifica` eseguiti (zero = fallita), vedi C-07.

### C-10  "Bot fermato: i nemici tornano a muoversi" e "il bot non può mettere in pausa" non provano niente
- Dove: test/prova.gd:361-373; script/bot.gd:3821-3825
- Cosa: `_lascia_la_stanza_a_chi_gioca` in prova non fa niente (`if not Dispositivo.in_prova ...`), e il controllo guarda i nemici di una stanza appena ricominciata, che nessuno ha mai messo in tregua. `not bot.has_method("_tregua")` guarda solo un nome: il bot potrebbe chiamare `Nemico.tregua()` direttamente.
- Scenario / prova: il difetto del 26/11 (bot fermato a metà, nemici rimasti fermi e intoccabili) tornerebbe senza che questi due controlli falliscano; `Principale.dopo_il_bot()` (la strada vera) non è mai eseguita dalla prova.
- Gravità: media
- Certezza: certa
- Proposta: mettere a mano in tregua due nemici, chiamare `_principale.dopo_il_bot()` (o la funzione con `in_prova` spento per quel tratto) e controllare stanza nuova, titolo visibile e nessun nemico in tregua. Il controllo vero sulle pause resta `Bot._controlla_pause` (`_pause_viste == 0`).

### C-11  "hud: barre di stamina e respiro" è sempre vero
- Dove: test/prova.gd:5079 (dopo 5066-5078)
- Cosa: la condizione è `fiato_visibile() or respiro >= RESPIRO_MASSIMO`, valutata dopo oltre 220 fotogrammi a galla: il respiro è già pieno, quindi la seconda metà è vera qualunque cosa faccia l'HUD.
- Scenario / prova: se la barra del respiro non comparisse mai, il controllo passerebbe lo stesso.
- Gravità: minore
- Certezza: probabile (il respiro è > 90 già alla riga 5071 e passano altri 120 fotogrammi)
- Proposta: spostare il controllo alla riga 5049 (sott'acqua, respiro calato): `hud.fiato_visibile()` da solo.

### C-12  "Tutto rimesso com'era" confronta un valore con quello appena scritto
- Dove: test/prova.gd:410-411, 3561-3567
- Cosa: `Memoria.ripristina_stato(x)` e subito `Memoria.stato() == x` (lo stesso per `Equipaggiamento`): fallisce solo se le due funzioni non sono simmetriche; non dice se la memoria sul disco è tornata quella vera né se un'altra prova ha lasciato qualcosa.
- Scenario / prova: una prova lascia sporco `user://crescita.cfg` o `traguardi.cfg` (vedi C-08): "la memoria vera torna intera" passa.
- Gravità: minore
- Certezza: certa
- Proposta: all'inizio dei controlli (riga 356) impronta SHA-256 di ogni file di `user://` che non deve cambiare; alla fine (riga 410) confronto file per file con il nome di quello cambiato nel messaggio. Un solo controllo che copre ogni stato lasciato sporco.

### C-13  Figure dettagliate: il valore atteso si calcola con la stessa condizione del codice, e senza schermo grande non si prova niente
- Dove: test/prova.gd:4269-4283
- Cosa: `attesa := 2 if scelta == 1 and _scala >= 4.0 else 1` ripete la regola di `Dispositivo.risoluzione_interna`; senza finestra da 2992×1344 (headless, e anche a 1496×672) `attesa` è 1 in tutti e due i giri: "figure: dettagliate, densità 1" non prova il cambio di definizione dal vivo. Con `n == null` (nessuno scheletro) metà condizione si salta.
- Scenario / prova: `Principale._ridimensiona` smette di passare ai fogli doppi: la prova senza schermo e la compilazione passano.
- Gravità: minore
- Certezza: certa
- Proposta: nel giro senza schermo dire nel nome che la densità 2 non è stata provata (o saltare il controllo con un avviso stampato), e aggiungere al passo con lo schermo della compilazione un giro `--resolution 2992x1344 --solo-prova=_prova_figure`.

### C-14  Bottino del mago: il seme "scelto apposta" non è quello che il gioco usa; contatore che non può essere zero
- Dove: test/prova.gd:4952-4966, 4931; script/nemico.gd:4015-4034 e 4054-4066
- Cosa: la prova cerca un seme con cui `Bottino.per_nemico` dà qualcosa e lo mette in `mago._caso`; ma `_muori` pesca da `_caso` per essenza, monete e materiale (5 estrazioni) prima di `_lascia_bottino`: la sequenza è un'altra e il seme scelto non garantisce niente. Alla 4931 `Rapporto.contatore("balzi_saltatore") > 0` è un conto di sempre: dopo il bot è già sopra zero.
- Scenario / prova: si aggiunge un'estrazione in `_muori` (o cambia `_forza` del mago): il bottino esce vuoto e "il nemico forte lascia gli oggetti nella stanza" fallisce senza un difetto; oppure il mimic non balza più e il controllo del morso passa lo stesso sul contatore vecchio.
- Gravità: minore
- Certezza: certa (ordine delle estrazioni letto)
- Proposta: cercare il seme simulando le stesse estrazioni, o meglio controllare la regola senza seme ("se `bottino_lasciato` non è vuoto, in stanza ci sono quei raccoglibili; con i dardi niente mana") ripetendo su più maghi; alla 4931 confrontare con il valore letto prima.

### C-15  "Da terra si scavalca senza issata" controlla solo due costanti
- Dove: test/prova.gd:1894-1895
- Cosa: `Giocatore.SCAVALCO_DA_TERRA <= 40.0 and Giocatore.ISSATA_DA >= 30.0`: nessuno scavalco viene fatto.
- Scenario / prova: `_inizia_scavalco` da terra davanti a una cassa (32 px) parte come issata (il difetto che la nota della 0.1.33 voleva evitare): il controllo passa.
- Gravità: minore
- Certezza: certa
- Proposta: davanti alla cassa della cripta, su + direzione, e controllare `stato == SCAVALCO`, `not _issata`, animazione diversa da "issata".

### C-16  Controlli che si saltano in silenzio o passano quando non trovano niente
- Dove: test/prova.gd:1480 (hud o giocatore nulli), 1615 (freccia già sparita), 2239 e 2263 (`bot_attivo`), 4284 (nessuno scheletro), 4608 (meno di due scheletri), 4629 e 4950 (nessun mago), 850 (zero nemici = zero senza contorno), 1403-1406 (nessuna stanza lontana), 3819-3828 (nessun pendolo), 3844-3862 (nessuna edera fra i figli diretti), 3881-3884 (nessun arco o porta fra i figli diretti)
- Cosa: in questi punti, se la cosa da guardare non c'è, il `_verifica` non viene chiamato oppure l'elenco dei difetti resta vuoto e il controllo passa.
- Scenario / prova: come C-02 (già successo): un cambio di struttura sposta gli sprite sotto un altro nodo e il controllo continua a passare su un elenco vuoto.
- Gravità: minore
- Certezza: certa (letti i rami)
- Proposta: ogni ciclo conta quanti ne ha guardati e il `_verifica` pretende un minimo (come già fanno 3738 `voci.size() > 40`, 3925, 4167); i rami `if x != null` hanno un `else: _verifica(nome, false, "manca x")` come alla 1947.

### C-17  Giro delle zone per i rettangoli neri con i nemici svegli
- Dove: test/prova.gd:4005-4013 (il commento alla 4016 lo dice: "nel giro delle zone chi gioca può morire e la stanza ricomincia")
- Cosa: il giro fotografa ogni zona per 60 fotogrammi senza tregua; la tregua viene messa solo dopo, per il montacarichi.
- Scenario / prova: con lo schermo vero, chi gioca muore nella galleria (pendolo, spuntoni, maghi): il velo nero del risveglio è un rettangolo nero pieno a tutto schermo e "nessun rettangolo nero pieno in nessuna zona" fallisce a torto (o la foto è della stanza nuova all'inizio, non della zona).
- Gravità: minore
- Certezza: probabile
- Proposta: mettere i nemici in tregua (e `acc/danni` a 0 per le trappole) prima del giro, come già si fa alla 4019.

### C-18  Lampo delle munizioni: il conto dei tween guarda tutto il gioco
- Dove: test/prova.gd:1485-1497
- Cosa: `get_tree().get_processed_tweens().size()` prima e dopo conta i tween di ogni nodo; se nel frattempo ne finiscono altri (nemici, luci, velo), la differenza resta <= 1 anche con più lampi insieme.
- Scenario / prova: torna il difetto dell'issue #9.3 (quattro tween sul lampo) mentre finiscono tre tween della stanza: "un solo lampo rosso" passa. Resta vero solo il controllo del colore finale.
- Gravità: minore
- Certezza: probabile
- Proposta: l'HUD espone il suo tween (`_lampo_armi`) o un contatore dei lampi avviati; la prova conta quello.

### C-19  Controlli che ripetono la formula del codice o provano uno stato che il gioco non raggiunge
- Dove: test/prova.gd:1821 (`-10 + GRAVITA_SU * APICE_GRAVITA / 60`), 1909 (`ACCELERAZIONE_PASSO / 60`), 2480 (`tempi × COMBO_VELOCE`), 1596-1607 (traiettoria rifatta a mano invece di far volare un `Proiettile`), 4294-4295 (parametro dello shader appena impostato e riletto), 1299 (voglia `[0, 40]`: 40 riuscite su 0 prove), 3186-3194 (protezione dopo il colpo tolta a mano per far arrivare il secondo artiglio)
- Cosa: nei primi tre il valore atteso è la stessa espressione del codice con le stesse costanti (dice solo che il ramo è stato preso); la 1596 prova `Proiettile.lancio` contro un integratore scritto nella prova, non contro il volo vero; la 3186 pretende "due danni" in una situazione che in gioco non esiste (chi è colpito è protetto 0,9 s: il secondo artiglio prende chi ha schivato il primo, e quello non è provato).
- Scenario / prova: `Proiettile._physics_process` cambia l'ordine gravità/spostamento o la gravità per tipo: "arriva dove mira" passa. La protezione dopo il colpo viene accorciata per errore: l'artigliata toglie due cuori a chi gioca davvero e nessuna prova lo segnala.
- Gravità: minore
- Certezza: certa
- Proposta: 1596: creare il `Proiettile` vero con la velocità di `lancio` e misurare la distanza minima dal bersaglio; 3186: chi gioca rotola via dal primo artiglio e deve prendere il secondo (un danno), e restando fermo deve prenderne uno solo; 1821/1909: numeri attesi scritti (non ricalcolati) o confronto con il ramo opposto.

### C-20  Le stesse prove girano in tre situazioni diverse (nemici svegli, nemici in tregua, stanza vuota)
- Dove: test/prova.gd:217-222 e 241-244 (`--solo-prova`, `--solo-mosse`: nemici in tregua), 363-406 (giro completo: stanza appena ricominciata, nemici svegli, per `_prova_impostazioni_suoni_aggiornamenti` 822-955, `_prova_hud` 1501-1560, `_prova_ombre`, `_prova_atmosfera`, `_prova_sensazioni` 2171-2187), 2463-2466 e 2538-2620 (le 85 prove in catena girano nella stanza svuotata da `_prova_mosse_nemici`)
- Cosa: una prova può passare da sola e fallire nel giro completo o il contrario (già successo: commenti alle righe 1278 e 3265-3266). Nel giro completo, con i nemici svegli, chi gioca può essere colpito mentre la prova conta esattamente un danno o un ritmo (2179-2183 "ferito == feriti + 1"), o morire con `g.vita = 1` (1530): la stanza ricomincia, `g` è liberato e la prova si ferma per errore (vedi C-07).
- Scenario / prova: lo scheletro di (640, 480) si sveglia mentre `_prova_sensazioni` tiene chi gioca a x 600 e lo colpisce nei 3 fotogrammi fra `g.subisci` e il controllo: due ritmi "ferito" invece di uno.
- Gravità: minore
- Certezza: dubbia (non misurato quanto spesso i nemici arrivano; le prove passano di solito)
- Proposta: un solo aiuto `_stanza_nuova(nemici := "tregua" | "svegli" | "nessuno")` chiamato in testa a ogni prova, uguale nei tre modi di lancio.

### C-21  Attese al limite
- Dove: test/prova.gd:931 (timer di 0,25 s per il ritorno dallo schiacciamento), 3403-3406 (stordimento di 96 fotogrammi letto a 84 e a 102), 3521-3523 (barcollare ±0,04 s = 2 fotogrammi), 1881-1882 (issata dopo 3 fotogrammi), 2005 (`int(GIRO_VISIVO * 30)` = 3 fotogrammi)
- Cosa: margini di pochi fotogrammi su tempi che dipendono dall'ordine dei nodi nel fotogramma.
- Scenario / prova: un fotogramma in più fra comando e stato (per esempio spostando un controllo da `_physics_process` a `_process`) fa fallire il controllo senza che il tempo di gioco sia cambiato.
- Gravità: minore
- Certezza: dubbia
- Proposta: aspettare l'evento (ciclo "finché lo stato cambia, massimo N") e misurare la durata, con tolleranza di 4-5 fotogrammi.

## Da pulire

### P-01  Tre elenchi di prove tenuti a mano, uno nascosto dentro una prova
- Dove: test/prova.gd:374-406 (`_esegui`), 245-270 (`--solo-mosse`), 2538-2620 (85 prove chiamate da dentro `_prova_mosse_nemici`, sotto la sua copia della memoria)
- Cosa: `_prova_mosse_nemici` è la prova del Sepolto più la porta d'ingresso di quasi tutto il resto del file; `--solo-prova=_prova_mosse_nemici` lancia 85 prove. Una prova nuova va aggiunta in due o tre elenchi.
- Scenario / prova: letti i tre elenchi; tutte le 26 voci di `--solo-mosse` sono anche nella catena; nessuna `_prova_*` è senza chiamante (cercato ogni nome nel file).
- Proposta: una tabella sola `PROVE := [[nome, gruppo, vuole_stanza]]` scorsa da `_esegui`; `--solo-mosse` e `--solo-prova` filtrano la tabella.

### P-02  Parametro `g` (e `stanza`) passato lungo la catena
- Dove: test/prova.gd:224-229 (scelta dell'argomento guardando il tipo del primo parametro), 2538-2620, 2556 ("g = _g(): la prova dei bordi ricomincia la stanza"), 4582 (`_prova_sul_posto(stanza)` non usa mai `stanza`)
- Cosa: le prove ricevono un `Giocatore` preso prima; se una prova in catena ricomincia la stanza le successive ricevono un oggetto liberato (rattoppato una volta alla 2556). `_g()` esiste già.
- Proposta: togliere i parametri; ogni prova chiama `_g()` e `_principale.stanza`. Sparisce anche il ramo speciale delle righe 224-229.

### P-03  Doppioni da riunire in funzioni di aiuto
- Dove e cosa:
  - Scheda delle mosse contro i fogli (stesso blocco di 16 righe, con `<` o `<=` e con o senza `carica`): 2417-2434, 2629-2644, 2735-2750, 2876-2891, 3150-3165 -> `_scheda_contro_fogli(tipo) -> [mancano, tempi_storti]`.
  - "Vai a (600, pavimento), vita piena, fantoccio davanti, due fotogrammi, accendi": circa 40 volte fra 2467 e 3540 e in 5107-5244 -> `_duello(tipo, dx, mosse_in_piu := []) -> Nemico`.
  - Stanza nuova e nemici in tregua: 217-222, 241-244, 666-671, 1781-1786, 1986-1991, 4017-4020, 4644-4647, 4849-4854, 4973-4977 -> `_stanza_nuova(...)` (vedi C-20).
  - Stanza svuotata dai nemici: 2464-2466, 3274-3276.
  - Bot di ripiego quando la prova gira da sola: 1230-1237 e 1277-1284 uguali (e manca in 1039, 1112, 1130) -> `_bot_di_prova()`.
  - "Il primo nemico di tipo X": 1580-1583, 1897-1901, 4262-4266, 4591-4597, 4625-4628, 4652-4655, 4685-4692, 4917-4920, 4946-4949 -> `_nemico_di(tipo, filtro)`.
  - Scoprire chi gioca (`_t_protetto = 0`, stato NORMALE, vita piena): 830-831, 835-836, 2174-2176, 2184-2186, 3382, 3430.
  - Rettangolo di uno sprite nel mondo (4 righe uguali): 3588-3592, 3626-3629, 3662-3665, 3669-3673; nome del foglio (`str(s.get("_nome")) if ... else ""`): 3583, 3758, 3780, 3787.
  - "Aspetta finché il contatore sale / lo stato cambia, massimo N": una ventina di cicli -> `_aspetta_finche(condizione: Callable, massimo)`.
  - Mettere da parte e rimettere memoria, crescita, aspetto, impostazioni: fatto a mano e in modi diversi in ogni prova (615/658, 749/784, 789/799, 1161-1171, 1670-1681, 2459/2621, 3261-3268/3561-3564) -> un aiuto solo (vedi C-01, C-06, C-08).

### P-04  Calcoli e variabili che non servono
- Dove: test/prova.gd:1427-1429 (`nodi_pezzo` calcolato con due `find_children` su tutto il livello e mai usato), 1728 e 1738 (`esiti` riempito e mai letto), 866-867 (la prima metà dell'`or` è contenuta nella seconda), 4582 (parametro `stanza` mai usato), 3490 e 3499 (`4 - 2`, `== 1`: vita dello scheletro scritta a mano invece di `vita_prima - 2`)
- Scenario / prova: cercati i nomi nel file; nessun altro uso.
- Proposta: toglierli (comportamento invariato).

### P-05  `_solo_foto` dentro la prova
- Dove: test/prova.gd:86-205
- Cosa: 120 righe di giro fotografico senza nessun controllo, che chiude sempre con "PROVA FINE falliti: 0" e azzera impostazioni e aspetto di chi usa il computer (88, 175, 203). Esiste già `strumenti/foto_zone.gd` per le foto delle zone.
- Proposta: spostarlo in `strumenti/controllo/` (o in un file `test/foto.gd`) e non fargli stampare la riga che la compilazione legge come "prova riuscita".

### P-06  Le prove azzerano le impostazioni del computer; uscite diverse nei tre modi
- Dove: test/prova.gd:88, 203, 412, 804, 1030, 4809, 5101 (`Impostazioni.ripristina()`), 276 (limite FPS a 120 scritto prima di leggere `prima`), 234 e 273 (`quit()` sempre con codice 0) contro 414 (`quit(1 if _falliti > 0 else 0)`)
- Cosa: il bot rimette le impostazioni di chi gioca e la prova lo controlla (314), poi la prova stessa le riporta tutte ai valori di serie sette volte. `--solo-prova` e `--solo-mosse` escono con 0 anche con controlli falliti.
- Proposta: leggere `Impostazioni.tutte()` prima della riga 276 e rimetterle alla fine (una volta); dentro le prove rimettere solo le chiavi toccate; stesso codice d'uscita nei tre modi.

### P-07  Commenti che non dicono il vero
- Dove: test/prova.gd:5-8 (l'intestazione non elenca `--solo-prova=`, `--solo-mosse`, `--foto-ogni=`, `--seme-livello=`, `--durata-partita=`), 1125 ("il bordo è a sinistra: il nemico sta fra il bot e... il bordo stesso", ma il nemico viene messo a destra, +50), script/crescita.gd:80 ("le prove ne usano uno a parte": nessuna prova cambia `Crescita.percorso`, tranne la prova dei posti di salvataggio), test/prova.gd:361 ("Fermato, i nemici restano vivi": la funzione chiamata in prova non fa niente, vedi C-10)
- Proposta: correggere i quattro commenti insieme alle voci collegate.

### P-08  `Dispositivo.in_prova` spento a cavallo di attese
- Dove: test/prova.gd:2233-2262 (circa 1,1 s di gioco con `in_prova = false`), 1165-1170 (senza attese: innocuo)
- Cosa: in quel tratto il gioco si comporta come per chi gioca: `Traguardi.controlla()` può scrivere `user://traguardi.cfg` (traguardi.gd:75), `Crescita.registra_uso` conta gli usi, l'adattamento della qualità riparte (dispositivo.gd:652), un cambio di impostazione applica `Engine.max_fps` e lo schermo (dispositivo.gd:407). Se la prova si ferma lì dentro, `in_prova` resta spento per tutte le prove dopo.
- Proposta: `Regia.rallenta` e `Effetti.fermo_immagine` leggono un interruttore loro (`Effetti.tempo_vero_in_prova`), messo e tolto dalla prova, al posto del segnale generale.

### P-09  Come tagliare la prima metà di prova.gd
- Cosa: 5200 righe con gruppi netti. GDScript non ha classi divise su più file: ogni file estende una base comune con gli aiuti e riceve il contatore dei falliti da chi lancia.
- Proposta (gruppi precisi):
  1. `test/prova.gd` (lanciatore): `_ready`, `_esegui` (argomenti, bot, tabella delle prove di P-01), righe 1-28, 208-415.
  2. `test/prove/base.gd` (aiuti): `_g`, `_fotogrammi`, `_tieni`, `_tocca`, `_rilascia_tutto`, `_sposta`, `_verifica`, `_scatta`, `_aspetta_transizione`, `_bersaglio_colpi`, più gli aiuti nuovi di P-03 (`_stanza_nuova`, `_duello`, `_nemico_di`, `_bot_di_prova`, `_aspetta_finche`, mettere da parte i dati).
  3. `test/prove/dopo_il_bot.gd`: i controlli delle righe 299-373 (oggi sciolti dentro `_esegui`) come `_prova_dopo_il_bot`, `_prova_lezione_fallita`, `_prova_avvio_bot`, `_prova_riscaldo`.
  4. `test/prove/bot.gd`: `_prova_riparo_bot`, `_prova_navigatore_impara`, `_prova_trappole_bot`, `_prova_ritirata_bot`, `_prova_bot_contro_tiratore`, `_prova_bot_ambiente`.
  5. `test/prove/sistema.gd`: `_prova_titolo_e_salvataggi`, `_prova_impostazioni_suoni_aggiornamenti` (da dividere in tre: impostazioni e accessibilità 804-870, suoni e musica 871-960, aggiornamento 961-1029), `_prova_dispositivo`.
  6. `test/prove/stanza.gd`: `_prova_meccanismi`, `_prova_ondate`, `_prova_sotterraneo`, `_prova_bottino`, `_prova_armi_e_bestione`, `_prova_nemesi_e_veterani`, `_prova_interagibili_distanti`, `_prova_livelli`.
  7. `test/prove/giocatore.gd`: `_prova_movimenti`, `_prova_sensazioni` (da dividere: impatti e ritmi 2080-2169, regia 2170-2360, stordimento e suoni 2361-2391), `_prova_colpi`, `_prova_mosse_speciali`, `_prova_compenetrazioni`, `_prova_da_giocatore`, `_prova_sul_posto` con `_secondi_sul_posto` e `_secondi_sul_posto_lento`.
  8. `test/prove/mosse_nemici.gd`: `_prova_mosse_nemici` (solo 2407-2537), `_prova_mosse_bestione`, `_prova_mosse_mago`, `_prova_mosse_arciere`, `_prova_mosse_saltatore`, `_prova_difficile_ma_giusto`, `_prova_mosse_in_partita`, `_prova_creature`, `_prova_modo_colpo`.
  9. `test/prove/grafica.gd`: `_prova_hud`, `_prova_ombre`, `_prova_atmosfera`, `_prova_figure`, `_prova_disposizione` con `POGGIANO`, `NON_OGGETTI`, `_oggetti_della_stanza`, `_z_assoluto`, `_rett_pieno`, `_apertura`, `_rett_globale`, `_rettangoli_neri`, `_riempimento`.
  10. `test/prove/fogli_e_modelli.gd` (solo dati, senza stanza e senza attese: può girare per primo e in pochi secondi): `_prova_proporzioni`, `_prova_armonia`, `_prova_quaternius`, `_prova_impugnature`, `_prova_lama_avanti`, `_posa_globale`, `_altezza_foglio`, `_posa_foglio`, `_colori_posa`, `ARMONIA_*`, `LUNGHEZZE_ARMI`.
  11. `_solo_foto` fuori (P-05).

### P-10  Funzioni importanti toccate da questa metà senza un controllo vero
- `Principale.dopo_il_bot()` e il bot fermato a metà: mai eseguiti (C-10).
- `Memoria`: lettura e scrittura del suo file (`_carica`, `_salva`, ripresa dal `.bak`) non sono mai provate come giro completo; le prove usano solo `stato()` e `ripristina_stato()` in memoria.
- `Aggiornatore._su_scaricato` quando lo scaricamento riesce (impronta, firma, installazione): provato solo il ramo della rete caduta (1010-1029).
- `Giocatore`: scavalco da terra (C-15); volo vero di frecce e dardi (C-19); chi schiva il primo artiglio (C-19).
- `SpriteAnimato` e `Principale._ridimensiona` a densità 2: solo con lo schermo grande (C-13).
- `Stanza._muro_della_stanza`: il suo controllo non guarda più niente (C-02).
