# Revisione 10b: prove automatiche, seconda metà (test/prova.gd righe 5200-fine)

STATO: COMPLETO (17 voci C, 7 voci P)

## File letti

- Per intero: `test/prova.gd` righe 1-424 (avvio, aiuti, ordine delle prove), 2394-2470 e 2526-2625 (bersaglio di prova
  e catena che chiama tutte le prove della seconda metà), 5200-10345 (fino alla fine).
- In parte (solo le funzioni che le prove toccano): `script/nemico.gd` (`_vista_efficace`, `_forse_osservatore`,
  `_chiama_compagni`, `_ricompensa_boss` e chi la chiama, parate di boss e ferite, regola della cenere), `script/memoria.gd`
  (`stato`, `ripristina_stato`, `_salva`), `script/crescita.gd` (`carica`, `salva`, `stato`, `ripristina_stato`,
  `prendi_sigillo`, `raccogli_essenza`), `script/salvataggio.gd` (`scrivi_cfg`, `cancella`, `cambia_posto`),
  `script/sogno.gd` (meteo), `script/stanza.gd` (`chiama_penitenza`), `script/principale.gd` (`finale`),
  `script/riposo.gd`, `script/partita.gd` (`salva`), `script/controlli.gd` (`ripristina_comandi`), `script/occhio.gd`
  (eventi a caso), `script/arena.gd` (premio), `script/suoni.gd` (`ultimi`), `script/boss.gd` (costanti).
- Non letti: `test/prova.gd` righe 425-2393 e 2626-5199 (dell'altro revisore), `script/bot.gd`, il resto di `script/`.

## Come partono le prove della seconda metà (serve per capire molte voci)

Nessuna prova da riga 5107 in giù è chiamata da `_esegui`: partono tutte in fila dal fondo di `_prova_mosse_nemici`
(righe 2538-2620), circa 80 prove. Da riga 2460 (stanza nuova, tutti i nemici tolti) fino a `_prova_boss_segreto`
(riga 8758) la stanza è sempre la stessa: circa 60 prove di seguito nella stessa stanza, con lo stesso personaggio `g`
passato di mano in mano. Prove morte (mai chiamate): nessuna nella mia metà (cercato ogni nome).

---

## DA CORREGGERE

### C-01  Le prove scrivono la memoria vuota sul file vero: se la prova si ferma a metà, la memoria vera è persa
- Dove: test/prova.gd:218, 240, 359 (inizio), 7510, 7537, 7758, 7844 e tutta la catena 2459-2621;
  script/memoria.gd:662-678 (`ripristina_stato` finisce con `_salva()`); script/salvataggio.gd:26-27 (un solo `.bak`)
- Cosa: `Memoria.ripristina_stato({})` non cambia solo la memoria in RAM: scrive subito `user://memoria.cfg`. Per la
  memoria non c'è un percorso di prova (per `Partita` sì). Da riga 359 a riga 409 sul disco c'è la memoria "di base"
  delle prove; quella vera esiste solo nella variabile `memoria_vera`. Ogni scrittura dopo (decine: `esito_tattica`,
  `nemico_ha_ucciso`, i `ripristina_stato` annidati) porta la copia di prova anche nel `.bak`.
- Scenario / prova: prova completa sul computer; una prova della catena si ferma (errore di script dopo un `await`,
  processo fermato perché troppo lungo, crash di Godot: è già successo, vedi nel CLAUDE.md "prova ferma per sempre" e
  il crash della 0.1.65). Sul disco restano `memoria.cfg` e `memoria.cfg.bak` di prova: veterani, nemesi, quaderni e
  abitudini cresciuti in tutte le partite del bot su quel computer sono persi. È la regola "la memoria non si azzera
  mai" violata dallo strumento di prova.
- Gravità: grave
- Certezza: certa (letti `ripristina_stato`, `_salva`, `scrivi_cfg`; cercato `Memoria.percorso`: non esiste)
- Proposta: prima di `Memoria.ripristina_stato({})` copiare `user://memoria.cfg` in un file a parte e, all'avvio di
  una prova, se quel file c'è (prova precedente interrotta) rimetterlo al suo posto, come fa già
  `Bot.ripara_se_interrotto()` per impostazioni e aspetto. Oppure un percorso di prova anche per la memoria (come
  `Partita.percorso`), così le prove non toccano mai il file vero.

### C-02  Lo stesso per la crescita di chi gioca (`crescita.cfg`): azzerata sul disco durante le prove
- Dove: test/prova.gd:6262, 7867, 7928, 8067, 8233, 8331, 8757, 8871, 8944, 9053, 9181, 9261, 9336, 9410, 9473, 9544,
  9823, 10076, 10310; script/crescita.gd:80, 128-166
- Cosa: `Crescita.ripristina_stato({})` salva subito il file (`salva_dopo` vero di serie). Il commento in
  crescita.gd:80 dice "le prove ne usano uno a parte", ma `test/prova.gd` non mette mai `Crescita.percorso` su un file
  di prova (lo tocca solo la prova dei posti, 10246-10272, per rimetterlo). Ogni prova azzera il file vero e lo rimette
  alla fine; in mezzo ci sono centinaia di fotogrammi di `await`.
- Scenario / prova: come C-01: prova interrotta dentro `_prova_crescita`, `_prova_oggetti`, `_prova_boss_segreto`,
  `_prova_ospiti`... e livello, abilità, armi sbloccate, sigilli, diario, rifugio e ospiti di chi gioca su quel
  computer (posto 1) restano azzerati sul disco.
- Gravità: media (solo sul computer delle prove, ma è il salvataggio di chi gioca)
- Certezza: certa
- Proposta: all'inizio di `_esegui` leggere lo stato vero e mettere `Crescita.percorso` su `user://prova_crescita.cfg`;
  rimetterlo alla fine. Il commento di crescita.gd diventa vero, nessuna prova tocca il file di chi gioca, e spariscono
  C-04 e i 21 `Crescita.salva()` di P-04.

### C-03  "Al buio i nemici vedono meno": il controllo non può fallire
- Dove: test/prova.gd:5716-5727; script/nemico.gd:5445-5452
- Cosa: la prova chiede `vista_buio <= _dati["vista"]`. `_vista_efficace` parte da `_dati["vista"]` e la può solo
  moltiplicare per numeri sotto 1: con `<=` è sempre vero. La variabile `buio` (5719) è calcolata e usata solo nel
  testo. Chi gioca resta a x 600, dove può essere alla luce di un'altra torcia (la vista allora non cala e la prova
  passa lo stesso).
- Scenario / prova: togliendo la riga `vista *= VISTA_AL_BUIO` dal gioco la prova resta verde.
- Gravità: media
- Certezza: certa
- Proposta: chi gioca e nemico vicino alla stessa torcia; misurare la vista con la torcia accesa e spenta e chiedere
  `vista_buio < vista_luce`, con `not st.illuminato(dove)` dentro il controllo.

### C-04  La prova della Penitenza lascia sigillo, materiali e oggetto nel salvataggio vero
- Dove: test/prova.gd:8188-8225 (uccisione a 8217); script/nemico.gd:3986-3990 e 569-607
- Cosa: `_prova_penitenza` batte la Penitenza senza mettere da parte la crescita. Alla morte di un boss
  `_ricompensa_boss` scrive e salva: `Crescita.materiali += 5`, sigillo "penitenza" (per sempre), un oggetto in tasca,
  e lascia a terra essenza e pozioni a x 720 (nella stanza che le 20 prove dopo continuano a usare: chi ci passa
  raccoglie l'essenza, altra scrittura). `_prova_boss` (8726-8737) e `_prova_materiali` lo sanno e puliscono;
  questa no.
- Scenario / prova: a ogni prova completa il salvataggio di chi gioca su quel computer riceve il sigillo della
  Penitenza senza averla battuta (il sigillo apre il finale "Il Sogno", `Finale.disponibili`) e 5 materiali in più.
- Gravità: media
- Certezza: certa per sigillo e materiali (letti chiamante e chiamato); probabile per l'essenza raccolta dopo
- Proposta: `var vera := Crescita.stato()` all'inizio e `Crescita.ripristina_stato(vera)` alla fine, più la pulizia
  dei raccoglibili come in `_prova_boss`. Con C-02 fatto basta la pulizia.

### C-05  "Licenze e crediti nel gioco": la condizione è sempre vera
- Dove: test/prova.gd:10209
- Cosa: `A and B or C` si legge `(A and B) or C`. `C` è `Engine.get_license_text().contains("Permission is hereby
  granted")`, vero per forza (è il testo della licenza di Godot). `licenze` è sempre vero anche se la pagina
  "licenze" del menu non si apre.
- Scenario / prova: se `menu.pagina_visibile("licenze")` torna falso (pagina tolta o rotta) la prova resta verde.
- Gravità: media
- Certezza: certa
- Proposta: `menu.pagina_visibile("licenze") and (testo.contains("MIT") or testo.contains("Permission is hereby
  granted"))`, e guardare che il testo della pagina del menu contenga davvero quello di Godot.

### C-06  "Meteo diversi fra i sogni": la prova ripete la formula del codice
- Dove: test/prova.gd:8308-8310; script/sogno.gd:21
- Cosa: la prova calcola `Sogno.METEO[absi(hash(n * 7919 + 13)) % Sogno.METEO.size()]`, cioè la stessa riga di
  `Sogno.comincia`, senza chiamare `Sogno.comincia`. Nelle prove il meteo vero è sempre "sereno", quindi il ramo che
  sceglie il meteo dal numero del sogno non gira mai. La prova misura solo che `hash` dà numeri diversi.
- Scenario / prova: se `Sogno.comincia` usasse una formula sbagliata (o sempre "sereno") la prova resterebbe verde.
  È il caso scritto nella lezione del progetto.
- Gravità: media
- Certezza: certa
- Proposta: una funzione nel gioco `Sogno.meteo_del_sogno(n)` usata da `comincia`, e la prova chiama quella per 40
  sogni (almeno 4 meteo diversi, tutti dentro `METEO`). Lo stesso alla riga 8333: il "diario resta" si prova con
  `Crescita.scrivi_diario` fuori dalla prova (oggi si scrive il campo e lo si rilegge da `stato()`).

### C-07  Un nodo che manca o una morte vera fermano tutta la catena, senza "PROVA FINE"
- Dove: test/prova.gd:2538-2620 (`g` passato a 60 prove); accessi senza guardia a 5716 (`torcia["dove"]` se nessuna
  torcia ha "dove"), 8454 (`l["stanze"]` se nessun seme va bene: il controllo prima è già fallito), 8605
  (`s.uscita.position` dopo due righe che ammettono `s.uscita == null`), 9121 e 9164 (`leggio`, `portale` senza
  `if != null`; tavolo e banco accanto ce l'hanno); cicli senza limite a 8420, 8924 (`while d.in_corso()`), 9004
  (`while _principale._in_transizione`)
- Cosa: un errore di script in una funzione ripresa dopo un `await` chiude la funzione e chi la aspetta non riparte
  più. Qui vuol dire: niente prove dopo, niente `Memoria.ripristina_stato(memoria_vera)`, niente "PROVA FINE" (e
  C-01/C-02 diventano veri). Lo stesso se chi gioca muore davvero in una prova (stanza nuova, `g` liberato, la prova
  dopo scrive `g.vita`).
- Scenario / prova: si toglie il leggio dal rifugio (o si rinomina): invece di "FALLITA rifugio: ... il diario si
  legge" la prova resta ferma per sempre a riga 9121.
- Gravità: media
- Certezza: probabile (comportamento di Godot con le funzioni in attesa, coerente con le note del progetto; non
  provato qui perché non si può lanciare Godot)
- Proposta: nella tabella delle prove (P-01) chiamare ogni prova con `_g()` fresco e, prima, controllare
  `is_instance_valid`; mettere `if x == null: _verifica(nome, false); return` nei cinque punti; dare un limite ai tre
  cicli (`attesa < 900`, come fanno gli altri).

### C-08  La prova dei posti di salvataggio cancella il posto 3 di chi gioca
- Dove: test/prova.gd:10256-10257 e 10267-10268; script/salvataggio.gd:55-58
- Cosa: per avere un posto vuoto la prova cancella `user://posto_3/crescita.cfg` e `partita.cfg` (con `.bak` e
  `.tmp`), prima e dopo, senza metterli da parte.
- Scenario / prova: sul computer delle prove qualcuno ha una partita nel terzo posto; dopo una prova completa non
  c'è più.
- Gravità: media
- Certezza: certa
- Proposta: copiare i due file del posto 3 prima e rimetterli dopo (o rendere `POSTI`/cartella dei posti
  sostituibili in prova, come `Partita.percorso`).

### C-09  Le prove cancellano i comandi riassegnati da chi gioca
- Dove: test/prova.gd:10152, 10197; script/controlli.gd:278-286
- Cosa: per rimettere a posto dopo la prova si chiama `Controlli.ripristina_comandi()`, che torna ai tasti di serie e
  cancella `user://comandi.cfg`. Non si torna ai tasti che c'erano prima.
- Scenario / prova: tasti cambiati dal menu, poi una prova completa: i tasti sono di nuovo quelli di serie.
- Gravità: minore
- Certezza: certa
- Proposta: prima della prova leggere gli eventi di ogni azione di `RIASSEGNABILI` e alla fine rimetterli con
  `Controlli.riassegna` (o salvare e rimettere il file).

### C-10  `--solo-prova=` e `--solo-mosse` escono sempre con "tutto bene"
- Dove: test/prova.gd:234, 273 (contro 414)
- Cosa: i due giri brevi chiudono con `get_tree().quit()` (codice 0) anche con controlli falliti; solo il giro
  completo usa `quit(1 if _falliti > 0 else 0)`. In più non rimettono impostazioni, aspetto e crescita (rimettono
  solo la memoria) e `--solo-prova=` con un nome sbagliato chiama una funzione che non esiste senza controllarlo.
- Scenario / prova: uno script che guarda il codice d'uscita di `--solo-mosse` vede 0 con 3 controlli falliti.
- Gravità: minore
- Certezza: certa per il codice d'uscita; dubbia per cosa succede col nome sbagliato (errore o prova vuota)
- Proposta: stessa uscita del giro completo nei tre casi; `if not has_method(nome): _falliti += 1` prima di `call`.

### C-11  Controlli che senza schermo passano senza guardare niente (e non lo dicono)
- Dove: test/prova.gd:6447-6466 (occlusione ambientale sull'immagine), 6632-6658 (acqua che si muove, riflessi),
  6739-6783 (HDR: immagine uguale sotto il bianco, pixel oltre il bianco), 6893-6900 (FSR più nitido del bilineare),
  9777-9787 (pannello del menu dentro lo schermo), 10001-10056 (alone e bianco dell'occhio senza bande), 9455
  (`or DisplayServer.get_name() == "headless"`); più i due che dipendono dal renderer: 6763-6770 (`acceso_ok` vale
  poco se non è Forward+) e 6801-6804 (sfondo 3D: senza Forward+ si guardano solo gli strati 2D)
- Cosa: nella prova di logica (`--headless`, quella che si fa sempre) questi blocchi si saltano in silenzio; restano
  solo i controlli sul testo dei file (`codice.contains("piega")`, `shader.contains("vec3 fsr(")`,
  `strumento.contains("ssao_enabled = true")`, `contains("unshaded")`, `contains("VERTEX.x +=")` alle righe 5561,
  6467-6470, 6626-6629, 6831, 6888-6891), che non vedono un effetto rotto ma solo una parola cambiata.
- Scenario / prova: "PROVA FINE falliti: 0" senza schermo non dice niente su acqua, HDR, FSR, SSAO, occhio; chi legge
  il registro non lo sa.
- Gravità: minore
- Certezza: certa
- Proposta: una funzione `_salta(nome, motivo)` che stampa "PROVA saltata (serve lo schermo vero): nome" e conta i
  saltati nella riga finale ("falliti: 0, saltati: 9"); la procedura di pubblicazione chiede saltati 0 nel giro con
  lo schermo.

### C-12  Controlli deboli o con un pezzo che non conta
- Dove e cosa (uno per riga, tutti certi):
  - 8975 `vita_ciclo`: `vita == formula_del_codice or vita > base`. Il primo pezzo ripete la formula del gioco, il
    secondo lo rende inutile e passa anche se la vita in più viene dall'ondata o dal veterano e non dal ciclo.
  - 8823 `(_principale.menu as Menu).has_method("apri")`: sempre vero; della "pagina segreta del diario" si controlla
    solo che il testo non sia vuoto, non che il menu la mostri.
  - 8009 `v if tiri.size() >= prima_tiri else 0.0`: i tiri liberati con `queue_free` sono ancora nel gruppo nello
    stesso fotogramma: la condizione è sempre vera.
  - 6891 `opzioni.has("grafica/filtro")`: vero da sempre, non dice se "fsr" è fra le scelte del menu.
  - 6801-6804 `atteso`: stessa condizione di `Stanza._lontano` copiata nella prova.
  - 6326 `minacce > 0 or (...)`: con un nemico che insegue vicino il controllo della posa "calmo" passa senza guardare.
  - 5916 `if lettore != null and ...`: se il lettore delle animazioni non si trova, il controllo delle clip si salta.
  - 7307 `(acceso < 200)`: già detto da `spento > 5`.
- Scenario / prova: per ognuno, rompendo la cosa nominata nel titolo del controllo la prova resta verde.
- Gravità: minore
- Certezza: certa
- Proposta: 8975 confrontare con un Sepolto creato nello stesso punto a ciclo 0; 8823 leggere il testo del diario del
  menu; 8009 contare i tiri prima di liberarli; 6891 guardare le opzioni del controllo `grafica/filtro` del menu;
  6326 e 5916 far fallire invece di saltare.

### C-13  Vedetta e rivalità: la prova salta il momento che conta
- Dove: test/prova.gd:7552-7564 e 7628-7632; script/nemico.gd:770-790, 1589, 3671-3685
- Cosa: 1) la vedetta: `_forse_osservatore` è chiamata a mano dalla prova; nel gioco parte "alla prima vista"
  (nemico.gd:1589) e quel legame non è provato. 2) la rivalità: si controlla solo che il compagno resti di ronda;
  `_chiama_compagni` lo salta anche se è oltre 200 px (`RICHIAMO`), e la prova non misura la distanza né il contatore
  `richiami_ignorati`.
- Scenario / prova: 1) se la chiamata a riga 1589 sparisce, la prova resta verde. 2) se il debole dopo la fuga è a più
  di 200 px dal compagno, la prova passa anche senza la riga `abbandonato_da`.
- Gravità: minore
- Certezza: certa per 1; dubbia per 2 (non so a che distanza finisce la fuga senza far girare il gioco)
- Proposta: 1) lasciare che la vedetta veda chi gioca (fisica accesa, chi gioca in vista) col dado truccato come ora.
  2) aggiungere `Rapporto.contatore("richiami_ignorati") == prima + 1` al controllo.

### C-14  Tre controlli tirano un dado vero (senza seme)
- Dove: test/prova.gd:7789-7793 e 7821 (parate dell'occhio ferito: fra 4 e 29 su 40, 30% l'una), 8691-8717 (parate
  del boss: fra 6 e 24 su 30, 50% l'una); script/nemico.gd:203 (`_caso` nuovo, a caso a ogni nemico)
- Cosa: il generatore del nemico non ha un seme fisso. I due controlli falliscono per sfortuna circa una volta su
  1500-2000 giri.
- Scenario / prova: una prova completa di 40 minuti fallisce senza che niente sia rotto, e la volta dopo passa.
- Gravità: minore
- Certezza: probabile (conti fatti a mano sulla binomiale)
- Proposta: `s3.set("_caso", generatore_con_seme)` come fa già `_prova_osservatori` (7561-7563).

### C-15  Stato lasciato sporco per le prove dopo
- Dove e cosa:
  - 5809-5901 `_prova_figure_composte`: idra e kraken morti (corpo e pezzi) non si liberano mai e non diventano
    cenere (nemico.gd:1673: capi e pezzi no). Restano a x 650-660 della cripta, nel gruppo "nemici", per le circa 45
    prove dopo. Il commento a 7961 racconta già un guasto così ("qualcosa lasciato dalle prove prima").
  - 8283-8292 `_prova_segreti`: il forziere d'oro della sfida vinta (arena.gd:133, al centro dell'arena, x 400) resta
    nella stanza e in `st.meccanismi`.
  - 9477-9489 `_prova_notti` e 9603-9621 `_prova_luoghi`: `_principale.sogno` sale (uno per ogni ritorno al rifugio)
    e non torna com'era (`_prova_percorso` a 8657 lo rimette). Dal numero del sogno dipendono forzieri a caso, topi,
    viandante, seme dei livelli.
  - 8370-8392 `gioco/velocita_testo` rimesso a 1,0 e non al valore di prima; 10121-10124 `gioco/consigli` lasciato
    acceso; 6791 `grafica/hdr` a -1 e 6792 `scegli_qualita` che rimette in automatico tutti i dettagli grafici.
  - 8983 cartella `user://prova_cloud/` mai cancellata.
- Scenario / prova: una prova nuova messa dopo trova un corpo morto, un forziere o un sogno diverso e fallisce (o
  passa) per quello; nei giri brevi le impostazioni di chi gioca cambiano.
- Gravità: minore
- Certezza: certa
- Proposta: liberare idra, kraken e forziere a fine prova; `var sogno0` e rimetterlo; leggere il valore di prima di
  ogni impostazione toccata e rimettere quello; cancellare la cartella.

### C-16  Il battito "quasi morti" si conta in un elenco non svuotato
- Dove: test/prova.gd:5654-5660; script/suoni.gd:63, 391-393
- Cosa: `Suoni.ultimi` tiene gli ultimi 40 suoni. La prova conta i "battito" senza svuotarlo prima: un battito di una
  prova precedente (chi gioca ferito dall'arpia o dal gigante) basta a far passare `battiti >= 1`.
- Scenario / prova: se il battito smette di partire con la vita a 1, la prova può passare lo stesso.
- Gravità: minore
- Certezza: probabile
- Proposta: `Suoni.ultimi.clear()` prima di mettere la vita a 1.

### C-17  Cose promesse nel commento della prova e mai controllate; funzioni senza nessuna prova
- Dove e cosa (cercato ogni nome in tutto `test/prova.gd`: zero risultati):
  - 7840-7858 `_prova_impara`: "colpi in più contro chi si conosce" (`MAESTRIA_DANNO`, `colpi_da_maestria`): mai misurati.
  - 5770-5806 `_prova_forze`: "il tasto a schermo compare solo dentro una forza": non guardato; tipi "trazione",
    "gorgo" e "rete": mai provati (solo "corrente").
  - 5733-5767 `_prova_marea`: sacca d'aria (`Stanza.sacca_in`, il fiato che torna) e danno della marea di fuoco: mai
    provati nel gioco (solo che il livello ha i dati).
  - 8025-8057 `_prova_effetti_armi`: "senza far barcollare il nemico": `stato_prima` (8037) è letto e mai usato; il
    fuoco si controlla solo come stato acceso, non come danno nel tempo.
  - 7339-7393 `_prova_finti`: il "muro" finto non è provato (piattaforma e figura sì).
  - 8304-8337 `_prova_sogno`: tremiti del Dormiente e `_nemico_strano` mai provati; `Bot.spettatore` nemmeno.
  - 7862-7921 `_prova_crescita`: delle cinque statistiche si misura solo l'agilità (`bonus_vita`,
    `risparmio_stamina`, `risparmio_magia`: zero controlli).
- Scenario / prova: una di queste funzioni si rompe e la prova completa resta verde.
- Gravità: minore
- Certezza: certa (per "mai provati": cercati i nomi)
- Proposta: un controllo per voce dentro la prova che già ne parla (misura con e senza, come `_prova_abilita_effetti`).

---

## DA PULIRE

### P-01  Ottanta prove chiamate dal fondo della prova del Sepolto, e un secondo elenco a mano per il giro breve
- Dove: test/prova.gd:2538-2620 e 245-270
- Cosa: tutte le prove della seconda metà partono da dentro `_prova_mosse_nemici`; `--solo-mosse` ha il suo elenco
  copiato (26 prove, già in un ordine diverso: `_prova_modo_colpo`, `_prova_occhio`).
- Scenario / prova: letti i due elenchi.
- Certezza: certa
- Proposta: una tabella sola in testa al file (`PROVE := [[nome, breve]]`) letta da `_esegui`: giro completo = tutte,
  `--solo-mosse` = quelle con `breve`, `--solo-prova=` = una. La tabella dice anche se la prova vuole `g`, la stanza
  o una stanza nuova.

### P-02  Taglio di prova.gd in file per argomento (gruppi della mia metà)
- Dove: test/prova.gd:5107-10345
- Cosa: 5200 righe e 80 prove in un solo file. Taglio naturale, con una classe base per gli aiuti:
  - `prova_base.gd`: `_g`, `_fotogrammi`, `_tieni`, `_tocca`, `_rilascia_tutto`, `_sposta`, `_verifica`, `_scatta`,
    `_scatta_verso`, `_aspetta_transizione`, `_bersaglio_colpi`, `_nemesi_di_prova`, `_nemico_libero`, `_arpia_sopra`,
    `_blocco_di_prova`, più gli aiuti nuovi di P-03.
  - `prova_creature.gd`: `_prova_creature`, `_prova_gigante`, `_prova_arpia`, `_prova_figure_composte`,
    `_prova_figure_13`, `_prova_taglio`, `_prova_modo_colpo`.
  - `prova_nemici.gd`: `_prova_nemici_acqua_parete`, `_prova_fuori_dal_mondo`, `_prova_bordi_nemici`,
    `_prova_osservatori`, `_prova_gruppo`, `_prova_routine_nemici`, `_prova_nemesi_profonde`, `_prova_impara`,
    `_prova_quaderni`, `_prova_incastro_alterno`, `_prova_ronda_senza_incastri`, `_prova_guardia`.
  - `prova_ambiente.gd`: `_prova_atmosfera_zone`, `_prova_ambiente_arma`, `_prova_marea`, `_prova_forze`,
    `_prova_eventi`, `_prova_finti`, `_prova_arena`, `_prova_mondo_vivo`, `_prova_48a`, `_prova_attrazione_tutto`,
    `_prova_48d`.
  - `prova_grafica.gd`: `_prova_forward_plus`, `_prova_profondita`, `_prova_luce_acqua`, `_prova_fluidita`,
    `_prova_hdr`, `_prova_sfondo_3d`, `_prova_schermo_veloce` con `_cambio_pixel`, `_immagine_bordo`,
    `_misura_bordo`, `_bordo_bilineare`, `_ingrandisci_bordo`; `_prova_occhio`, `_prova_ui_viva`, `_prova_avvio`.
  - `prova_colpi_tiri.gd`: `_prova_colpi_in_stato`, `_prova_proiettili`, `_prova_misure_proiettili` con
    `_misura_tiro`, `_prova_tiri_con_arma`, `_prova_stati`, `_prova_effetti_armi`, `_prova_aiuto`.
  - `prova_crescita.gd`: `_prova_crescita`, `_prova_abilita`, `_prova_abilita_effetti`, `_prova_oggetti`,
    `_prova_materiali`, `_prova_segreti`.
  - `prova_boss.gd`: `_prova_penitenza`, `_prova_boss`, `_prova_boss_segreto` con `porta_x`, `_prova_finali`.
  - `prova_storia.gd`: `_prova_suoni_14`, `_prova_sogno`, `_prova_dialoghi`, `_prova_scritte_brevi`,
    `_prova_npc_vivi`, `_prova_npc`, `_prova_ospiti`, `_prova_scelte`, `_prova_racconto`.
  - `prova_partita.gd`: `_prova_percorso`, `_prova_elementi_nei_livelli`, `_prova_riposo`, `_prova_rifugio`,
    `_prova_rifugio_riparato`, `_prova_notti`, `_prova_luoghi`.
  - `prova_interfaccia.gd`: `_prova_schermate`, `_prova_consigli`, `_prova_comandi_e_traguardi`, `_prova_rifiniture`.
- Certezza: certa
- Proposta: fare prima P-01 (la tabella), poi spostare i gruppi: `--solo-prova=` continua a funzionare cercando il
  nome in ogni file.

### P-03  Preparazioni copiate molte volte: aiuti comuni da estrarre
- Dove e cosa:
  - Mettere da parte e rimettere crescita, memoria, aspetto: una ventina di prove (elenco di C-02) →
    `_metti_da_parte() -> Dictionary` e `_rimetti(d)`.
  - Tornare alla stanza di prova: `_principale.in_rifugio = false`, `livello_attivo = {}`,
    `await ricomincia_con_velo("")`, `await _fotogrammi(10)` a 9251, 9324, 9400, 9461, 9492, 9533, 9627 (e senza le
    prime due righe a 8758, 8853, 8935, 9074, 9262, 9411, 9474, 9636, 9681, 9688, 9734, 9741, 9787, 10344) →
    `_stanza_di_prova_nuova(in_tregua := false)`.
  - Partita su un file di prova: 8588-8599, 8634-8640, 9047-9055, 9091-9098 → `_con_partita_di_prova(nome, cosa)`.
  - "Aspetta finché": una decina di `while (cond) and attesa < N` (8616-8625, 8651-8653, 8796-8801, 8838-8840,
    9167-9169, 9485-9487, 9608-9610, 9616-9618); `_aspetta_transizione` (417) esiste ed è usato due volte →
    `_aspetta_finche(cond: Callable, massimo)`.
  - Quattro costruttori di nemici quasi uguali (`_bersaglio_colpi` 2394, `_arpia_sopra` 5361, `_nemico_libero` 7652,
    `_nemesi_di_prova` 7826, più `Nemico.new()` a mano a 8504 e 8969) → uno solo con le opzioni (fermo, dorme,
    nemesi, verso, dove).
  - Fogli e tempi delle mosse: lo stesso ciclo "ogni animazione c'è, i tempi stanno nell'animazione" a 2419-2433,
    5279-5298, 5378-5400, 5811-5822, 5976-5984, 8192-8198 → `_animazioni_mancanti(fogli, nomi)` e
    `_tempi_storti(tipo, foglio)`.
  - Nemici fermati e fatti ripartire: 5777-5781 con 5803-5806, 6073-6077 con 6103-6105, 6128-6132 con 6226-6229 →
    `_ferma_i_nemici() -> Array`, `_riparti(fermati)`.
  - Postazione del rifugio per tipo: 9114-9119, 9124-9127, 9141-9144, 9193-9196, 9430-9433, 9596-9599 →
    `_postazione(tipo)`.
  - Togliere gli evocati: 8728-8731, 8848-8851, 8926-8929, 10339-10342 → `_togli_evocati()`.
  - "Dieci colpi da 1, quanta vita tolgono": 7489-7495, 8088-8094, 8149-8155, 8159-8165 → `_vita_tolta(n, come)`.
  - Entrare in acqua: 5920-5925, 5986-5990, 7232-7237 → `_entra_in_acqua()`.
  - Porte delle arene da togliere: 7467-7469, 8289-8291 → dentro un `_togli_arena(a)`.
- Certezza: certa
- Proposta: gli aiuti nella classe base di P-02; ogni prova si accorcia e la pulizia non si dimentica più (C-04, C-15).

### P-04  Variabili e righe morte nelle prove
- Dove e cosa (ogni nome contato dentro la sua funzione):
  - 7021 `titolo_max`: calcolato e mai letto. 7955 `arma_prima`, 8037 `stato_prima`, 9746 `inizio`: mai usati.
  - 5719 `buio` e 9449 `fermo`: usati solo nel testo del risultato.
  - 5586 `colore`: prima lettura buttata via (riletto a 5588).
  - 7560 `rng.state = rng.state`: non fa niente.
  - 8736 `Memoria.abitudini = abitudini_vere`: già rimesse dalla riga prima (`ripristina_stato(memoria_boss)`).
  - 21 `Crescita.salva()` subito dopo `Crescita.ripristina_stato(vera)`, che salva già da sé (per esempio 7913,
    7941, 8104, 8175, 8293, 8334, 8735, 8846, 8931, 8992, 9071).
  - parametro `g` non usato in `_prova_marea` (5733) e `_prova_taglio` (5549).
  - 8857 `porta_x()`: funzione col numero 2030 + 40 scritto a mano; basta ricordare la x della porta prima di entrare.
- Certezza: certa
- Proposta: togliere; dove il nome diceva un'intenzione (`stato_prima`, `buio`) farne un controllo vero (C-03, C-17).

### P-05  Commenti che dicono il contrario del codice
- Dove e cosa:
  - 2556 "la prova dei bordi ricomincia la stanza: il personaggio è nuovo" contro 6126 "Niente stanza nuova (le prove
    dopo usano questa)": vale il secondo, `g = _g()` non serve.
  - script/crescita.gd:80 "le prove ne usano uno a parte": non è vero (C-02).
  - 7961-7963 "si rotola dove il pavimento è libero e verso il centro della sala": si rotola ancora a x 600; è
    cambiata la misura (velocità massima), e la variabile si chiama ancora `strade`.
  - 7523 "(qui uguali per le due mosse? no: anche lì beta)": commento a metà, nessun controllo sotto.
  - 5771-5772 "il tasto a schermo compare solo dentro una forza": la prova non lo guarda (C-17).
- Certezza: certa
- Proposta: correggere i cinque commenti insieme alle voci collegate.

### P-06  Memoria messa da parte tre volte, una dentro l'altra
- Dove: test/prova.gd:358 (`memoria_vera`), 2459 (`memoria` in `_prova_mosse_nemici`), poi 7509, 7757, 7843, 8678,
  8869, 9081, 9335, 9472, 9543, 9821, 10074, 10211 dentro le singole prove
- Cosa: ogni livello copia tutta la memoria e la riscrive sul disco (C-01). Dopo C-01 ne basta uno: la memoria di
  prova all'inizio, e in ogni prova solo `Memoria.ripristina_stato({})` per ripartire pulita.
- Certezza: certa
- Proposta: con la memoria su un file di prova, togliere i salvataggi intermedi e tenere solo quello di `_esegui`.

### P-07  `_prova_occhio` e `_prova_npc_vivi` sono lunghe quanto dieci prove
- Dove: test/prova.gd:9816-10068 (250 righe, circa 25 secondi di gioco) e 6251-6419 (170 righe)
- Cosa: una funzione sola con otto-dieci controlli diversi e stato condiviso (un controllo che fallisce a metà sposta
  tutti quelli dopo). Taglio naturale: occhio = forma, sguardo, tempo, stato di chi gioca, immagine, menu e titolo;
  NPC = respiro, routine, saluto, frase, paura, tradita, ospite, viandante.
- Certezza: certa
- Proposta: una funzione per gruppo, con la preparazione comune in un aiuto (`_occhio_di_prova()`,
  `_velata_di_prova()`).

---

## Dubbi (non sono voci)

- `--solo-prova=` con un nome che non esiste: non so se dà errore e resta fermo o stampa "falliti: 0" (C-10).
- 7628-7632 rivalità: non so a che distanza dal compagno finisce la fuga (C-13, punto 2).
- 9078-9174 `_prova_rifugio`: lavora sulla crescita vera senza metterla da parte (`vai_al_rifugio` deposita lo zaino
  e ritira il dono in arrivo; il banco cambia i materiali, rimessi a mano). Non ho letto `vai_al_rifugio` per intero:
  con C-02 fatto il dubbio sparisce.
- Le prove che aprono il menu (`menu.apri()` a 9781, 10013, 10081, 10205, 10277) non tolgono la pausa a mano come fa
  9133-9135; non ho letto `Menu.apri` e `chiudi` per intero.

## Cosa NON ho controllato

- Non ho lanciato Godot: nessuna voce è stata vista fallire davvero; tempi e distanze sono letti dal codice.
- Non ho letto `script/bot.gd` né la prima metà di `test/prova.gd` (425-2393, 2626-5199), salvo le righe dette sopra.
- Dei file del gioco ho letto solo le funzioni chiamate dalle prove dove avevo un sospetto; per le altre prove ho
  preso per buono che il gioco faccia ciò che il nome della funzione dice.
- Non ho controllato i dati (`dati/*.json`, `livelli/*.json`) contro ciò che le prove si aspettano.
