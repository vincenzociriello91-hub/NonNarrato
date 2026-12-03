# Revisione 08: il bot di prova (script/bot.gd, script/navigatore.gd)

STATO DEL FILE: completo (20 voci C, 7 voci P, più dubbi).

## File letti

- Per intero: `script/navigatore.gd` (260 righe); `script/bot.gd` (5948 righe).
- Solo in parte (per verificare chiamanti e chiamati): `script/principale.gd` (avvio e stop del bot, `chiudi_velo`,
  `dopo_il_bot`, `ricomincia_con_velo`, `_su_morte`, `_pausa_da_utente`), `script/partita.gd` (`salva`),
  `script/crescita.gd` (`stato`), `script/equipaggiamento.gd` (`stato`), `script/giocatore.gd` (àncora, fiasca,
  invincibilità), `script/stanza.gd` (`sveglia_mimic`), `script/dispositivo.gd` (`bot_invincibile`).
- Non letti: `test/prova.gd` (solo ricerche per nome), tutto il resto.

## Da correggere

### C-01  Fermando il bot durante un velo nero (o mentre muore) non si torna al titolo
- Dove: script/bot.gd:3821-3825 (`_lascia_la_stanza_a_chi_gioca`), script/principale.gd:293-296 (`dopo_il_bot` esce subito
  se `_in_transizione`), script/principale.gd:704-723 (`ricomincia_con_velo`), 1081-1084 (`_su_morte`)
- Cosa: `dopo_il_bot()` non fa niente se c'è già una transizione in corso. Il bot la chiama una volta sola, senza
  controllare l'esito: niente stanza pulita, niente titolo. `Partita.attiva` resta falso, `Principale.sogno` resta
  quello gonfiato dalle morti del bot e, se era la prova "livello", `Principale.livello_attivo` resta il livello di prova.
- Scenario / prova: sul telefono chi gioca preme pausa mentre lo schermo è nero con "Prossima prova: …" (succede 13 e
  più volte per giro, circa 1,4 s l'una: è proprio il momento in cui viene da fermarlo), oppure mentre il bot sta morendo
  (velo di 0,6 s). `ferma()` → `_concludi` → `_lascia_la_stanza_a_chi_gioca()` → `dopo_il_bot()` ritorna alla prima riga.
  Chi gioca si ritrova dentro la stanza del bot, senza titolo, in una partita che non si salva (attiva = falso).
- Gravità: media
- Certezza: certa (letti `_concludi`, `dopo_il_bot`, `ricomincia_con_velo`, `_su_morte`)
- Proposta: in `dopo_il_bot()` aspettare la fine della transizione invece di uscire (`while _in_transizione: await
  get_tree().process_frame`), e azzerare lì `livello_attivo`/livello e mondo attuali.

### C-02  Nodi usati dopo un `await` senza controllare che esistano ancora (stanza ricominciata per una morte)
- Dove (tutti in script/bot.gd): 973-978 (`_aspetta_trappola`: `t.call("attraversabile", …)` per 8 s senza guardare se il
  bot è morto o se `t` esiste; in quell'attesa non si schivano nemmeno i tiri); 2596-2602 (`_oggetti`: `cassa.position`
  dopo `_vai_a` e dopo 90 fotogrammi, senza `_sparita`); 3279-3287 (`_rompi_struttura`: `s.integra` a ogni giro, il giro
  col tiro in alto dura 43 fotogrammi e `s.integra` viene letto prima del controllo di morte); 3126/3143/3158
  (`muro.integra`, `assi.integra`, `ripiano.integra` dopo `_interrotta`: qui è protetto, va bene);
  3051-3059 e 3082 (`_ambiente`: protetto da `_sparita`, va bene).
- Cosa: dopo una morte `Principale._su_morte` rifà la stanza 0,6 s dopo (36 fotogrammi): ogni nodo della stanza vecchia è
  liberato. Nei tre punti scoperti il bot lo usa lo stesso: errore "previously freed", la funzione si interrompe e tutta la
  catena di `await` del bot non riprende più (bot fermo per sempre con `Dispositivo.bot_attivo` acceso, finché chi gioca
  non preme pausa; sul computer la prova resta appesa). È lo stesso errore già visto nella 0.1.89 e nel sotterraneo.
- Scenario / prova: (a) il bot aspetta davanti agli spuntoni della galleria, la balestra murata o il mago lo colpiscono
  (in quell'attesa non schiva), muore, la stanza riparte: `t` è liberato, il giro dopo lo chiama. (b) prova "oggetti":
  andando verso la cassa il bot muore contro lo scheletro veterano, rinasce, `_vai_a` finisce nella stanza nuova e
  `cassa.position.x` legge la cassa vecchia. (c) prova "sotterraneo", ripiano di legno: il bot tira in alto, un nemico lo
  uccide durante i 43 fotogrammi del giro.
- Gravità: grave (il bot si blocca e non scrive il rapporto)
- Certezza: probabile (codice letto; il comportamento esatto dell'errore nella versione esportata non l'ho potuto provare)
- Proposta: `is_instance_valid(t)` e controllo di morte nel ciclo di `_aspetta_trappola` (e `_veglia(1)` al posto di
  `_fotogrammi(1)`, così si schiva); `_sparita(cassa)` dopo ogni attesa in `_oggetti` (come già fa `_ambiente`);
  in `_rompi_struttura` `if not is_instance_valid(s) or …` in testa al ciclo.

### C-03  Il tasto «Àncora» resta premuto: `_rilascia_tutto` non lo conosce
- Dove: script/bot.gd:15 (`AZIONI` senza "ancora"), 294-299 (`_rilascia_tutto`), 462-466 (`_cammina_verso` lo preme),
  2511 (unico rilascio sicuro, a fine prova "livello")
- Cosa: `_cammina_verso` preme "ancora" contro una corrente e lo lascia solo in un giro successivo dello stesso ciclo.
  Tutte le uscite (arrivato, minaccia, morte, `massimo` finito) chiamano `_rilascia_tutto`, che lascia solo le azioni di
  `AZIONI`: "ancora" resta giù. Lo stesso se il bot viene fermato (`ferma` → `_rilascia_tutto`).
- Scenario / prova: prova "livello" con una stanza con corrente: il bot cammina controcorrente con l'àncora, arriva un
  nemico (`_minaccia`), esce da `_cammina_verso` e combatte dentro la corrente con l'àncora tenuta (stamina che cala e non
  torna, `Giocatore` riga 2336). Se in quel momento chi gioca ferma il bot, l'azione resta premuta anche per lui: alla
  prossima corrente è ancorato senza toccare niente, finché non preme e lascia il tasto una volta.
- Gravità: media
- Certezza: certa
- Proposta: aggiungere "ancora" (e per sicurezza "fiasca", "fantasma") ad `AZIONI`.

### C-04  Fermato durante la partita o una prova tecnica, gli ultimi controlli non finiscono nel rapporto
- Dove: script/bot.gd:241-249 (`ferma`), 302-316 (`_verifica`), 5853-5858 (`_concludi`), 3883 e 3943 (`_in_partita`
  torna falso solo dopo il ciclo della partita, che da fermati non riprende mai: tutti i `_fotogrammi` restano su `_mai`)
- Cosa: `ferma()` non azzera `_in_partita` né `_in_tentativo`. Quindi "bot fermato da chi gioca", "rapporto salvato e
  leggibile" e soprattutto "nessun errore del motore" vanno in `_esiti_partita` (partita) o in `_tentativo` (prova
  tecnica, mai registrato): non entrano in `controlli` e non contano fra i falliti.
- Scenario / prova: chi gioca ferma il bot a metà partita dopo che il motore ha dato errori Vulkan: il rapporto
  `bot_fermato` dice `falliti: 0` e nell'elenco dei controlli manca "nessun errore del motore".
- Gravità: media
- Certezza: certa (letti `_verifica` e `_prova_tecnica`, 5066-5068: `_in_tentativo` torna falso solo quando la prova finisce)
- Proposta: in `ferma()` mettere `_in_partita = false` e `_in_tentativo = false` prima di `_verifica`.

### C-05  Da fermato il bot continua a osservare la stanza a ogni fotogramma
- Dove: script/bot.gd:2289-2319 (`_process`), 3943
- Cosa: conseguenza di C-04: `_in_partita` resta vero dopo lo stop, e `_process` (il nodo Bot resta vivo fino al prossimo
  avvio) continua a chiamare `_osserva_ferite` a ogni fotogramma, `_controlla_sovrapposti` e `_osserva_copertura` ogni 15,
  e a leggere `_g()` e `_nav` mentre chi gioca è al titolo o gioca.
- Scenario / prova: bot fermato durante la partita, poi chi gioca fa «Continua»: per tutta la sessione il bot fermo gira
  ancora i suoi controlli (costo inutile; `_g()` su una stanza del rifugio o di un livello con `_nav` della stanza di prova).
- Gravità: minore
- Certezza: certa
- Proposta: la stessa di C-04; in più `set_process(false)` alla fine di `_concludi`.

### C-06  I tempi dei controlli "sul posto" e "sovrapposti" dipendono dagli FPS
- Dove: script/bot.gd:2313-2314 (ogni 15 fotogrammi dello schermo), 2228-2232, 2280 (ogni controllo vale 0,25 s fissi),
  3963-3966 (soglie 3 s e 1,5 s)
- Cosa: `_controlla_sovrapposti` gira ogni 15 fotogrammi di disegno e somma 0,25 s ogni volta: è giusto solo a 60 FPS.
- Scenario / prova: telefono in "ultra" a 120 Hz (`Dispositivo.fps_consigliati`): 15 fotogrammi = 0,125 s, quindi un
  nemico che cammina sul posto per 0,75 s veri fa fallire "nessun nemico cammina sul posto" (soglia 1,5 s), e "un secondo
  fa" (4 campioni) diventa mezzo secondo. Con batteria bassa (30 FPS, visto nei rapporti del Pixel) è il contrario: la
  soglia vera diventa 3 s e 6 s e i difetti passano.
- Gravità: media (misura sbagliata nei rapporti dei telefoni)
- Certezza: certa
- Proposta: contare col tempo vero (sommare `delta` e fare il controllo ogni 0,25 s accumulati) oppure spostarlo in
  `_physics_process` (60 al secondo fissi).

### C-07  In modalità spettatore (velocità doppia) gli FPS del rapporto escono dimezzati
- Dove: script/bot.gd:2327-2339 (`_process`: `ms = delta * 1000`, `_fase["tempo"] += delta`), 2196 (`fps_medio`), 203
  (`spettatore`), `Effetti.velocita_base()` = 2 col bot spettatore
- Cosa: `delta` di `_process` è già moltiplicato per `Engine.time_scale`. Con «Guarda il bot (veloce)» ogni fotogramma a
  60 FPS veri misura 33,3 ms: FPS medi 30, e basta scendere a 59 FPS perché ogni fotogramma sia contato "sotto 30".
- Scenario / prova: chi gioca usa «Guarda il bot (veloce)» sul Pixel: il rapporto dice 30 FPS medi e migliaia di
  fotogrammi lenti, e chi legge i rapporti cerca un calo che non c'è.
- Gravità: media
- Certezza: certa (letti `Effetti.velocita_base` e `applica_velocita`, script/effetti.gd:237-247: col bot spettatore `Engine.time_scale` = 2)
- Proposta: dividere `delta` per `Engine.time_scale` nelle misure, o usare `Time.get_ticks_usec()`.

### C-08  "Fermo da 20 secondi" annotato due volte o mai secondo gli FPS
- Dove: script/bot.gd:2303-2307 (`if int(_t_fermo * 60.0) == 20 * 60`)
- Cosa: il confronto è vero solo nel fotogramma in cui il conto vale esattamente 1200.
- Scenario / prova: a 120 FPS è vero per due fotogrammi (due voci uguali in `fermate_lunghe`); a 30 FPS o a velocità
  doppia il conto sale di 2 per volta e, se è dispari, salta 1200: la fermata non viene annotata.
- Gravità: minore
- Certezza: certa
- Proposta: una bandierina "già annotata" azzerata quando `_t_fermo` torna a 0, e confronto `>= 20.0`.

### C-09  Fermato durante la "misura degli effetti", il bot continua a lavorare e alla fine scambia il salvataggio di chi gioca
- Dove: script/bot.gd:5688-5725 (`_misura_effetti`), 5731-5768 (`_misura_molti_nemici`), 5794-5811 (`_prova_limite_utente`),
  3834-3845 e 4033-4044 (`_partita` → `_entra_dal_titolo`), 258-278 (solo `_fotogrammi*` e `_attendi_in_pausa` guardano `_fermato`)
- Cosa: lo stop del bot funziona perché ogni attesa passa da `_fotogrammi`, che da fermati resta su `_mai`. Queste tre
  funzioni invece aspettano direttamente `chiudi_velo`, `ricomincia_con_velo`, `create_timer(...).timeout` e
  `process_frame`, senza guardare `_fermato`: dopo `ferma()` (che ha già rimesso impostazioni, aspetto e salvataggio di chi
  gioca) vanno avanti fino alla prima `_fotogrammi` che incontrano.
- Scenario / prova: chi gioca sceglie «Bot: solo partita» (la misura è la prima cosa: circa 80 secondi) e lo ferma con la
  pausa dopo 10 secondi. Il bot scrive "fermato" e mostra il titolo, ma la sua funzione continua per un altro minuto:
  cambia a turno `grafica/sfondo_3d`, `hdr`, `bagliore`, `nebbia`, `particelle`, `figure` nelle impostazioni ormai di chi
  gioca (la chiave del caso in corso resta al valore del bot, non al suo), rifà la stanza col velo "Misura: …" più volte,
  fa nascere 14 nemici nella stanza, e arrivata a `_entra_dal_titolo` mette `Partita.percorso = user://bot_partita.cfg`,
  carica il sogno del bot e rimostra il titolo; solo lì si ferma. Da quel momento «Continua» apre il sogno del bot e ogni
  salvataggio di chi gioca finisce nel file del bot: alla prossima apertura del gioco i suoi progressi di quella sessione
  non ci sono. Variante minore: fermato nei 3,5 s di `_prova_limite_utente` (solo con limite FPS > 60), il bot preme
  "destra" e resta così: il personaggio di chi gioca cammina da solo finché non tocca la leva.
- Gravità: grave (dati di chi gioca)
- Certezza: certa (letti `ferma`, `_concludi`, `_rimetti_salvataggio`, le tre funzioni, `_entra_dal_titolo`,
  `_fotogrammi_in_pausa`; una funzione in attesa in GDScript non si può annullare e il nodo Bot vive fino al prossimo avvio)
- Proposta: un solo aiutante `_aspetta(cosa)` = `await cosa` e poi `if _fermato: await _mai`, usato per tutte le attese
  che non sono `_fotogrammi` (anche `ricomincia_con_velo` e `chiudi_velo`); nei due cicli di misura `if _fermato: await _mai`
  dopo `process_frame`.

### C-10  Avviato dal rifugio o da un livello, il bot fa le prove lì dentro con la mappa della stanza di prova
- Dove: script/principale.gd:369-395 (`avvia_bot` non tocca `livello_attivo`, `in_rifugio`, `mondo_attuale`),
  script/bot.gd:227 (`Navigatore.new(Stanza.superfici(), …)` = stanza di prova), 2384 (`ricomincia_stanza` rifà la stanza
  con il `livello_attivo` di adesso), script/menu.gd:172-181 (i tasti del bot sono nel menu di pausa, ovunque)
- Cosa: il commento dice "si parte sempre dalla stessa stanza", ma `_esegui` rifà la stanza in cui si trova chi gioca. Nel
  rifugio (dove chi gioca si risveglia dopo ogni morte), in un mondo, in una spedizione o nell'area segreta il bot parte
  lì, col navigatore e le coordinate della stanza di prova.
- Scenario / prova: chi gioca muore, si risveglia nel rifugio, apre la pausa e preme «Fai giocare il bot». Il controllo
  "avvio: giocatore a terra" fallisce; poi, secondo l'ordine a caso delle prove: `_oggetti` chiama `_cassa_vicina` che dà
  null e `cassa.position` è un errore; `_sotterraneo` e `_bottino` chiedono `_m("muro_ripiano")`/`_m("forziere_cripta")`
  che nel rifugio non esistono (errore di indice). La funzione del bot si interrompe e il bot resta fermo per sempre con
  `bot_attivo` acceso (o, se le prime prove sono "livello" o "rifugio", si salva da solo perché quelle rimettono la stanza
  di prova). Con «Bot: solo partita» va meglio («Nuovo sogno» rifà il primo livello), ma `in_rifugio` resta vero per tutta
  la partita del bot (l'altare non chiede più "Torna al rifugio", il salvataggio del bot dice "rifugio"). Sul computer la
  prova parte sempre dalla stanza di prova: non lo può vedere.
- Gravità: grave
- Certezza: certa per la causa (letti `avvia_bot`, `avvia`, `_esegui`, `_nuova_stanza`, `_entra`); l'effetto esatto dipende dall'ordine delle prove
- Proposta: in `Bot._esegui`, prima di `ricomincia_stanza()`: `_principale._al_primo_livello()`, `in_rifugio = false`,
  `in_area_segreta = false` (meglio una funzione sola in Principale, usata anche da `dopo_il_bot`).

### C-11  L'esperienza del navigatore imparata nei livelli e nel rifugio viene cancellata dal navigatore della stanza di prova
- Dove: script/navigatore.gd:251-260 (`_carica`, `_salva`: ogni navigatore legge il file alla nascita e riscrive tutto il
  suo dizionario), script/bot.gd:2445-2462 e 2482-2529 (`_rifugio` e `_livello` creano un navigatore nuovo e poi rimettono
  quello di prima)
- Cosa: due navigatori vivi usano lo stesso file `bot_esperienza.cfg`, ognuno con la sua copia in memoria. Quello della
  stanza di prova (nato all'avvio) non conosce i passaggi imparati dopo dall'altro: al primo `esito` riscrive il file con
  la sua copia e li cancella.
- Scenario / prova: giro intero: prova "livello" (il bot impara i punti di stacco delle stanze `<stanza>/s<n>`, salvati),
  poi la partita nella stanza di prova: al primo salto il navigatore vecchio salva e l'esperienza del livello sparisce. Al
  giro dopo il bot rifà nel livello gli stessi errori (contro la regola "la memoria del bot non si perde").
- Gravità: media
- Certezza: certa
- Proposta: un solo dizionario `esperienza` condiviso (variabile `static`) caricato una volta; oppure in `_salva` rileggere
  il file e unire le proprie chiavi prima di scrivere.

### C-12  Un passaggio mai tentato viene segnato come fallito e sposta il punto di stacco
- Dove: script/bot.gd:597-599 (`_esegui_arco`: se `_cammina_verso` verso lo stacco torna falso, `return false`), 479-481
  (`_cammina_verso` torna falso appena compare una minaccia), 587-593 (`_vai_a` chiama `_nav.esito(arco, false, …)` e conta
  il passaggio), script/navigatore.gd:199-237
- Cosa: se il bot non arriva nemmeno al punto di stacco (un nemico arriva, una trappola non si apre, muore per strada)
  l'arco viene registrato come provato e fallito; "disturbato" vale solo se nel frattempo è stato colpito. Lo scarto di
  adesso prende un fallimento e il navigatore passa a uno scarto mai provato (0,5 contro 0,33).
- Scenario / prova: partita libera, il bot va verso il salto pavimento>p4; a 40 px dallo stacco uno scheletro entra nel
  raggio di `_minaccia`: `_cammina_verso` torna falso, il salto (mai fatto) è "fallito" e lo stacco che funzionava viene
  cambiato. È di nuovo il punto di stacco che oscilla dei rapporti 0.1.41, per un'altra strada. Conta anche in
  `_passaggi` (controlli del sotterraneo e punti di "muoversi").
- Gravità: media
- Certezza: certa
- Proposta: `_esegui_arco` distingue "non tentato" (per esempio torna -1) e `_vai_a` in quel caso non chiama `esito` e
  non conta il passaggio.

### C-13  Il costo dei passaggi cresce con i fallimenti di sempre, non con la loro frequenza
- Dove: script/navigatore.gd:176-185 (`costo`: `c + 1.5 * (prove - riuscite)`), 206 (`prove` sale anche per i tentativi disturbati)
- Cosa: la memoria non si azzera mai, quindi i fallimenti si sommano per mesi. Un passaggio usato 400 volte con 20 errori
  (95% riuscito) costa 30 in più; uno provato 3 volte e sempre fallito costa 4,5. I colpi presi a metà salto ("disturbato")
  non toccano lo scarto ma entrano lo stesso in `prove - riuscite`.
- Scenario / prova: dopo molti giri il Dijkstra evita proprio le strade più collaudate e sceglie giri lunghi su passaggi
  poco provati o sempre falliti: più il bot gioca, peggio sceglie la strada (il contrario di "impara e cresce").
- Gravità: media
- Certezza: certa come logica (letto `costo`, `esito`, `percorso`); quanto pesa oggi dipende dal file di esperienza, che non ho visto
- Proposta: costo dalla frequenza, per esempio `c + 3.0 * (falliti + 1) / (prove + 2)`, senza contare i disturbati.

### C-14  Ogni prova tecnica eredita arma e mano sinistra dalla prova di prima (e l'ordine è a caso)
- Dove: script/bot.gd:2679 (`_tasti_a_schermo` mette l'arco e non lo toglie), 3781 (`_armi_a_distanza` finisce con la
  balestra in mano), 3598-3600 (`_colpi` rimette "quella di prima", qualunque fosse), 2406-2411 e 5039-5092 (fra le prove
  si rifà la stanza ma non l'aspetto), 1263-1267 (`_torna_alla_mischia` non fa niente se `_arma_mischia` è vuota)
- Cosa: `Equipaggiamento` è globale e la stanza nuova non lo tocca. Dopo "tasti a schermo" il bot ha in mano arco o
  balestra (deboli da vicino: un calcio) e `_arma_mischia` è vuota perché lì l'arma è stata messa direttamente: le prove
  dopo (movimento, casse e barili, sotterraneo, bottino col mimic, e ogni `_sicurezza`) si fanno a calci.
- Scenario / prova: sul telefono l'ordine cambia a ogni giro: quando "tasti_a_schermo" capita prima di "bottino" o
  "sotterraneo" il bot affronta mimic e nemici svegli con la balestra in mano, muore di più, le prove risultano
  "disturbate" e i veterani crescono su morti che non dicono niente. Sul computer il seme è fisso (4242): l'ordine è
  sempre quello e il caso cattivo o c'è sempre o non c'è mai.
- Gravità: media
- Certezza: certa per la causa; l'effetto dipende dall'ordine
- Proposta: all'inizio di ogni tentativo in `_prova_tecnica`: `Equipaggiamento.ripristina()` e `_arma_mischia = ""`
  (come fa `_esegui` all'avvio).

### C-15  "Disturbata" nasconde difetti veri: le prove che combattono per conto loro non possono fallire
- Dove: script/bot.gd:5061-5082 (`disturbata` = un colpo subito, una morte o un combattimento in tutta la prova), 1769
  (`_lotte += 1` a ogni `_combatti_contro`), 3342-3346 (`_bottino` affronta il mimic: sempre un combattimento), 3164 e
  3691 (`_sicurezza` chiamata dentro la prova), 3552/3567 (`_colpi`)
- Cosa: un controllo fallito diventa "disturbato" (non contato fra i falliti) se in qualunque momento della prova, anche
  dopo quel controllo, c'è stato un combattimento. In "bottino" il combattimento col mimic fa parte della prova: ogni suo
  controllo fallito è sempre "disturbato". Lo stesso, quasi sempre, per "colpi", "sotterraneo" e "armi a distanza".
- Scenario / prova: un difetto vero fa fallire "bottino: le pozioni saltate fuori si raccolgono": la prova si ripete 4
  volte, ogni volta c'è il mimic, e alla fine nel rapporto del telefono non c'è nessun fallito, solo una riga in
  `disturbate_dai_nemici`. Sul computer passa finché le disturbate sono al massimo 2.
- Gravità: media
- Certezza: certa
- Proposta: salvare in ogni controllo (`_verifica`) i contatori di quel momento (colpi subiti, morti, `_lotte`) e
  considerarlo disturbato solo se il disturbo è avvenuto prima; non contare in `_lotte` i combattimenti che la prova
  chiede da sé (mimic).

### C-16  Da invincibile ogni difesa e ogni mossa risulta "riuscita" e sporca per sempre ciò che il bot ha imparato
- Dove: script/bot.gd:1461-1470 (`_difenditi`: riuscita = vita non calata), 1659, 1698, 2074 (`_ricorda_mossa` con
  `_g().vita >= vita_mia`), 4645 (`_ricorda_arma`), 3904 (invincibile), script/giocatore.gd:2133 (da invincibile `subisci`
  esce subito: la vita non cala mai)
- Cosa: dopo 4 morti (o a un terzo del tempo) il bot è invincibile fino alla fine della partita. In `_combatti_contro` non
  schiva più, ma camminando sì (`_schiva_e_conta`), e continua a provare colpi caricati, spinte, mosse dell'arma: tutti
  registrati come riusciti perché la vita non scende. `_difese`, `_mosse` ed `_esito_armi` sono salvati e mai azzerati.
- Scenario / prova: partita di 25 minuti con il bot invincibile dal minuto 6: "salto" contro le sfere 60 su 60, "ambiente"
  contro lo scheletro sempre riuscito. Nei giri dopo `_scegli_difesa` e `_voglia` scelgono in base a numeri falsi, e i
  punti di "schivare" (livello del bot) salgono senza merito.
- Gravità: media
- Certezza: certa
- Proposta: con `Dispositivo.bot_invincibile` acceso non registrare gli esiti (difese, mosse, armi) oppure contare come
  colpo subito l'aumento di `colpi_al_bot_invincibile`.

### C-17  Fermato a metà partita, quello che il cervello ha imparato in quella partita si perde
- Dove: script/bot.gd:3948 (`_salva_cervello` solo dopo il ciclo della partita), 5825-5836 (`_concludi` salva solo la crescita)
- Cosa: `_esito_armi`, gli obiettivi riusciti e `_pericolosi` si scrivono su file solo se la partita finisce da sola.
- Scenario / prova: chi gioca guarda il bot per 20 minuti e lo ferma con la pausa (il modo normale di fermarlo, lo dice
  la scritta in alto): armi contro ogni nemico, obiettivi e chi l'ha ucciso di quei 20 minuti non vengono salvati.
- Gravità: minore
- Certezza: certa
- Proposta: in `_concludi`, se la partita era cominciata (`_in_partita`), chiamare `_salva_cervello()` (solo in quel caso:
  prima della partita il cervello non è caricato e salverebbe dizionari vuoti).

### C-18  Controlli che non possono fallire o che guardano un'altra cosa
- Dove e cosa (script/bot.gd):
  - 3962 "partita: impara quale arma usare contro chi" = `not _esito_armi.is_empty()`, ma `_esito_armi` viene dal file
    (5228): dopo il primo giro di sempre è vero comunque.
  - 3324 "bottino: in alto si vedono le pozioni in corso" = `hud.pozioni_visibili() > 0 or not effetti.is_empty()`: con
    l'effetto attivo e l'HUD vuoto passa lo stesso (è proprio il difetto che dovrebbe trovare).
  - 5723 "misura degli effetti: ogni caso ha i suoi FPS": `fps > 0` è sempre vero (almeno un fotogramma in 5 s).
  - 3983 "il rapporto dice cosa ha visto, usato e saltato": basta aver visto la zona di partenza.
  - 4004 "cambia le armi dal menu di pausa": `_cambi_dal_menu` sale anche se il cambio non è riuscito (4155 prima del controllo 4156).
  - 4755 obiettivo "prova_mossa": riuscito se `parate_tentate > 0` in tutta la sessione, non in quel tentativo.
  - 5333 "il forziere cura chi è ferito" usa la costante `Giocatore.VITA_MASSIMA` e non `vita_massima()` (con i patti o la
    crescita il massimo è diverso).
  - 2416 "i nemici non vanno mai in pausa" guarda solo `in_tregua`, che nel bot nessuno può più accendere; non vedrebbe
    un nemico fermato in altro modo (per esempio con la fisica spenta).
- Scenario / prova: l'icona delle pozioni sparisce dall'HUD per un difetto: il controllo del bottino resta verde.
- Gravità: minore
- Certezza: certa
- Proposta: contare la differenza nel giro (armi, parate), togliere l'`or` del bottino, contare i cambi riusciti.

### C-19  Il bot bara fuori dalle misure dichiarate (poco, ma succede nella partita "come chi gioca")
- Dove (script/bot.gd): 5639-5647 (`_enigma_bracieri`, usato solo nella partita: `Equipaggiamento.colora` e
  `Equipaggiamento.ripristina()` diretti); 1749 (`_fiasca_se_serve` chiama `g.bevi_fiasca()` invece di premere "fiasca");
  2680 (`_g().munizioni["dardi"] = …` nella prova dei tasti); 2467 (`parti_dal_rifugio(0)` diretto se il portale fallisce)
- Cosa: nella partita le armi "si cambiano dal menu di pausa", ma dopo il forziere d'oro `Equipaggiamento.ripristina()`
  rimette di colpo spada e mano vuota senza menu. La fiasca non passa mai dal tasto: il tasto "fiasca" (R, Back, tasto a
  schermo) non è provato da nessuno.
- Scenario / prova: il bot ha scelto la bipenne dal menu contro il boia, risolve i bracieri e si ritrova con la spada del
  viandante senza averla scelta (e `_cambi_dal_menu`, copertura delle armi e `_arma_mischia` non lo sanno).
- Gravità: minore
- Certezza: certa
- Proposta: fiasca con `_tocca("fiasca")`; nei bracieri rimettere solo il colore del mantello (o farlo dal menu).

### C-20  Altri difetti piccoli
- 3911-3920: `_rinasci` parte anche per una semplice transizione (`_in_transizione`) senza morte: aspetta fino a 10 s un
  sogno nuovo che non arriva e conta una "morte imprevista". Certa, minore. Proposta: contare solo se lo stato è MORTO.
- 3913-3919: chi ha ucciso il bot si legge dall'ultimo evento "morte" del rapporto; oltre i 3000 eventi
  (`Rapporto.MASSIMO_EVENTI`) i nuovi non entrano e si rilegge sempre la morte vecchia: `_pericolosi` cresce per il nemico
  sbagliato. Probabile (non so se un giro intero supera i 3000). Proposta: leggere `g.get("_colpito_da")` come fa `_osserva_ferite`.
- 4644: `scelta.get("tipo", "?")` non esiste mai: se il nemico è già liberato l'esito va sotto "?" in `_esito_armi` (salvato per sempre). Certa, minore.
- 5825-5873 e 241-249: `ferma()` durante l'attesa del velo di `_concludi("bot")` (ultimi 0,3 s) fa partire un secondo
  `_concludi`: `_cresci` due volte (esperienza e cronologia doppie), due rapporti. Certa, minore. Proposta: una bandierina `_concluso`.
- 2718-2725: `_menu_e_aspetto` esce con `return` lasciando il gioco in pausa e il menu aperto se la figura non c'è. Certa, quasi impossibile.
- 2663-2676: il dito finto sulla leva a schermo (indice 0) resta giù se il bot viene fermato in quei 35 fotogrammi; `_rilascia_tutto` non conosce i tocchi. Certa, minore.

## Da pulire

### P-01  Codice morto in bot.gd
- Dove e come verificato (nome cercato in `script/`, `test/`, `strumenti/`, `dati/`, `livelli/`, `.github/`, anche fra virgolette):
  - `_nemici_cripta()` (1100-1101): nessun chiamante.
  - `_stanza_segnalata` (68): dichiarata, mai letta né scritta.
  - `_esito_ondate` (71): sempre `{}`; finisce nel rapporto come `"ondate": {}` (5935).
  - `_usa_tiri` (67, letta a 1279): mai messa a falso (la "fase nemesi" che la spegneva non esiste più).
  - `_combatte_minacce` (49; lette 479, 529, 906, 975): mai messa a falso.
  - `_vita_vista` (118, 3859, 4334): scritta, mai letta.
  - `_fase_interrotta` (69, 5266-5268): serve solo a stampare una riga una volta.
  - `_salvataggio_di_chi_gioca` (109): doppione di `_partita_di_chi_gioca` (stesso valore a 4036-4037).
  - 3945-3946 (`if _fermato: _fine_partita = "fermato da chi gioca"`): da fermati il ciclo non esce mai (vedi C-04).
  - 5597-5610 (`_enigma_bracieri`, ramo "ordine sbagliato" con `not _in_partita`): la funzione è chiamata solo da
    `_agisci`, cioè solo nella partita: il ramo e il controllo "ordine sbagliato: i bracieri si spengono" non girano mai.
  - 5374 (`if _in_partita and …` in `_torre`): la prima condizione è sempre vera per lo stesso motivo.
  - `_nuova_fase("galleria"/"torre"/"enigma_cassa"/"enigma_bracieri")` (5279, 5346, 5405, 5579): nella partita `_nuova_fase` esce subito.
- Certezza: certa

### P-02  Doppioni interni
- Corsa con colpi: 5778-5787 (`_prestazioni`) e 5802-5811 (`_prova_limite_utente`), nove righe uguali.
- Ciclo di misura degli FPS: 5704-5717 (`_misura_effetti`) e 5750-5764 (`_misura_molti_nemici`).
- Navigatore nuovo con la sua `condizione`: 227-228, 2446-2447, 2486-2487 (e test/prova.gd 1235-1236, 1282-1283).
- Scegliere l'arma col tasto Arma ricordando quella da mischia: 1317-1326 (`_tira_contro`) e 3394-3408 (`_scegli_arma_col_tasto`).
- Aprire la pausa, scegliere una voce, richiudere: 4098-4127 (`_spendi_punti_dal_menu`) e 4130-4156 (`_cambia_dal_menu`).
- Rotolare attraverso il nemico e colpirlo alle spalle: 1640-1663 (`_alle_spalle_contro`) e 1993-2008 (bestione).
- Avvicinarsi finché si è a portata: 1558-1567, 1716-1722, 2028-2034, 3555-3568.
- Punteggio "(1 + riuscite) / (2 + prove)": 1398, 1629, 4603, 4868, 4882 e navigatore.gd:227 (una funzione sola).
- Mescolare un elenco: 5006-5016 (`ordine_prove`) e 5019-5026 (`_mescola`).
- Quattro ricerche di nemici pericolosi con soglie diverse: `_minaccia` (1104), `_minaccia_in_partita` (1121), `_insidie`
  (5171), `_minaccia_vicina` (5193). Unirle cambia il comportamento se non si sta attenti: tenere le soglie come parametri.
- Certezza: certa

### P-03  Doppioni con test/prova.gd
- Tre controlli con lo stesso nome nei due file ("la leva apre la grata dell'alcova", "il forziere d'oro dà un colore
  nuovo", "sotterraneo: il muro crepato si rompe a colpi"): `_prova_meccanismi` li fa a colpo sicuro, il bot li rifà nella
  partita come "esiti".
- test/prova.gd:1233-1237 e 1280-1284 preparano a mano un Bot (`_nav`, `condizione`, seme): due copie della stessa
  preparazione, che ripete un pezzo di `Bot.avvia()`. Una funzione `Bot.prepara(principale, seme)` basterebbe.
- test/prova.gd:362 `not bot.has_method("_tregua")`: controlla che un nome non esista, non che i nemici non vadano in pausa.
- Certezza: certa per i punti citati; test/prova.gd non l'ho letto per intero

### P-04  Lavoro ripetuto a ogni fotogramma o a ogni passo
- script/bot.gd:3514 → 3606-3623 → 4809-4811: nella prova "colpi" `_avversario_da_mischia()` gira a ogni giro del ciclo
  (ogni fotogramma mentre ci si avvicina) e per ogni scheletro o bestione fa un Dijkstra intero (`_raggiungibile`).
- script/navigatore.gd:146-173: `percorso` riordina tutta la lista aperta a ogni passo e scorre tutti gli archi per ogni
  nodo; `possibile` chiama la condizione della stanza fino a tre volte per arco. Basta un indice "da → archi" fatto in `_costruisci`.
- script/navigatore.gd:238 e 257-260: `_salva()` a ogni `esito`, cioè a ogni salto: `Salvataggio.scrivi_cfg` scrive, rilegge,
  copia il `.bak` e rinomina (quattro operazioni su file nel fotogramma). Sul telefono può dare gli scatti che poi il
  rapporto attribuisce al gioco. Salvare a fine fase o a fine giro (e in `_concludi`).
- script/bot.gd:4470-4626 (`_decidi`): a ogni scelta fino a 18 Dijkstra (`_prossima_scoperta`) più uno per forziere e per tiratore.
- Certezza: certa

### P-05  Messaggi di prova nella versione normale
- script/bot.gd:320 (`_registra`: una riga per ogni controllo), 2802, 5078, 5859-5860 (tutto il registro del motore, fino
  a 200 righe): stampati anche sul telefono, senza `Dispositivo.in_prova`.
- script/bot.gd:2233-2251: venti righe di diagnosi "sul posto" che leggono variabili private del nemico (`_t_incastrato`,
  `_t_pausa`, `_vuoto_davanti`…): utili una volta, ora sono peso (solo in prova).
- Certezza: certa

### P-06  Commenti e note che non dicono più il vero
- script/bot.gd:1209: tre commenti di tre mosse diverse incollati sulla stessa riga (tana, filo del balestriere, colonna).
- 5030-5031: "fino a 3 volte" ma `TENTATIVI_PROVA` è 4. 5263: "`_esegui` la rifà" (ora la rifà `_prova_tecnica`).
- 2372: "Si parte sempre dalla stessa stanza" (non è vero: C-10).
- 895: sotto il titolo "combattere come chi gioca" comincia `_prendi_montacarichi` e le trappole; 2369 "partita" è sopra
  `_esegui`; 3816 "cervello" è sopra `_lascia_la_stanza_a_chi_gioca` e `_aggiorna_scritta`; 3392 "armi a distanza e nemici
  nuovi" contiene `_colpi` e `_armi_da_mischia`.
- 5876-5948 (`_esito`): le sezioni del rapporto "galleria" e "armi_e_nemici_nuovi" contengono cose che non c'entrano
  (`effetti_misurati`, `veterani`, `ondate` sempre vuoto) e ripetono contatori che il rapporto ha già.
- test/prova.gd:8 e CLAUDE.md ("Prove veloci di poche fasi: `--fasi=torre,enigma_cassa`"): quei nomi non sono più fasi
  (valgono solo i nomi di `Bot.PROVE`, "partita" e "prestazioni"): con `--fasi=torre` il bot non fa niente. In CLAUDE.md
  anche "fase `cripta`", "fasi `armi_a_distanza` e `nemici_nuovi`", "fase `ondate`" e "`_usa_tiri = false` nella fase nemesi" sono vecchie.
- Certezza: certa

### P-07  Dove tagliare bot.gd (5948 righe)
- GDScript non ha classi divise in più file: il taglio che non cambia niente è una catena di `extends` (ogni file estende
  il precedente, `Bot` resta l'ultimo: `bot.call("_x")` e `bot.get("_nav")` di test/prova.gd continuano a valere).
- Tagli naturali (righe di oggi):
  1. `bot_base.gd` (circa 700 righe): 1-352 (stato, avvio, stop, aiuti, `_verifica`), 2175-2367 (fasi, fluidità, `_process`,
     scritta), 5823-5948 (`_concludi`, `_esito`).
  2. `bot_movimento.gd` (circa 700): 354-1058 (camminare, navigatore, pareti, acqua, montacarichi, trappole, `_usa`).
  3. `bot_combattimento.gd` (circa 1300): 1060-2146 (minacce, pericoli, difese, colpi nuovi, `_combatti_contro`, volanti),
     4802-4902 (`_ritirata`, `_riparo_da`, `_arma_adatta`), 5144-5222 (`_sicurezza`, `_insidie`, `_minaccia_vicina`).
  4. `bot_crescita.gd` (circa 100): 4905-5001.
  5. `bot_prove.gd` (circa 1900): 2369-3814 (`_esegui` e tutte le prove tecniche), 5004-5142 (`_prova_tecnica`), 5670-5821 (misure e prestazioni).
  6. `bot.gd` = cervello e partita (circa 1500): 3816-4799, 5225-5246, 5249-5667 (enigmi della galleria, usati solo dalla partita).
- Certezza: proposta (non provata)

## Dubbi (non abbastanza verificati per metterli fra i difetti)

- Acqua e pareti nei livelli: `_nuota`, `_esci_dall_acqua`, `_vasca_vicina`, `_su_mensola`, `_mensola_per_riposare` usano
  le costanti della stanza di prova (`Stanza.ACQUE`, `Stanza.MENSOLE`, `PAVIMENTO_SOTTO`). In un livello con una marea, se
  il bot finisce in acqua `_esci_dall_acqua` non trova la vasca e `_vai_a` rinuncia dopo 12 giri. Non ho guardato se le
  stanze di `cripta_prova` lo permettono.
- Durante `_misura_effetti` (nove misure da 5 s) il bot sta fermo e non si difende; solo in `_misura_molti_nemici` è
  invincibile. Se un nemico di ronda lo trova, muore senza reagire e i veterani crescono su quella morte. Non so se all'inizio della stanza succede davvero.
- `_usa` e le prese delle casse premono "afferra" anche se l'interagibile più vicino è un altro (per esempio l'uscita a
  x 715, a 29 px dal posto da cui il bot afferra la cassa di x 770, quando il sogno è completato).
- `_cronologia` (bot_cervello.cfg) cresce di una voce per giro senza limite, per regola ("mai cancellata"); ogni voce
  contiene tutto `Memoria.crescita()`. Dopo centinaia di giri il file pesa e si riscrive intero due volte per giro.
- FPS medi sopra la frequenza dello schermo (61 su 60 Hz nei rapporti del Pixel): probabile effetto del fermo immagine
  (`Engine.time_scale = 0,05` a ogni colpo, col bot sul telefono non è spento), per la stessa causa di C-07. Non provato.

## Cosa non ho controllato

- Niente è stato eseguito (regola del compito): tutte le voci vengono dalla lettura del codice.
- test/prova.gd letto solo per ricerche; principale.gd, giocatore.gd, stanza.gd, nemico.gd solo nei punti citati.
- Non ho verificato i dati dei livelli (`livelli/*.json`) né il contenuto vero di `bot_esperienza.cfg` e `bot_cervello.cfg`.
- Non ho controllato se `Impostazioni.tutte()` salva davvero ogni chiave né `Equipaggiamento.ripristina_stato` riga per riga.
- Non ho ricostruito l'ordine delle prove col seme 4242 (serve Godot).

LETTURA: script/bot.gd letto per intero (1-5948), script/navigatore.gd per intero. File completo.
