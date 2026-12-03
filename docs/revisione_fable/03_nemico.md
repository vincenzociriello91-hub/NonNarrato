# Revisione 03: script/nemico.gd, script/stordimento.gd

STATO: COMPLETA (sola lettura, niente Godot: nessuna voce è stata provata nel gioco).

## File letti

- Per intero: `script/nemico.gd` (5453 righe), `script/stordimento.gd`, `dati/mosse_nemici.json`.
- Solo in parte, per verificare chiamanti e chiamati: `script/stanza.gd` (`_nemico`, `_aggiorna_pezzi`, `_costruisci_pezzo`,
  `nemici_vivi`, `acqua_in`, `illuminato`, `ACQUE`), `script/sprite_animato.gd` (`riproduci`, `posa`, `ha`, `durata`,
  `scala_base`), `script/effetti.gd` (`lampo`, strati), `script/memoria.gd` (`TATTICHE`, `scegli_tattica`,
  `lezione_attuale`, `maestria`), `script/mosse_nemici.gd` (`mossa`, `tempi`, `di`), `script/proiettile.gd`
  (`_colpisci_nemico`), `script/giocatore.gd` (`subisci` fino alla parata, `_parata_perfetta`), `script/arena.gd`
  (`_ondata_nuova`), `script/porta.gd` (strati), `script/ombra.gd` (visibilità), `dati/boss.json`, elenco delle animazioni
  di ogni foglio in `arte/sprite/*.json`.
- Non letti: `test/prova.gd`, `script/bot.gd` (solo ricerche per nome), il resto. La parte "Memoria e nemesi" non è stata
  guardata (è di un altro revisore): qui solo i punti dove il comportamento scrive conti sbagliati.

## Controllato e a posto (per non rifarlo)

- `get_parent() as Stanza` (9 punti): i nemici sono sempre figli diretti della Stanza (`Stanza._nemico`, `chiama_penitenza`,
  `sveglia_mimic`, `_nemico_strano`, `Arena._ondata_nuova`, rinforzi e alleati); `_costruisci_pezzo` sposta nel pezzo solo i
  nodi creati dentro la sua chiamata. Nessun nemico finisce sotto un `Pezzo_<i>`.
- Tana, passo d'ombra, issata, giuramento, rotolata: finiscono tutti a tempo; `_cambia` toglie segno della colonna e filo
  di mira, lascia la parete, azzera l'issata. L'ombra a terra (`Ombra`) sparisce da sola quando lo sprite è nascosto.
- Colpi doppi nello stesso fotogramma: mazzata (lama e onda), artigliata, colonna, chiodi, carica sono protetti da
  `_colpo_dato` / `_secondo_artiglio` / `_attesa_colpo`.
- Funzioni morte: nessuna (cercato ogni nome in `script/`, `test/`, `strumenti/`, `dati/`, `livelli/`, `.github/`).

## Da correggere

### C-01  La frenesia interrotta da un colpo riprende dopo, senza l'ululato
- Dove: script/nemico.gd:3926-3936 (azzeramenti di `subisci`), 2934, 2957-2978 (`_balzo`), 4438-4449
- Cosa: colpire il ghoul durante la frenesia non rimette `mossa` a "colpo" né `_salti_frenesia` a zero. Il primo balzo
  normale dopo viene trattato come frenesia: balzi di fila e ultimo morso da 2 (`danno_ultimo`), senza il segnale della firma.
- Scenario / prova: il ghoul ulula (segnale), chi gioca lo colpisce come deve. Dopo 0,3 s il ghoul balza: tre balzi in catena
  e morso da 2 senza ululato. Se era all'ultimo balzo, ogni balzo dopo morde da 2 finché uno non arriva in fondo (riga 2976).
  `mossa` viene riscritta solo da `_inizia_attacco` (artigliata) e alla fine normale della frenesia.
- Gravità: media
- Certezza: certa (letti `subisci`, `_inizia_balzo`, `_balzo`, tutte le scritture di `mossa`)
- Proposta: nel blocco di `subisci` che azzera `_carica`, `_in_balzo`... aggiungere: se `mossa == "frenesia"`, `mossa = "colpo"`
  e `_salti_frenesia = 0`. (Non rende il ghoul più facile: la frenesia torna intera, col suo ululato, alla prossima scelta.)

### C-02  Il giuramento interrotto non lascia la Penitenza scoperta 1,2 s
- Dove: script/nemico.gd:3908-3913, 3948-3959
- Cosa: `subisci` chiama `apri_guardia(1.2)` quando il colpo interrompe il giuramento, ma poche righe sotto rifà
  `_cambia(Stato.COLPITO)` e `_t_stato = 0.3 - durata` del barcollare normale (`era_stordito` è stato letto prima, quindi è
  falso). Lo stordimento dura 0,18-0,5 s invece di 1,2 s: le stelle spariscono subito.
- Scenario / prova: la Penitenza si inginocchia, il messaggio dice "interrompila", chi gioca la colpisce: lei riparte dopo
  mezzo secondo al massimo. Il premio promesso non c'è. (Con un colpo che stordisce il ramo `stordisce > 0` lo salva.)
- Gravità: media
- Certezza: certa
- Proposta: dopo l'interruzione del giuramento uscire da `subisci` (dopo il controllo della morte e gli azzeramenti), come fa
  il ramo "guardia rotta" della riga 3876; oppure ricalcolare `era_stordito` dopo `apri_guardia`.

### C-03  Il Boia è "scoperto" ogni volta che si ferma contro un ostacolo
- Dove: script/nemico.gd:3818-3824 (`esposto`), 2314-2323 (`_cammina`), 2407, 2434, 2438 (`_controlla_incastro`), 1844, 1854
- Cosa: `esposto()` vale vero con `_t_pausa > 0`, pensato per la pausa dopo la carica (riga 2182). Ma `_t_pausa` è anche
  la pausa da ostacolo: muro, cassa, compagno davanti, incastro (da 0,35 fino a 2 s, e si ripete).
- Scenario / prova: il Boia insegue dietro a un Sepolto in un corridoio: `_corpo_davanti()` lo ferma, `_t_pausa` parte e i
  colpi da davanti (frecce comprese) passano la corazza per quasi tutto il tempo. Lo stesso contro una cassa o un muro.
  Nemico più facile per errore.
- Gravità: media
- Certezza: certa
- Proposta: un tempo a parte per "scoperto dopo la carica" (per esempio `_t_scoperto`, messo alla riga 2182) e `esposto()`
  che guarda quello, non `_t_pausa`.

### C-04  Il ghoul che finisce in acqua durante un balzo resta in attacco per sempre
- Dove: script/nemico.gd:2947-2981 (`_balzo`), 1540-1543, 1690-1691
- Cosa: `_balzo` finisce solo con `is_on_floor()`. In acqua il ghoul (NUOTANO) non ha gravità e la velocità verticale viene
  portata a zero in ATTACCO: non tocca il fondo e resta con `_in_balzo` vero, fermo a mezz'acqua nella posa del balzo.
- Scenario / prova: chi gioca sta sul bordo della vasca del sotterraneo (profonda 184 px), il ghoul balza, lo manca e cade in
  acqua: scende al massimo 51 px (175²/(2·300)) e si ferma lì. Non insegue più finché non lo si colpisce. Vale anche per i
  balzi della frenesia e per le maree.
- Gravità: media
- Certezza: probabile (certa dal codice, non provata nel gioco)
- Proposta: in `_balzo` chiudere il balzo anche con `in_acqua` (stessa uscita, passato `BALZO_DURATA` o subito).

### C-05  I nemici si fermano e spariscono secondo la stanza dove sono nati, non dove stanno
- Dove: script/stanza.gd:459-482 (`_aggiorna_pezzi`, fuori dalla mia zona); effetti in script/nemico.gd:3713-3721, 1211-1215
- Cosa: nei livelli a pezzi `_nemici_stanza[i]` è l'elenco di nascita. Quando la stanza `i` diventa lontana i suoi nemici
  ricevono `set_physics_process(false)` e `visible = false` anche se hanno seguito chi gioca e gli stanno accanto. Restano
  con corpo e bersaglio accesi (`solido()` vero) ma invisibili e fermi.
- Scenario / prova: un ghoul, un pipistrello o un'arpia della stanza 1 inseguono chi gioca per due stanze: passato il secondo
  confine spariscono di colpo e restano come ostacolo invisibile. Se erano in ATTACCO restano in ATTACCO: con `_forza < 2`
  `_posto_per_attaccare()` (che conta tutta la stanza) dà falso a ogni altro nemico da mischia finché non si torna indietro.
- Gravità: media
- Certezza: probabile (letta la funzione; non verificato quanto spesso un nemico passa due varchi)
- Proposta: decidere "vicina" dalla stanza in cui il nemico si trova ora (`Livello.stanza_di(posizione)`), o non fermare chi
  è in INSEGUE/ATTACCO; e in `_posto_per_attaccare` saltare chi ha il processo fisico spento.

### C-06  Il Sepolto aggrappato colpisce con l'animazione ferma al primo fotogramma
- Dove: script/nemico.gd:2534-2544 (`_inizia_attacco`), 2581-2586 (`_attacca`)
- Cosa: sulla parete `anim` diventa "colpo_parete", ma la mossa "colpo" ha `carica` 0,24: lo sprite va in `posa(anim, 0)` e
  aspetta che `_attacca` lo faccia partire. `_attacca` però confronta `sprite.animazione` con l'animazione della scheda
  ("attacco"), che non è "colpo_parete": l'animazione non parte mai.
- Scenario / prova: Sepolto senza fendente (o 7 volte su 10 con il fendente) colpisce dalla parete: resta nella prima posa
  per 0,86 s e il danno arriva a 0,40 s senza che il braccio si muova. Colpo senza segnale leggibile.
- Gravità: media
- Certezza: certa
- Proposta: ricordare l'animazione scelta in `_inizia_attacco` (variabile `_anim_attacco`) e usare quella in `_attacca`.

### C-07  Il ghoul che attacca nuotando non ha animazione
- Dove: script/nemico.gd:926-927 (`_nuota_nemico`), 2529-2531, 2544
- Cosa: in acqua il ghoul chiama `_inizia_attacco(false, false)`: mossa "colpo", animazione "attacco". Il foglio `saltatore`
  non ha "attacco" (ha artigli, balzo, colpo_parete...): il ripiego è di nuovo "attacco" e `riproduci` non fa niente.
- Scenario / prova: chi gioca nuota, il ghoul lo raggiunge: resta nell'animazione "nuota" e a 0,40 s dà 1 danno. Si sente
  solo il suono; non si vede nessun colpo partire. (Elenco delle animazioni letto da `arte/sprite/saltatore.json`.)
- Gravità: media
- Certezza: certa
- Proposta: ripiego per chi non ha "attacco": "artigli" se c'è (o "colpo_parete"), nello stesso punto della riga 2530.

### C-08  Il mimic morde da 2 senza preparazione
- Dove: script/nemico.gd:2936-2939, 2948-2959
- Cosa: l'accucciata prima del balzo (`CARICA_BALZO`, il segnale aggiunto nella revisione 0.1.65 perché "partiva senza
  segnale") vale solo per `tipo == "saltatore"`. Il mimic usa lo stesso cervello ma parte subito: il morso da 2 è attivo
  dopo 0,08 s.
- Scenario / prova: mimic a 30-40 px da chi gioca: si lancia a 260 px/s e morde da 2 in un decimo di secondo. Contro la regola
  "ogni colpo forte si vede arrivare".
- Gravità: media
- Certezza: certa sul codice; è una scelta da confermare (potrebbe essere voluto: il mimic è un agguato)
- Proposta: usare `tipo in SALTANO` nei quattro punti (2936, 2948, 2955, 2960), con la posa a bocca aperta del mimic.

### C-09  In acqua, senza vedere chi gioca, il nemico salta contro il muro senza fine
- Dove: script/nemico.gd:912-940 (`_nuota_nemico`), 1623-1624, 1641-1642
- Cosa: in acqua `_insegui` non gira, quindi `_t_senza_vista` e `RICERCA_MASSIMA` non valgono. Se chi gioca non è "dentro"
  il nemico va a galla nel suo verso e, toccato un muro, salta (`velocity = (verso·90, -330)`) a ogni fotogramma utile. Se
  il muro è più alto di circa 47 px ricade, rientra in acqua (schizzi, suono "tuffo", conto `nemici_in_acqua`) e ricomincia.
- Scenario / prova: chi gioca passa sotto l'arco della vasca: l'arco copre la vista, il Sepolto sale a galla verso l'ultimo
  posto visto e salta contro l'arco, con un tuffo ogni mezzo secondo, finché chi gioca non torna in vista. Sulla riva vera
  (16 px sopra il pelo) invece esce.
- Gravità: media
- Certezza: probabile (dipende dalla forma dell'arco: da provare nel gioco)
- Proposta: se il salto di uscita fallisce due volte di fila, girare `verso` e cercare l'altra riva; e contare anche in acqua
  il tempo senza vista.

### C-10  Il Balestriere con le spalle al muro smette di tirare
- Dove: script/nemico.gd:826-842 (`_dietro_al_compagno`), 3078-3079
- Cosa: se un compagno da mischia in INSEGUE/ATTACCO è a meno di 62 px davanti a lui, il Balestriere vuole arretrare e la
  funzione torna vero (niente tiro) finché non ci riesce. Con un muro o un vuoto dietro `_cammina` lo tiene fermo e la
  condizione resta vera a ogni fotogramma. In più `Rapporto.conta("dietro_al_compagno")` conta un'unità per fotogramma.
- Scenario / prova: Balestriere in fondo a una balconata, il Sepolto combatte chi gioca subito davanti a lui: per tutta la
  lotta il Balestriere non tira un dardo. Nemico più facile per errore.
- Gravità: media
- Certezza: probabile
- Proposta: se dietro non c'è strada (`is_on_wall()` o `_vuoto_davanti()` nel verso dell'arretramento) tornare falso e
  tirare; contare l'evento una volta sola (quando comincia a spostarsi).

### C-11  La tinta e la luce d'avviso restano accese se l'attacco è interrotto
- Dove: script/nemico.gd:2567-2574, 5140-5146 (`_bagliore_testa`), 5342, 5387, 3629-3637 (`_cambia`)
- Cosa: `_cambia` rimette `sprite.self_modulate` a bianco solo per il gigante (`_contorno_rosso`) e per l'arpia che ha già
  gridato una volta (`_luce_strido != null`). Per tessitrice ("granchio"), tentacolo, testa dell'idra e per artigli e piume
  dell'arpia la tinta cremisi resta; la luce `_luce_testa` dell'idra resta all'energia che aveva.
- Scenario / prova: si colpisce un tentacolo o la tessitrice mentre caricano (è il momento in cui si colpisce): restano
  rossi come se stessero per colpire, finché non finiscono un altro attacco; se chi gioca si allontana, per sempre. Una
  testa d'idra uccisa mentre carica lascia la luce rossa accesa sul collo morto. Segnale falso.
- Gravità: minore
- Certezza: certa (`Effetti.lampo` tocca solo il materiale; cercate tutte le scritture di `self_modulate`)
- Proposta: in `_cambia`, uscendo da ATTACCO o LANCIA, rimettere `self_modulate` (bianco, o la tinta dell'acqua per chi
  nuota) e `_luce_testa.energy = 0`.

### C-12  I balzi del ghoul sono registrati in Memoria come "artigliata"
- Dove: script/nemico.gd:2924-2944 (`_inizia_balzo`), 2663-2668 (`_verifica_attacco`)
- Cosa: `_inizia_balzo` non scrive `mossa`. Dopo la prima artigliata `mossa` resta "artigliata" e ogni balzo che finisce
  chiama `Memoria.esito_tattica(tipo, "mossa:artigliata", ...)`.
- Scenario / prova: ghoul di livello 2 fa un'artigliata, poi dieci balzi: dieci esiti in più nei conti dell'artigliata.
- Gravità: minore
- Certezza: certa
- Proposta: in `_inizia_balzo`, se `mossa != "frenesia"`, `mossa = "colpo"` (o "balzo").

### C-13  Una schivata in cui il nemico muore è contata come riuscita
- Dove: script/nemico.gd:1515-1517, 3923-3925, 3934-3936
- Cosa: `_schivata_in_corso` si azzera solo nei colpi non mortali. Se il colpo uccide, `subisci` esce prima; il morto continua
  a girare in `_physics_process` e a fine `_t_balzo` registra `mossa:schivata` riuscita.
- Scenario / prova: il Sepolto balza indietro, una freccia lo uccide in volo: Memoria segna la schivata come riuscita.
- Gravità: minore
- Certezza: certa
- Proposta: alla riga 1515 aggiungere `stato != Stato.MORTO`, e in `_muori` registrare il fallimento se era in corso.

### C-14  Dopo una finta interrotta la tattica resta "finta_colpo"
- Dove: script/nemico.gd:2591-2598, 2655-2660 (`_inizia_attacco_dopo_finta`), 2665
- Cosa: tre difetti nello stesso `await`. (a) Se nei 0,3 s il nemico viene colpito, `tattica` non torna "finta": i colpi
  diretti dopo sono registrati come "finta" finché `_scegli_tattica` non gira. (b) Il colpo parte anche se nel frattempo ha
  alzato la parata (`_t_parata > 0`, stato ancora INSEGUE): `_attacca` resta saltato fino a fine parata e il danno arriva
  appena riprende. (c) `is_instance_valid(self)` dopo l'`await` non protegge: se la stanza è stata tolta in quei 0,3 s il
  motore scrive "Resumed function ... after await, but class instance is gone" (conta come errore del motore nel bot).
- Scenario / prova: (a) Sepolto fa la finta, chi gioca lo colpisce subito, la risposta più naturale. (c) `ricomincia_con_velo`
  del bot entro 0,3 s da una finta.
- Gravità: minore
- Certezza: certa per (a); probabile per (b) e (c)
- Proposta: niente `await`: un tempo `_t_dopo_finta` contato in `_insegui`, che fa partire il colpo se non c'è parata e
  rimette sempre `tattica = "finta"`.

### C-15  La pausa lunga dopo la frenesia viene subito sovrascritta
- Dove: script/nemico.gd:2975-2980
- Cosa: la riga 2978 mette `_t_pausa = 0.6` ("dopo la frenesia resta scoperto più a lungo"), la riga 2980 la rimette sempre a
  0,35 (0,7 per il mimic).
- Scenario / prova: nessun ramo fra le due righe. Dopo la firma il ghoul è scoperto come dopo un balzo qualunque: contro la
  regola "dopo le mosse forti il nemico resta scoperto".
- Gravità: minore
- Certezza: certa
- Proposta: alla riga 2980 `_t_pausa = maxf(_t_pausa, ...)`.

### C-16  La zona del colpo resta alzata dopo un colpo dalla parete
- Dove: script/nemico.gd:2539-2540, 2527, 2940 (posizione di base alla riga 410)
- Cosa: aggrappato, `_inizia_attacco` cambia anche la y di `_forma_colpo.position`; a terra si rimette solo la x.
- Scenario / prova: il Sepolto colpisce dalla parete chi gli sale sopra (y da -21 a -48), poi scende: tutti i colpi dopo hanno
  la zona 27 px più in alto. Colpisce ancora chi sta in piedi, manca chi è basso.
- Gravità: minore
- Certezza: certa (cercate tutte le scritture di `_forma_colpo.position`)
- Proposta: tenere la posizione di base in una variabile e riscrivere x e y in `_inizia_attacco` e `_inizia_balzo`.

### C-17  La taglia più grande di capobanda e Custode si perde al primo schiacciamento
- Dove: script/nemico.gd:449 (capobanda ×1,15), 515 (Custode × `scala` 1,15), 2336-2339 (`_deforma`), 4493, 4517
- Cosa: `_deforma` e `_annulla_tana` rimettono `sprite.scale = sprite.scala_base`, che non contiene il fattore del nemico.
- Scenario / prova: una nemesi capobanda salta una cassa, un bordo o fa un balzo: atterrando torna grande come gli altri.
  Il Custode lo perde alla prima caduta di più di 17 px.
- Gravità: minore
- Certezza: certa
- Proposta: una variabile `_scala_mia` (1 di serie) moltiplicata in `_deforma`, `_annulla_tana`, `_tana`.

### C-18  Il mago riapparso si vede ma non si può colpire per 0,3 s
- Dove: script/nemico.gd:3312-3333 (`_passo_ombra`), 3858
- Cosa: riapparendo rimette sprite e bersaglio, ma `_ombra_sparito` torna falso solo a fine `OMBRA_RIAPPARE`: `subisci`
  risponde falso in silenzio e le frecce si consumano (`Proiettile._colpisci_nemico` chiama `_svanisci`).
- Scenario / prova: chi gioca tira al mago appena riappare (opaco già dopo 0,15 s): la freccia sparisce senza effetto.
- Gravità: minore
- Certezza: certa sul codice; dubbia se sia voluto (CLAUDE.md parla di intoccabile solo per `OMBRA_ASSENTE`)
- Proposta: `_ombra_sparito = false` quando riaccende il bersaglio (riga 3317), tenendo `solido()` falso fino alla fine.

### C-19  Il ghoul ucciso mentre scava torna bersaglio da morto
- Dove: script/nemico.gd:4490-4502 (`_annulla_tana`), 4507-4509
- Cosa: `_muori` spegne bersaglio e occlusore; il fotogramma dopo `_tana` vede MORTO in fase "scava" e chiama
  `_annulla_tana`, che li riaccende.
- Scenario / prova: si uccide il ghoul nei 0,4 s in cui scava: per circa due secondi il cadavere ferma le frecce.
- Gravità: minore
- Certezza: certa
- Proposta: in `_annulla_tana` riaccendere bersaglio e occlusore solo se `stato != Stato.MORTO`.

### C-20  Veleno, fuoco e sanguinamento non aggiornano barra e fasi del boss
- Dove: script/nemico.gd:1486-1495 (`_aggiorna_effetti_colpo`)
- Cosa: il danno a tempo fa `vita -= 1` senza `_boss_dopo_colpo`: la barra resta ferma e il cambio di fase (alleati,
  giuramento) aspetta il prossimo colpo vero.
- Scenario / prova: Penitenza avvelenata a metà vita più uno: il veleno la porta sotto la metà, il giuramento non parte.
- Gravità: minore
- Certezza: certa
- Proposta: dopo `vita -= 1`, se `Boss.e_boss(tipo)`, `_boss_dopo_colpo.call_deferred()`.

### C-21  La tattica "attesa" aspetta solo la prima volta
- Dove: script/nemico.gd:2250-2252, 3040, 5285 (letture di `_t_tattica`), 2104
- Cosa: "colpisce quando sei scoperto, o dopo un po'" usa `_t_tattica > 2.2` (3 s per chi vola), che si azzera solo in
  `_scegli_tattica`. Dopo la prima attesa è sempre vero: l'attesa diventa un attacco diretto, registrato come "attesa".
- Scenario / prova: Sepolto con "attesa": primo colpo dopo 2,2 s, poi colpisce appena la ricarica finisce.
- Gravità: minore
- Certezza: certa
- Proposta: azzerare `_t_tattica` quando parte l'attacco (o un tempo a parte: `_t_tattica` fa anche da orologio del volo).

### C-22  Chi scappa "per leggenda" conta come pietà di chi gioca
- Dove: script/nemico.gd:1582-1585, 746-748
- Cosa: `_fuggi` chiama `Scelte.risparmiato()` a fine fuga senza guardare perché scappava. La fuga per leggenda parte alla
  prima vista, senza nessun colpo.
- Scenario / prova: con leggenda alta un Sepolto ti vede e scappa: 2,6 s dopo chi gioca riceve una "pietà" senza aver fatto
  nulla.
- Gravità: minore
- Certezza: certa
- Proposta: chiamare `Scelte.risparmiato()` solo se `_colpito_da_chi_gioca()` (o ricordare il motivo della fuga).

### C-23  La schivata dei tiri perde subito la spinta di lato
- Dove: script/nemico.gd:1789-1807 (`_schiva_tiri`), 2133-2135, 2325
- Cosa: `_schiva_tiri` dà `velocity = (via·120, -230)` ma non mette `_t_balzo` come `_schiva_indietro`: dal fotogramma dopo
  `_cammina`, `_pattuglia` o `_tiratore` riscrivono `velocity.x`. Resta un saltello di 22 px. In più `_t_schiva = 1.2` parte
  anche quando, in aria, non schiva.
- Scenario / prova: nemico con la lezione "schiva_tiri": salta ma continua a venire avanti e la freccia lo prende.
- Gravità: minore
- Certezza: probabile
- Proposta: mettere `_t_balzo` (0,25 s) nel ramo a terra e spostare `_t_schiva = 1.2` dopo il controllo "in aria".

### C-24  La tessitrice si ferma "per ostacolo" contro il corpo di chi gioca
- Dove: script/nemico.gd:2290-2291, 2314-2323, 1252 (`SPAZIO` 36), 50 (portata 58), 1220
- Cosa: smette di camminare a `portata - ISTERESI_PASSO` = 52 px, ma `_corpo_davanti()` scatta già a 36 + 14 + 3 = 53 px:
  arrivando prende la pausa da ostacolo (0,35 s, che cresce fino a 2 s se si ripete entro 1,5 s) prima di attaccare.
- Scenario / prova: chi gioca entra ed esce dal bordo della sua portata: la tessitrice resta ferma sempre più a lungo.
- Gravità: minore
- Certezza: probabile
- Proposta: in `_cammina` non contare come ostacolo chi gioca quando è già entro la portata (`_dati["portata"]`).

## Dubbi (non sono voci: da guardare nel gioco)

- Pipistrello e arpia nati svegli (nemesi, alleati) hanno `_fase_volo == ""`: la regola "non ti vede da 3 s, torna a casa"
  (righe 2999 e 5195) vale solo dopo il primo attacco; prima vanno su chi gioca da qualunque distanza.
- `_verso_la_parete` (riga 974): salto di 48 px verso una presa che può stare fino a 60 px sopra: in quella fascia salta
  senza mai aggrapparsi.
- `_erompi` (riga 4607): se chi gioca fa la parata perfetta, `apri_guardia` viene annullata dal `_cambia(INSEGUE)` finale.
- `Memoria.TATTICHE` non ha mimic, penitenza, custode: usano sempre "diretto" (il mimic non fa mai "zig" né "agguato").
- Parata dei veterani di livello 7 (`capacita` "parata") per ghoul, tessitrice, gigante: non hanno l'animazione "parata".
- `_schiva_indietro` (riga 2706) non guarda vuoti né muri dietro.

## Da pulire

### P-01  File troppo lungo: taglio proposto
- Dove: script/nemico.gd (5453 righe)
- Cosa: un solo file per percezione, fisica, danni e undici cervelli.
- Proposta, in due passi a comportamento invariato:
  1. Pezzi senza stato, spostabili subito: `class Chiodi` (4142-4214) in `script/chiodi.gd`; `class Fumetto` (2065-2093) in
     `script/fumetto.gd`; i disegni in un file statico `script/disegni_nemici.gd`: `_cicatrice`, `_lampo_maestria`,
     `_stella_stoccata`, `_crepa`, `_fumo`, `_raccogli_luce`, il sigillo di `_inizia_colonna` (3416-3454), `_erutta`,
     `_crea_tumulo`, `_graffio`, `_graffio_arpia`, gli occhi di `_frenesia` (4460-4472), il buco di `_prepara_figura`
     (4887-4934), `_moncone`, la lampadina di `_prepara_acquatico` (4653-4672). Circa 650 righe.
  2. Catena di script (`extends` uno dell'altro, `class_name Nemico` sull'ultimo), dal basso:
     - `nemici/base.gd`: costanti ed elenchi, variabili, `_ready`, `centro`, `solido`, `mezza_larghezza`, percezione
       (1755-1807), camminata e incastri (`_cammina`, `_lontano`, `_deforma`, `_ammorbidisci_passo`, `_controlla_incastro`,
       `_registra_incastro`, `_pavimento_davanti`, `_corpo_davanti`, `_vuoto_davanti`, `_puo_scendere`, `spingi`,
       `_separa_dai_compagni`, `_scosta_dagli_oggetti`, `_guarda_casse`, `_sfonda_barili`), `posto_vicino`, `_torna_dal_vuoto`.
     - `nemici/danni.gd`: `_cambia`, stordimento (1347-1456), effetti del colpo (1458-1501), `subisci`, `_muori`, bottino,
       `critico_ambiente`, boss (501-680).
     - `nemici/gruppo.gd`: paura, fuga, vedette, cura, `_dietro_al_compagno` (704-883), `_chiama_compagni`,
       `_sveglia_da_richiamo`, `_posto_per_attaccare`, `_accerchia`, routine (1902-2062).
     - `nemici/acqua_parete.gd`: 886-1160 (nuoto, parete, bordi, issata).
     - `nemici/mischia.gd`: `_insegui`, `_inizia_attacco`, `_attacca`, `_verifica_attacco`, finta, rotolata, stoccata, mazzata,
       `_reagisci_al_colpo`, `_parato`, `esposto`.
     - `nemici/saltatore.gd`: 2864-2981 e 4356-4607. `nemici/volanti.gd`: 2986-3052 e 5149-5412.
       `nemici/tiratori.gd`: 3057-3591 e 4083-4353. `nemici/acquatici.gd`: 4611-4862. `nemici/figure.gd`: 4865-5146.
     - `nemico.gd`: `_physics_process`, `_aggiorna_giro`, `tregua`.
     Attenzione: in GDScript uno script non può chiamare una funzione definita più in alto nella catena; `_cambia` e
     `subisci` chiamano funzioni dei cervelli (`_fine_routine`, `_lascia_parete`, `_togli_segno`, `_muori_pezzo`,
     `_risvegliati`, `_parato`): vanno messe sotto, o chiamate per nome. Per questo il passo 1 va fatto prima e da solo.

### P-02  Ricerche ripetute a ogni fotogramma per ogni nemico
- Dove: script/nemico.gd:1562, 1573 con 5445-5452, 1275, 1301, 2482, 3717, 1793 con 1786
- Cosa: per ogni nemico e ogni fotogramma: `get_first_node_in_group("giocatore")` (14 punti nel file), due
  `Stanza.illuminato` (giro su eventi e torce, anche per chi è lontanissimo: `_vista_efficace` è calcolata prima del
  confronto con `dx`), un raggio di `_vede`, il giro di tutto il gruppo "nemici" in `_separa_dai_compagni`,
  `_corpo_davanti` (fino a tre volte) e `_posto_per_attaccare`, due `get_nodes_in_group` più una somma di elenchi in
  `_scosta_dagli_oggetti`. Con 25 nemici sono circa 2000 confronti e 50 raggi a fotogramma.
- Proposta: controllare prima `absf(dx)` e `absf(dy)` e solo dopo `_vista_efficace` e `_vede`; `illuminato` e
  `_posto_per_attaccare` ogni 0,25 s (come fa già `_accerchia` con `_t_fianco`); tenere chi gioca e l'elenco dei nemici
  nella Stanza, letti una volta per fotogramma; in `_scosta_dagli_oggetti` uscire subito se non c'è niente entro 40 px.

### P-03  Costante e variabile mai lette
- Dove: script/nemico.gd:71 (`MID_BOSS`), 4870 e 4951 (`capo_figura`)
- Cosa: `MID_BOSS` non è usata da nessuna parte (la barra usa `Boss`); `capo_figura` viene solo scritta.
- Scenario / prova: cercati i due nomi in tutto il repository: solo la definizione e la scrittura.
- Proposta: togliere `MID_BOSS`; togliere `capo_figura` o usarla (per esempio in `_radicato`).

### P-04  Funzioni usate solo dalle prove
- Dove: script/nemico.gd:4836 `avviso_medusa`, 1114 `issata_in_corso`, 793 `sta_dando_allarme`, 5298 `strido_in_corso`,
  1183 `tregua`
- Cosa: nessun uso in `script/`; solo `test/prova.gd`. `tregua` lo dice già nel commento.
- Proposta: segnarle tutte con lo stesso commento "solo per le prove" (o farle usare al bot, dove CLAUDE.md dice che servono).

### P-05  Resti di versioni vecchie
- Dove: script/nemico.gd:2650-2652, 4248 con 4272-4274, 74-77 con 1174, 5045 e 5048
- Cosa: `_colpo.monitoring = true` a ogni chiamata (non viene mai messo a falso: `_bersaglio_giocatore_vicino` è solo
  `_colpo.get_overlapping_areas()`); il parametro `mucchio` di `_posa_chiodi` è sempre `null`; `TEMPI_BESTIONE` e
  `ATTACCO_*` sono un ripiego che non scatta più per i tipi con la scheda; in `_radicato` `MosseNemici.attive(...)` rifà a
  ogni attacco l'elenco che `_ready` ha già messo in `mosse`, e `_t_ricarica = 1.1 + ...` è sovrascritta da `_attacca` a
  fine colpo (riga 2624).
- Proposta: togliere il parametro e l'assegnazione inutili; in `_radicato` usare `mosse` e decidere quale ricarica vale.

### P-06  Doppioni
- Dove: script/nemico.gd:531-537, 556-563, 3691-3697 (nascita di un evocato); 4016-4034 e 580-585 (quattro `Raccoglibile`
  quasi uguali); 987, 1056, 1128, 1159 (`"arrampica" if sprite.ha("arrampica") else "fermo"`); 3025-3046 e 5263-5286 (il
  "giro sopra chi gioca" di pipistrello e arpia: lato, posto, `_t_bloccato`, pronto, scoperto); 1313, 2466, 3227, 3604,
  3614, 2727, 1077 (sette raggi "c'è pavimento qui?" con scostamenti diversi); 2563, 2571, 5342, 4813 (tinta cremisi
  di carica); 4948 (`load("res://script/nemico.gd").new()` mentre altrove nello stesso file si usa `Nemico.new()`).
- Proposta: una funzione per ciascuno (`_evoca(tipo, dove)`, `_lascia(cosa, quante, lancio)`, `_anim_parete()`,
  `_pavimento_a(punto, giu)`, `_tinta_carica(k, colore)`).

### P-07  Commenti sbagliati o finiti sulla riga sbagliata
- Dove: script/nemico.gd:3-32, 71, 122, 140, 227, 431
- Cosa: l'intestazione non nomina arpia, gigante, boss, figure a più pezzi e dice ancora "Sott'acqua non si combatte ancora
  (ROADMAP riga 18)" (superato dalla 0.1.80); alla riga 71 il commento di `SENZA_NEMESI` è in coda a `MID_BOSS`; alla 122
  quello di `_schivata_in_corso` è in coda a `_onda_data`; alla 140 quello di `_secondo_artiglio` è in coda a
  `_spinta_balzo`; alla 227 `in_tregua` è detto "prove del bot" mentre 1184-1185 dice che il bot non la usa mai; alla 431
  "il pipistrello appeso si può colpire" vale anche per l'arpia, che però un colpo sveglia soltanto (riga 3891).
- Proposta: riscrivere l'intestazione e rimettere i tre commenti accanto alla loro variabile.

### P-08  Variabili di stato sparse fra le funzioni
- Dove: script/nemico.gd:36, 503-505, 611-612, 621, 634, 765-767, 1002-1005, 1064-1067, 1232-1246, 1864-1867, 2368-2369,
  3827-3828, 4628-4634, 4867-4871, 5051-5052, 5134-5137, 5161-5165, 5420-5422
- Cosa: una sessantina di variabili dichiarate in mezzo al file (due subito dopo il corpo di una funzione, senza riga
  vuota: 611-612). Per sapere cosa va azzerato in `_cambia`, `subisci` e `_muori` bisogna cercarle tutte: da qui C-01, C-11,
  C-13, C-16.
- Proposta: nel taglio di P-01 ogni file tiene le sue in testa, con una funzione `_azzera_mossa()` chiamata da `subisci`
  e `_cambia`.

### P-09  Caso non legato al seme
- Dove: script/nemico.gd:1484, 1896
- Cosa: `randf()` e `randf_range()` globali invece di `_caso`. Alla 1896 decide ogni quanto si gira chi sta di guardia:
  cambia da un giro all'altro anche con lo stesso seme (la prova usa 4242).
- Proposta: `_caso.randf()`.

### P-10  Nemico scrive dentro i conti di Memoria
- Dove: script/nemico.gd:2698-2703 (`_correggi_esito`), 9 letture di `Memoria.tattiche.get(tipo, {})`
- Cosa: `_correggi_esito` cambia `Memoria.tattiche` a mano, senza passare dalle funzioni di Memoria (quaderni e regole non
  lo sanno). Da passare al revisore della memoria.
- Proposta: una funzione in Memoria (`correggi_esito(tipo, nome)`) e una `conti(tipo)` per le letture.

### P-11  La scheda delle mosse cercata più volte per fotogramma
- Dove: script/nemico.gd:1172-1180, 2551, 2581, 1747, 31 chiamate a `MosseNemici.mossa`
- Cosa: in ATTACCO `tempi_attacco()` e `MosseNemici.mossa(tipo, mossa)` rifanno la ricerca (e, con `_veloce`, un elenco
  nuovo con `map`) a ogni fotogramma, anche da `colpo_imminente`, `esposto` e `_aggiorna_giro`.
- Proposta: leggere dati e tempi della mossa una volta in `_inizia_attacco` e tenerli finché l'attacco dura.
