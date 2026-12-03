# Revisione 04: personaggio e combattimento di chi gioca

## Cosa è stato letto

- Letti per intero: `script/giocatore.gd` (2486 righe), `script/armi.gd`, `script/proiettile.gd`, `script/raccoglibile.gd`,
  `script/bottino.gd`, `script/regia.gd`, `script/controlli.gd`, `script/fantasma.gd`, `script/resto_essenza.gd`,
  `script/altare.gd`, `arte/figure/protagonista.json` (controllato con uno script: nomi delle animazioni e gruppi di mosse).
- Letti solo in parte (per verificare chiamanti e chiamati): `script/principale.gd` (passaggi di livello, rifugio, area
  segreta, `_nuova_stanza`), `script/partita.gd` (`applica`), `script/stanza.gd` (`_crea_giocatore`, `_piattaforma`,
  `spegni_torce_vicino`, `ZONE_LARGHE`), `script/crescita.gd` (moltiplicatori, `bonus_vita`), `script/equipaggiamento.gd`
  (`effetto`, `EFFETTI`, `mano_sinistra`), `script/effetti.gd` (`lampo`, `fermo_immagine`, strati), `script/sprite_animato.gd`
  (`riproduci`, `carica`), `script/figura_viva.gd` (`mostra_in_mano`, `riponi_armi`), `script/hud.gd` (`_su_armi`),
  `script/nemico.gd` (bottino alla morte, nomi delle funzioni gemelle), `script/bot.gd` (arco "attraversa"), `script/memoria.gd`
  (`registra`, `riduzione_aiuto`), `script/dialogo.gd` (solo la pausa).
- Non letti: `test/prova.gd` (solo ricerche per nome), il resto di `nemico.gd`, `hud.gd`, `menu.gd`, `bot.gd`.
- Niente è stato eseguito: ogni voce viene dalla lettura del codice. Dove dico "probabile" è perché il comportamento dipende
  dal motore (aree, raggi) e andrebbe visto girare.

Animazioni: tutte quelle chieste da `giocatore.gd` (fermo, corsa, passo, atterra, arco, attacco1, attacco2, rotolata,
rotolata_indietro, scatto, schivata, scavalco, issata, presa, spinge, tira, usa, tiro_magia, tiro_dardo, tiro_freccia,
colpito, morte, arrampica, colpo_parete, colpo_nuoto, nuota, galleggia, calmo, inginocchio) esistono in `protagonista.json`.
Il foglio `arte/sprite/protagonista.json` usato da `Fantasma` ha fermo, corsa, rotolata, attacco1, attacco2: bastano.
Ogni arma di `Equipaggiamento.OGGETTI` ha la sua famiglia in `Armi.FAMIGLIA_DI`.

---

# Da correggere

### C-01  Giù + salto con una direzione premuta: si risale sulla piattaforma e le piattaforme passanti si perdono
- Dove: giocatore.gd:491-496 (`_appiglio` in aria), 510-515 (giù + salto), 1027-1028 (`_maschera = collision_mask`),
  1054 e 1076 (`collision_mask = _maschera`), 461-464 (`_t_attraversa`), 2189-2190 (il raggio guarda anche `S_PIATTAFORME`)
- Cosa: scendendo attraverso una piattaforma il bit delle piattaforme è tolto per 0,25 s. Se in quel tempo parte uno
  scavalco, `_inizia_scavalco` salva la maschera senza quel bit e a fine scavalco la rimette così: il timer è già scaduto
  (ha rimesso il bit sulla maschera azzerata dello scavalco, poi sovrascritta) e nessuno lo rimette più.
- Scenario / prova: su una piattaforma passante, giù + salto tenendo destra o sinistra (leva in diagonale, oppure S+D+spazio).
  Dopo circa 6 px di caduta (0,1 s) il raggio di `_appiglio(62, 8)` trova il piano della piattaforma appena lasciata
  (normale in su, `_libero` non guarda le piattaforme) e parte lo scavalco che riporta sopra. Finito lo scavalco chi gioca è
  sopra la piattaforma senza collisione con le piattaforme: ricade, e se la direzione è ancora premuta ricomincia. Da lì in
  poi non sta più in piedi su nessuna piattaforma passante né mensola fino alla stanza dopo. Il bot non lo vede: nell'arco
  "attraversa" (bot.gd:629-633) preme solo giù e salto. Nessuna prova con la direzione premuta (cercato `_t_attraversa` in
  test/prova.gd e bot.gd: niente).
- Gravità: grave
- Certezza: probabile (logica letta per intero; il punto esatto in cui il raggio tocca la piattaforma va visto girare)
- Proposta: due correzioni piccole. (1) In `_normale`, niente `_appiglio` in aria finché `_t_attraversa > 0`. (2) A fine
  scavalco e issata rimettere la maschera di sempre (`S_MONDO | S_PIATTAFORME | S_OGGETTI`, tolto il bit 2 solo se
  `_t_attraversa > 0`) invece di `_maschera`; lo stesso in `_muori` (vedi C-16).

### C-02  Il tasto Arma vale in ogni stato: cambiando arma mentre si tira il personaggio resta bloccato
- Dove: giocatore.gd:441-442 (`cambia_arma` se `stato != MORTO`), 1307 (`ARMI_DISTANZA[arma_distanza]` in `_tiro`), 1351
  (`_spara`), 1299 (`carica_tiro` indicizza prima di guardare lo stato), 540/556/747 (`_arma` presa all'inizio del colpo)
- Cosa: `arma_distanza` dipende dall'arma in mano. Se durante lo stato TIRO si passa a un'arma senza tiro, `arma_distanza`
  diventa "" e `ARMI_DISTANZA[""]` è un errore a ogni fotogramma: `_tiro` si ferma alla prima riga, quindi niente attrito,
  niente gravità e lo stato TIRO non finisce mai.
- Scenario / prova: arco in mano, si tiene Tira per caricare e si preme Arma (Q, LT o il tasto a schermo): la prossima arma
  dell'elenco è quasi sempre da mischia. Il personaggio resta nella posa del tiro (in aria prosegue a velocità costante, senza
  cadere) finché un nemico lo colpisce, entra in acqua o si ripreme Arma fino a un'arma che tira; nel frattempo un errore
  del motore a fotogramma. Passando invece a un'altra arma che tira, `_spara` usa i dati dell'arma nuova con la carica della
  vecchia (dalla balestra al bastone con poca energia: `energia` va sotto zero, riga 1360). In ATTACCO e CARICA il cambio
  lascia `_arma` vecchia: la combinazione e il colpo caricato escono con i numeri dell'arma di prima e la figura di quella nuova.
- Gravità: media
- Certezza: certa (letti `_scorri_tempi`, `_tiro`, `_spara`, il getter di `arma_distanza`, `cambia_arma`)
- Proposta: in `_scorri_tempi` cambiare arma solo se `stato` non è TIRO, ATTACCO, CARICA (né con un colpo in stato in corso);
  in `carica_tiro()` controllare lo stato prima di leggere `ARMI_DISTANZA`.

### C-03  La vita parte sempre da 8, anche quando la vita massima è più alta
- Dove: giocatore.gd:125 (`var vita := VITA_MASSIMA`), 270-275 (`_ready` mette le fiasche al massimo ma non la vita),
  1542-1543 (`vita_massima()`); partita.gd:93 e 97; forziere.gd:107
- Cosa: `vita_massima()` conta la statistica "vita" di Crescita e la Lavandaia, ma un giocatore nuovo nasce con la costante 8.
  `Partita.applica` limita la vita salvata a `Giocatore.VITA_MASSIMA` (8) e le munizioni a `MUNIZIONI_MASSIME` (12 e 10),
  senza l'abilità "faretra" (+3). Il forziere cura solo se `vita < Giocatore.VITA_MASSIMA`.
- Scenario / prova: con due punti in "vita" (massimo 9) ogni sogno nuovo e ogni rinascita partono con 8 cuori su 9: il cuore
  in più c'è solo dopo una cura. "Continua" con 10 su 10 riparte da 8 su 10; con 15 dardi riparte da 12. A 8 su 10 il
  forziere non cura. Nessuno altrove imposta la vita al massimo alla creazione (cercato `vita_massima()` in tutti gli script:
  solo altare, riposo, HUD, consigli, npc, e i passaggi di livello che limitano verso l'alto).
- Gravità: media
- Certezza: certa
- Proposta: in `Giocatore._ready` `vita = vita_massima()`; in `Partita.applica` usare `g.vita_massima()` e
  `g.munizioni_massime(tipo)`; in `forziere.gd` `giocatore.vita_massima()`.

### C-04  Passando di livello si perdono le monete e le pozioni in corso, e le fiasche tornano piene
- Dove: principale.gd:566 (cosa si porta), 587-590, 606-608, 627, 654, 659-665 (`_porta_con_te`); giocatore.gd:226-227, 275
- Cosa: ogni stanza nuova crea un Giocatore nuovo (stanza.gd:2140). `passa_livello`, `entra_area_segreta` e
  `torna_dall_area_segreta` riportano solo vita, energia e munizioni. Monete (riga 42), fiasche (riga 41) e pozioni attive
  sono nate dopo quel codice e non sono state aggiunte: le monete tornano a 0, le fiasche a `fiasche_massime()`.
  `Partita.salva` subito dopo scrive le monete azzerate.
- Scenario / prova: 12 monete raccolte nel primo livello, si passa il varco: nel secondo la Velata o un mercante trovano 0
  monete ("morendo si perdono", ma qui non si è morti). Fiasche finite prima del varco: dopo il varco sono di nuovo 3, senza
  altare del riposo; lo stesso entrando e uscendo dalla porta dei sigilli. Solo `torna_al_rifugio` e `rifai_rifugio` portano
  le monete (principale.gd:464-480, 524-531).
- Gravità: media
- Certezza: certa (è codice di `principale.gd`: va coordinata con chi rivede quel file)
- Proposta: un solo punto che dice cosa si porta: `Giocatore.stato_da_portare()` / `riprendi(stato)` (vita, energia,
  munizioni, fiasche, monete, effetti, rinascita usata, vedi C-05) usato dai quattro passaggi al posto dei dizionari scritti
  a mano.

### C-05  Il Giuramento fa rinascere una volta per stanza, non una volta per sogno
- Dove: giocatore.gd:235 (`_rinascita_usata`), 1522-1526, 220 e 821-824 (`_uccisi_reliquia`)
- Cosa: il segno "già usata" sta nel Giocatore, che si ricrea a ogni stanza; la reliquia invece dura tutto il sogno
  (`Crescita.nuovo_sogno` la scioglie). Il messaggio dice "Non succederà due volte".
- Scenario / prova: con la reliquia "giuramento" si rinasce nel primo livello, si passa il varco (o la porta dei sigilli
  prima del boss segreto) e alla morte dopo si rinasce di nuovo. Lo stesso conto azzerato vale per "cuore_cenere" (una cura
  ogni 8 nemici: il conto riparte a ogni livello), ma lì il danno è minimo.
- Gravità: media
- Certezza: certa
- Proposta: tenere il segno dove vive la reliquia (in `Crescita`, azzerato in `nuovo_sogno`), oppure portarlo con C-04.

### C-06  I moltiplicatori di forza, veglia e migliorie danno al massimo +1 a colpo e il resto si accumula senza limite
- Dove: giocatore.gd:802-807
- Cosa: a ogni colpo `_resto_maestria` cresce di maestria + `danno × (moltiplicatore_danno − 1)` + `danno × (moltiplicatore_arma − 1)`,
  ma si toglie al massimo 1 per colpo (`if`, non un ciclo). Quando la somma per colpo supera 1 il resto cresce per sempre.
- Scenario / prova: bipenne (danno 3), forza 4 (×1,4), miglioria 2 (×1,2): ogni colpo aggiunge 1,2 + 0,6 = 1,8, ne esce 1.
  Il danno vero è 4 invece di 5,4, e ogni colpo mette da parte 0,8. Dopo cinquanta colpi ci sono 40 punti da parte: passando
  al pugnale (danno 1) i quaranta colpi dopo fanno tutti il doppio. Più punti in "forza" oltre una certa soglia non danno
  niente. Il resto cresce anche sui colpi parati.
- Gravità: media
- Certezza: certa
- Proposta: `var in_piu := floori(_resto_maestria); _resto_maestria -= in_piu; danno += in_piu` (e contare
  `colpi_da_maestria` solo se `in_piu > 0`).

### C-07  Un oggetto a terra già sotto i piedi non si raccoglie più e segue chi gioca
- Dove: raccoglibile.gd:74 (`body_entered`), 90-111 (`_attira`), 143-148 (unico altro controllo: fine dell'attesa), 209-211
- Cosa: la raccolta avviene solo su `body_entered` (quando il corpo entra nell'area) e una volta alla fine dell'attesa
  iniziale. Se l'oggetto non era prendibile mentre chi gioca ci è entrato (munizioni piene, zaino pieno) e lo diventa dopo,
  `_attira` lo porta addosso a chi gioca ma il segnale non riparte: resta attaccato senza essere preso.
- Scenario / prova: dardi al massimo, un fascio di dardi a terra (di un forziere: `permanente`, non sparisce). Chi gioca ci
  sta sopra e tira un dardo: ora `puo_essere_preso` è vero, il fascio vola verso di lui (fino a 416 px/s, più veloce della
  corsa e dello scatto) e lo segue ovunque senza mai dare i dardi, finché un muro non taglia la strada. Lo stesso con i
  materiali dopo aver vuotato lo zaino all'altare stando sopra il materiale.
- Gravità: media
- Certezza: probabile (il segnale delle aree parte solo all'ingresso: è il comportamento del motore; non visto girare)
- Proposta: in `_attira`, quando la distanza dalla meta è sotto pochi pixel, chiamare `_su_corpo(g)` direttamente.

### C-08  Un dardo sparato a ridosso di un muro lo attraversa
- Dove: proiettile.gd:102-104 (rimbalzo rimandato), 387-393 (`_rimbalza`: se il raggio non trova niente esce senza fare
  nulla); giocatore.gd:1142-1144 (`bocca()` è 14 px avanti, il corpo è largo 14)
- Cosa: con `rimbalzi > 0` il contatto con un muro non spegne il colpo: al passo dopo si cerca la parete con un raggio. Se il
  raggio parte già dentro la pietra non trova niente, `_rimbalza` esce senza togliere il rimbalzo e senza spegnere, e
  `body_entered` per quel muro non riparte: il dardo prosegue dentro la pietra.
- Scenario / prova: balestra in mano, spalle di un muro davanti a meno di 7 px (appoggiati alla parete): il dardo nasce fino
  a 7 px dentro il muro, il raggio parte da 4 px più indietro (ancora dentro), nessun rimbalzo. Il dardo vola 0,9 s (circa
  340 px) attraverso il muro e ferisce i nemici dall'altra parte. Frecce, magia e ascia nello stesso posto si spengono o
  tornano subito, come devono.
- Gravità: media
- Certezza: probabile (dipende da dove nasce il dardo rispetto alla parete; non visto girare)
- Proposta: in `_rimbalza`, se il raggio è vuoto, `_materiale_colpito = "pietra"` e `_svanisci()`.

### C-09  Bere la fiasca non ha animazione
- Dove: giocatore.gd:2463 (`sprite.riproduci("usa", true)`), 2306-2323 (`_aggiorna_aspetto`)
- Cosa: bevendo lo stato resta NORMALE, e nello stesso fotogramma `_aggiorna_aspetto` chiede "fermo", "passo" o "corsa":
  `riproduci` con un nome diverso sostituisce subito "usa".
- Scenario / prova: si preme Fiasca da fermi: il personaggio resta nella posa di riposo per 0,9 s, la cura arriva a 0,55 s
  senza che si veda bere. Nessun ramo di `_aggiorna_aspetto` guarda `_t_fiasca` (in_ginocchio e calmo invece ci sono).
- Gravità: minore
- Certezza: certa (letto `SpriteAnimato.riproduci`)
- Proposta: in `_aggiorna_aspetto`, da terra e fermi o al passo, `if _t_fiasca > 0.0: sprite.riproduci("usa")` prima degli
  altri rami.

### C-10  Ogni essenza lascia un nodo orfano e sparisce senza lampeggiare
- Dove: raccoglibile.gd:37 (`_sprite = SpriteAnimato.new()` sempre), 64-65 (non aggiunto se è essenza), 151-157
- Cosa: per l'essenza lo sprite viene creato ma mai messo nell'albero: quando il Raccoglibile si libera resta in memoria.
  `_process` muove e fa lampeggiare quello sprite invisibile, non la scheggia di luce.
- Scenario / prova: ogni nemico battuto lascia un'essenza (nemico.gd:4016-4021): un nodo perso per nemico, per tutta la
  partita. L'essenza non saltella e non lampeggia negli ultimi 2 secondi come gli altri oggetti: sparisce di colpo a 14 s.
- Gravità: minore
- Certezza: certa
- Proposta: creare lo sprite solo se serve; per l'essenza far saltellare e lampeggiare la scheggia (tenere in `_sprite` un
  `CanvasItem` qualunque, o una variabile `_figura: Node2D`).

### C-11  L'ascia lanciata sopra una torcia svanisce invece di tornare
- Dove: proiettile.gd:272-276; giocatore.gd:1214-1217 e 1229-1235
- Cosa: ogni tiro di chi gioca che spegne una torcia fa `_svanisci()`, ascia compresa (`ritorna`). `ascia_in_volo` resta
  vero finché qualcuno chiama `puo_tirare()`; `colpi_rimasti("ascia")` non fa lo stesso controllo.
- Scenario / prova: si lancia l'ascia lungo un muro con una torcia: la torcia si spegne, l'ascia sparisce in uno scoppio
  azzurro (il colore della sfera del mago, ramo di serie di `_svanisci`), niente suono di ripresa. L'indicatore resta a 0
  finché non si ripreme Tira.
- Gravità: minore
- Certezza: certa
- Proposta: nel ramo delle torce, se `ritorna` e non sta tornando chiamare `_torna()` al posto di `_svanisci()`; in
  `colpi_rimasti` usare lo stesso controllo di `puo_tirare`.

### C-12  Riassegnare i comandi: tasti di azioni fisse accettati, e uno "scambio" che lascia un'azione senza pulsante
- Dove: controlli.gd:237-267
- Cosa: (a) `riassegna` guarda i doppioni solo fra le azioni riassegnabili: un tasto già usato da sinistra, destra, su, giù,
  pausa o debug viene accettato e fa due cose. (b) Se l'azione non aveva un evento di quel genere (`cambia_arma` non ha
  pulsanti: solo il grilletto), `vecchio` è nullo: l'azione a cui si toglie il pulsante non riceve niente in cambio.
- Scenario / prova: (a) "Colpo" sul tasto S: ogni colpo è giù + Attacca, cioè la mossa speciale, e in acqua si scende;
  "Rotola" su Start: rotolando si apre la pausa. (b) Col controller, "Cambia arma" su B: Rotola resta senza pulsante (nel
  menu "—") finché non lo si riassegna a mano.
- Gravità: minore
- Certezza: certa
- Proposta: rifiutare (`return false`) un tasto che appartiene a un'azione non riassegnabile; nello scambio senza `vecchio`
  rimettere all'altra azione il suo predefinito se è libero, altrimenti rifiutare e dirlo nel menu.

### C-13  Il campo largo della regia usa le zone della stanza di prova anche nei livelli
- Dove: regia.gd:87-93; stanza.gd:146 (`ZONE_LARGHE`, coordinate fisse della torre e del salone)
- Cosa: `Regia._in_zona_larga` legge la costante della stanza di prova senza guardare se la stanza è un livello.
- Scenario / prova: in un livello fatto di stanze in fila (profilo alta o ultra, figure a densità 2), fra x 1900 e 2880 e
  alla quota della stanza di prova la telecamera si allarga a 0,85 anche se lì c'è un corridoio qualunque; nelle sale grandi
  vere del livello non si allarga mai.
- Gravità: minore
- Certezza: certa
- Proposta: una funzione `Stanza.zone_larghe()` come `zone_foto()`: la costante nella stanza di prova, nei livelli le
  stanze segnate come larghe (oggi nessuna: elenco vuoto).

### C-14  Lo stato "confuso" vale solo camminando
- Dove: giocatore.gd:470 (unico uso di `_verso_comandi`), 622, 703, 1313, 1622, 1855, 2058-2063
- Cosa: sinistra e destra si scambiano solo in `_normale`. In attacco (anche il verso del colpo dopo), carica, tiro in aria,
  presa della cassa, nuoto e arrampicata i comandi restano dritti.
- Scenario / prova: oggi nessun nemico dà "confuso" (cercato `applica_stato`: solo la medusa con "rallentato" e le prove),
  quindi non si vede. È però un sistema delle basi: un nemico d'acqua che confonde non avrebbe effetto, perché nuotando non
  vale.
- Gravità: minore (latente)
- Certezza: certa
- Proposta: una funzione `_leva() -> float` (`Input.get_axis("sinistra", "destra") * _verso_comandi()`) usata in tutti gli stati.

### C-15  Lo stato "fermo" salta tutto il resto del passo: durante uno scavalco si cade attraverso il pavimento
- Dove: giocatore.gd:383-387
- Cosa: con "fermo" `_physics_process` applica la gravità e ritorna, qualunque sia lo stato. In SCAVALCO la maschera delle
  collisioni è 0; in ARRAMPICATA e NUOTO la gravità non dovrebbe esserci; `_spegni_carica` e `_aggiorna_aspetto` non girano.
- Scenario / prova: oggi "fermo" lo danno solo le prove. Con un nemico che ferma: chi è a metà issata cade attraverso la
  pietra per tutta la durata e poi viene riportato di colpo sul percorso dello scavalco; chi è aggrappato alla parete scivola
  giù restando "aggrappato"; chi nuota affonda.
- Gravità: minore (latente)
- Certezza: certa
- Proposta: non applicare "fermo" in SCAVALCO (lo si applica alla fine), e in ARRAMPICATA e NUOTO fermare anche la caduta
  (`velocity = Vector2.ZERO`) invece della gravità.

### C-16  Morendo durante uno scavalco il corpo cade fuori dal mondo
- Dove: giocatore.gd:1028 (`collision_mask = 0`), 1751-1757 (`_muori` non la rimette), 2133-2152 (`ferita_ambiente` non
  guarda `intoccabile()`); marea.gd:116
- Cosa: in SCAVALCO i colpi dei nemici non arrivano, ma `ferita_ambiente` sì (marea di fuoco, annegamento). Se uccide, lo
  stato diventa MORTO con la maschera a 0.
- Scenario / prova: issandosi su un bordo mentre la marea di fuoco sale e toglie l'ultimo cuore: il corpo attraversa il
  pavimento e cade fuori dallo schermo per 1,4 s prima del velo.
- Gravità: minore
- Certezza: certa
- Proposta: in `_muori`, se lo stato era SCAVALCO, rimettere la maschera (stessa riga della proposta di C-01).

### C-17  Il colpo dalla parete spegne le torce e fa gli schizzi dalla parte sbagliata
- Dove: giocatore.gd:771, 828-835 (`_colpisci` usa `verso`), 1999-2003 (`_fendente` invece scambia `verso` con `lato_colpo()`)
- Cosa: aggrappati `verso` guarda il muro, il colpo va verso fuori. `_fendente` ne tiene conto, `_colpisci` no.
- Scenario / prova: aggrappati alla parete con una torcia murata accanto: ogni colpo verso fuori spegne la torcia sulla
  parete; schizzi e scintille del colpo riuscito partono verso il muro invece che dal nemico.
- Gravità: minore
- Certezza: certa
- Proposta: in `_colpo_in_stato` scambiare `verso` con `lato_colpo()` anche attorno a `_colpisci()`, come per `_fendente`.

### C-18  "Stamina infinita" non vale per la mossa speciale
- Dove: giocatore.gd:536-537 (serve `stamina >= STAMINA_SPECIALE`), 583 (`stamina -= ...` senza guardare l'impostazione)
- Cosa: arrampicata, salto dal muro, colpo dalla parete e àncora rispettano `acc/stamina_infinita`; la mossa speciale no.
- Scenario / prova: con l'impostazione accesa, quattro mosse speciali di fila: la quinta non parte (esce il colpo normale)
  perché la stamina è sotto 22.
- Gravità: minore
- Certezza: certa sul codice, dubbia sull'intento (la descrizione dell'impostazione dice "arrampicarsi senza stancarsi")
- Proposta: stessa condizione degli altri consumi; meglio una sola funzione `_spendi_stamina(quanta)` che la guarda.

### C-19  Tirare senza un'arma che tira suona "a vuoto"
- Dove: giocatore.gd:544-545, 1250-1255, 1939-1944
- Cosa: con spada, pugnale o mani nude `arma_distanza` è "": `puo_tirare()` è falso e parte il ramo "munizioni finite"
  (suono `tiro_vuoto`, contatore `tiri_a_vuoto`, lampo dell'indicatore).
- Scenario / prova: a schermo il tasto Tira è nascosto, ma con tastiera (I) e controller (RB, RT) premerlo con la spada in
  mano fa il suono della balestra scarica; il rapporto conta "tiri a vuoto" che non lo sono.
- Gravità: minore
- Certezza: certa sul codice, dubbia sull'intento
- Proposta: in `_inizia_tiro` e `_tiro_in_stato` uscire in silenzio se `arma_distanza == ""`.

### C-20  L'elenco dei nemici "forti" del bottino è fermo ai primi tipi
- Dove: bottino.gd:28-39 (`forte`, `grado`); nemico.gd:4022, 4063
- Cosa: sono forti solo bestione, mago, mimic, le nemesi e chi ha forza almeno 2. I tipi nati dopo (gigante, granchio, arpia)
  alla prima ondata sono "deboli".
- Scenario / prova: un gigante con 14 di vita battuto alla prima ondata non lascia monete, materiali né pozioni, come uno
  scheletro. La regola di Vincenzo è "i deboli niente, i forti sì".
- Gravità: minore
- Certezza: certa sul codice, dubbia sull'intento (potrebbe essere voluto per granchio e arpia)
- Proposta: una costante sola `Bottino.FORTI` usata da `forte` e `grado`, con dentro almeno il gigante.

### C-21  Con molti patti la vita massima può arrivare a zero
- Dove: crescita.gd:237-239 (`bonus_vita` senza limite in basso); altare.gd:41-45; giocatore.gd:1542-1543
- Cosa: ogni patto toglie un cuore di vita massima e nessuno la tiene almeno a 1. L'altare abbassa `vita` a
  `vita_massima()` senza far morire.
- Scenario / prova: otto patti nello stesso sogno (un altare per livello, oggi ce n'è uno solo nei dati: non raggiungibile
  adesso): vita massima 0, vita 0, personaggio vivo; la barra divide per zero.
- Gravità: minore (latente)
- Certezza: probabile
- Proposta: `vita_massima()` con `maxi(1, ...)`, e l'altare rifiuta il patto se la vita massima è già 1.

### C-22  Nuotando un colpo ricevuto non interrompe il colpo in corso
- Dove: giocatore.gd:388-389, 1736-1739
- Cosa: il colpo "in stato" si interrompe solo se lo stato cambia; in acqua `subisci` lascia lo stato NUOTO e ritorna prima.
  Il commento e le note del progetto dicono che "colpito" lo interrompe.
- Scenario / prova: nuotando si comincia un colpo, il pesce morde a metà: il colpo prosegue e ferisce lo stesso. Sulla parete
  invece il colpo ricevuto fa cadere e lo interrompe.
- Gravità: minore
- Certezza: certa sul codice, dubbia sull'intento
- Proposta: nel ramo NUOTO di `subisci` mettere `_t_colpo_stato = -1.0`.

### C-23  Il modo dei comandi va e viene se si tocca lo schermo con la levetta inclinata
- Dove: controlli.gd:126-144
- Cosa: vale l'ultimo evento: tocco = tasti a schermo, movimento di un asse oltre 0,5 = controller. Con i due insieme ogni
  evento cambia modo, con `modo_cambiato`, evento nel rapporto e tasti a schermo che compaiono e spariscono.
- Scenario / prova: sulla Odin (controller integrato) si tiene la levetta e si tocca lo schermo: i tasti a schermo lampeggiano.
- Gravità: minore
- Certezza: dubbia (dipende da quanti eventi manda la levetta ferma)
- Proposta: dopo un cambio di modo ignorare i cambi per mezzo secondo.

---

# Da pulire

### P-01  `IN_MANO` è tutto vuoto: le chiamate a `mostra_in_mano` non fanno più niente
- Dove: giocatore.gd:80, 1268-1269, 1345-1346, 2040-2041, 2282-2283; figura_viva.gd:567-570, 586-592
- Cosa: dalla riga 51 l'arma che tira è già in mano; `IN_MANO` ha quattro elenchi vuoti. Restano cinque chiamate (una a ogni
  fotogramma in `_aggiorna_aspetto`), `FiguraViva.mostra_in_mano`, `_in_mano` e il ciclo su `Giocatore.IN_MANO.values()`.
- Scenario / prova: cercato `IN_MANO` e `mostra_in_mano` in script, test e strumenti: solo questi punti.
- Certezza: certa
- Proposta: togliere costante, chiamate e funzione (controllare prima se una prova chiama `mostra_in_mano`).

### P-02  Il meta "tipo_danno" non lo mette nessuno
- Dove: giocatore.gd:1670, 1459
- Cosa: `get_meta("tipo_danno", "taglio")` vale sempre "taglio" (cercato `"tipo_danno"`: solo questa riga). `TIPO_DANNO_ATTUALE`
  è una variabile col nome da costante.
- Certezza: certa
- Proposta: togliere il ramo del meta; rinominare la variabile nella Grande Pulizia.

### P-03  Doppioni dentro `giocatore.gd`
- Dove: 1702-1706 e 2135-2139 (quota dei danni e resto, identici); 529-535, 646-655, 710-718 (rotola / parata / scatto,
  tre volte); 1052-1056 e 1074-1078 (fine dello scavalco e dell'issata); 1731 e 1738 (`_t_protetto` messo due volte);
  2424 (`Armi.famiglia(Equipaggiamento.indossati.get("arma", ""))` due volte al posto di `famiglia_arma()`); 1845-1873
  (cinque `if not Impostazioni.leggi("acc/stamina_infinita")`); 318 e 141 (`camera.position` a mano e `CAMERA_ALTA`)
- Cosa: la stessa logica scritta più volte; C-18 e C-03 nascono da qui (un posto aggiornato, l'altro no).
- Certezza: certa
- Proposta: `_togli_vita(danno) -> int`, `_mossa_di_difesa(a_terra, direzione) -> bool`, `_fine_scavalco()`,
  `_spendi_stamina(quanta)`.

### P-04  Calcoli a ogni fotogramma che basterebbe fare ogni tanto
- Dove: giocatore.gd:365-366 (`get_visible_rect` e quota della telecamera in `_process`: cambia solo quando cambia la
  finestra); 437-440 (`colpi_rimasti("magia")` due volte, ognuna con `costo_magia()` = somma su tutto l'equipaggiamento più
  tre letture di Crescita, finché l'energia non è piena); 1451-1453 (`moltiplicatore_velocita()` chiamato più volte per
  passo, ogni volta con `Equipaggiamento.effetto` che scorre tutti i posti); 2108-2109 (`sacca_in` anche fuori dall'acqua);
  2029-2030 (`Suoni.imposta_sott_acqua` e `self_modulate` a ogni passo); 2198-2206 (`_libero` crea una forma nuova a ogni
  chiamata, e `_appiglio` la chiama a ogni passo in aria con una direzione); raccoglibile.gd:96-102 (per ogni oggetto a terra,
  a ogni passo: ricerca del giocatore e creazione del raggio prima di guardare la distanza)
- Cosa: nessuno è pesante da solo; insieme sono lavoro inutile a 60 passi al secondo.
- Certezza: certa
- Proposta: valori tenuti e ricalcolati su `Equipaggiamento`/`Crescita` cambiati (o una volta per passo); nel Raccoglibile
  guardare la distanza prima di creare il raggio; `sacca_in` solo se `sott_acqua`.

### P-05  Commenti che non dicono più il vero
- Dove: giocatore.gd:3-6 ("cambia_arma sceglie quale" tiro: ora cambia l'arma in mano), 1467 ("Lo usano medusa, reti": solo
  la medusa); armi.gd:102-103 (due righe di fila: "L'ascia da lancio solo con l'ascia a una mano" e "Anche la bipenne
  lancia"); proiettile.gd:37 (il commento del dardo mirato è finito su `_pos_prima`; appartiene a `pesante`, riga 29),
  17 (elenco dei tipi fermo a tre); controlli.gd:98 (due commenti sulla stessa riga: il secondo è del fantasma, riga 97);
  raccoglibile.gd:3-5 e 14 (mancano materiale, essenza e monete nell'intestazione)
- Certezza: certa
- Proposta: correggerli nella Grande Pulizia.

### P-06  Variabili dichiarate in mezzo alle funzioni
- Dove: giocatore.gd:81-83 (dentro il blocco delle costanti), 1459, 1482; raccoglibile.gd:78, 114-115; controlli.gd:220
- Cosa: si trovano con fatica; `permanente` e `attirato` sono usate prima di essere dichiarate nel file.
- Certezza: certa
- Proposta: portarle in testa con le altre.

### P-07  Cose usate solo dalle prove
- Dove: giocatore.gd:1788 (`trauma()`); raccoglibile.gd:114 (`attirato`); regia.gd:23 (`zoom_ora` letto solo da prove e
  dalla regia stessa); giocatore.gd:70 (`ORDINE_ARMI`: solo il bot)
- Cosa: usate solo dalle prove o dal bot (cercate in script, test, strumenti).
- Certezza: certa
- Proposta: lasciarle, segnate con un commento "per le prove".

### P-08  Doppioni fra giocatore e nemico
- Dove: giocatore.gd:2016-2048 e nemico.gd:886 (`_controlla_acqua` / `_controlla_acqua_nemico`: z, tinta, tuffo);
  giocatore.gd:1059-1078 e nemico.gd:1051, 1118 (issata dal bordo); giocatore.gd:1841-1909 e nemico.gd:1134 (scalata e colpo
  dalla parete); giocatore.gd:2222-2249 e nemico.gd:1265-1271 (separazione dei corpi); giocatore.gd:521-522, 2274-2276 e
  nemico.gd:2336 (schiacciamento e slancio dello sprite); giocatore.gd:2198-2206 (`_libero`) e i controlli di spazio del nemico
- Cosa: le stesse mosse d'ambiente scritte due volte con numeri vicini. Non ho letto `nemico.gd` per intero: i posti vengono
  dai nomi delle funzioni; chi rivede `nemico.gd` deve confermare quanto è davvero uguale.
- Certezza: probabile
- Proposta: funzioni statiche comuni solo per le parti senza stato (percorso dell'issata dato `da`, `a`, `k`; schiacciamento
  dello sprite; z e tinta in acqua). Il resto resta separato.

### P-09  Dove tagliare `giocatore.gd` (2486 righe)
- Dove: tutto il file
- Cosa: GDScript non divide una classe in più file; il taglio naturale è per nodi figli, come già `Regia`. In ordine di
  facilità: (1) scossa della telecamera (righe 190-195, 349-362, 1782-1789) dentro `Regia`, che ha già zoom e spostamento;
  (2) pozioni, stati ed effetti, fiasca (1417-1445, 1466-1520, 1560-1602, 2451-2486): toccano solo vita, stamina, energia;
  (3) armi a distanza (60-83, 1140-1415, 1928-1954): costanti, mira, `_tiro`, `_spara`, munizioni, ascia; (4) arrampicata,
  nuoto, respiro e colpo in stato (1801-2128), il blocco più legato al movimento: per ultimo.
- Certezza: certa
- Proposta: cominciare da (1) e (2), che non cambiano l'ordine dei passi in `_physics_process`.

### P-10  Animazioni e voci non usate dal gioco in `protagonista.json`
- Dove: arte/figure/protagonista.json: "salto", "aria", "appeso" e l'elenco `prove`
- Cosa: il gioco usa "arco" per il salto e "arrampica" da fermi; "salto", "aria", "appeso" restano solo per l'anteprima del
  menu (menu.gd:50, 55). La voce di prova "bevi" (clip "Consume") c'è ma la fiasca usa "usa" (vedi C-09).
- Certezza: certa
- Proposta: tenerle se l'anteprima serve; per la fiasca valutare la clip "Consume" quando si corregge C-09.
