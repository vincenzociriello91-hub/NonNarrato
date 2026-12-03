# Revisione 02: memoria dei nemici e nemesi

STATO: FINITA. Sola lettura, Godot non lanciato, nessun file del repository toccato.

## File letti

- Per intero: script/memoria.gd, script/mosse_nemici.gd, script/boss.gd, dati/mosse_nemici.json, dati/boss.json,
  script/salvataggio.gd (lo usa la memoria per scrivere).
- In parte (solo dove toccano la memoria):
  - script/nemico.gd: righe 36-130, 236-760, 1384-1470, 1498-1592, 1700-1720, 1760-1792, 2096-2120, 2140-2300, 2329-2333,
    2495-2760, 2826-2861, 2864-3010, 3080-3226, 3504-3516, 3612-3712, 3740-4075, 4357-4476, 4836-4850, 5023-5050, 5425-5453;
    più ricerche su tutto il file per Memoria., MosseNemici., Boss., nemesi, capacita, potere, id_posto, _colpo_dato,
    esito_, ha_mossa, nomi delle mosse.
  - script/stanza.gd: 385-440, 545-680, 1725-1850, 2355-2404.
  - script/giocatore.gd: 790-812, 915-926, 1660-1775, 2120-2150.
  - script/npc.gd: 48-62, 90-192, 240-285. script/viandante.gd: solo le righe che usano Scelte e il quaderno.
    script/scelte.gd: 60-123.
  - script/bot.gd: 150-226, 2372-2392, 3895-3910, 4930-5015, 5725-5765, e ogni riga che contiene "Memoria" o "memoria".
  - test/prova.gd: 205-414, 444-450, 519-526, 612-662, 745-802, 6250-6268, 6408-6420, 7505-7545, 7754-7826, 8668-8740,
    8864-8934, e l'elenco di tutti i `Memoria.stato()` / `ripristina_stato`.
  - script/principale.gd: 225-250, 300-330, 455-480, 555-585, 1085-1110. script/livello.gd: solo dove mette i nemici
    (35-95, 195-220). script/traguardi.gd: 8-95. script/menu.gd: 300-334. script/proiettile.gd: 400-430.
    script/sogno.gd: 36-52. script/partita.gd: 125-138. script/arena.gd: 100-116. script/spuntoni.gd: 75-92.
- Non letti: tutto il resto di nemico.gd, stanza.gd, giocatore.gd, bot.gd e prova.gd fuori dalle righe sopra; crescita.gd,
  rapporto.gd, dispositivo.gd, luoghi.gd, ospiti.gd, finale.gd.

---

## Da correggere

### C-01  Le prove tengono la memoria vera solo in RAM e scrivono quella di prova sul file vero
- Dove: test/prova.gd:217-232, 239-271, 358-410, 615-658, 789-799, 7509-7540, 7757-7819, 7843-7856 (e le altre coppie
  `Memoria.stato()` / `ripristina_stato`); script/memoria.gd:662-678 (`ripristina_stato` chiama sempre `_salva()` su
  `user://memoria.cfg`, percorso fisso alla riga 18)
- Cosa: `Memoria.ripristina_stato({})` scrive subito una memoria vuota in `user://memoria.cfg`; quella vera resta solo in
  una variabile della prova. Dal secondo salvataggio in poi anche il `.bak` è di prova.
- Scenario / prova: la prova si blocca o cade a metà (casi già successi e scritti in CLAUDE.md: errore di lettura in
  GDScript, classe non registrata, crash di FiguraViva mentre si rifà il manichino) e il processo viene chiuso: sul disco
  resta la memoria di base. Mesi di veterani, nemesi e quaderni del computer spariscono. Sul telefono le prove non girano,
  e il bot non mette mai da parte la memoria (controllato: bot.gd legge solo `crescita()` e `descrizione()`).
- Gravità: grave
- Certezza: certa (letti `ripristina_stato`, `_salva`, `Salvataggio.scrivi_cfg`; cercati gli `return` anticipati fra le
  coppie: non ce ne sono, il rischio è solo l'interruzione)
- Proposta: percorso della memoria variabile (come `Partita.percorso`): mentre la memoria vera è da parte le prove
  scrivono su `user://memoria_prova.cfg`. In più, prima di metterla da parte, una copia in `user://memoria_vera.cfg`,
  rimessa all'avvio se la si trova (stesso schema di `Bot.ripara_se_interrotto`).

### C-02  La verifica del salvataggio non si accorge di un file vuoto o tagliato fra due chiavi
- Dove: script/salvataggio.gd:17-28 (verifica = `ConfigFile.load` riuscito), 38-52; script/memoria.gd:154-173 e 749-766
- Cosa: un file vuoto, o troncato a fine riga, si legge "bene" (ConfigFile dà OK con le sezioni che trova). `scrivi_cfg`
  lo promuove a file buono; al salvataggio dopo lo copia anche sul `.bak` (che è sempre vecchio di un solo salvataggio,
  cioè di pochi secondi). `Memoria._ready` prende i valori mancanti come vuoti e riparte senza avvisi. Se file e copia
  sono tutti e due illeggibili, `_ready` parte da zero e il primo `_salva()` li sovrascrive.
- Scenario / prova: memoria del telefono piena: due salvataggi di fila tagliati, e file e copia hanno solo le prime
  chiavi (`_salva` scrive nell'ordine armi, veterani, ..., nemesi, ..., cronaca, quaderni: quelle in fondo si perdono).
  Al riavvio nemesi e quaderni spariti, e il gioco li riscrive vuoti.
- Gravità: grave se succede (raro)
- Certezza: probabile (il comportamento di ConfigFile con file vuoto o troncato non è stato provato: Godot non si poteva
  lanciare)
- Proposta: in `scrivi_cfg`, dopo la scrittura, confrontare sezioni e chiavi del file riletto con quelle da scrivere
  (non solo "si legge"). Per la memoria: una seconda copia che cambia di rado (una per sogno), e se il file esiste ma non
  si legge lo si rinomina (`memoria.rovinata`) prima di scriverne uno nuovo.

### C-03  La memoria non si salva quando l'app va in secondo piano o si chiude
- Dove: script/memoria.gd (nessun `_notification`); gli unici salvataggi sono alle righe 231, 383, 405, 429, 442, 502,
  611, 625, 630, 678. Confronto: script/partita.gd:135-138 salva su PAUSED / FOCUS_OUT / CLOSE.
- Cosa: quaderno della Velata (visite, tradimento, missione: npc.gd:138-140, 183, 258-259, 273), quaderno dei viandanti
  (scelte.gd:99, 111), abitudini, armi usate, tattiche, regole, esecuzioni cambiano in RAM e arrivano sul disco solo al
  prossimo nemico battuto, alla prossima morte o all'incontro con una nemesi. Su Android uscire dal gioco vuol dire
  quasi sempre "in secondo piano, poi chiuso dal sistema".
- Scenario / prova: (1) chi gioca finisce la missione della Velata (npc.gd:273-275: +50 essenza, Crescita salvata,
  Memoria no) e chiude: al riavvio la missione è ancora "in_corso" coi tre Sepolti già battuti, e alla prossima visita
  prende +50 essenza un'altra volta. (2) La colpisce ("se ne ricorda per sempre") e chiude: tradimento dimenticato.
  (3) Nel rifugio non ci sono nemici: le visite alla Velata (sconto) non si salvano mai se poi si esce dal gioco.
- Gravità: media
- Certezza: certa (cercati tutti i `_salva()` e tutte le notifiche)
- Proposta: `_notification` in memoria.gd su APPLICATION_PAUSED e WM_CLOSE_REQUEST che salva se qualcosa è cambiato
  (un segno "da salvare" messo da `registra`, `esito_tattica`, `racconta`, `quaderno`), e un `salva()` pubblico chiamato
  dopo i cambi della Velata e dei viandanti.

### C-04  Un colpo parato o schivato conta come "riuscito" per la tattica (mischia, onda, colonna)
- Dove: script/nemico.gd:2599-2606 (colpo da mischia), 2830-2836 (onda della mazzata), 3507-3515 (colonna); poi
  2663-2668 `_verifica_attacco` passa `_colpo_dato` a `Memoria.esito_tattica`
- Cosa: `_colpo_dato = true` viene messo appena la zona del colpo tocca chi gioca, prima di sapere se `g.subisci(...)`
  ha fatto danno. `Giocatore.subisci` torna falso se pari con lo scudo, rotoli attraverso o sei protetto dopo un colpo
  (giocatore.gd:1682-1700). Balzi, secondo artiglio, pesce, medusa, arpia e tiri usano invece l'esito vero
  (nemico.gd:2644, 4431; proiettile.gd:296, 415-416): due regole diverse per la stessa memoria.
- Scenario / prova: chi gioca rotola sempre attraverso la stoccata del Sepolto: per la memoria la stoccata "riesce" ogni
  volta, il bestiario scrive "gli conviene «stoccata» (riuscito 9 volte su 10)" e i nemici imparano il contrario di ciò
  che succede (le tattiche che eviti sempre vengono premiate).
- Gravità: media
- Certezza: certa sul comportamento (letti chiamanti e chiamati)
- Proposta: tenere `_colpo_dato` come "colpo consumato" (serve a non colpire due volte e alla deviazione) e passare alla
  memoria un secondo valore `_a_segno` = risultato di `g.subisci`.

### C-05  Col bot invincibile gli esiti delle tattiche sono falsati nella memoria unica
- Dove: script/giocatore.gd:1677-1679 (bot invincibile: `subisci` torna falso); script/bot.gd:3901-3907 (invincibile
  dopo 4 morti o a metà tempo) e 5731-5765 (misura con 14 nemici evocati, 5 s, sempre invincibile);
  script/nemico.gd:2644, 2666, 3179-3190
- Cosa: mentre il bot è invincibile ogni balzo, artiglio e tiro viene scritto come "non riuscito" e ogni colpo da
  mischia che lo tocca come "riuscito" (vedi C-04). Tutto finisce nella stessa memoria di chi gioca, che non si azzera.
- Scenario / prova: una partita del bot dura fino a 1500 s e dopo 4 morti è invincibile: centinaia di prove false a
  partita. La "lezione che non funziona mai" viene scartata (memoria.gd:242) e la quota delle mosse firma scende
  (nemico.gd:2222, 2228, 2234: 0,3 + 0,5 × riuscita): maghi, balestrieri e ghoul di chi gioca imparano cose false per
  colpa del bot.
- Gravità: media
- Certezza: certa
- Proposta: in `Memoria.esito_tattica` non contare niente se `Dispositivo.bot_attivo and Dispositivo.bot_invincibile`
  (una riga, nel punto comune). I nemici restano forti come sono: cambia solo ciò che si scrive.

### C-06  Una nemesi nuova di potere 1 butta fuori una nemesi forte
- Dove: script/memoria.gd:555-563 (`_nuova_nemesi`), chiamata da 432-445 (vendetta: 30% a ogni nemico normale battuto)
  e da 360
- Cosa: con tre nemesi vive esce "la più debole" fra quelle che ci sono, senza confrontarla con chi entra. Se tutte e
  tre hanno potere alto esce la prima dell'elenco (la più vecchia, magari capobanda) per far posto a una vendetta di
  potere 1. Il commento alla riga 557 dice "il posto lo prende chi ha più da raccontare": il codice fa il contrario.
  Se la nemesi buttata fuori è in quel momento viva nella stanza: se poi ti uccide nasce una nemesi nuova con un altro
  nome (riga 358-362), se la batti non succede niente (riga 397-399) e non si annuncia più (riga 491-493).
- Scenario / prova: tre nemesi a potere 3-4; chi gioca batte uno scheletro qualunque, esce il 30%: la nemesi più
  vecchia va in cronaca come "ha lasciato il posto" senza essere mai stata battuta tre volte. Con circa dieci nemici
  normali per ondata le nemesi cambiano di continuo e quasi nessuna arriva a "riposa per sempre".
- Gravità: media
- Certezza: certa
- Proposta: la vendetta (riga 432) nasce solo se c'è un posto libero o una nemesi con potere <= 1 da sostituire; chi ti
  uccide (riga 360) entra sempre, come ora.

### C-07  I veterani dei livelli generati hanno un id che cambia a ogni sogno
- Dove: script/stanza.gd:408-409 (`"%s:%s@%d,%d" % [livello["nome"], tipo, x, y]` con x,y del mondo);
  script/livello.gd:57-61 (l'origine di ogni stanza è la somma di `largo + MURO` delle stanze prima); stanza.gd:411 e
  1742 (mimic dei livelli: `"mimic:forziere_%d" % meccanismi.size()`, senza il nome del livello)
- Cosa: nei livelli le stanze si mescolano a ogni sogno e hanno larghezze diverse (cripta_prova: 768, 864, 960, 1008,
  1056; i due ingressi 864 e 768), quindi la stessa stanza finisce a un'altra x e lo stesso nemico ha ogni volta un id
  diverso. L'esperienza si sparge su centinaia di id e non si ritrova: nei livelli i veterani in pratica non salgono
  mai, e `Memoria.veterani` si riempie di posti che non tornano. Il navigatore del bot usa apposta id `<stanza>/s<n>`
  proprio per questo. I mimic dei livelli, al contrario, si mescolano fra livelli diversi.
- Scenario / prova: il mago di `uscita_arco` è l'ultima stanza: la sua x dipende da tutte le stanze scelte prima, quindi
  ha un id nuovo quasi a ogni sogno e resta sempre di livello 0, mentre nella stanza di prova il mago cresce.
- Gravità: media (pesa dal Mondo 1 in poi)
- Certezza: certa (letti stanza.gd, livello.gd e le misure in livelli/cripta_prova.json)
- Proposta: id = `<livello>:<nome della stanza>/<tipo>@x,y locali` (il nome della stanza è già in `livello["stanze"]`);
  per i mimic `<livello>:<stanza>/mimic@x,y`.

### C-08  La leggenda non conta mai le nemesi messe a riposo (chiave sbagliata)
- Dove: script/memoria.gd:516 (`leggenda`) contro 633-637 (`_archivia`)
- Cosa: `_archivia` scrive il motivo nella chiave `"fine"`; `leggenda()` cerca la chiave `"come"`. Il filtro non trova
  mai niente: `riposate` è sempre 0.
- Scenario / prova: chi gioca batte tre volte due nemesi diverse. La leggenda dovrebbe salire di 1, resta com'era: il
  massimo raggiungibile è 2 su 3 e i deboli scappano meno del previsto (nemico.gd:1582: 0,2 × leggenda). La prova
  (test/prova.gd:7791-7793) alza solo `esecuzioni_totali`, quindi non se ne accorge.
- Gravità: media
- Certezza: certa (`descrizione()` alla riga 703 legge giustamente `"fine"`)
- Proposta: in `leggenda()` leggere `r.get("fine", "")`; nella prova aggiungere due nemesi a riposo e controllare +1.

### C-09  La cronaca mescola nemesi a riposo e nemesi sostituite: traguardo e statistiche sbagliati
- Dove: script/traguardi.gd:62-63 ("Riposa in pace" = cronaca non vuota), 88-89 ("Nemesi a riposo: %d" =
  `cronaca.size()`); script/memoria.gd:562 e 402 (due motivi diversi nella stessa lista)
- Cosa: la cronaca prende anche chi "ha lasciato il posto a una nemesi nuova". Il traguardo scatta e il numero cresce
  senza che nessuna nemesi sia mai stata battuta tre volte.
- Scenario / prova: quattro vendette in una partita: la quarta butta fuori la prima, la cronaca non è più vuota,
  compare "Riposa in pace: manda una nemesi a riposo per sempre"; dopo qualche ora le statistiche dicono
  "Nemesi a riposo: 300".
- Gravità: media
- Certezza: certa
- Proposta: una funzione sola `Memoria.nemesi_a_riposo()` (conta `fine == "riposa per sempre"`) usata da leggenda,
  traguardo e statistiche.

### C-10  Due scritture dell'intero file a ogni nemico battuto, e il file cresce senza tetto
- Dove: script/nemico.gd:4037-4038 (`veterano_morto` e poi `nemico_sconfitto`: due `_salva()` nello stesso
  fotogramma); script/memoria.gd:502 (un salvataggio anche a ogni incontro con una nemesi), 432-445 e 555-563 (ogni
  vendetta con tre nemesi vive manda un record in `cronaca`), 633-637 (cronaca senza tetto), 365 (un quaderno
  `nemesi:<id>` per ogni nemesi che vince, mai tolto); giocatore.gd:1763, 1768 più principale.gd:1102 (tre salvataggi a
  ogni morte)
- Cosa: ogni `_salva()` riscrive tutto, rilegge per controllo, copia nel `.bak` e rinomina. Con la vendetta al 30% la
  cronaca prende circa un record (300-400 caratteri) ogni tre nemici normali battuti; vedi anche C-07 per i veterani.
- Scenario / prova: dopo qualche centinaio di partite (bot sul telefono compreso) la cronaca ha migliaia di record: il
  file passa il megabyte e viene scritto due volte per ogni uccisione, in mezzo al combattimento: scatti.
- Gravità: media (peggiora col tempo)
- Certezza: probabile (la crescita è certa dal codice; il peso in millisecondi sul telefono non è misurato)
- Proposta: un solo salvataggio per fotogramma (segno "da salvare" e scrittura con `call_deferred`); la cronaca oltre un
  tetto si riassume in conteggi per motivo e si tengono intere le ultime N (il gioco legge solo i conteggi).

### C-11  La contromisura "lunga portata" del boss non allunga il colpo: lo fa andare a vuoto
- Dove: script/nemico.gd:516-519 (`_dati["portata"] × 1,3`), 2290-2296 e 2329-2333 (il boss si ferma a
  `portata - 6` e colpisce), 2524-2527 e 402-412 (la zona del colpo dipende solo dalla sua forma, non da `portata`);
  script/boss.gd:9-15
- Cosa: `portata` è la distanza a cui il nemico decide di colpire. La zona del colpo di Penitenza e Custode (48 px,
  centro a 28,8) arriva a 52,8 px; chi gioca è largo 12, quindi il colpo prende fino a circa 58,8 px. Senza
  contromisura il boss si ferma a 46-50 px (bene). Con "lunga portata" la Penitenza si ferma a circa 61,6 px
  (52 × 1,3 − 6) e il Custode a circa 66,8 (56 × 1,3 − 6): il colpo base parte fuori misura.
- Scenario / prova: chi gioca rotola, scatta indietro o salta spesso (le abitudini più comuni): il boss "si prepara",
  il messaggio dice "colpisce più lontano", ma contro chi sta fermo il suo colpo base manca; restano stoccata e
  mazzata. Il boss preparato è più facile di quello non preparato. Nessuna prova copre questo ramo
  (test/prova.gd:8683-8718 prova solo "para_tiri").
- Gravità: media
- Certezza: probabile (misure calcolate dal codice; non provato in gioco, e la frenata morbida del passo può portarlo
  qualche pixel più avanti)
- Proposta: con "lunga_portata" allungare anche la forma del colpo dello stesso fattore (il fattore va deciso in
  `_prepara_boss` e usato quando `_ready` crea `rett_c`, che oggi viene dopo).

### C-12  I balzi del Ghoul dopo un'artigliata si contano come "artigliata"
- Dove: script/nemico.gd:2924-2942 (`_inizia_balzo` non tocca `mossa`), 4375-4376 (artigliata: `mossa = "artigliata"`),
  2667-2668; `_cambia` (3619-3666) non rimette `mossa`
- Cosa: finita l'artigliata `mossa` resta "artigliata"; ogni balzo dopo (stato ATTACCO) finisce in
  `_verifica_attacco`, che scrive l'esito del balzo in `mossa:artigliata`.
- Scenario / prova: un Ghoul dalla seconda ondata fa un'artigliata e poi dieci balzi: `mossa:artigliata` ha 11 prove
  con gli esiti dei balzi; quaderno e bestiario riportano numeri di un'altra mossa.
- Gravità: minore
- Certezza: certa
- Proposta: in `_inizia_balzo`, `if mossa != "frenesia": mossa = "colpo"`.

### C-13  La parata dei nemici: nel quaderno sempre fallita, nei conti può risultare più riuscita del vero
- Dove: script/nemico.gd:3790-3791 (scrive "non riuscita" con `esito_tattica`, quindi anche nel quaderno), 2698-2703
  (`_correggi_esito` corregge solo `Memoria.tattiche`), 3878 e 3881-3885 (`_parato` chiamato anche senza la scrittura
  di prima)
- Cosa: la correzione "in realtà ha parato" tocca i conti ma non la regola del quaderno: lì la parata ha sempre 0
  riuscite. E quando una nemesi para per `arma_nemica` (nessun "non riuscita" scritto prima), o para due colpi nella
  stessa finestra, `_correggi_esito` trasforma in riuscita un fallimento vecchio.
- Scenario / prova: Sepolto che para 10 volte su 10: `tattiche` dice 10/10, il quaderno 0/10; `regole_lette` e
  `regole_valide` del rapporto contano la regola sbagliata.
- Gravità: minore
- Certezza: certa
- Proposta: scrivere l'esito della parata una volta sola, alla fine della finestra (riuscita = ha parato almeno un
  colpo), e togliere `_correggi_esito`.

### C-14  Tattica vuota: il bestiario può scrivere «» per tentacoli e teste dell'idra
- Dove: script/nemico.gd:5044-5047 (`_radicato` attacca senza aver scelto una tattica), 2665-2666
  (`esito_tattica(tipo, "", ...)`); script/memoria.gd:322-343; script/menu.gd:315
- Cosa: i pezzi radicati non chiamano `_scegli_tattica` prima del primo colpo: l'esito si scrive con chiave vuota
  (`tattiche[tipo][""]`, regola "solito|").
- Scenario / prova: battuti alcuni tentacoli, se la regola "solito|" è la migliore il bestiario mostra
  «Ha capito che di solito gli conviene «» (riuscito N volte su M)».
- Gravità: minore
- Certezza: probabile (la chiave vuota è certa; che vinca dipende dai numeri)
- Proposta: `_verifica_attacco` non scrive la tattica se è vuota.

### C-15  Gli evocati scrivono in memoria come gli altri (vendetta, maestria, missione)
- Dove: script/nemico.gd:4035-4038 (`veterano_morto` solo se non evocato, `nemico_sconfitto` sempre);
  script/memoria.gd:386-446
- Cosa: rinforzi di una nemesi, fedeli del boss, nemici "strani" del Dormiente e nemici delle arene (dichiarati
  "niente esperienza, bottino né memoria": nemico.gd:109, bot.gd:5733) contano in `battuti_per_tipo` e possono dare la
  vendetta al 30% (una nemesi nuova che ne butta fuori una vecchia, vedi C-06).
- Scenario / prova: i due Sepolti chiamati dalla Penitenza, battuti, valgono per la missione della Velata (npc.gd:250)
  e per la maestria; uno su tre fa nascere una nemesi.
- Gravità: minore
- Certezza: certa sul comportamento; da decidere con Vincenzo se è voluto
- Proposta: gli evocati contano per `battuti_per_tipo` ma non fanno nascere vendette.

### C-16  Il caso della memoria riparte uguale a ogni avvio
- Dove: script/memoria.gd:155 (`_caso.seed = 7331` in `_ready`)
- Cosa: vendetta (30%), nomi e capacità nuove usano una sequenza che ricomincia identica ogni volta che si apre il gioco.
- Scenario / prova: a ogni avvio il primo nemico normale battuto dà sempre lo stesso esito (vendetta sì o no) e la
  prima nemesi nata prende sempre lo stesso nome (se libero): con sessioni corte sul telefono le nemesi si ripetono.
- Gravità: minore
- Certezza: certa
- Proposta: seme dal tempo fuori dalle prove (con `--prova` resta 7331).

### C-17  La Velata vende informazioni scritte con le sigle interne, e la prova usa un dato finto
- Dove: script/npc.gd:157-166 (`informazioni_nemesi`), 148-154 (`voci`); test/prova.gd:8890-8899
- Cosa: il testo usa `rec["lezione"]` e `rec["capacita"]` così come sono: "aspetta", "schiva_tiri", "pelle_dura".
  La prova mette come lezione "aspetta che tu finisca di rotolare", un valore che nel gioco non esiste, e passa.
  `voci()` scrive "Ti ha già battuto 0 volte" per una nemesi nata da vendetta e "1 volte" al singolare.
- Scenario / prova: chi gioca paga la Velata e legge «Ossa di Fossa il Trionfante ha imparato schiva_tiri. Sa fare:
  pelle_dura, combo.»
- Gravità: minore
- Certezza: certa
- Proposta: usare `Memoria.dettagli_nemesi(r)` (le frasi ci sono già); nella prova una lezione vera ("aspetta").

### C-18  "Sogni completati" contato due volte nello stesso sogno
- Dove: script/stanza.gd:581 e script/principale.gd:575
- Cosa: la stanza di prova chiama `Memoria.sogno_completato()` a ondate finite; poi, passati gli altri due livelli del
  percorso (dati/percorso.json), `passa_livello` lo richiama.
- Scenario / prova: una partita intera (cripta, gallerie, cuore) = +2. Il numero va solo nel rapporto
  (`descrizione`), non cambia il gioco.
- Gravità: minore
- Certezza: certa
- Proposta: contare in un posto solo (fine del percorso).

### C-19  Nessuna prova rilegge la memoria dal file
- Dove: test/prova.gd:7536-7539 ("tutto torna dopo un salvataggio": usa `stato()` e `ripristina_stato()`, tutto in
  RAM); script/memoria.gd:154-173
- Cosa: la strada vera (scrittura in `_salva`, rilettura in `_ready`) non è provata da nessuna parte: una chiave
  dimenticata in uno dei due elenchi non farebbe fallire niente. Oggi i 15 campi ci sono tutti in tutti e quattro gli
  elenchi (controllato a mano).
- Scenario / prova: si aggiunge un campo nuovo alla memoria e lo si mette in `stato` e `_salva` ma non in `_ready`: le
  prove passano, sul telefono il campo si azzera a ogni avvio.
- Gravità: minore
- Certezza: certa (cercati in prova.gd tutti i `leggi_cfg` e ogni lettura di memoria.cfg: nessuna)
- Proposta: una prova che salva su un file di prova, rilegge con la stessa funzione di `_ready` e confronta con
  `stato()` (serve il percorso variabile di C-01 e il P-01).

---

## Da pulire

### P-01  L'elenco dei 15 campi della memoria è scritto quattro volte
- Dove: script/memoria.gd:159-173 (`_ready`), 654-659 (`stato`), 662-677 (`ripristina_stato`), 750-765 (`_salva`)
- Cosa: quattro elenchi a mano da tenere uguali; un campo nuovo va aggiunto in quattro posti.
- Scenario / prova: letti e confrontati: oggi coincidono (15 campi ciascuno).
- Proposta: un solo elenco `CAMPI` (nome nel file, valore di partenza) e quattro cicli; `_ready` e
  `ripristina_stato` diventano la stessa funzione.

### P-02  Segnale `cambiata` della memoria mai ascoltato
- Dove: script/memoria.gd:16 e 767
- Cosa: emesso a ogni `_salva()`, nessuno lo collega.
- Scenario / prova: cercato `Memoria.cambiata`, `connect("cambiata"` e `"cambiata"` in script/, test/, strumenti/: tutti
  i `cambiata.connect` sono di Impostazioni (uno della Marea nella prova).
- Proposta: toglierlo, oppure usarlo per rifare il bestiario del menu.

### P-03  `Nemico.MID_BOSS` mai usata
- Dove: script/nemico.gd:71
- Cosa: costante rimasta dalla riga 32; il nome del boss viene da `Boss.nome()`.
- Scenario / prova: cercata in script/, test/, strumenti/: una sola riga, la definizione.
- Proposta: toglierla.

### P-04  Filtro sempre vero e doppione nella Velata
- Dove: script/npc.gd:150 e 159
- Cosa: `Memoria.nemesi.filter(sconfitte < 3)` scritto due volte, col 3 a mano: una nemesi con tre sconfitte viene
  tolta subito dall'elenco (memoria.gd:401-403), quindi il filtro non toglie mai niente.
- Scenario / prova: letti `nemico_sconfitto` e i due chiamanti.
- Proposta: usare `Memoria.nemesi` direttamente (o `Memoria.SCONFITTE_PER_RIPOSARE` in un posto solo).

### P-05  Valori scritti nella memoria e mai letti dal gioco
- Dove: script/memoria.gd:605 (`veterani[posto]["ondate"]`); 297-304 (`storia` e `incontri` dei quaderni); 363-365
  (quaderni "protagonista" e `nemesi:<id>`); script/sogno.gd:47 (quaderno "sogno"); script/stanza.gd:2370 (quaderno
  "dormiente")
- Cosa: si scrivono a ogni uccisione, morte o agitazione e occupano il file, ma nessuna parte del gioco li rilegge
  (solo le prove e il conteggio `quaderni` del rapporto). Dei quaderni il gioco legge solo `regole`.
- Scenario / prova: cercati `"ondate"]`, `["storia"]`, `"incontri"`, `quaderno("sogno")`, `quaderno("dormiente")` in
  script/: solo scritture.
- Proposta: non toglierli (sono pensati per boss, Sogno e Dormiente): segnarli nel commento come "non ancora letti" e
  dare un tetto ai quaderni `nemesi:<id>` (toglierli quando la nemesi va in cronaca, copiandone la storia nel record).

### P-06  `racconta` sovrascrive la chiave "sogno" data da chi chiama
- Dove: script/memoria.gd:300; chiamanti script/sogno.gd:47 e script/stanza.gd:2370
- Cosa: i due chiamanti passano `"sogno": numero` (il numero del sogno di `Sogno`), `racconta` lo sostituisce con
  `Memoria.sogni`: il valore passato è inutile e i due numeri possono non coincidere.
- Scenario / prova: letti i tre punti.
- Proposta: `racconta` mette il suo numero solo se la chiave manca, oppure i chiamanti non la passano.

### P-07  Le mosse dei pezzi radicati ricalcolate a ogni colpo
- Dove: script/nemico.gd:5045
- Cosa: `MosseNemici.attive(tipo, 0, 1, [], _caso)` a ogni attacco di tentacoli e teste; lo stesso elenco è già in
  `mosse` da `_ready` (riga 283: tetto 0 e mosse tutte di base, quindi il risultato è uguale).
- Scenario / prova: letti `_ready`, `attive` e la scheda (tentacolo e testa_idra: solo mosse `base`).
- Proposta: usare `mosse`.

### P-08  `_correggi_esito` scrive dentro i dati di Memoria da nemico.gd
- Dove: script/nemico.gd:2698-2703
- Cosa: unico punto fuori da memoria.gd che cambia `Memoria.tattiche` a mano (salta `scrivi_regola`, vedi C-13).
- Scenario / prova: cercato `Memoria.tattiche` in script/: le altre sono letture.
- Proposta: sparisce con la correzione di C-13; altrimenti una funzione in Memoria.

### P-09  Commenti fuori posto o che non tornano
- Dove: script/memoria.gd:2 ("Tre memorie", poi l'elenco ne ha cinque e il file ne tiene altre: quaderni, cronaca,
  maestria); script/memoria.gd:557 (dice "esce la nemesi più debole", vedi C-06); script/nemico.gd:71 (in coda a
  `MID_BOSS` il commento di `SENZA_NEMESI`); script/nemico.gd:122 (in coda a `_onda_data` il commento di
  `_schivata_in_corso`); script/stanza.gd:600 (in coda a `scalabili_extra` il commento di `POSTO_VELATA`)
- Cosa: commenti rimasti attaccati alla riga sbagliata dopo uno spostamento.
- Proposta: rimetterli sulla loro riga; aggiornare la testata di memoria.gd.

### P-10  memoria.gd: taglio naturale fra testi e logica
- Dove: script/memoria.gd:28-45, 74-80, 86-116, 146-148, 451-456, 484-486
- Cosa: frasi e spiegazioni per chi gioca (FRASI, SPIEGA_*, TITOLI_*, NOMI_A/B, NOMI_ABITUDINI, IMPARATO_BREVE,
  SPIEGA_EVITA: circa 100 righe) stanno in mezzo alla logica; due costanti sono dichiarate fra le funzioni, dopo l'uso.
- Proposta: portarle in `dati/testi.json` (dove stanno già gli altri testi e le traduzioni) o in un file
  `memoria_testi.gd`; in memoria.gd resta la logica.

---

## Dubbi (non messi fra i difetti)

- La stessa nemesi ricompare a ogni ondata (stanza.gd:639-644, `Memoria.nemesi_per` a ogni `_nuova_ondata`): battuta
  nelle ondate 2, 3 e 4 riposa per sempre nello stesso sogno in cui è nata. Coerente con "i caduti si rialzano", ma
  insieme a C-06 fa sì che una nemesi duri pochi minuti. Scelta di Vincenzo.
- `MosseNemici.attive` (mosse_nemici.gd:70) sceglie le mosse oltre il tetto coi conti di sempre e non col quaderno della
  situazione (`riuscita` senza `chi`), mentre `preferita` usa il quaderno. Può essere voluto.
- "attacchi" pesa 0,3 ma si contano a centinaia: è quasi sempre l'abitudine principale, quindi la lezione è quasi
  sempre "arretra" e la contromisura dei boss quasi sempre "guardia". Da guardare coi numeri di un rapporto vero.
- Cronologia del bot (`bot_cervello.cfg`, bot.gd:4978-4984): un riassunto per giro, mai tagliata; nel rapporto vanno
  solo gli ultimi 10. Cresce piano (meno di 1 KB a giro): non urgente.
- `giustizia` (nemico.gd:1384-1392) non passa da `subisci`: `_ultimo_colpo` e `_causa_ambiente` restano quelli del colpo
  prima. Una nemesi stordita da una trappola e poi giustiziata può tornare con "evita" quella trappola. Caso raro.
