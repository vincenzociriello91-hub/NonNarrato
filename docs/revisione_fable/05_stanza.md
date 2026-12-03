# Revisione 05: stanza, livelli e oggetti del mondo

Revisione di sola lettura. Godot non è stato lanciato: ogni voce viene dalla lettura del codice e dei dati.
"Certa" = letti chiamanti e chiamati; "probabile" = la logica o la geometria lo dicono, ma l'effetto nel gioco non è stato visto.

## File letti

- **Per intero**: `script/stanza.gd`, `script/livello.gd`, `script/porta.gd`, `leva.gd`, `piastra.gd`, `forziere.gd`,
  `spuntoni.gd`, `pendolo.gd`, `balestra.gd`, `piattaforma_mobile.gd`, `piattaforma_fragile.gd`, `bracieri.gd`,
  `struttura.gd`, `rompibile.gd`, `catena.gd`, `rettangoli.gd`, `evento.gd`, `arena.gd`, `marea.gd`, `acqua.gd`,
  `finto.gd`, `veggente.gd`, `segreto.gd`, `uscita.gd`, `riposo.gd`, `scorciatoia.gd`, `postazione.gd`, `soglia.gd`,
  `ricordo.gd`, `corvo.gd`, `topo.gd`, `occhi_nel_buio.gd`; `livelli/*.json` (tutti e sette), `dati/percorso.json`,
  `dati/luoghi.json`.
- **Solo in parte** (i pezzi che toccano la mia zona): `script/principale.gd` (cambi di stanza, righe 210-250, 395-720,
  895-935, 1081-1129), `script/partita.gd` (60-125), `script/suoni.gd` (345-376, 457-470), `script/sogno.gd` (1-40),
  `script/nemico.gd` (`posto_vicino`, `_torna_dal_vuoto`, `_scosta_dagli_oggetti`), `script/giocatore.gd`
  (`interagibile_vicino`, `_appiglio`, `vita_massima`), `script/effetti.gd` (`su_scheda_video`), `script/luoghi.gd`
  (`costruisci`), `script/crescita.gd` (`carica`), `script/npc.gd` e `script/ospiti.gd` (posti e pavimento).
- **Non letti**: `test/prova.gd` (solo ricerche per nome), `script/bot.gd` (solo ricerche), `script/navigatore.gd`,
  `script/proiettile.gd`, `script/raccoglibile.gd`, `script/percorso.gd`, `script/rifugio.gd`, `script/altare.gd`,
  `script/ospite.gd`, `script/viandante.gd`, `script/profondita.gd`, `script/sfondo_3d.gd`.

---

# Da correggere

### C-01  Nell'area segreta le ondate restano accese: il Custode si rialza quattro secondi dopo essere caduto
- Dove: `script/principale.gd:609-629` (`entra_area_segreta` non mette `stanza.ondate_attive = false`, come fanno le righe
  417, 448 e 527 per rifugio e spedizioni); `script/stanza.gd:561-591` (`_controlla_ondate`), `634-645` (`_nuova_ondata`),
  `1804-1806` (`_nemico` mette ogni nemico in `_posti`, boss compreso); `livelli/area_segreta.json` (`["custode", 640, 480, true]`).
- Cosa: nell'area segreta la stanza parte all'ondata 1 con le ondate attive. Morto il Custode `nemici_vivi()` vale 0,
  parte il conto di 4 s e `_nuova_ondata` ricrea tutti i `_posti`, cioè il Custode, per tre volte.
- Scenario: chi gioca batte il Custode del Nome, raccoglie il bottino; dopo 4 s compare "Seconda ondata: i caduti si
  rialzano" e il boss segreto è di nuovo in piedi (più forte: `ondata` 2). Il varco di ritorno si è già aperto nei 4 s
  (`_controlla_uscita`, riga 2908) e resta aperto col boss vivo. Ogni caduta ridà la ricompensa del boss
  (`Nemico._ricompensa_boss`); alla quarta la stanza chiama anche `Memoria.sogno_completato()`.
- Gravità: grave
- Certezza: probabile (letti chiamanti e chiamati; non provato nel gioco: `_prova_boss_segreto` non è stata letta)
- Proposta: `stanza.ondate_attive = false` in `entra_area_segreta` dopo `_nuova_stanza()`, come per le spedizioni.

### C-02  Arena con la parete che avanza: la seconda ondata nasce dietro (o dentro) la parete e l'arena non finisce più
- Dove: `script/arena.gd:100-121` (`_ondata_nuova` mette i nemici ai posti dei dati senza guardare `_muro_x`), `61-65`,
  `173-197`; `livelli/cripta_prova.json` stanza `arena_cripta` (`"stringe": {"lato": 1, "x": 870, "fino": 640,
  "velocita": 6}`, seconda ondata `["arciere", 760, 432]`); usata da `livelli/cripta_cuore.json` (slot `arena`, unica
  stanza di quel tipo: c'è in ogni sogno che passa di lì).
- Cosa: la parete parte da x 870 e va verso 640 a 6 px/s; occupa da `_muro_x` a `_muro_x + 24`. Il balestriere della
  seconda ondata nasce a x 760: dopo circa 18 s dall'inizio la parete è su quel punto, dopo circa 24 s lo ha superato.
- Scenario: chi gioca impiega più di 24 s a battere i due Sepolti della prima ondata (normale, con nemici che parano). La
  seconda ondata nasce 1,6 s dopo: il balestriere compare nella sacca fra la parete e la grata di destra (x 664-890),
  dove chi gioca non arriva e i tiri sbattono sulla parete (`S_MONDO`). `_vivi` non si svuota mai, `_vinta()` non parte,
  le grate restano chiuse: si esce solo morendo o tornando al titolo. Fra 18 e 24 s nasce dentro la pietra.
- Gravità: grave
- Certezza: probabile (codice e misure letti; non visto nel gioco. `_prova_arena` usa `larghezza_libera()` ma non so se
  aspetta così a lungo)
- Proposta: in `_ondata_nuova`, se c'è `_muro`, portare la x di nascita nella parte libera (per `lato` > 0:
  `minf(x, _muro_x - 24.0)`; per `lato` < 0 il contrario). In più, nei dati, il balestriere a x <= 600.

### C-03  Riposare all'altare del rifugio lascia il "punto di riposo": con «Continua» si rinasce in un posto sbagliato del livello
- Dove: `script/riposo.gd:57-61` (mette `punto_riposo` anche nel rifugio); `script/principale.gd:536-556`
  (`parti_dal_rifugio` non lo azzera e salva subito), `431-456` (`parti_in_spedizione`: idem), `609-651` (area segreta:
  idem); `script/partita.gd:75` (salva "riposo") e `101-103` (`applica` sposta chi gioca lì, in qualunque livello).
- Cosa: `punto_riposo` è una posizione senza il livello a cui appartiene. Lo azzerano solo la morte, `passa_livello` e
  `torna_al_rifugio`; uscire dal rifugio dal portale no.
- Scenario: nel rifugio chi gioca usa l'altare (100, 432), poi parte dal portale per "La cripta". `parti_dal_rifugio` salva
  con "riposo" = [100, 432]. Chiude il gioco, più tardi preme «Continua»: `Partita.applica` lo mette a (100, 432) della
  stanza di prova, cioè dentro la stanzetta segreta del ripiano (48-188 × 410-480), sopra il buco del pozzo (x 84-148):
  cade nel sotterraneo. Nei livelli costruiti è un punto qualunque della prima stanza.
- Gravità: media
- Certezza: certa
- Proposta: in `Riposo.interagisci` non toccare `punto_riposo` se `in_rifugio`; e azzerarlo in `_nuova_stanza` quando
  cambia il livello (o salvarlo insieme a nome e seme del livello e usarlo solo se coincidono).

### C-04  Nei livelli un nemico uscito dalla sua stanza si spegne e sparisce davanti a chi gioca
- Dove: `script/stanza.gd:405-409` (ogni nemico è scritto nella stanza dove nasce), `459-482` (`_aggiorna_pezzi` spegne
  per stanza di nascita, non per dove il nemico è adesso).
- Cosa: `_nemici_stanza[i]` non si aggiorna mai. Quando la stanza di nascita diventa "lontana", il nemico perde
  `_physics_process`, `_process` e `visible`, ovunque si trovi.
- Scenario: con `stanze_vicine` 1, un Sepolto della stanza 2 insegue chi gioca nella 3 e poi nella 4 (i pavimenti delle
  stanze sono uniti dal varco). Appena chi gioca entra nella 4, la 2 è lontana: il Sepolto, che gli sta dietro nella 3 o
  nella 4, diventa invisibile e fermo. Il corpo resta nello spazio della fisica: un ostacolo che non si vede. Se era in
  INSEGUE entro 300 px, `tensione_musicale()` (riga 2676) tiene la musica di lotta finché si resta lì.
- Gravità: media
- Certezza: certa (logica); l'effetto visivo è probabile
- Proposta: in `_aggiorna_pezzi` decidere "vicina" dalla stanza dove il nemico sta ora
  (`Livello.stanza_di(livello, e.global_position)`), oppure spegnere solo chi è in DORME o PATTUGLIA.

### C-05  Nei livelli i nemici rinati con le ondate non seguono più le stanze vicine
- Dove: `script/stanza.gd:634-645` (`_nuova_ondata` chiama `_nemico` e non mette il nuovo in `_nemici_stanza`),
  `477-482`.
- Cosa: dalla seconda ondata `_nemici_stanza` contiene solo riferimenti a nemici liberati; quelli nuovi restano tutti
  accesi e svegli in tutto il livello.
- Scenario: livello "Le gallerie sepolte" (ondate attive: `parti_dal_rifugio`/`passa_livello` non le fermano). Battuti
  tutti, "Seconda ondata": i nemici di tutte le stanze rinascono svegli e lavorano tutti insieme per il resto del
  livello. Il risparmio della fase 14.2 ("livelli grandi senza scatti") vale solo per la prima ondata.
- Gravità: media
- Certezza: certa
- Proposta: `_nuova_ondata` aggiunge ogni nemico alla stanza del suo posto (`Livello.stanza_di`) e richiama
  `_aggiorna_pezzi(_stanza_vista)`.

### C-06  Nei livelli le stanze costruite dopo l'ingresso non ricevono il profilo grafico
- Dove: `script/stanza.gd:203-207` (`_applica_profilo` una volta, a `_ready`), `485-517` (`_costruisci_pezzo` non lo
  richiama), `2720-2753`; `1416-1433` (le foschie delle fiamme si decidono alla creazione e nessuno le riguarda: il
  gruppo "foschie" è letto solo da `test/prova.gd:6618`).
- Cosa: i pezzi costruiti più tardi (stanze oltre le prime vicine) aggiungono sprite del gruppo `MURO_FONDO` e torce dopo
  l'unica chiamata di `_applica_profilo`.
- Scenario: livello di sette stanze in qualità alta (`stanze_vicine` 1). Le prime due, costruite subito, hanno le ombre
  corte di muri e pilastri (`Effetti.materiale_muro`); dalla terza in poi i muri non hanno il materiale e le ombre non ci
  sono, finché il profilo non cambia. In "bassa" (`luci_doppie` falso) le torce delle stanze nuove tengono lo stesso due luci ciascuna. Con il
  caldo che spegne il bagliore le foschie già create restano accese.
- Gravità: media
- Certezza: certa
- Proposta: in fondo a `_costruisci_pezzo` applicare il profilo ai nodi nuovi (basta chiamare `_applica_profilo()`); in
  `_applica_profilo` accendere e spegnere anche il gruppo "foschie".

### C-07  Nei livelli mancano vento e gocce, e gli occhi nel buio si mettono senza i controlli
- Dove: `script/stanza.gd:203-211` (`_vento` è chiamato solo dopo il `return` del ramo dei livelli), `442-451`
  (`_topi_e_gocce` e `_occhi_nel_buio` girano prima di `_aggiorna_pezzi`, quando `_rett_solidi` e `_torce` sono vuoti),
  `2219-2234`, `2291-2305`.
- Cosa: tre effetti della riga 58 e della riga 48 dati per fatti "nella stanza di prova e nei livelli" nei livelli non
  funzionano: (a) stendardi, edera, gabbie e lampadari restano fermi; (b) le gocce cercano i blocchi in `_rett_solidi`,
  vuoto: zero gocce; (c) `posto_per_occhi` non trova né pietra né torce: gli occhi possono nascere dentro un blocco o
  accanto a una torcia.
- Scenario: qualunque livello costruito (cripta_prova, cripta_cuore, spedizioni, area segreta).
- Gravità: minore
- Certezza: certa
- Proposta: spostare `_topi_e_gocce()` e `_occhi_nel_buio()` dopo `_aggiorna_pezzi(..., true)` usando `livello["blocchi"]`
  e `livello["torce"]` al posto di `_rett_solidi`/`_torce`; chiamare `_vento` sui nodi nuovi in fondo a `_costruisci_pezzo`.

### C-08  Meteo "silenzio": il volume della musica non torna com'era, oppure torna alla prima pausa
- Dove: `script/stanza.gd:2349-2353`; `script/suoni.gd:352-375` (`applica` rimette il volume, `in_pausa` lo chiama),
  `457-469` (`stanza_tolta` non lo rimette).
- Cosa: la stanza scrive -40 dB direttamente sul bus "Musica". Nessuno lo ricorda come stato.
- Scenario 1: sogno col silenzio (uno su sei), chi gioca muore: rifugio e sogni dopo restano quasi muti finché non apre
  la pausa o cambia un volume. Scenario 2: nel sogno del silenzio apre e chiude la pausa: `Suoni.applica()` rimette il
  volume scelto e il silenzio finisce a metà sogno. Riga 2350 (`imposta_tensione(0)`) è inutile: la stanza la riscrive
  ogni 0,25 s.
- Gravità: media
- Certezza: certa
- Proposta: un interruttore in `Suoni` (`silenzio_del_sogno`), applicato dentro `applica()` e spento in `stanza_tolta()`.

### C-09  Il Dormiente si agita anche nel rifugio: tremiti e nemici "strani" nel posto sicuro
- Dove: `script/stanza.gd:2361-2385` (nessun controllo sul rifugio; meteo e resti lo escludono alle righe 443-445);
  `script/sogno.gd:24-38` (`secondi()` è l'orologio vero, `agitazione` aggiunge un grado dopo 12 notti);
  `script/principale.gd:905`.
- Cosa: `_dormiente` gira in ogni stanza. L'agitazione sale ogni 4 minuti di orologio (anche a gioco in pausa, col menu
  o un dialogo aperto) e dal grado 2 `_nemico_strano()` mette un nemico accanto a chi gioca.
- Scenario: chi gioca resta nel rifugio 8 minuti (crescita, diario, mercante; il tempo nei menu conta) oppure 4 minuti
  dopo la dodicesima notte: la stanza trema ogni 30-40 s e dopo altri 90 s compare un Sepolto pallido ostile fra gli
  ospiti. Lo stesso orologio fa trovare l'agitazione al massimo a chi lascia il gioco in pausa un quarto d'ora.
- Gravità: media
- Certezza: certa
- Proposta: in `_dormiente` uscire subito se `livello.get("nome") == "rifugio"`; il tempo del sogno contato con `delta`
  (fermo in pausa) invece che con `Time.get_ticks_msec()`.

### C-10  Il nemico "strano" nasce senza guardare muri e vuoti
- Dove: `script/stanza.gd:2388-2403` (posizione = chi gioca ± 180 px, senza controlli); confronto con
  `script/nemico.gd:1071-1093` (`posto_vicino`, fatta apposta per chi nasce accanto a un altro).
- Cosa: può nascere dentro la pietra o fuori dal mondo. Non ha il meta "sotterraneo", quindi conta in `nemici_vivi()`.
- Scenario: chi gioca nuota sotto l'arco di roccia del sotterraneo (blocco 700-980 × 600-1100) o sta nel cunicolo o
  accanto a una parete: lo strano nasce 180 px più in là, dentro la roccia, dove non si raggiunge. Finché è vivo l'ondata
  non finisce, la Penitenza non arriva e il varco non si apre. A x < 180 nasce fuori dalla stanza e cade (`_torna_dal_vuoto`
  lo toglie dopo tre volte).
- Gravità: media
- Certezza: probabile (non so come la fisica tratta un corpo creato dentro un blocco)
- Proposta: creare il nemico e scegliere il posto con un raggio verso il lato e uno verso il basso (stessa regola di
  `Nemico.posto_vicino`), provando l'altro lato se il primo è chiuso.

### C-11  Stesso livello ricominciato: l'acqua della marea di prima resta nell'elenco delle acque
- Dove: `script/stanza.gd:713-721` (`livello["acque"].append(m.acqua)` scrive nel dizionario del livello);
  `script/principale.gd:900-906` (`_nuova_stanza` riusa `livello_attivo` così com'è), `700-702`, `1117-1118`.
- Cosa: il dizionario del livello è condiviso fra una stanza e la successiva. A ogni stanza nuova sullo stesso livello si
  aggiunge un'acqua e resta quella della `Marea` liberata, ferma all'ultima forma (con "marea" che punta a un nodo
  liberato). `acqua_in()` trova per prima quella vecchia.
- Scenario: bot o prova in un livello con la stanza "cisterna" (`ricomincia_stanza`, o morte del bot col livello messo a
  mano): se la marea era alta, nella stanza nuova chi gioca "nuota" e perde fiato dove l'acqua non c'è. Chi gioca davvero
  non ci passa (per lui il livello si ricostruisce).
- Gravità: minore
- Certezza: certa
- Proposta: in `_maree()` ripartire da `livello["acque"] = []` (oggi i livelli non hanno acque ferme), oppure tenere le
  acque delle maree in un elenco della stanza.

### C-12  La piastra non dice che è arrivata la cassa se qualcuno la stava già premendo
- Dove: `script/piastra.gd:53-56` (`_premi` solo al passaggio da su a giù), `script/stanza.gd:1594-1599`.
- Cosa: `premuta(da_cassa)` parte una volta sola, col primo corpo. Se la cassa arriva dopo, il segnale non riparte.
- Scenario: enigma della sala. Chi gioca tira la cassa camminando all'indietro (Afferra): sale lui per primo sulla
  piastra, poi arriva la cassa, poi lui scende. La grata resta aperta, ma "La grata resta alzata." non compare e
  `enigmi_risolti` non si conta (la copertura del bot e il rapporto lo perdono).
- Gravità: minore
- Certezza: certa
- Proposta: ricordare il `da_cassa` del passo prima ed emettere `premuta(true)` quando passa da falso a vero.

### C-13  Il forziere aiuta "chi è ferito" guardando la vita di base, non quella vera
- Dove: `script/forziere.gd:107` (`giocatore.vita < Giocatore.VITA_MASSIMA`); `script/giocatore.gd:41, 1542-1543`.
- Cosa: la vita massima vera è `vita_massima()` (statistica "vita", Lavandaia, patti).
- Scenario: con due punti in "vita" (massimo 10) e 8 di vita, chi gioca è ferito ma il forziere non dà la cura d'aiuto.
- Gravità: minore
- Certezza: certa
- Proposta: confrontare con `giocatore.vita_massima()`.

### C-14  Il forziere di un mimic svegliato resta, invisibile, fra i forzieri: i nemici si scostano da un mobile che non c'è
- Dove: `script/forziere.gd:174-175` (nascosto e tolto solo da "interagibili"); `script/nemico.gd:1301-1319`
  (`_scosta_dagli_oggetti` guarda tutto il gruppo "forzieri", anche i nascosti).
- Scenario: aperto un mimic, il mimic stesso (nato su quel punto) e ogni nemico fermo lì scivolano di lato come se il
  forziere ci fosse ancora.
- Gravità: minore
- Certezza: certa (codice); effetto probabile
- Proposta: `remove_from_group("forzieri")` in `_sveglia_mimic` (controllare che il bot non conti lì i mimic), oppure
  saltare i nodi non visibili in `_scosta_dagli_oggetti`.

### C-15  Sfida vinta: il forziere d'oro nasce sopra la lapide della sfida
- Dove: `script/arena.gd:130-133` (premio a `r.get_center().x, r.end.y`); `livelli/cripta_prova.json`, stanza
  `sala_sfida`: arena `[120, 192, 720, 240]` (centro x 480, fondo 432), `"lapide": [480, 432]`.
- Scenario: vinta la sfida a tempo, il forziere d'oro compare esattamente dentro il piedistallo della lapide.
- Gravità: minore
- Certezza: certa (stesse coordinate)
- Proposta: premio spostato di 60 px se lì c'è la lapide, o lapide a x 300 nei dati.

### C-16  La sfida "a tempo" non mostra mai il tempo
- Dove: `script/arena.gd:94` ("battili prima che la candela si spenga"), `140-145`, `164-165` (`tempo_restante()` non è
  chiamata da nessuno: né `script/`, né `test/`, né `strumenti/`).
- Scenario: chi gioca comincia la sfida della `sala_sfida` (45 s): nessuna candela, nessun numero. La sfida finisce con
  "Sfida fallita" senza che si sia visto arrivare (contro la regola "difficile ma giusto": ogni pericolo si vede).
- Gravità: minore
- Certezza: certa
- Proposta: una candela sulla lapide che si accorcia con `tempo_restante()`, o il tempo nella barra dell'HUD.

### C-17  La scorciatoia del "cuore della cripta" pende sotto la lastra invece che fuori dal bordo
- Dove: `livelli/cripta_cuore.json`, stanza `anticamera`: blocco `[380, 336, 200, 16]` (x 380-580), elemento
  `{"cosa": "scorciatoia", "x": 572, "y": 336, "fondo": 432, "lato": 1}`; `script/scorciatoia.gd:29-30`;
  `script/giocatore.gd:2185-2195` (`_appiglio`).
- Cosa: la zona scalabile è x 564-580, y 340-432: tutta sotto la lastra, e con la parete dichiarata a destra dove non c'è
  niente. Nella stanza di prova la catena sta 8 px fuori dal bordo (2216 contro 2208) con la parete a sinistra.
- Scenario: calata la catena da sopra, da sotto ci si aggrappa ma salendo si sbatte contro il fondo della lastra (y 352);
  `_appiglio` cerca il bordo davanti (x ≈ 585) e non trova nulla: non si arriva in cima e la stamina si consuma.
- Gravità: media
- Certezza: probabile (misure lette, non provato)
- Proposta: nei dati `"x": 588, "lato": -1`.

### C-18  Dal mercante la fiasca si paga anche quando non ce ne sta un'altra
- Dove: `script/postazione.gd:227-230`.
- Scenario: con le fiasche al massimo si sceglie "Una fiasca riempita (6 monete)": le monete calano, le fiasche restano
  uguali (`mini(g.fiasche + 1, massime)`), e compare "Comprato".
- Gravità: minore
- Certezza: certa
- Proposta: se `g.fiasche >= g.fiasche_massime()` rispondere "Le tue fiasche sono piene." senza togliere monete.

### C-19  Spedizione "La cappella muta": forziere e varco d'uscita uno dentro l'altro
- Dove: `livelli/spedizione_cappella.json`, stanza `cappella_abside`: `forzieri` `[720, 400]`, `uscita` `[740, 400]`.
- Scenario: forziere (largo circa 28) e varco (largo 26) si sovrappongono di una decina di pixel; da x > 730 Afferra
  sceglie "Prosegui" e si lascia il livello col forziere chiuso.
- Gravità: minore
- Certezza: certa
- Proposta: forziere a x 650 (fra la libreria e il varco) o uscita più a destra.

### C-20  Il Cantore siede sulle assi che si rompono
- Dove: `script/ospiti.gd:13` (posto `Vector2(360, 1040)`); `script/stanza.gd:1881` (assi da x 330 a 430 a quota 1040);
  `script/ospite.gd` è un Node2D senza gravità.
- Scenario: chi gioca rompe le assi per scendere nella fossa prima di aver deciso che fare del Cantore: lui resta seduto
  a mezz'aria sopra il vuoto (la fossa è 80 px più giù).
- Gravità: minore
- Certezza: probabile (posizioni lette, non visto)
- Proposta: posto a x 300 (sul pavimento pieno della camera ovest).

### C-21  Sagome del primo piano: chi risale subito dal pozzo le lascia nascoste
- Dove: `script/stanza.gd:2692-2700`.
- Cosa: a ogni cambio di zona parte un tween nuovo senza fermare quello di prima; quello vecchio finisce con `hide`.
- Scenario: chi gioca scende nel pozzo (y > 500) e risale sopra 490 entro 0,35 s (salto dalla parete in cima): le sagome
  di sopra tornano visibili, poi il primo tween le nasconde e restano nascoste fino al prossimo cambio di zona.
- Gravità: minore
- Certezza: probabile
- Proposta: tenere il tween per sagoma e fare `kill()` prima di crearne un altro.

### C-22  "Sogno completato" si conta più volte nello stesso sogno
- Dove: `script/stanza.gd:579-581` (ogni stanza, anche un livello costruito, alla quarta ondata);
  `script/principale.gd:575` (alla fine dell'ultimo livello).
- Scenario: un sogno che attraversa cripta, gallerie e cuore superando le ondate in ognuno e poi esce dall'ultimo varco
  aggiunge fino a quattro a `Memoria.sogni_completati` (più uno per l'area segreta: vedi C-01). È una statistica del
  rapporto e della memoria, non una regola di gioco.
- Gravità: minore
- Certezza: certa
- Proposta: contare solo in `passa_livello` (fine del percorso) e nella stanza di prova quando è l'unico livello.

### C-23  Suono del braciere messo alla posizione locale
- Dove: `script/bracieri.gd:103` (`Suoni.suona("bracere", position)`: il braciere è figlio dell'enigma, che sta a y 120).
- Scenario: il suono parte 120 px più in alto del braciere (y 0 invece di 120). Si sente lo stesso, un po' più debole.
- Gravità: minore
- Certezza: certa
- Proposta: `global_position`.

### C-24  `Livello.costruisci` con una definizione vuota non restituisce `{}`
- Dove: `script/livello.gd:35-62`, `225-236` (`_pareti` legge `scelte[0]`), `188`.
- Scenario: file del livello mancante o JSON rotto (`carica` dà `{}`): la traccia è vuota, il ciclo non gira e `_in_mondo`
  usa `scelte[0]` e `l["stanze"][0]` su elenchi vuoti (errore del motore). Oggi non succede coi dati che ci sono; succede
  al primo nome sbagliato in `percorso.json`, `luoghi.json` o nel campo "area" di una porta dei sigilli.
- Gravità: minore
- Certezza: certa (latente)
- Proposta: `if scelte.is_empty(): return {}` prima di `_in_mondo`.

---

# Da pulire

### P-01  Codice morto nella mia zona
- Dove e prova (nome cercato in `script/`, `test/`, `strumenti/`, `dati/`, `livelli/`, `.github/`):
  - `script/stanza.gd:1073` `PILASTRO_ALTO`: solo la definizione.
  - `script/struttura.gd:22` `da_sotto`: scritto in `stanza.gd:1885`, mai letto.
  - `script/spuntoni.gd:95` e `script/pendolo.gd:144` `pericolosa()`: nessuna chiamata.
  - `script/arena.gd:164` `tempo_restante()`: nessuna chiamata (vedi C-16: andrebbe usata, non tolta).
  - `script/rettangoli.gd:21` `quanti()`: nessuna chiamata.
  - Segnali senza ascoltatori: `Forziere.aperto_ora`, `Forziere.mimic_svegliato` (`forziere.gd:10-11, 91, 176`),
    `EnigmaBracieri.risolto` (`bracieri.gd:7, 216`).
  - `script/marea.gd:28` chiave `"marea": self` dell'acqua: nessuno la legge.
  - `script/stanza.gd:2350` `Suoni.imposta_tensione(0)`: riscritta dopo 0,25 s.
- Certezza: certa
- Proposta: togliere; `tempo_restante()` collegarla (C-16).

### P-02  Controlli che non possono mai scattare dopo un `await`
- Dove: `script/forziere.gd:60, 166`, `script/balestra.gd:36`, `script/bracieri.gd:199` (`if not is_instance_valid(self)`).
- Cosa: se il nodo è stato liberato durante l'attesa, la funzione non riprende affatto (nella versione pubblicata in
  silenzio, in quella di sviluppo con l'errore "Resumed function ... after await, but class instance is gone"): la riga
  non viene mai eseguita con `self` liberato. Lo stesso errore, in sviluppo, può uscire da `stanza.gd:625`
  (`_aiuto_della_velata`, 6 s) se la stanza cambia nel frattempo: finisce fra gli errori del motore delle prove.
- Certezza: certa
- Proposta: togliere le quattro righe; per le attese lunghe usare un conto alla rovescia in `_process` (come `_t_ondata`).

### P-03  Usati solo dalle prove
- `Arena.larghezza_libera`, `Arena.porte_chiuse`; `Evento.in_avviso`, `in_avviso_onda`, `in_onda`, `punti_di_caduta`,
  `scuoti_ora`, `macerie`; `Finto.rivelato`; `Acqua.riflessi`; `Stanza.porte_murate`; gruppo "foschie".
- Certezza: certa. Proposta: segnarli con un commento "per le prove", non toglierli.

### P-04  `Livello`: dati scritti e mai letti, e una chiave promessa che non esiste
- Dove: `script/livello.gd:13` (commento: "muro (sigle del muro di fondo...)"), `180` (`"sigle"`, `"seme"`);
  `script/stanza.gd:498, 530-546` (`_muro_della_stanza` usa solo `rett` e varianti a caso). Nessun JSON ha la chiave
  "muro". `livello.get("scalabili", [])` (`stanza.gd:702, 707`) non è mai prodotta da `Livello`: nei livelli non ci sono
  pareti da scalare, quindi i nemici di `SCALANO` lì non scalano mai.
- Certezza: certa
- Proposta: o togliere "sigle"/"seme" e la riga del commento, o far leggere le sigle a `_muro_della_stanza`; scrivere nel
  commento di testa che `scalabili` e acque ferme nei livelli non ci sono ancora.

### P-05  Commenti che dicono un'altra cosa rispetto al codice
- `script/stanza.gd:118-122`: il commento sul campo largo della regia sta sopra `GRANDEZZE_SAGOME`; la costante di cui
  parla (`ZONE_LARGHE`) è alla riga 146.
- `script/stanza.gd:600`: su `scalabili_extra` c'è in coda il commento della Velata ("riga 39: sulla terrazza...").
- `script/stanza.gd:605`: "in ginocchio al centro della cripta, si alza quando arrivi", ma la riga 611 la mette subito in
  INSEGUE.
- `script/stanza.gd:211`: "anche quelli ... dei livelli": nei livelli `_vento` non gira (C-07).
- `script/stanza.gd:460-461`: "le vicine un fotogramma per volta": le chiamate differite girano tutte nello stesso
  fotogramma.
- `script/stanza.gd:2892-2893` e messaggio alla riga 2913 ("nella sala della cripta"): vale solo per la stanza di prova,
  ma il ramo si prende anche in un livello che arrivasse a `sogno_completato` senza "ritorno" (oggi il varco lì è già
  aperto, quindi non si vede).
- `script/acqua.gd:3-5`: "le regole stanno in Stanza.ACQUE": dalla riga 16 anche in `Marea`.
- `script/postazione.gd:3-8`: l'elenco in testa non ha "banco" e "porta".
- `script/segreto.gd:194`: la riga del diario "dietro una pietra che suonava vuota" si scrive per tutti e tre i
  frammenti; `segreto.gd:199` "(%d di 3)" conta i simboli della prima porta trovata nell'albero (0 se nella stanza non
  c'è una porta).

### P-06  Calcoli a ogni fotogramma che basterebbe fare ogni tanto
- `script/stanza.gd:235, 2891-2913`: `_controlla_uscita` a ogni fotogramma; con il varco di ritorno chiuso scorre tutti i
  nemici dell'albero (`_boss_vivi`). Basta ogni 0,25 s (c'è già `_t_luci`).
- `script/stanza.gd:252-262`: tremolio di tutte le torce, anche quelle spente, fuori vista o in pezzi nascosti.
- `script/stanza.gd:270-272`: un array nuovo a ogni fotogramma per `_tempi_stanze` (serve solo al rapporto del bot).
- `script/stanza.gd:707, 749`: `zona_scalabile` e `forza_su` creano un array nuovo (somma di due elenchi) a ogni chiamata
  di chi gioca e dei nemici.
- `script/occhi_nel_buio.gd:33-60`: `stanza.illuminato()` (tutte le torce) e `queue_redraw()` a ogni fotogramma, anche
  con gli occhi chiusi.
- `script/segreto.gd:215-217`: `_process` acceso per lapidi e porte, serve solo al frammento; `etichetta()` della porta
  (`179`) chiama `accesa()`, che ricolora i simboli a ogni richiesta dell'HUD.
- `script/finto.gd:55-73`: `_process` resta acceso per le figure già svanite e nascoste (i fantasmi delle morti passate
  possono essere molti).
- `script/riposo.gd:72`, `ricordo.gd:64`, `postazione.gd:202`, `veggente.gd:55`: una luce che respira a ogni fotogramma,
  ognuna col suo `_process`.

### P-07  Nei livelli solo muri e nemici seguono le stanze vicine
- Dove: `script/stanza.gd:410-450` (forzieri, maree, forze, eventi, finti, veggenti, arene, altari, postazioni, ricordi,
  topi, corvi, occhi, nebbie basse: tutti figli diretti della stanza, creati subito per tutto il livello).
- Cosa: restano accesi e disegnati per tutto il livello. Un terremoto di una stanza mai vista fa cadere sassi, lascia
  macerie e conta `terremoti` e `detriti_caduti` nel rapporto; ogni forziere lontano fa il suo raggio verso terra
  (`Ombra`) dove il pavimento non è ancora costruito; ogni marea aggiorna shader e luci.
- Certezza: certa (lettura); costo non misurato
- Proposta: dare a `_costruisci_livello` una funzione sola "metti nella stanza i" e spegnere con `_aggiorna_pezzi` anche
  questi nodi (serve prima del Mondo 1, che avrà livelli più lunghi).

### P-08  Uno shader nuovo per ogni `Acqua`
- Dove: `script/acqua.gd:80-83` (`Shader.new()` e `s.code = SHADER` in ogni `_ready`).
- Cosa: ogni vasca e ogni marea compila il suo shader (uno scatto a velo chiuso in più per ognuna).
- Proposta: uno `static var` come `Effetti._vento`.

### P-09  Doppioni
- `attraversabile`/`_passaggio`: lo stesso ciclo in `spuntoni.gd:103-121`, `pendolo.gd:162-182`, `evento.gd:113-128`
  (cambia solo la domanda "qui adesso è pericoloso?").
- Nemico creato a mano in quattro posti con le stesse righe: `stanza.gd:604-611` (Penitenza), `1738-1749` (mimic),
  `2388-2401` (strano), `arena.gd:105-117`. `_nemico()` esiste già.
- `da_mettere[tipo] = Memoria.nemesi_per(tipo)`: tre volte (`stanza.gd:400-402, 639-641, 1766-1768`).
- Barili creati con lo stesso ciclo: `stanza.gd:1444-1450` e `1616-1623`.
- "Sprite2D + `texture_repeat` + `SpriteAnimato.tela(..., "fondamenta", ...)`": una quindicina di volte in `stanza.gd`
  (1089-1116, 1142-1160, 1224-1232, 1669-1676, 1708-1715, 1918-1926...), più `porta.gd:46-52`, `arena.gd:189-195`,
  `finto.gd:24-32`. `_riempi()` fa già quasi lo stesso.
- Gradiente "respiro": `stanza.gd:2436-2438` e `2496-2498`.
- Stipiti: `_cornice_grata` (`1668-1676`) e `_cornice_dritta` (`1707-1715`).
- `Marea._ready` apre le grate con `apri()` (`marea.gd:119-124`): suono "porta" ed evento nel rapporto alla creazione del
  livello; per lo stato iniziale c'è `Porta.apri_subito()`.

### P-10  `Evento._ferisci_sotto` mescola due orologi
- Dove: `script/evento.gd:294` (`_t + Time.get_ticks_msec() / 1000.0` come "ora" per l'attesa di 0,8 s fra due colpi).
- Cosa: `_t` si azzera a ogni fase, quindi si è aggiunto l'orologio vero, che non segue il rallentatore né la velocità di
  gioco. Un contatore proprio dell'evento che non si azzera mai fa lo stesso lavoro.

### P-11  Dove tagliare `stanza.gd` (2946 righe)
Tagli naturali, a comportamento invariato (classi statiche o nodi figli, come già `Profondita` e `Sfondo3D`):
1. **Dati della stanza di prova** (17-146, 594-601, 871-939): costanti, muri, `ARREDI`, `superfici()`,
   `passaggi_speciali()` → `stanza_di_prova_dati.gd`.
2. **Costruzione della stanza di prova** (663-699, 1314-1330, 1437-1624, 1729-1736, 1763-1797, 1825-1901, 1994-2025,
   2484-2545): `_muro_di_fondo`, `_solidi`, `_decorazioni`, `_oggetti`, `_galleria`, `_nemici`, `_sotterraneo`,
   `_segreti_della_cripta`, `_raggi` → un costruttore a parte (circa 800 righe).
3. **Livelli a pezzi** (347-547): `_costruisci_livello`, `_aggiorna_pezzi`, `_costruisci_pezzo`, `_muro_della_stanza`,
   telecamera del livello.
4. **Mattoni di pietra** (959-1290, 1626-1727, 1903-1991, 2703-2715): `_blocco`, `_piattaforma`, `_lastre`, `_bordi`,
   pilastri, mensole, cornici, `_velo`, `_sprite` → "muratore" usato da 2 e 3.
5. **Atmosfera** (275-319, 1292-1311, 1358-1434, 2148-2305, 2312-2356, 2406-2482, 2547-2700, 2720-2882): tinta per zona,
   vento, torce e fiamme, corvi, topi, gocce, occhi, meteo, nebbia, primo piano, profilo, luci.
6. **Regole del sogno** (551-645, 2361-2403, 2885-2921): ondate, Penitenza, Dormiente, uscita.
7. **Acqua e forze** (713-868): maree, forze, sacche, `acqua_in`.

---

# Dubbi (da decidere, non contati fra i difetti)

- **Ondate nei livelli del percorso**: in `cripta_prova` e `cripta_cuore` le ondate sono attive (spente solo in rifugio e
  spedizioni). Battuti tutti i nemici del livello, rinascono in tutte le stanze per tre volte, mentre il varco d'uscita è
  sempre aperto. Non ho trovato una decisione scritta che dica se è voluto.
- **Custode da rifare all'infinito**: la porta dei sigilli resta accesa e ogni ingresso ricostruisce l'area col Custode
  (`principale.gd:623`): nello stesso sogno si può rientrare e riprendere la ricompensa ogni volta.
- **`Uscita.usata`** (`uscita.gd:68`) diventa vera prima di sapere se `Principale` accetta il passaggio (`_in_transizione`):
  se lo rifiuta il varco resta inutilizzabile. Non ho trovato un modo concreto di arrivarci giocando.
- **Varco della stanza di prova sul pilastro**: `USCITA_PROVA` è a x 715, un pilastro del muro è a x 716
  (`stanza.gd:1318`): lo squarcio di luce si disegna sopra il fusto. Da guardare in foto.
- **Porta dei sigilli accanto alla piastra della balestra**: porta a x 2030, piastra a x 2010 (larga 34): chi si ferma
  alla porta sta sulla piastra e si prende il dardo. Può essere voluto.
- **Marea che allaga**: sopra il pavimento l'acqua prende tutta la stanza (`marea.gd:55-60`) e si ferma di netto al
  confine: nel varco verso la stanza accanto si vede una parete d'acqua alta 72 px. Da guardare in foto.
- **`Rompibile`** usa `process_mode = DISABLED` su un corpo fisico (`rompibile.gd:64`), contro la nota del progetto
  ("mai su un corpo fisico"): qui è un corpo fermo liberato subito dopo, non ho motivo di credere che dia errori.

# Cosa non ho controllato

- Niente è stato eseguito: nessuna prova, nessuna foto. Gli effetti di fisica (nemico creato dentro un blocco, parete
  dell'arena contro un nemico, porta che si chiude su chi gioca) sono dedotti.
- `test/prova.gd` non è stata letta: non so dire se le prove della mia zona possono fallire davvero.
- Il bot e il navigatore (come usano superfici, trappole, maree) non sono stati letti.
- Non ho ricostruito i livelli con molti semi: ho controllato a mano tipi e uscite delle stanze (ogni slot ha stanze
  bastanti e il costruttore non ha cicli: senza stanze adatte restituisce `{}` e basta) e le misure dei dati.
- `Rifugio.definizione()` (riparazioni che entrano nella stanza) e `Luoghi.costruisci` oltre le prime righe.
