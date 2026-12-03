# Revisione 06 — ossatura del gioco e rapporto col telefono

Sola lettura: nessun file del repository modificato, Godot mai lanciato.

## Cosa ho letto

- **Per intero**: `script/principale.gd`, `script/dispositivo.gd`, `script/aggiornatore.gd`, `script/rapporto.gd` (con la
  classe interna `RegistroMotore`, righe 13-51), `script/suoni.gd`, `script/impostazioni.gd`,
  `android_plugin/src/com/vincenzo/nonnarrato/NonNarratoAndroid.java`, `addons/nonnarrato_android/esportazione.gd` e
  `plugin.cfg`, `.github/workflows/android.yml`, `.github/workflows/claude.yml`, `export_presets.cfg`, `project.godot`,
  `strumenti/compila_plugin.sh`, `.gitignore`.
- **Solo in parte** (i punti chiamati dalla mia zona): `script/bot.gd` (avvia, ferma, `_esegui`, `_concludi`,
  `_lascia_la_stanza_a_chi_gioca`), `script/partita.gd` (salva, applica), `script/rifugio.gd` (`notte_passata`),
  `script/sogno.gd` (righe 1-75), `script/dialogo.gd` (pausa, scelte, `_input`), `script/effetti.gd` (velocità, fermo
  immagine), `script/regia.gd` (rallentatore), `script/menu.gd` (cursori, tasti del bot, avvio), `script/stanza.gd`
  (`_meteo`, `_applica_profilo`), `test/prova.gd` (come finisce la prova).
- **Non letti**: tutto il resto (`stanza.gd`, `giocatore.gd`, `nemico.gd`, `hud.gd`, `titolo.gd`, `avvio.gd`, `menu.gd`
  quasi interi), gli shader, `Salvataggio`, `Crescita`, `Controlli`.

Voci: **26 da correggere (C)**, **20 da pulire (P)**. In fondo: dubbi scartati e cose fuori zona da passare ad altri.

---

## Da correggere

### C-01  "Continua" nel rifugio fa passare un'altra notte (e può rubare materiali) a ogni ripresa
- Dove: script/principale.gd:230-231 (`_entra`), 409-428 (`vai_al_rifugio`); script/rifugio.gd:81-106 (`notte_passata`)
- Cosa: riprendendo un salvataggio fatto nel rifugio, `_entra` chiama `vai_al_rifugio()`, che chiama sempre
  `Rifugio.notte_passata()`: `Crescita.notti += 1` e, a caso, furto di materiali o ospite ferito.
- Scenario: chi gioca muore, si sveglia nel rifugio, chiude il gioco. Ogni volta che riapre e preme "Continua" passa una
  notte in più e, con la probabilità di visita, perde materiali o umore di un ospite senza aver giocato. Dieci riaperture
  = dieci notti (le spedizioni di `Luoghi`, l'agitazione del Dormiente e la forza dei nemici dipendono dalle notti).
- Gravità: grave
- Certezza: certa (letti chiamante e chiamato)
- Proposta: `vai_al_rifugio(passa_la_notte := true)`; da `_entra` chiamarla con `false`.

### C-02  `in_rifugio` e `in_area_segreta` non tornano falsi entrando dal titolo
- Dove: script/principale.gd:210-264 (`_entra`), 398-402 (`_al_primo_livello`), 293-303 (`dopo_il_bot`); lettori:
  script/partita.gd:74, script/riposo.gd:43, principale.gd:461, 611
- Cosa: `_entra` rifà livello e stanza ma non rimette `in_rifugio = false`, `in_area_segreta = false`, `_ritorno = {}`.
  Li azzerano solo la morte, il portale e l'uscita dell'area.
- Scenario A: nel rifugio, menu, "Salva e torna al titolo", "Nuovo sogno". Si è nella cripta ma `in_rifugio` è ancora
  vero: `Partita.salva` scrive `rifugio: true` (il prossimo "Continua" riporta nel rifugio e fa passare una notte,
  C-01), l'altare non offre "Torna al rifugio" (riposo.gd:43) e `torna_al_rifugio` esce subito (riga 461).
- Scenario B: dentro l'area segreta, "Salva e torna al titolo", "Continua". Si riparte dal livello normale con
  `in_area_segreta` vero: la porta dei sigilli non fa più entrare (`entra_area_segreta` esce alla riga 611) finché non
  si muore.
- Gravità: grave
- Certezza: certa
- Proposta: in `_entra`, prima dei due rami: `in_rifugio = false; in_area_segreta = false; _ritorno = {}` (il ramo
  "rifugio" lo rimette vero da `vai_al_rifugio`).

### C-03  Bot avviato dal rifugio: le prove tecniche girano dentro il rifugio
- Dove: script/principale.gd:369-395 (`avvia_bot`); script/bot.gd:210-238 (`avvia`), 2371-2384 (`_esegui`)
- Cosa: né `avvia_bot` né `Bot._esegui` rimettono `livello_attivo = {}` e `in_rifugio = false`; `ricomincia_stanza()`
  ricostruisce il livello che c'era. Il navigatore del bot invece parte da `Stanza.superfici()` (stanza di prova).
- Scenario: chi gioca muore (si sveglia sempre nel rifugio), apre la pausa e preme "Fai giocare il bot" (o torna al titolo
  e preme "Bot"). Il bot fa le prove tecniche dentro il rifugio con le superfici della stanza di prova: controlli falliti
  a raffica e rapporto falso. Da riga di comando (`--bot`) non succede: per questo le prove non lo vedono.
- Gravità: media
- Certezza: certa (nessuno azzera `livello_attivo` prima di bot.gd:2530)
- Proposta: in `avvia_bot`, prima di creare il bot: `_al_primo_livello(); in_rifugio = false; in_area_segreta = false;
  _ritorno = {}`.

### C-04  Bot fermato durante un cambio di stanza o una morte: niente titolo e partita che non si salva più
- Dove: script/principale.gd:293-303 (`dopo_il_bot`); script/bot.gd:5841-5845, 3822-3825
- Cosa: `dopo_il_bot` esce subito se `_in_transizione` è vero, e chi la chiama non riprova.
- Scenario: il bot è appena morto (la transizione di `_su_morte` dura circa 4,7 s) o sta cambiando stanza
  (`ricomincia_con_velo`, 1,45 s, una trentina di volte per giro). Chi gioca preme pausa per fermarlo, oppure il gioco va
  in secondo piano. `_concludi` aspetta 0,3 s di velo e chiama `dopo_il_bot`, che esce. Risultato: nessun titolo, stanza
  sporca del bot, e `Partita.attiva` resta falsa (messa da `avvia_bot` riga 378): chi gioca continua a giocare ma niente
  si salva più, in silenzio.
- In più (probabile, finestra di 0,3 s): se il bot viene fermato all'inizio della dissolvenza della sua morte,
  `_concludi` rimette `Crescita` di chi gioca e spegne `bot_attivo` prima che `_su_morte` riprenda; le righe 1102-1116
  girano allora come per chi gioca: `Rifugio.perdi_zaino()`, `vai_al_rifugio()` e una notte che passa sui dati veri.
- Gravità: grave
- Certezza: certa
- Proposta: in `dopo_il_bot` aspettare la fine dell'altra transizione (`while _in_transizione: await
  get_tree().process_frame`) invece di uscire.

### C-05  Monete perse e fiasche ricaricate a ogni cambio di livello e all'area segreta
- Dove: script/principale.gd:566 e 587-591 (`passa_livello`), 536-555 (`parti_dal_rifugio`), 615-617, 637 e 659-665
  (`_porta_con_te`), 522-533 (`rifai_rifugio`); script/giocatore.gd:226-227
- Cosa: il giocatore nuovo nasce con `monete = 0` e fiasche piene; nei passaggi si riportano solo vita, energia e
  munizioni. Le monete si riportano solo in `torna_al_rifugio` e `rifai_rifugio` (che a sua volta perde energia,
  munizioni e fiasche).
- Scenario: chi gioca raccoglie monete nella cripta e passa il varco verso "Le gallerie sepolte": arriva con 0 monete
  (giocatore.gd:227 dice che si perdono solo morendo) e subito `Partita.salva` scrive 0. Entrando e uscendo dall'area
  segreta lo stesso, e in più le fiasche tornano piene: tre cure gratis prima del boss segreto, contro "difficile ma
  giusto". Dal rifugio al portale le monete portate a casa spariscono (qui l'intenzione non è scritta: da confermare).
- Gravità: grave
- Certezza: certa (cercati `.monete =` e `.fiasche =` in tutto `script/`: solo principale.gd:480, 531 e partita.gd)
- Proposta: una sola coppia di funzioni `_cosa_porta(g) -> Dictionary` e `_ridai(g, d)` con vita, energia, munizioni,
  monete, fiasche, usata da tutti i passaggi (vedi P-03).

### C-06  Menu di pausa aperto sopra un dialogo, una scelta o la mappa: alla chiusura il mondo riparte
- Dove: script/principale.gd:317-322, 333-344, 726-743 (`_alterna_pausa`, `_riprendi`); script/dialogo.gd:224-237,
  259-262, 295-299; script/mappa_sogni.gd:29-35
- Cosa: dialoghi, scelte e mappa dei sogni fermano il gioco da soli (`get_tree().paused = true`). `_alterna_pausa` non
  guarda se il gioco era già fermo e `_riprendi` mette sempre `paused = false`.
- Scenario: chi gioca parla con la Velata (nemici svegli intorno) e arriva una chiamata: il gioco va in secondo piano
  (`NOTIFICATION_APPLICATION_PAUSED`, riga 321) e al ritorno c'è il menu di pausa. "Riprendi": il mondo riparte con il
  riquadro del dialogo ancora aperto; i tasti Salta/Attacca/Afferra li prende il dialogo (`Dialogo._input`), quindi i
  nemici colpiscono chi non può difendersi. Lo stesso col tasto Indietro o Pausa durante una scelta o sulla mappa.
- Gravità: media
- Certezza: certa
- Proposta: in `_alterna_pausa` ricordare `_era_fermo := get_tree().paused` prima di aprire il menu; in `_riprendi`
  togliere la pausa solo se `_era_fermo` era falso.

### C-07  Una morte durante un'altra transizione viene ignorata per sempre (e a velo chiuso il mondo gira)
- Dove: script/principale.gd:1081-1083 (`_su_morte`), code delle transizioni: 584-606, 668-674, 450-455, 1123-1129;
  script/giocatore.gd:1656-1658 (`morto` emesso una volta sola)
- Cosa: `_su_morte` esce se `_in_transizione` è vero e il segnale `morto` non viene più emesso. Dopo ogni cambio di
  stanza la stanza nuova gira senza pausa dietro il velo nero con la scritta (2,7 s in `passa_livello`, 1,8 s in
  `_togli_velo`, 2 s nelle spedizioni, 4,1 s dopo una morte per bot e prove).
- Scenario: chi gioca torna dall'area segreta nella cripta all'ondata salvata (`torna_dall_area_segreta`), con i nemici
  di quell'ondata vicini alla porta. Per 1,8 s lo schermo è nero ma i nemici si muovono e colpiscono (contro la regola
  "niente danni da cose che non si vedono"). Se il colpo è mortale, 1,4 s dopo `morto` arriva mentre `_in_transizione`
  è ancora vero: nessun risveglio, il personaggio resta a terra morto per sempre. `Partita.salva` rifiuta di salvare un
  morto (partita.gd:59), quindi si esce solo da "Salva e torna al titolo".
- Gravità: media
- Certezza: certa sul codice; probabilità bassa (serve un nemico accanto al punto d'arrivo)
- Proposta: in `_su_morte`, al posto dell'uscita: aspettare la fine della transizione e ripartire solo se quel giocatore
  è ancora valido e morto. In più tenere fermo il mondo (`mondo.process_mode = PROCESS_MODE_DISABLED`, o la pausa) finché
  il velo non comincia ad aprirsi.

### C-08  L'orologio del sogno e i caduti si azzerano a ogni cambio di stanza
- Dove: script/principale.gd:905 (`Sogno.comincia(sogno)` dentro `_nuova_stanza`); script/sogno.gd:16-21, 30-36, 39-46
- Cosa: `_nuova_stanza` chiama `Sogno.comincia` ogni volta, anche quando il sogno è lo stesso (cambio di livello, area
  segreta andata e ritorno, stanza riparata del rifugio, "Continua"). `comincia` azzera `_inizio_ms` e `_uccisi_inizio`.
- Scenario: chi gioca sta 10 minuti nel primo livello (agitazione del Dormiente a 2) e batte 15 nemici, passa il varco e
  muore dopo un minuto. Il riassunto dice "meno di un minuto, nemici caduti: 2", il diario "dopo 0 minuti", e
  l'agitazione era tornata a 0 al passaggio: il sogno si alleggerisce a ogni varco (contro "i nemici non si rendono più
  facili").
- Gravità: media
- Certezza: certa
- Proposta: chiamare `Sogno.comincia` solo quando cambia il numero del sogno (`if sogno != Sogno.numero`). Attenzione:
  bot e prove rifanno la stanza con lo stesso numero e oggi contano sull'azzeramento: `ricomincia_stanza` può chiamarla
  apposta.

### C-09  L'orologio del sogno conta anche la pausa e il tempo in secondo piano
- Dove: script/sogno.gd:18, 24-25 (`Time.get_ticks_msec()`), usato da `agitazione()` (30-36) e `riassunto()`
- Cosa: il tempo del sogno è tempo vero di orologio, non tempo giocato.
- Scenario: chi gioca apre la pausa (o lascia il gioco in secondo piano) per 12 minuti. Al ritorno il Dormiente è già al
  massimo dell'agitazione (3) senza che si sia giocato, e alla morte il riassunto dice "12 min".
- Gravità: media
- Certezza: certa sul calcolo; l'effetto sull'agitazione in `Stanza._dormiente` non l'ho letto riga per riga (probabile)
- Proposta: contare i secondi in un `_process` che gira solo a gioco non in pausa (Principale ha già `mondo` in
  `PROCESS_MODE_PAUSABLE`), oppure sommare `delta` da `Stanza._process`.

### C-10  Dopo "Salva e torna al titolo" la musica resta abbassata per tutta la partita
- Dove: script/principale.gd:267-274 (`torna_al_titolo`), 737-743 (`_riprendi`), 189-199 (`mostra_titolo`);
  script/suoni.gd:360-361, 373-375
- Cosa: aprendo la pausa si chiama `Suoni.in_pausa(true)` (musica × 0,4 con `audio/pausa_attenua`, che di serie è
  vero). Tornando al titolo `_riprendi` esce prima di `Suoni.in_pausa(false)` (ramo `_al_titolo`), e né `mostra_titolo`
  né `_entra` né `avvia_bot` la richiamano.
- Scenario: pausa, "Salva e torna al titolo", "Continua": la musica resta al 40% finché non si apre e chiude di nuovo
  la pausa. Il commento di `mostra_titolo` dice "la musica continua a pieno volume".
- Gravità: media
- Certezza: certa (`Suoni.in_pausa` è chiamata solo a principale.gd:732 e 743)
- Proposta: `Suoni.in_pausa(false)` in `mostra_titolo`.

### C-11  Meteo "silenzio": il volume della musica non torna più, e la prima pausa lo annulla
- Dove: script/stanza.gd:2349-2353 (`_meteo`); script/suoni.gd:352-363 (`applica`), 457-464 (`stanza_tolta`)
- Cosa: col meteo "silenzio" (un sogno su sei, `Sogno.METEO`) la stanza mette direttamente il bus Musica a -40 dB.
  `Suoni.applica()` (che rimette il volume scelto) gira solo quando cambia un'impostazione audio, l'uscita del suono o
  la pausa; `stanza_tolta` non lo rimette.
- Scenario A: sogno col silenzio, si muore: nel rifugio e nel sogno dopo (meteo sereno) la musica resta muta finché non
  si apre la pausa. Scenario B: durante il sogno silenzioso si apre e chiude la pausa: la musica torna a pieno volume e
  il silenzio è finito. Nelle prove e col bot il meteo è sempre sereno: non si vede.
- Gravità: media
- Certezza: certa (`set_bus_volume` compare solo in stanza.gd:2353 e suoni.gd:362)
- Proposta: `Suoni.imposta_silenzio(si)` che tiene uno stato usato dentro `applica()` e azzerato in `stanza_tolta()`.

### C-12  Il battito del cuore continua in pausa e sulla schermata iniziale
- Dove: script/suoni.gd:259-264 (`_process`, nodo in `PROCESS_MODE_ALWAYS`), 234-240; script/principale.gd:189-199
- Cosa: con `pericolo` vero il battito suona ogni 1,05 s anche a gioco fermo. La stanza aggiorna `pericolo` solo
  mentre gira; `mostra_titolo` rimette la tensione ma non il pericolo.
- Scenario: con poca vita si apre la pausa e si sceglie "Salva e torna al titolo": sul titolo il cuore continua a
  battere e la musica resta ovattata finché non si entra in una stanza nuova. Con le didascalie accese compare a
  ripetizione "Il cuore batte forte".
- Gravità: minore
- Certezza: certa
- Proposta: `Suoni.imposta_pericolo(false)` in `mostra_titolo`, e in `_process` saltare il battito se
  `get_tree().paused`.

### C-13  File-segnale della frequenza: se il gioco si chiude nei 2,5 s, i 90/120 Hz non si chiedono mai più
- Dove: script/dispositivo.gd:506-508, 513-525, 566-567 (`SEGNO_FREQUENZA`); stesso schema per `SEGNO_JNI` 167-169, 177-213
- Cosa: `_richiedi_frequenza` scrive `user://frequenza_in_corso` e lo toglie solo `_dopo_frequenza`, 2,5 s dopo, con un
  timer. Se il file c'è, ogni richiesta futura è "saltata". Nessun altro punto lo cancella (cercato in tutto il
  repository), nemmeno un aggiornamento dell'app.
- Scenario: chi gioca ha scelto 120 FPS. A ogni avvio e a ogni ritorno dal secondo piano parte la richiesta (righe 410 e
  491-494). Se entro quei 2,5 s (3,5 al ritorno) preme Home e Android poi chiude il gioco, o lo toglie dalle app recenti,
  il file resta: da lì in poi il gioco resta a 60 Hz per sempre, senza spiegazione, finché non si cancellano i dati.
  In più: due cambi del limite FPS entro 2,5 s (60 → 120 → 90) fanno saltare il secondo, che parte solo al prossimo
  cambio di un'impostazione qualsiasi.
- Per `SEGNO_JNI` la finestra è di pochi millisecondi (lettura nello stesso fotogramma), ma l'effetto è lo stesso e più
  grave: dopo un solo arresto a metà lettura, batteria, calore, risparmio energetico e plugin non si leggono mai più
  (anche la protezione dal caldo, "la salute del dispositivo viene prima").
- Gravità: media
- Certezza: certa sul codice; quanto spesso capiti sul telefono non si può misurare da qui
- Proposta: togliere il file appena la richiesta ha risposto (quando `_esito_frequenza` viene scritto), non dopo un tempo
  fisso; e scrivere nel file la versione del gioco: un file-segnale di una versione vecchia (o più vecchio di N avvii) si
  ignora e si riprova una volta.

### C-14  Ogni impostazione cambiata: una scrittura su disco e tutta la grafica riapplicata (cursori e "ripristina")
- Dove: script/impostazioni.gd:127-137, 140-144, 191-196; script/dispositivo.gd:113, 340-411; script/menu.gd:771-774;
  ascoltatori di `profilo_cambiato`: principale.gd:146, stanza.gd:205/229, figura_viva.gd:218, menu.gd:66, suoni.gd:87
- Cosa: (1) `scrivi` salva il file a ogni cambio, e i cursori del menu scrivono a ogni scatto di `value_changed`
  (`Salvataggio.scrivi_cfg` = scrittura, rilettura, copia, rinomina). (2) `Dispositivo` chiama `applica()` per
  qualunque chiave (anche volume o opacità dell'HUD) e `applica()` emette sempre `profilo_cambiato`: Principale rifà
  `_applica_hdr` e `_ridimensiona`, la Stanza rimette il materiale a tutti i muri e l'`amount` delle particelle
  (stanza.gd:2749-2752: cambiare `amount` fa ripartire le particelle), il menu ricarica tutti i valori due volte.
  (3) `ripristina()` emette `cambiata` per tutte le chiavi (circa 75), cambiate o no: 75 applicazioni complete di fila.
- Scenario: trascinando il cursore del volume della musica da 0 a 100 il gioco scrive il file decine di volte al secondo
  e ogni volta rifà grafica, schermo (v-sync, orientamento) e menu: il menu scatta. Il bot chiama `Impostazioni.ripristina()`
  all'inizio e alla fine: è il punto dove i rapporti del Pixel segnano scatti di 100-150 ms (oggi nascosti dietro il velo).
- Gravità: media
- Certezza: certa sul percorso; il peso in millisecondi non è misurato
- Proposta: `Impostazioni._salva` rimandato (una scrittura al massimo ogni mezzo secondo, più una alla chiusura del menu e
  a `APPLICATION_PAUSED`); `Dispositivo` reagisce solo alle chiavi `grafica/` e `schermo/` ed emette `profilo_cambiato`
  solo se profilo o FPS sono davvero cambiati; `ripristina()` emette solo per le chiavi cambiate (come già fa
  `ripristina_scheda`).

### C-15  FPS misurati con il tempo "di gioco": con la velocità ridotta o il bot veloce i numeri sono sbagliati
- Dove: script/rapporto.gd:109-133 (`_process`), script/dispositivo.gd:648-688; script/effetti.gd:237-247, 255
- Cosa: `delta` di `_process` è moltiplicato per `Engine.time_scale`. Rapporto e Dispositivo lo usano come tempo vero.
- Scenario A: chi gioca usa l'accessibilità "velocità 50%" su un telefono debole che fa 35 FPS: `Dispositivo` calcola 70
  FPS e non abbassa mai la qualità (dovrebbe sotto 45); nel rapporto FPS doppi e durata dimezzata. Scenario B: "Guarda il
  bot (veloce)" (velocità 2): il rapporto segna 30 FPS e conta come "scatto oltre 50 ms" ogni fotogramma sopra i 25 ms
  veri. Scenario C: nei fermi immagine (`time_scale` 0,05) i fotogrammi contano quasi zero tempo e gonfiano la media.
- Gravità: media
- Certezza: certa
- Proposta: nei due `_process` misurare con `Time.get_ticks_usec()` (differenza dal fotogramma prima) invece di `delta`.

### C-16  I rapporti copiati in Download non si cancellano mai
- Dove: script/rapporto.gd:324-345 (`_copia_in_download`), 348-358 (`_elimina_vecchi`)
- Cosa: `_elimina_vecchi` tiene 20 file solo in `user://rapporti`. La copia in `Download/NonNarrato_report` (un file per
  sessione, fino a circa 1 MB coi rapporti del bot) non ha limite.
- Scenario: dopo mesi di gioco la cartella Download del telefono contiene centinaia di rapporti.
- Gravità: media
- Certezza: certa
- Proposta: la stessa regola dei 20 anche nella cartella di Download (i file creati dal gioco li può cancellare; se
  Android rifiuta, si lascia perdere senza errore).

### C-17  Aggiornamento: senza impronta si installa lo stesso; un file rifiutato non si cancella
- Dove: script/aggiornatore.gd:118-122, 172-174 (impronta vuota), 248-252 (`impronta_valida`), 164-166 (file già
  scaricato), 255-275 (`_verifica_e_installa`), 235-237 (`scaricata`)
- Cosa: (1) se la richiesta del file `.sha256` fallisce (rete, 10 s di attesa), `_sha_atteso` resta vuoto e
  `impronta_valida` accetta qualunque file che esiste. Il commento dice "versioni vecchie", ma la compilazione pubblica
  l'impronta a ogni versione dalla 0.1.17. Con la ripresa a pezzi (C-18) è l'unico controllo che il file unito sia giusto.
  (2) Il ramo "già scaricato" (riga 164) usa l'impronta rimasta in memoria: dopo un riavvio è vuota. (3) Se il plugin
  rifiuta il file (`apk_illeggibile`...) o l'installazione fallisce, il file resta e `scaricata` anche: ogni "Aggiorna"
  riprova lo stesso file. (4) Se l'impronta non torna il file si cancella ma `scaricata` resta: al prossimo scaricamento
  interrotto la ripresa automatica prende il ramo "già scaricato" con un file a metà e lo butta via.
- Scenario: la rete cade un attimo sulla richiesta dell'impronta, poi lo scaricamento si interrompe e riprende a pezzi con
  un errore di unione: il file sbagliato arriva a `verificaApk`, che lo rifiuta; da lì "Aggiornamento rifiutato" a ogni
  tentativo finché non esce una versione nuova. Non si installa un APK estraneo (lo fermano il plugin e Android), ma
  l'aggiornamento resta bloccato.
- Nota: la firma del canale di prova è pubblica per scelta (`distribuzione/chiave_prova.keystore`), quindi il controllo
  "stessa firma" non prova da dove viene il file: la sicurezza vera è il collegamento HTTPS a GitHub.
- Gravità: media
- Certezza: certa sul codice
- Proposta: senza impronta non si installa (si riprova la richiesta); a ogni rifiuto (impronta, plugin, installazione con
  codice 4, 5 o 7) cancellare file e chiave `scaricata`; nel ramo "già scaricato" richiedere di nuovo l'impronta.

### C-18  Ripresa dello scaricamento: il pezzo si attacca sempre in coda, anche quando non è un pezzo
- Dove: script/aggiornatore.gd:208-212, 334-354 (`unisci_parti`, `_unisci_quel_che_c_e`)
- Cosa: quando la richiesta con `Range` fallisce, `_unisci_quel_che_c_e` unisce il file `.parte` come se la risposta fosse
  206. Ma `codice` è noto: con 200 (il server ha ignorato `Range` e rimanda tutto dall'inizio) o con un errore 4xx/5xx
  (il file `.parte` contiene la pagina d'errore: per esempio 416 se il file era già completo) si attacca roba sbagliata.
  In più `unisci_parti` carica tutto il pezzo in memoria (`get_file_as_bytes`): decine di MB sul telefono.
- Scenario: la connessione cade all'ultimo byte; alla ripresa il server risponde 416: la pagina d'errore finisce in coda
  a un APK completo, l'impronta non torna e si riscarica tutto da capo.
- Gravità: minore
- Certezza: certa sul codice (GitHub rispetta `Range`, quindi capita di rado)
- Proposta: unire solo se `codice == 206`; con 200 sostituire; con altro cancellare il pezzo. Copiare a blocchi.

### C-19  Plugin: sotto Android 13 chiunque può far aprire al gioco un'attività qualsiasi
- Dove: android_plugin/.../NonNarratoAndroid.java:84-113 (ricevitore), 301-309 (registrazione)
- Cosa: da Android 13 il ricevitore è `RECEIVER_NOT_EXPORTED`; sotto (API 24-32) `registerReceiver(ricevitore, filtro)`
  lo lascia aperto a tutte le app. Il ricevitore prende l'`Intent` dentro `EXTRA_INTENT` e lo lancia con
  `attivita.startActivity(conferma)` senza controllarlo.
- Scenario: su un telefono con Android 12 o meno, dopo un tentativo di aggiornamento (il ricevitore resta registrato fino
  alla chiusura), un'altra app manda `com.vincenzo.nonnarrato.STATO_INSTALLAZIONE` con stato "serve una conferma" e un
  intent suo: il gioco lo apre a proprio nome (difetto noto come "intent redirection").
- Gravità: media (sicurezza; serve un'app ostile sullo stesso telefono, e i telefoni di prova hanno Android 13+)
- Certezza: probabile (comportamento di Android noto, non provato su un telefono)
- Proposta: accettare la conferma solo se l'azione è `android.content.pm.action.CONFIRM_INSTALL` e l'id di sessione
  (`EXTRA_SESSION_ID`) è quello appena creato; togliere dall'intent i permessi sugli URI. Togliere il ricevitore
  (`unregisterReceiver`) quando arriva lo stato finale.

### C-20  Plugin: `hasAmplitudeControl` (Android 8) chiamato senza controllo della versione
- Dove: android_plugin/.../NonNarratoAndroid.java:507; export_presets.cfg:30 (`min_sdk` vuoto = quello di Godot, 24)
- Cosa: tutte le altre chiamate nuove hanno il controllo `Build.VERSION.SDK_INT`; questa no, ed è dentro un
  `catch (Exception)` che non prende `NoSuchMethodError`.
- Scenario: su Android 7.0/7.1 `infoDispositivo()` fa cadere il gioco al primo avvio; al secondo il file-segnale
  (C-13) spegne per sempre tutte le letture Android.
- Gravità: minore
- Certezza: probabile (il minimo di Godot 4.7 non l'ho potuto leggere dai modelli)
- Proposta: `Build.VERSION.SDK_INT >= 26 && vibrazione.hasAmplitudeControl()`.

### C-21  Compilazione: gli errori di script durante la prova non la fanno fallire
- Dove: .github/workflows/android.yml:91-96, 98-107; test/prova.gd:256-272
- Cosa: il passo guarda solo la riga "PROVA FINE falliti: 0" e il codice d'uscita. Un errore di script dentro una prova
  chiamata senza `await` (`_prova_proporzioni()`, `_prova_armonia()`, `_prova_quaternius()`, prova.gd:257-259) ferma
  quella funzione a metà: i controlli dopo non girano, non contano come falliti e la riga finale dice 0. Gli errori del
  motore si contano solo dentro il bot (`_concludi`), che finisce prima dei controlli singoli.
- Scenario: un foglio rinominato fa dare "Invalid access" a metà di `_prova_armonia`: metà dei controlli sparisce, la
  compilazione è verde e la versione esce.
- Gravità: media
- Certezza: probabile (comportamento di Godot senza debugger: la funzione si interrompe e chi l'ha chiamata prosegue)
- Proposta: nei due passi aggiungere `! grep -qE "SCRIPT ERROR|Parse Error" build/registro_prova.txt` (e lo stesso per
  `registro_schermo.txt`).

### C-22  Compilazione: i registri grezzi vanno su un ramo pubblico senza la mascheratura di GitHub
- Dove: .github/workflows/android.yml:126-146 (firma), 171-187 (ramo `log-compilazione`)
- Cosa: `registro_export.txt` è l'uscita di Godot e Gradle scritta su file con `tee` e poi pubblicata. GitHub nasconde
  i segreti solo nella pagina delle Actions, non nei file. Oggi si firma con la chiave di prova (pubblica), ma quando ci
  sarà `RELEASE_KEYSTORE_PASSWORD` basta che Godot o Gradle stampino la riga di comando (per esempio con un errore)
  perché la password finisca nel ramo pubblico.
- Scenario: primo rilascio con la chiave segreta, Gradle fallisce e stampa i parametri: password e alias in chiaro su
  GitHub.
- Gravità: media (solo dal giorno in cui si usa la chiave segreta)
- Certezza: dubbia (non ho potuto vedere cosa stampa Godot 4.7.2 con la firma via variabili d'ambiente)
- Proposta: prima di pubblicare i registri, togliere dal file i valori dei tre segreti (`sed` con le variabili), oppure
  non salvare `registro_export.txt` quando `CHIAVE_BASE64` è presente.

### C-23  `claude.yml`: parte per chiunque scriva "@claude" e usa azioni non fissate
- Dove: .github/workflows/claude.yml:13-34
- Cosa: il repository è pubblico; il lavoro parte per qualunque issue o commento con "@claude", senza guardare chi
  scrive, con permesso di scrittura sul codice, Bash e la chiave dell'abbonamento di Vincenzo. Le due azioni sono
  puntate a etichette mobili (`@v4`, `@v1`).
- Scenario: uno sconosciuto apre un'issue con "@claude" e istruzioni dentro. Se l'azione rifiuta da sé chi non ha i
  permessi (credo di sì, ma non l'ho potuto verificare), il rischio resta per le issue di altri che Vincenzo commenta
  con "@claude": il testo dello sconosciuto viene letto come contesto.
- Gravità: media
- Certezza: dubbia (dipende dal comportamento predefinito dell'azione)
- Proposta: aggiungere all'`if` `github.event.comment.author_association == 'OWNER'` (e lo stesso per le issue) e
  fissare le azioni a un commit.

### C-24  Tween del velo mai fermati: due dissolvenze insieme lasciano il velo a metà
- Dove: script/principale.gd:197-198 (`mostra_titolo`), 215-217, 258-259 (`_entra`), 384 (`avvia_bot`), 280-290, e tutte
  le transizioni
- Cosa: ogni funzione crea il suo tween su `_velo.color:a` senza fermare quello di prima.
- Scenario: sul titolo appena comparso (dissolvenza di 0,8 s verso 0,45) si preme subito "Continua": il tween nuovo
  porta il velo a 1 in 0,3 s, ma quello del titolo continua a tirarlo verso 0,45: la stanza viene rifatta con il velo
  mezzo trasparente e si vede il cambio. Lo stesso aprendo la pausa durante la morte e scegliendo "Salva e torna al
  titolo": il tween della morte porta poi il velo a 0 e il titolo resta senza penombra, con la scritta del riassunto
  sopra.
- Gravità: minore
- Certezza: certa
- Proposta: un solo `_tween_velo` tenuto in una variabile: prima di crearne uno nuovo, `kill()` di quello vecchio.

### C-25  Calore senza isteresi: la qualità può cambiare ogni 8 secondi
- Dove: script/dispositivo.gd:691-706 (`_controllo_periodico`), 386-396
- Cosa: `riduzione_caldo` segue lo stato termico letto ogni 8 s, in su e in giù allo stesso modo. Col caldo si spegne
  "figure" (il mondo passa da doppia a singola definizione: tutte le tele e i fogli cambiano).
- Scenario: un telefono che oscilla fra stato termico 1 e 2 cambia definizione del mondo ogni 8 s, con uno scatto ogni
  volta, e il lavoro in più lo scalda di nuovo.
- Gravità: minore
- Certezza: probabile (Android smorza già un po' lo stato termico)
- Proposta: abbassare subito, rialzare solo dopo 4 letture fresche di fila (32 s).

### C-26  HDR acceso con il bagliore a zero: un passaggio in più che non mostra niente
- Dove: script/principale.gd:856-893 (`_applica_hdr`, `GLOW_FORZA[0] = 0.0`), 827-836
- Cosa: `hdr_attivo` non guarda il bagliore. Con `grafica/bagliore` 0 scelto a mano (o tolto dal caldo di livello 2, che
  però spegne anche l'HDR) e HDR acceso, il viewport `luce_hdr` si disegna ogni fotogramma con il glow a intensità 0.
- Scenario: chi spegne "Bagliore" nel menu Grafica per guadagnare FPS in "alta" continua a pagare il passaggio HDR.
- Gravità: minore
- Certezza: certa
- Proposta: `si = hdr_possibile() and profilo.hdr and int(profilo.bagliore) > 0`.

---

## Da pulire

### P-01  Codice morto in Principale
- Dove: script/principale.gd:405-406 (`_scordati_il_riposo`), 494 e 500 (`momenti_cupi`)
- Cosa: la funzione non è chiamata da nessuno (ovunque si scrive `punto_riposo = null` a mano: righe 472, 593, 1110);
  `momenti_cupi` viene solo aumentato ("per le prove", ma le prove non lo leggono: c'è già `Rapporto.conta`).
- Scenario / prova: cercati i due nomi in `script/`, `test/`, `strumenti/`: solo le definizioni.
- Certezza: certa
- Proposta: togliere `momenti_cupi`; usare `_scordati_il_riposo()` nei tre punti oppure toglierla.

### P-02  Dieci transizioni scritte dieci volte
- Dove: script/principale.gd `_entra` (210), `dopo_il_bot` (293), `parti_in_spedizione` (431), `torna_al_rifugio` (458),
  `parti_dal_rifugio` (536), `passa_livello` (558), `entra_area_segreta` (609), `torna_dall_area_segreta` (632),
  `ricomincia_con_velo` (705), `_su_morte` (1081), più `_togli_velo` (668) usato solo da tre
- Cosa: la stessa sequenza (guardia `_in_transizione`, velo che si chiude, scritta, stanza nuova, attesa, scritta via, velo
  che si apre, guardia tolta) con tempi e ordine leggermente diversi. Da qui nascono C-02, C-04, C-07, C-24.
- Certezza: certa
- Proposta: una funzione sola `_cambia_dietro_il_velo(testo, prepara: Callable, attesa)` che tiene il tween del velo,
  ferma il mondo, azzera gli stati (`in_rifugio`...) e accoda le richieste arrivate a metà.

### P-03  "Cosa porta con sé chi gioca" scritto quattro volte, ogni volta con campi diversi
- Dove: script/principale.gd:524, 566 e 587-591, 615-617, 637, 659-665
- Cosa: quattro dizionari a mano (vita/monete/verso; vita/energia/munizioni/arma; ...). La chiave `"arma"` si salva ma non
  si rimette mai (dalla riga 51 il tiro segue l'arma in mano). Causa di C-05.
- Certezza: certa
- Proposta: vedi C-05; togliere `"arma"`.

### P-04  `principale.gd` (1129 righe): tre tagli naturali
- Dove: script/principale.gd
- Cosa: (a) il viaggio (righe 398-698: rifugio, spedizioni, livelli, area segreta, finale) → un nodo `Viaggio`;
  (b) la vista (764-897: ridimensiona, filtro, bagliore, HDR, carboncino 493-515) → un nodo `Vista`;
  (c) il riscaldo (913-1057: giro delle zone, `_riscalda`) → uno script statico. Variabili e costanti sono dichiarate in
  mezzo al file (493-494, 896-897, 913-925, 969): in testa. Lo stesso in aggiornatore.gd:316-321 e suoni.gd:182-183,
  222-224.
- Certezza: certa
- Proposta: tagliare lì, a comportamento invariato; le prove leggono `_principale.mondo`, `stanza`, `_in_transizione`,
  `livelli_passati`, `giri_interrotti`, `in_rifugio`: restano in Principale.

### P-05  `_applica_vista` chiamata due volte per la stessa impostazione; due collegamenti allo stesso segnale
- Dove: script/principale.gd:746-755, 133-135 e 143
- Cosa: per `schermo/scala`, `schermo/adatta`, `schermo/proporzioni` `_ridimensiona()` chiama già `_applica_vista()`
  (riga 810) e subito dopo il secondo `if` la richiama. `Impostazioni.cambiata` è collegato due volte (lingua e
  `_su_impostazione`).
- Certezza: certa
- Proposta: un solo `match` in `_su_impostazione`, con dentro anche la lingua.

### P-06  Codice morto in Dispositivo, Rapporto e nel plugin
- Dove: script/dispositivo.gd:79 e 226 (`modo_attuale`: scritta, mai letta); script/rapporto.gd:234-235
  (`testo_completo`: mai chiamata); NonNarratoAndroid.java:64, 110, 164, 188-191, 317, 329 (`ultimoStato`: il campo si
  scrive in cinque punti, il metodo `ultimoStato()` non è mai chiamato dal gioco)
- Scenario / prova: cercati i nomi in `script/`, `test/`, `strumenti/`, `android_plugin/`.
- Cosa in più: l'errore "impostazioni non aperte" (riga 164) finisce solo in `ultimoStato`, quindi non lo vede nessuno:
  se la pagina del permesso non si apre il gioco resta su "Aspetto il permesso…".
- Certezza: certa
- Proposta: togliere `modo_attuale` e `testo_completo`; far leggere `ultimoStato()` all'Aggiornatore quando lo stato è
  "permesso" (e scriverlo nel rapporto), oppure toglierlo.

### P-07  Cose usate solo dalle prove
- Dove: script/principale.gd:918 (`livelli_passati`, doppione del contatore `Rapporto.conta("livelli_passati")`), 924
  (`giri_interrotti`); script/suoni.gd:298-299 (`guadagni_ambiente`), 62-63 (`ultimi`)
- Certezza: certa (usate solo dalle prove)
- Proposta: lasciarle, segnate "solo per le prove"; `livelli_passati` può leggere il contatore del rapporto.

### P-08  Commenti che dicono un'altra cosa
- Dove e cosa:
  - script/impostazioni.gd:28: accanto a `gioco/opacita_hud` c'è il commento di `gioco/debug` ("schermata con FPS...").
  - script/impostazioni.gd:54: accanto a `grafica/riflessi` c'è il commento di `grafica/raggi`.
  - script/impostazioni.gd:34: "0 = consigliato (60)": dalla riga 61 in ultra è la frequenza dello schermo fino a 120.
  - script/impostazioni.gd:64: "solo per sgsr": dalla riga 61 regola anche FSR.
  - script/principale.gd:178: "A ogni nuova ondata la partita si salva" sta sopra il blocco dei traguardi.
  - script/dispositivo.gd:356-357: "con il dispositivo caldo le ombre scelte a mano si riducono comunque": per
    `luci_con_ombra` (che vale 0 o 1) la formula di riga 387, rimasta dalla scala 0-4, al primo grado di caldo non toglie
    niente.
  - .github/workflows/android.yml:102-103: "nel formato del Pixel" con `--resolution 1496x672`: dalla riga 54 CLAUDE.md
    dice che il Pixel si riproduce a 2992×1344.
- Certezza: certa
- Proposta: correggere i commenti; per la riga 387 scrivere `0 if riduzione_caldo >= 2` in chiaro.

### P-09  `export_presets.cfg`: tre esclusioni che non servono, e la nota che le racconta
- Dove: export_presets.cfg:11; `sorgenti3d/.gdignore` (nel repository); CLAUDE.md ("Escluse dall'APK (exclude_filter)")
- Cosa: tutta la cartella `sorgenti3d/` ha un `.gdignore`: Godot non la importa e non la esporta. Le voci
  `sorgenti3d/ambienti/*`, `sorgenti3d/creature/*`, `sorgenti3d/mesh2motion/*` sono inutili, e la nota fa credere che le
  altre sottocartelle (`quaternius`, `armi`, `personaggi`: 65 MB) finiscano nell'APK.
- Scenario / prova: `git ls-files sorgenti3d/.gdignore` lo trova; nessuno script del gioco carica `res://sorgenti3d`.
- Certezza: certa
- Proposta: lasciare solo `strumenti/*, test/*` e scrivere nella nota che è il `.gdignore` a tenerla fuori.
  Per il resto l'esportazione è giusta: `*.json` porta dentro `dati/`, `livelli/`, `arte/sprite/`; `test/prova.gd` si
  carica solo con `--prova`, che sul telefono non si può passare.

### P-10  Rapporto: salvataggio ogni 30 secondi anche a gioco fermo, e fatto nel fotogramma
- Dove: script/rapporto.gd:95-99, 206-219, 238-297
- Cosa: il timer salva sempre (anche sul titolo o in pausa, dove non cambia niente) e ogni volta ricompone e riscrive
  tutto il JSON (fino a 3000 eventi) nel fotogramma di gioco. Alla prima copia in Download il rapporto si compone due
  volte (righe 210-216).
- Scenario / prova: sospetto di uno scatto ogni 30 s nelle sessioni lunghe; non misurato.
- Certezza: probabile
- Proposta: saltare il salvataggio periodico se dall'ultimo non ci sono eventi o contatori nuovi; nelle sessioni lunghe
  farlo a velo chiuso o in pausa quando capita entro pochi secondi.

### P-11  `Dispositivo`: letture doppie e "prima volta" dedotta da un elenco vuoto
- Dove: script/dispositivo.gd:218-232, 233-235 e 707, 110-112 e 266-268
- Cosa: `_leggi_plugin` capisce che è la prima lettura da `modi_schermo.is_empty()`: se Android non dà modi, ogni 8 s
  rilegge modi, installatore, extra del bot e tutto `infoDispositivo` (JSON). `aggiorna_energia` gira due volte per
  controllo quando c'è il plugin. `consiglia_da(info)` si calcola due volte all'avvio.
- Certezza: certa
- Proposta: un booleano `_plugin_letto`; la riga 707 solo se `plugin == null`.

### P-12  `Suoni`: indici fissi degli effetti dei bus
- Dove: script/suoni.gd:126-127, 240, 248 (passa-basso = effetto 0), 256 (eco = ultimo), 368-370 (master 0, 1, 2)
- Cosa: funziona perché non c'è un file di bus del progetto; un effetto aggiunto in mezzo sposta tutto in silenzio.
- Certezza: certa
- Proposta: tenere gli indici in variabili scritte quando si aggiunge l'effetto.

### P-13  `Suoni`: lavoro e tween evitabili
- Dove: script/suoni.gd:266-284 (`_process`), 216-219 (`_applica_tono`), 196-203 (`imposta_boss`)
- Cosa: a ogni fotogramma si copia l'elenco dei guadagni e se ne crea un altro per l'ambiente, anche quando sono già
  arrivati. `_applica_tono` e `imposta_boss` creano tween nuovi senza fermare i vecchi (cambio di zona avanti e indietro
  in meno di 2 s: due tween sullo stesso tono; oggi vince l'ultimo solo per l'ordine in cui girano).
- Certezza: certa
- Proposta: `set_process(false)` quando i guadagni sono arrivati e non c'è pericolo (riacceso da chi cambia tensione,
  zona, boss, pericolo); un tween solo per tono e uno per volume.

### P-14  Aggiornatore: ramo senza plugin che su Android non può funzionare; evento ripetuto a ogni avvio
- Dove: script/aggiornatore.gd:263-270, 54-66
- Cosa: (1) senza plugin si apre con `OS.shell_open` un file della cartella privata del gioco: l'installatore di Android
  non lo può leggere; e la compilazione fallisce se il plugin manca (android.yml:155), quindi il ramo è morto.
  (2) Se un aggiornamento non arriva, `stato.cfg` tiene `versione` e l'evento `aggiornamento_non_arrivato` si scrive a
  ogni avvio finché non riesce un aggiornamento; l'APK scaricato resta in `user://aggiornamento`.
- Certezza: certa sul codice
- Proposta: togliere il ramo (o lasciarlo solo per `OS.shell_open(PAGINA)`); dopo aver scritto l'evento una volta,
  togliere la chiave `versione`.

### P-15  Plugin Java: flussi non chiusi in caso d'errore, ricevitore mai tolto
- Dove: NonNarratoAndroid.java:290-299 (`ingresso`, `uscita`), 301-309
- Cosa: se la copia nella sessione fallisce i due flussi restano aperti; il ricevitore non viene mai tolto (avviso di
  Android "leaked IntentReceiver" alla chiusura; vedi anche C-19).
- Certezza: certa
- Proposta: `try (InputStream ...; OutputStream ...)`; `unregisterReceiver` allo stato finale.

### P-16  Compilazione: versioni non fissate
- Dove: .github/workflows/android.yml:50-51 (Godot e modelli senza controllo dell'impronta), 104 (`xvfb` da apt), 117
  (`platforms/android-*` più recente della macchina), 148-150 (build-tools più recenti); claude.yml:28, 31
- Cosa: Godot è fissato per numero ma il file scaricato non si confronta con `SHA512-SUMS.txt`; la piattaforma Android
  con cui si compila il plugin cambia quando GitHub aggiorna la macchina (con `sort -V | tail -1` può uscire anche una
  cartella di anteprima).
- Certezza: certa
- Proposta: controllare lo SHA-512 dei due file di Godot; fissare la piattaforma (per esempio `android-35`) con ripiego.

### P-17  Avvio del bot da un'altra app (extra `nonnarrato_bot`)
- Dove: NonNarratoAndroid.java:120-138; script/dispositivo.gd:231; script/principale.gd:347-356
- Cosa: è una scelta scritta (issue #13), ma l'attività è esportata: qualunque app può avviare il gioco con l'extra e far
  partire il bot (che rimette impostazioni consigliate, gioca, poi ripristina). Nessun danno ai dati, ma è una porta di
  servizio in una versione per chi gioca.
- Certezza: certa sul codice; è una decisione, non un errore
- Proposta: da decidere con Vincenzo prima di una pubblicazione vera (per esempio valere solo con `gioco/debug` acceso).

### P-18  `Principale._contesto` e `Rapporto._registra_scatto`: i 40 scatti registrati sono sempre i primi
- Dove: script/rapporto.gd:145-161; script/principale.gd:1064-1078
- Cosa: si registrano solo i primi 40 fotogrammi lenti della sessione: l'avvio e la prima stanza li finiscono quasi
  tutti, e quelli a metà partita (i più utili) restano senza contesto.
- Certezza: certa sul limite; che l'avvio li consumi è probabile (lo dicono i rapporti citati in CLAUDE.md)
- Proposta: contare a parte quelli a velo chiuso (non tolgono posto), oppure tenere i 40 peggiori.

### P-19  `Dispositivo.riduzione_scatti` non risale mai nella sessione
- Dove: script/dispositivo.gd:661-688
- Cosa: dopo un calo passeggero la qualità resta abbassata fino alla chiusura del gioco; dopo una verifica fallita
  l'adattamento si ferma per sempre (`_adattamento_fermo`). È una scelta prudente, ma non è scritta da nessuna parte.
- Certezza: certa
- Proposta: scriverlo nel commento in testa, oppure una risalita dopo qualche minuto pulito (decisione di progetto).

### P-20  Note in contraddizione
- Dove: CLAUDE.md, "Procedura" punto 4 (`--resolution 1280x720`) contro "Scala ×2" (`--resolution 2992x1344` per vedere
  il gioco come sul Pixel); CLAUDE.md "Impostazioni" (`velocita_base()` "sempre 1 in prova e col bot") contro
  effetti.gd:239-240 (2 col bot spettatore, scritto più sotto alla riga 34); rapporto.gd:3 ("salvato ogni 30 secondi")
  vero, ma la copia in Download no (solo in secondo piano, alla chiusura e a fine bot).
- Certezza: certa
- Proposta: allineare le note.

---

## Dubbi scartati (non sono voci)

- `Crescita.momento_cupo` messo durante il bot resta in attesa e scatta appena il bot finisce (principale.gd:174-177),
  anche sul titolo. Non ho verificato se col bot `Scelte.crudele` lo mette davvero.
- `Suoni._didascalia` (suoni.gd:449-451) legge `giocatore.global_position` senza controllare che il giocatore esista:
  errore solo se un suono posizionale con didascalia parte mentre la stanza si costruisce. Non ho trovato un caso.
- `RegistroMotore`: letto tutto, niente da segnalare (limite di 200 righe, blocco per i thread, conteggio a parte dello
  schermo perso). `Engine.time_scale` torna sempre a posto: `Effetti.fermo_immagine` usa un timer che ignora la velocità
  e `Regia._exit_tree` ferma il rallentatore se la stanza cambia.
- Texture dei viewport (bagliore, luce HDR, vista): sono `ViewportTexture` passate direttamente, non `CanvasTexture`
  agganciate: ridimensionare non le libera. Non ho trovato il caso dell'errore Vulkan "invalid ID" in Principale.
- `PROFILI`: tutti e quattro i livelli hanno le stesse 16 chiavi. Tutte le chiavi lette con `Impostazioni.leggi` in
  Principale e Dispositivo esistono in `PREDEFINITE`.
- Rapporto: niente dati personali (modello, versione di Android, lingua, nome dell'installatore, nomi dei controller).
  Crescita limitata ovunque (3000 eventi, 900 secondi di FPS, 200 letture, 200 righe di registro) tranne C-16.

## Fuori dalla mia zona (da passare a chi rivede quei file)

- script/partita.gd:92-93: `applica` limita la vita a `Giocatore.VITA_MASSIMA` e l'energia a `ENERGIA_MASSIMA`: i punti
  in più dati da `Crescita` (statistica Vita, ospiti) si perdono a ogni "Continua".
- script/bot.gd:5859-5860: a ogni fine bot stampa fino a 200 righe "PROVA registro:" anche sul telefono.
- script/stanza.gd:2749-2752: `_applica_profilo` riscrive `amount` delle particelle a ogni chiamata (le fa ripartire):
  con C-14 succede a ogni impostazione cambiata.
