# Roadmap di NonNarrato

Decisa da Vincenzo nella chat con Claude (27/11/2026). Chi lavora sul progetto (Claude Code, anche su GitHub con
"@claude") legge prima `CLAUDE.md` e questo file, e lavora **un punto per volta, una versione per punto**,
solo sul punto indicato nella richiesta. Prima di ogni lavoro grosso serve il "via" di Vincenzo: su GitHub il via
è la richiesta stessa che nomina il punto.

Riferimenti: **Dead Cells** come base (stesso metodo: modelli 3D trasformati in pixel art), **Blasphemous** per peso
e cupezza dei movimenti, **Prince of Persia** (il primo) per arrampicate e aggrappi.
Dispositivo più debole su cui deve girare bene: **Pixel 8 Pro**. Livelli in più per i dispositivi più potenti.
Si possono scaricare e installare risorse CC0 e librerie (solo licenze compatibili con un repository pubblico).

## Ordine di lavoro (riorganizzato il 29/11/2026, richiesta di Vincenzo: "senza saltare nulla")

Questo elenco è l'unico ordine da seguire. Contiene ogni punto ancora aperto di questo file, delle issue e delle note
delle versioni ("Restano"): niente di aperto deve stare solo nelle note o nella chat. Una riga = una versione (una riga
lunga può diventare più versioni, mai saltare). Una riga si spunta solo quando tutto ciò che dice è fatto, provato sul
computer, rivisto da critico (vedi `CLAUDE.md`) e controllato nel rapporto del Pixel; ciò che resta scoperto diventa una
riga nuova qui. Prima di ogni fase: Ricerca (dieci giri quando servono fonti nuove).

Perché quest'ordine: prima l'interfaccia e i difetti che falsano le prove; poi la partita completa del bot, che misura
tutto il resto; poi i difetti lasciati dalle revisioni e lo stile della stanza di prova; poi i sistemi (suoni, ambiente
come arma, intelligenza, crescita, mid boss, segreti, sogno) provati nella stanza di prova; solo alla fine il Mondo 1,
che li usa tutti (essenza, mid boss, frammenti di sigillo, stanze sfida, quaderni dei nemici). Rispetto alla coda del
28/11 cambiano due cose: i difetti dei rapporti vengono prima della partita completa del bot (navigatore e trappole la
falserebbero) e i punti 5-8 e 10 vengono prima del Mondo 1 (regola "una stanza perfetta, poi si cresce").

1. [ ] 11.4 HUD e tasti a schermo (issue #8 punto 1); poi commento e chiusura dell'issue #8 (il punto 2, magie imparate
   dagli NPC, è già nella fase 7.3).
2. [ ] 11.5 Difetti dei rapporti del Pixel e delle prove (elenco nella fase 11.5).
3. [ ] 11.3 Partita reale completa del bot; ciò che non raggiunge o non usa diventa una riga nuova qui.
4. [ ] 13.1 Difetti minori lasciati dalle revisioni della 0.1.48 e resto della 11.1 (armi e armature in mano).
5. [ ] 10.1 Atmosfera della stanza di prova e resto del punto 4 (sfondi su più strati, nebbia e polvere in movimento).
6. [ ] 10.2 Figure: posa in ginocchio, nemici che si dissolvono in cenere, luce di taglio.
7. [ ] 5.1 Suoni veri e musica che segue le azioni.
8. [ ] 5.3 Ambiente come arma.
9. [ ] 5.4 Rifiniture: accessibilità completa, adattamento a calore e batteria.
10. [ ] 6.1 Quaderno di regole per ogni personaggio.
11. [ ] 6.2 Nemici che si comportano da gruppo.
12. [ ] 6.3 Nemesi più profonde.
13. [ ] 6.4 Il protagonista impara.
14. [ ] 7.1 Essenza e livelli, fantasma del Non Narrato, fantasmi delle partite passate.
15. [ ] 7.2 Albero delle abilità, armi che si evolvono.
16. [ ] 7.3 Oggetti, effetti, magie (trovate o imparate dagli NPC), reliquie, altari; bottino per grado ("Ognuno lascia
    qualcosa") ed equilibrio della crescita.
17. [ ] 8.1 Mid boss La Penitenza.
18. [ ] 8.2 Segreti: frammento di sigillo d'esempio, mappa dei segreti, stanze sfida.
19. [ ] 8.3 Il sogno: statistiche, diario, meteo, il Dormiente che si agita, bot spettatore.
20. [ ] 9.0 Testi e dialoghi scritti (niente doppiaggio: si leggono, restano versi e suoni), introduzione del
    Non Narrato e del Dormiente: servono al Mondo 1 (Glauco, "si racconta che", indizi dei frammenti).
21. [ ] 13.2 Regole e controlli automatici di composizione per le stanze nuove, poi 12.1 Mondo 1, base.
22. [ ] 12.2 Livello 1 "Messina delle 5:20" e Le Sirene.
23. [ ] 12.3 Livello 2 "La riva del miraggio" e Fata Morgana.
24. [ ] 12.4 Livello 3 "Chianalea e la Rupe" e Scilla.
25. [ ] 12.5 Livello del boss "Sotto Capo Peloro" e Colapesce.
26. [ ] 12.6 "Il gorgo di Cariddi" e L'Olandese Volante.
27. [ ] Dopo il Mondo 1, solo col sì di Vincenzo punto per punto (punto 9): mondi 2-6 coi loro mid boss, boss e boss
    segreti, Il Sogno e Il Dormiente con il finale a scelta, boss preparati e alleanze, NPC con memoria, predisposizione
    del salvataggio nel cloud.
28. [ ] Solo quando Vincenzo lo decide: nome definitivo del gioco e del repository (oggi provvisori) e pubblicazione
    vera sul Play Store con una chiave segreta (mai la chiave di prova).

Sempre attivi, fuori dalle righe: le issue nuove entrano in questo elenco in ordine di numero (prima si controlla che il
punto non ci sia già); a ogni versione si leggono i rapporti nuovi del Pixel e ciò che mostrano entra nella 11.5 o in una
riga nuova; la Odin resta esclusa dalle prove finché Vincenzo non dice altrimenti. Mai provato: i tasti fisici di un
controller vero (sulla Odin solo tastiera simulata e tocco): si provano appena Vincenzo riammette la Odin o collega un
controller al Pixel.

## 1. Ombre giuste, senza coni neri — fatto (0.1.31 corpi, 0.1.32 muri e pilastri)
Oggetti, personaggio e nemici devono avere di nuovo un'ombra (dalla 0.1.28 erano state tolte: errore).
Corte e sfumate, dai piedi, dalla parte opposta alla torcia più vicina, più deboli lontano dalla luce.
Niente coni neri lunghi che partono dalle torce e attraversano il muro.

## 2. Regola: si corregge il difetto, non si toglie ciò che funziona — fatto (0.1.32)
Scriverla in `CLAUDE.md` (fatto il 27/11/2026) e rispettarla: prima di togliere qualcosa ci si chiede se il
problema è la cosa o solo il difetto, e si confronta con Dead Cells e Blasphemous. Si toglie solo se lì non c'è.

## 3. Movimenti fluidi e naturali per tutti — fatto (0.1.34 e 0.1.35)
Personaggio (lo stesso del bot) e ogni tipo di nemico. Oggi l'arrampicata sembra "Pinocchio, un burattino".
- piedi che non scivolano: camminata, corsa, nuoto e salita al passo con lo spostamento vero;
- niente scatti tra un'azione e l'altra (fermarsi, girarsi, attaccare, atterrare, rialzarsi, aggrapparsi,
  scavalcare in cima, lasciarsi andare): pose di passaggio;
- peso: preparazione prima di salti e colpi, ritorno dopo, corpo che si piega e oscilla;
- arrampicata: ciclo più lungo, mano e piede opposti insieme, spinta a ogni presa;
- controllo con foto fotogramma per fotogramma, confrontate con i riferimenti.

Fatto nella 0.1.34 (lavoro della 0.1.33, uscito con la compilazione 34): tutte le animazioni ad almeno 24 fotogrammi
al secondo (personaggio e nemici, stesse durate); corsa e camminata al passo con lo spostamento; salto ad arco guidato
dalla velocità con sospensione in cima; spigoli scansati; inclinazione nello slancio e nella frenata; issata dal bordo
(appeso, trazione, ginocchio, in piedi); nemici che partono e frenano senza scatti, senza passettini sul posto.
Resta: ciclo dell'arrampicata (più lungo, mano e piede opposti, spinta a ogni presa), nuoto al passo, pose di passaggio
(girarsi, attaccare, atterrare, rialzarsi, lasciarsi andare), preparazione e ritorno di salti e colpi.

Fatto nella 0.1.35: arrampicata con un ciclo vero (mano e piede opposti, spinta a ogni presa, mani ferme sulla roccia),
pose di passaggio fra tutte le azioni del personaggio, mezzo giro di personaggio e nemici, slancio e schiacciamento nei
salti, nuoto al passo.

## 4. Grafica di qualità più alta — quasi fatto (resta la riga 5 dell'ordine)
"Sembra ancora tutto fatto male": più accattivante e di qualità.
- personaggi e nemici più dettagliati (modelli CC0 migliori, per esempio Quaternius), più pixel per figura;
- animazioni da archivi gratuiti di motion capture (aiutano anche il punto 3);
- ambienti più ricchi: sfondi su più strati, pietre, muri e decorazioni curati;
- luce e atmosfera: bagliore di fiamme e magie, nebbia e polvere in movimento, raggi di luce, colori più cupi e
  uniformi, le ombre del punto 1;
- livello "ultra" per i dispositivi sopra il Pixel.
A tappe: una versione per passo, Vincenzo controlla sul Pixel prima di andare avanti.

Tappa 1 fatta nella 0.1.36: bagliore di fiamme e magie, raggi di luce dalle finestre con la polvere, colori del film,
livello "ultra".
Tappa 2, prima parte, fatta nella 0.1.37: personaggio e nemici in doppia definizione (il doppio dei pixel), mondo
disegnato al doppio in "alta" e "ultra", fogli ritagliati.
Decisione di Vincenzo (27/11/2026, dopo le foto di confronto): stile Quaternius con proporzioni vere per tutto il
gioco, coerente e omogeneo, con la libreria più ampia possibile (siti CC0 aperti: vedi CLAUDE.md).
Tappa 2, seconda parte, fatta nella 0.1.38: il Non Narrato col corpo Quaternius, vestiti modulari, mantelli generati,
animazioni UAL e KayKit adattate. Tappa 2, terza parte, fatta nella 0.1.39: i nemici con gli stessi pezzi e le stesse
animazioni del protagonista (sepolto risorto, mago, balestriere, bestione incappucciato, ghoul). Pipistrello e mimic
restano: il mimic nasce dal forziere e cambierà con gli ambienti. Tappa 2, quarta parte, fatta nella 0.1.40: armi, scudi, elmi, pozioni, pipistrello e munizioni dalle fonti CC0 verificate
(dieci giri di ricerca). Tappa 2, quinta parte, fatta nella 0.1.41: gli ambienti (muri, pavimenti, colonne, casse, barili,
forzieri e mimic, torce, bracieri, montacarichi, leve e balestre murate) e gli arredi (catene, gabbie, lampadario, stendardi,
libri, statua, sarcofago, ossa, rocce, monete, edera). Restano a forme semplici le grate, gli spuntoni e la sega del pendolo (rifatti coi materiali da cripta e i modelli veri
nella 0.1.47 e nella 0.1.48).
Resta (riga 5 dell'ordine): sfondi su più strati (oggi c'è uno strato `Parallax2D` lontano: controllare se basta o se
servono più strati a profondità diverse, come Dead Cells), nebbia e polvere in movimento dove mancano. Animazioni da
archivi gratuiti di motion capture: fatte con le clip UAL di Quaternius (0.1.38).

Spada capovolta (issue #1, priorità): corretta nella 0.1.42. Spade, pugnali e bacchetta si tengono dal manico, il verso
della punta è scritto per ogni arma e una prova automatica controlla armi e armature.

---

Punti dal 5 al 9: comando di Vincenzo del 28/11/2026 (issue #1, "riferisci"). Regola "una stanza perfetta, poi si
cresce": prima tutto nella stanza di prova; mondi veri, boss dei mondi, NPC e storia vengono dopo la base. Dove una cosa
esiste già in parte (trappole, accessibilità, nemesi, calore, vibrazione) si completa e si migliora, non si rifà.
Prima di ogni fase: impegno, modello, Ricerca (dieci giri quando servono fonti nuove) e il "via" di Vincenzo.

## 5. Combattimento che si sente
- Fase 5.1, suoni veri: pacchetti CC0 (per esempio Kenney) per colpi, passi, ossa, acqua, al posto di quelli fatti al
  computer; musica che segue le azioni (tamburi sui colpi riusciti, suono grave quando si è quasi morti).
- Fase 5.2, colpi (FATTA nella 0.1.43): parata al momento giusto che apre la guardia (Blasphemous), colpi caricati con la luce che cresce e
  sfondano le difese, esecuzioni sui nemici storditi, schizzi e scintille diversi per ossa, pietra e legno, barcollare
  diverso secondo l'arma, vibrazione sul Pixel per colpi, atterraggi e danni (c'è già: completare), telecamera da regista
  (zoom sui colpi forti, rallentatore sull'ultimo nemico dell'ondata, inquadratura larga nelle stanze grandi).
- Fase 5.3, ambiente come arma: trappole usate contro i nemici (spuntoni, lame, pavimenti che crollano: già li feriscono,
  completare), colpo critico al nemico spinto in acqua, sugli spuntoni o giù da una piattaforma, torce che si spengono con
  colpi o acqua (al buio si vede meno, nemici compresi).
- Fase 5.4, rifiniture: accessibilità completa (daltonismo, sottotitoli dei suoni, mira assistita, velocità: c'è già in
  parte), adattamento al telefono senza scatti con calore o batteria bassa (c'è già: completare).

## 6. Intelligenza e memoria di tutti
- Fase 6.1, quaderno di regole: dal bot di Minecraft le regole scritte dopo ogni scontro ("contro questo giocatore la
  schivata a sinistra fallisce"), rilette e usate la volta dopo; dal Nemesis System memoria personale, rancori, cicatrici,
  crescita. Un quaderno per ogni personaggio (protagonista, nemici semplici, più avanti mid boss, boss, NPC), mai
  cancellato, unito alla `Memoria` di adesso. Senza eccezioni (issue #4): nemici semplici, mid boss, boss, boss segreti,
  il Sogno, il Dormiente e più avanti gli NPC, ognuno col suo quaderno e la sua storia con chi gioca.
- Fase 6.2, nemici che si comportano da gruppo: arciere indietro mentre lo scheletro blocca, mago che cura i feriti, paura
  (i deboli soli o feriti scappano e tornano con rinforzi), osservatori che scappano a "riferire", rivalità (chi è stato
  abbandonato non protegge il compagno).
- Fase 6.3, nemesi più profonde: prede che diventano predatori (chi ti uccide più volte sale di grado, cambia aspetto,
  diventa mini-boss con nome e cicatrice), vendette su misura (arma che contrasta la tua, evita il fuoco se l'hai bruciato),
  ferite che restano (protezione o meno uso della parte colpita, cicatrici visibili), leggende di chi gioca (dopo imprese
  rare alcuni nemici scappano al primo sguardo).
- Fase 6.4, il protagonista impara: contro i nemici battuti spesso colpisce un po' più forte e legge prima i loro
  attacchi; il gioco mostra, senza numeri, quali mosse di chi gioca sono prevedibili.

## 7. Crescita del protagonista
Obiettivo: nemici intelligenti e duri, il gioco non si finisce alla prima partita, ma chi gioca cresce e combatte alla pari.
- Fase 7.1, essenza e livelli: essenza dai nemici (di più da nemesi e boss), livelli e punti in vita, forza, agilità,
  resistenza, mente. Alla morte restano livelli, statistiche, abilità, magie e miglioramenti fissi; si perdono pozioni,
  reliquie, potenziamenti temporanei ed essenza non spesa, che resta dove si è morti: ritrovata, si recupera tutta oppure
  si libera il fantasma del Non Narrato (forza in proporzione all'essenza, combatte con lo stile imparato dalle partite e
  dal bot, si può tenere da parte e chiamare dopo, per esempio contro il boss). Anche i fantasmi delle partite passate
  (issue #1, idea D19, che rimanda alla parte C): sagoma pallida che si dissolve in polvere, come nella guida di stile.
- Fase 7.2, albero delle abilità: rami guerriero, cacciatore con l'arco, mistico, acrobata, mescolabili; armi che si
  evolvono con l'uso (mosse nuove).
- Fase 7.3, oggetti: armature ed elmi con effetti sul combattimento (dal 25/11/2026 sono solo aspetto), più armature
  ed elmi dai pacchi CC0 verificati; armi e armature migliorate coi materiali dei nemici, effetti (fuoco, sanguinamento, veleno), magie
  trovate o imparate dagli NPC (issue #8) che crescono con l'uso, reliquie a scelta che cambiano le regole del sogno (Hades), altari del patto (vita
  massima in cambio di un potere forte).
- Ognuno lascia qualcosa (issue #4): nemici deboli sempre un po' di essenza (pozioni, munizioni e oggetti restano ai
  nemici forti, come dalla 0.1.19); mid boss essenza, materiali per armi e armature e una reliquia del suo tema (le Sirene:
  amuleto che confonde i nemici); boss del mondo tanta essenza, un'arma o armatura unica della sua leggenda, una magia nuova
  e il sigillo rotto; boss segreti un oggetto leggendario unico, più forte di tutto il resto, e una pagina segreta del diario
  sul Dormiente; il Sogno e il Dormiente il finale (il Dormiente anche qualcosa per la partita dopo: modalità più difficile o
  aspetto speciale); le nemesi più della loro versione normale, e meglio quanto più tornano e crescono.
- Equilibrio: più si cresce, più i nemici si adattano; il gioco non diventa mai facile, ma la crescita si sente.

## 8. Il livello di prova completo
- Fase 8.1, mid boss alla fine della quarta ondata: **La Penitenza** (issue #4), un cavaliere in ginocchio che non ha mai
  finito la sua leggenda, riflesso del Non Narrato. Nella stanza di prova c'è solo lui.
- Fase 8.2, segreti: un esempio del sistema dei boss segreti (un frammento di sigillo nascosto con il suo indizio e una
  porta segreta che si accende), mappa dei segreti che si disegna esplorando e segna i muri sospetti, stanze sfida (a
  tempo, senza danni, solo con l'arco) con ricompense rare.
- Fase 8.3, il sogno: statistiche di fine sogno (come sei morto, chi ti ha ucciso, cosa hanno imparato i nemici), diario
  del Non Narrato che si scrive da solo, meteo dei sogni (nebbia, pioggia, sangue, silenzio), il Dormiente che si agita
  (più resti, più il mondo trema e arrivano nemici strani), bot spettatore (replica accelerata con le scritte delle sue
  decisioni).

## 9. Dopo la base: mondi, boss, NPC (issue #4 del 28/11/2026: precisa e sostituisce l'issue #1 su boss e mondi)
- Fase 9.0, testi e storia (decisioni del 25/11/2026: narrativa nuova da zero, tono lovecraftiano, niente doppiaggio,
  finale a scelta): riquadro dei dialoghi e delle scritte nello stile dell'interfaccia (punto 10), versi e suoni al posto
  delle voci, introduzione del Non Narrato che rinasce nei sogni del Dormiente, frammenti della storia e indizi scritti.
  Il finale a scelta arriva con Il Sogno e Il Dormiente.
- Struttura: **6 mondi**, ognuno con un ambiente diverso; ambiente, nemici, suoni e colori rispecchiano il suo boss. Ogni
  mondo ha **3 livelli e un livello del boss**; ogni livello finisce con un **mid boss** (3 per mondo, 18 in tutto). Ogni
  boss sconfitto rompe un **sigillo** (6). Più avanti si possono aggiungere livelli (Vincenzo aveva pensato a 6 per mondo:
  36 mid boss diversi sarebbero troppi da curare bene e la partita di un roguelike deve restare corta).
- Boss e mid boss sono leggende e folklore, italiani e stranieri, corrotti dal Dormiente: ognuno passa da una **virtù** a un
  **vizio** e si presenta anche col nome del concetto ("Colapesce, la Schiavitù"). Aspetto e combattimento: guida di stile
  (punto 10).
- Mondi, mid boss e boss (virtù → vizio):
  1. **Lo Stretto sommerso** (acqua, nuoto, relitti): Le Sirene (Consolazione → Inganno), Fata Morgana (Speranza →
     Illusione), Scilla (Protezione → Ferocia); boss **Colapesce** (Dovere → Schiavitù).
  2. **Il Bosco che non finisce** (alberi, nebbia, sentieri che cambiano): Il Linchetto (Gioco → Tormento), Il Leshy
     (Custodia → Smarrimento), Il Lupo Mannaro (Forza → Furia); boss **Baba Jaga** (Saggezza → Fame).
  3. **La Città dei vicoli** (case, tetti, sotterranei di Napoli): La Bella 'Mbriana (Protezione → Gelosia), La Befana
     (Generosità → Rapina), Krampus (Giustizia → Crudeltà); boss **Il Munaciello** (Fortuna → Inganno).
  4. **I Castelli caduti** (rovine, sale vuote, fantasmi): Azzurrina (Innocenza → Rancore), La Banshee (Avvertimento →
     Silenzio), Il Dullahan (Messaggero → Condanna); boss **La Dama Bianca** (Fedeltà → Rimpianto).
  5. **La Notte delle streghe** (Benevento, noce delle janare, buio): La Janara (Guarigione → Maleficio), Il Babau (Monito →
     Paura), La Lamia (Bellezza → Invidia); boss **La Llorona** (Amore materno → Vendetta).
  6. **Le Miniere d'oro** (caverne, cristalli, tesori): Il Salvanel (Insegnamento → Beffa), I Coboldi (Lavoro → Avarizia),
     Pietro Barliario (Conoscenza → Ego); boss **Fáfnir** (Custodia → Avidità).
- Fuori dai mondi: final boss **Il Sogno** (il Dormiente visto attraverso i suoi incubi: finale normale); secret final boss
  **Il Dormiente**, sveglio (finale vero), che si apre battendo tutti e 6 i boss segreti.
- Modello di boss completo, **Colapesce, la Schiavitù**: regge per sempre la colonna della Sicilia, e il Dormiente l'ha
  riscritto (non per amore ma perché non sa più fare altro). Aspetto: altissimo, nero e consumato dal sale, colonna spezzata
  legata alla schiena, maschera di corallo spaccata, un solo accento azzurro abisso. Arena: cripta allagata a metà, acqua
  che sale e scende (nuoto, respiro, pilastri da scalare). Fasi: "Il ritmo" (attacchi a tempi perfetti), "Il peso" (posa la
  colonna e il soffitto crolla), "L'abisso" (arena allagata, si combatte sott'acqua). Nemesi: se schivi sempre uguale cambia
  il ritmo proprio lì; se l'hai battuto in acqua, alla rivincita tiene l'acqua bassa. Ricompensa: "la Colonna" (arma
  pesantissima che spezza le difese) e una pagina del diario.
- Boss segreti, uno per mondo: in ognuno dei 3 livelli una stanza segreta con un **frammento di sigillo** (livello 1 dietro
  un muro da rompere, livello 2 in un passaggio sommerso o in cima a una parete da scalare, livello 3 in fondo a una stanza
  sfida), ognuno con un indizio scritto (filastrocca o leggenda). La porta del boss segreto sta nell'arena del boss del
  mondo, sigillata e visibile dal primo scontro; a ogni frammento si accende un simbolo; con 3 frammenti, battuto il boss
  del mondo, porta a un'area segreta in fondo al mondo. Sono leggende più oscure del boss del loro mondo:
  L'Olandese Volante (Ritorno → Ossessione), Il Re degli Elfi (Richiamo → Rapimento), Il Golem (Difesa → Distruzione),
  Il Re Pescatore (Custodia → Rovina), La Masca (Saggezza → Malocchio), Re Laurino (Bellezza → Rancore), nell'ordine dei mondi.
- Boss preparati (leggono le regole imparate dai nemici del loro mondo), alleanze fra boss (un boss segreto lasciato in vita
  compare nello scontro del mondo dopo).
- NPC con memoria: mercanti (prezzi che cambiano se torni spesso), missioni (sanno se li hai traditi), NPC salvati che
  aiutano contro un boss, voci di corridoio su chi ti dà la caccia, mercante della nemesi che vende informazioni.
- Salvataggio nel cloud fra dispositivi: per ora solo predisposizione (la Odin non si considera).

## 10. Guida di stile (issue #2, decisione di Vincenzo del 28/11/2026)
Riferimento: 52 brevi clip dark fantasy mandate da Vincenzo (non nel repository e mai da mettere: sono di altri). Solo
ispirazione: niente copie, niente personaggi riconoscibili. Vale per tutti i punti, dal 5 in poi.
- Cosa hanno in comune: quasi in bianco e nero (34 su 52) o con un solo colore dominante (blu notte, arancio di fuoco,
  qualche fiamma verde malata o rosa); buio quasi totale, contrasto forte, luce di taglio sui bordi dell'armatura, figure
  lette dalla sagoma; movimento lento e solenne (mantelli, capelli, cenere, neve, braci, corvi); tono sacro e decaduto,
  lutto, penitenza, regalità corrotta, silenzio.
- Nel gioco (pixel art a circa 640x360: si traducono colori, sagome e luce, non il fotorealismo):
  - ambienti: base grigia desaturata e un solo colore d'accento per zona o per meteo dei sogni (blu notte, arancio fuoco,
    verde malato per il Dormiente); nebbia a strati, rovine, campi di spade conficcate, corvi, cenere che cade;
  - protagonista: armatura scura e logora con mantello, sagoma leggibile, luce di taglio dalle normali; posa in ginocchio
    appoggiato alla spada per la rinascita, il riposo e la schermata iniziale;
  - bot: stesso stile del protagonista; come fantasma (dell'essenza, delle partite passate) sagoma pallida che si dissolve
    in polvere;
  - nemici: cavalieri caduti in armatura pesante e figure incappucciate; morendo si dissolvono in cenere o polvere;
  - boss, mid boss e boss segreti ("leggende corrotte"): corone di spine o di punte, maschere di pietra spaccata, aureole
    spezzate, fiamme di colore innaturale (verde, rosa);
  - NPC: figure velate o incappucciate, penitenti e pellegrini, sagome tranquille e palette più calda (una candela, una
    lanterna) per distinguerli dai nemici;
  - interfaccia e titolo: nero, argento consumato, un solo colore d'accento, scritte sobrie;
  - suoni e musica: bordoni gravi, cori lontani, campane, archi bassi, metallo che stride, vento, braci; il silenzio come
    strumento (la musica sparisce prima dei momenti forti); solo CC0 o generato nel codice;
  - particelle: cenere, braci, neve, corvi, polvere di dissoluzione, legate a `Dispositivo.profilo`.
- Fase 10.1, atmosfera della stanza di prova: tinta d'accento per zona (cripta, galleria, sotterraneo), desaturazione dei
  colori del film, cenere e corvi, interfaccia e titolo in nero e argento.
- Fase 10.2, figure: posa in ginocchio (rinascita, titolo), nemici che muoiono dissolvendosi in cenere, luce di taglio più
  marcata sui bordi delle armature. Le figure dei boss e degli NPC vanno con i punti 8 e 9.
- Controllo: a ogni versione grafica, foto confrontate con questa guida (vedi CLAUDE.md, controllo da giocatore).

## 11. Proporzioni, coerenza, partita completa del bot (issue #3, comando di Vincenzo del 28/11/2026)
- Fase 11.0, difetti visti da Vincenzo sul Pixel con la 0.1.43 (issue #7 parte A) — FATTA nella 0.1.45:
  rettangoli neri pieni sullo schermo (sotterraneo, acqua, bordo sinistro della sala sopra: trovare la causa vera, le
  sagome in primo piano non si tolgono); oggetti sovrapposti o sospesi (sala del montacarichi: forziere aperto nel vuoto,
  due bracieri sopra lo stendardo, mensola delle pozioni attaccata alla porta; sala con le mensole: cespuglio sullo
  stendardo, barili e candelabro ammassati, forziere tagliato dal bordo); tasto del cambio d'arma "Frecc" tagliato; tasti
  a schermo sopra nemici e oggetti importanti. Controllo fisso: foto di ogni zona anche a 1496x672 e prova automatica in
  `test/prova.gd` per oggetti sovrapposti o sospesi, rettangoli neri, testi dei tasti tagliati, nemici sotto i tasti.
- Fase 11.1, proporzioni — FATTA nella 0.1.45 (scala unica e prova automatica; restano da guardare armi e armature in mano: fase 13.1, riga 4 dell'ordine): una scala di riferimento unica (per esempio l'altezza del
  protagonista in pixel) scritta in `CLAUDE.md`; controllo di tutto ciò che esiste (protagonista, nemici, armi, armature,
  casse, barili, forzieri, pozioni, porte, leve, piattaforme, pareti, arredi) con foto affiancate alla stessa scala e foto
  nella stanza vera; prova automatica in `test/prova.gd` con tolleranze dichiarate per tipo. Il comportamento non cambia:
  se una misura tocca il gioco (collisioni, salti, scavalchi, navigatore del bot) si corregge anche quello e si riprova tutto.
- Fase 11.2, armonia — FATTA nella 0.1.46 (doppia definizione per tutto, colori dei nemici di nuovo applicati, legno, edera,
  statua, stendardi e ossa nella stessa famiglia, prova automatica): stessa palette, stessa luce, stesso dettaglio, stessi contorni, stessa densità di pixel per tutto; a
  ogni versione grafica una tavola di confronto di ciò che è stato toccato accanto al resto, e si corregge ciò che stona
  (la voce è nel controllo da giocatore di `CLAUDE.md`).
- Difetti visti da Vincenzo con la 0.1.46 (Odin) — CORRETTI nella 0.1.47: leva e trappole fuori stile, sovrapposizioni di
  statua, scudo, stendardi ed edera, muro rotto a macchia, toppe di mattoncini nel sotterraneo.
- Fase 11.4, revisione completa dell'HUD (issue #8, comando di Vincenzo del 28/11/2026), nello stile della guida
  (nero, argento consumato, un solo accento, scritte sobrie) e leggibile su ogni schermo: vita, stamina e respiro coerenti
  fra loro (stessa zona, stesso stile, perdita ben visibile); icone col numero al posto dei testi in alto a sinistra
  ("Sogno", munizioni) e arma scelta evidenziata con eleganza; tasti a schermo rivisti (dimensioni, posizioni, icone al
  posto delle scritte se restano leggibili; scritte intere e trasparenza sopra i nemici già fatte nella 0.1.45); scritta
  del bot meno invadente; messaggi, didascalie e scritte del forziere nello stesso stile e senza sovrapposizioni;
  leggibile al buio, sott'acqua, nella nebbia, con luci forti e a 1496x672; impostazioni per dimensione e trasparenza di
  HUD e tasti, col ritorno ai valori consigliati; foto di tutto l'HUD in ogni situazione e prova automatica (testi non
  tagliati, niente sovrapposizioni, tasti dentro lo schermo). Nessuna informazione di oggi va tolta.
- Fase 11.3, partita reale completa del bot, dopo le prove tecniche: dal titolo e da un sogno nuovo, senza scorciatoie né
  aiuti che un giocatore non ha; tutti i nemici di tutte le ondate (e il mid boss quando ci sarà); esplora tutto (zone,
  sotterraneo, acqua, pareti, segreti, strutture da rompere) e usa tutto (leve, piastre, forzieri e mimic, casse, bracieri,
  porte, pozioni, armi); finisce a sogno completato o alla morte vera (e ricomincia come un giocatore); il rapporto dice
  cosa ha visto, usato, saltato e perché, blocchi, errori, FPS, tempo totale. Ciò che non raggiunge o non usa è un difetto
  da correggere. Restano le regole: nemici mai in pausa, memoria mai cancellata.
- Rapporti letti a ogni versione: regola scritta in `CLAUDE.md` (fatto il 28/11/2026).
- Fase 11.5, difetti dei rapporti e delle prove (raccolti il 29/11/2026 dai rapporti del Pixel della 0.1.41 e della
  0.1.49 e dalle compilazioni 48 e 49):
  - scatti di 130-148 ms a ogni cambio di stanza e di prova (in ogni fase del bot sulla 0.1.49) e all'avvio; avvio e
    cambio di qualità a 47 FPS medi;
  - navigatore del bot: punto di stacco corretto avanti e indietro (pavimento>p4 e pavimento>terrazza, ±18 px); 314
    passaggi falliti e 14 errori ripetuti in un giro della 0.1.49;
  - trappole della galleria prese troppo spesso dal bot (8 colpi e 14 attese sulla 0.1.49): capire se sbaglia il bot o se
    pendolo e spuntoni non si leggono bene anche per chi gioca, e correggere la causa;
  - morti impreviste del bot: mimic nella galleria (x 1531) e mago della cripta (x 654-670, due volte) sulla 0.1.49;
    scheletro veterano e mago fra x 740 e 760 sulla 0.1.41;
  - esiti mancati nella partita libera: "il forziere ridà le frecce finite" (0.1.41 e 0.1.49), "spinge la cassa giù dalla
    balconata" (0.1.49);
  - evento "aggiornamento riuscito" vecchio nel rapporto (sulla 0.1.49 diceva 0.1.46 → 0.1.48): lo stato
    dell'aggiornamento non si aggiorna a ogni installazione;
  - prove instabili che fanno fallire la compilazione su GitHub: "colpi" e "sotterraneo" disturbate dai nemici
    (compilazione 48 rilanciata);
  - ricontrollare nemici che camminano sul posto (0,5 s al massimo sulla 0.1.49: dentro il limite) e corpi sovrapposti
    (0 s), perché sono stati difetti veri nelle versioni passate.
  - le cinque foto del Pixel citate nell'issue #7 parte A non sono mai state trovate su Drive (i difetti sono stati
    corretti dalla descrizione e ora li controllano le prove automatiche): confrontarle col gioco quando Vincenzo le manda.
  Corretto nella 0.1.44: errore Vulkan "Attempted to free invalid ID".

## 12. Mondo 1, "Lo Stretto sommerso" (issue #7 parte B, comando di Vincenzo del 28/11/2026)
Si costruisce davvero solo questo mondo; gli altri cinque restano progetti (punto 9). Parte dopo le righe 1-20 dell'ordine di
lavoro (punti 5-8, 9.0, 10, 11 e 13.1). Progetto completo nell'issue #7 (parte B): va letto prima di ogni fase. Testi scritti da zero; protetti e da
non copiare né citare per nome: Calvino, D'Arrigo, Maria Costa, registrazioni di Lomax e Carpitella, Pirati dei Caraibi,
One Piece. Il terremoto del 1908 solo come atmosfera di lutto, niente vittime riconoscibili.
- Fase 12.1, base del mondo: Cariddi come motore dell'acqua (tre respiri per ciclo che alzano e abbassano l'acqua in tutto
  il mondo, con avviso chiaro e sacche d'aria), accento azzurro abisso, nemici deboli (annegati con le reti, mirmidoni-pesce
  spada, rais e tonnaroti spettrali, Marabbecca delle cisterne, pesci abissali con la lanterna, granchi di ossa, meduse,
  marinai fantasma), essenza dai nemici deboli. Grafica dai pacchi CC0 Kenney Pirate/Watercraft Kit e Quaternius Pirate Kit
  (licenze ricontrollate prima di usarli).
- Fase 12.2, livello 1 "Messina delle 5:20" (la terra trema, poi l'onda: "quando trema, salgo"; frammento della colonna sana
  dietro un muro da rompere) e mid boss **Le Sirene** (tre sorelle donne-uccello velate, entrata scaglionata, resistere alla
  trazione le stordisce; reliquia "La Cera di Ulisse").
- Fase 12.3, livello 2 "La riva del miraggio" (piattaforme vere e finte: solo le vere si specchiano; frammento nel passaggio
  sommerso sotto un palazzo-miraggio) e mid boss **Fata Morgana** (tre sassi che segnano le piattaforme vere, solo la vera ha
  il riflesso, "il rifiuto di Ruggero"; reliquia "Il Sasso di Morgana").
- Fase 12.4, livello 3 "Chianalea e la Rupe" (marea nei vicoli, faro a intervalli; frammento nella "Camera della Morte",
  stanza sfida della tonnara) e mid boss **Scilla** (Innocenza → Ferocia, grotta verticale, teste che ringhiano prima del
  morso e mai fuori schermo; Glauco NPC).
- Fase 12.5, livello del boss "Sotto Capo Peloro" (colonna sana, scheggiata, rotta che brucia) e boss **Colapesce** (il
  ritmo: coppa, corona, anello; il peso: cambio di spalla; l'abisso: fuoco rosso e sacche d'aria; il colpo finale lo libera;
  lascia "La Coppa di Federico" o "La Spalla di Cola", una magia d'acqua e il primo sigillo).
- Fase 12.6, area segreta "Il gorgo di Cariddi" e boss segreto **L'Olandese Volante** (ponte che beccheggia a ritmo
  regolare, il giuramento che ferma il tempo, duello sull'albero maestro; lascia "Il Giuramento del Capo").
- Dettagli dell'issue #7 parte B da non perdere (oltre a leggerla tutta prima di ogni fase): il mimic cambia aspetto
  col mondo; "le lenticchie che affiorano" segnalano le stanze segrete sommerse; il grande fico sullo scoglio di Cariddi
  segna la stanza segreta; Cariddi nel livello del boss e nell'area segreta diventa un gorgo vivente da evitare; il rais
  comanda gli altri e va battuto per primo, i tonnaroti chiudono le porte; la Marabbecca si presenta con "si racconta che";
  Sirene: si resiste alla trazione tenendo un tasto "àncora"; Fata Morgana: copie di lei, solo la vera ha il riflesso
  nell'acqua, e la piazza di cristallo che si frantuma fra le fasi; Scilla: le sei teste sono sei vittime e tagliandone una
  si libera un marinaio fantasma, una testa che manca il morso resta fuori ed è la finestra per colpirla; Colapesce e
  l'Olandese lasciano anche una pagina del diario (segreta per l'Olandese); coralli e meduse da OpenGameArt CC0 o fatti
  con forme semplici e shader luminoso.
- Suoni e musica originali (idee: cialoma della tonnara, marranzano, bordone di zampogna, cantilena dei pescatori di pesce
  spada da Pitrè); suoni CC0 verificati uno per uno (elenco nell'issue #7); mai Sonniss né solo CC-BY.
- Regole di combattimento per il telefono (valgono per ogni boss): ogni attacco con segnale visivo e suono propri, segnali
  lunghi (circa mezzo secondo) al centro o in alto lontano dai pollici, mai più di due minacce attive, niente colpi
  impossibili da evitare né fasi lunghe senza poter colpire, acqua che sale sempre avvisata con una sacca d'aria, solo
  azioni a un tocco, punti di ripresa fra le fasi lunghe, la nemesi anticipa la schivata preferita sempre con un segnale.

## 13. Difetti rimasti dalle revisioni da critico (raccolti il 29/11/2026)
- Fase 13.1, oggetti e arredi (segnalati come minori nella 0.1.48 e mai corretti): sarcofago ancora liscio; piattaforma
  del montacarichi che in basso entra nel pavimento; staffe degli stendardi troppo chiare e tutte uguali; libreria con libri
  tutti uguali; segni della tavoletta dei bracieri ancora troppo colorati; base della statua poco netta; dardi sulla mensola
  troppo scuri; chiodi delle assi troppo regolari; candele del lampadario spente; forzieri poco leggibili al buio; mattoni
  crepati da rifare nella texture del muro; zone del sotterraneo ancora vuote. Con questi, il resto della fase 11.1: foto
  ingrandite di ogni arma e di ogni pezzo d'armatura in mano e indossato, fotogramma per fotogramma, guardate una per una,
  e prova automatica per ciò che si può misurare.
- Fase 13.2, composizione (rimandata al Mondo 1 da Vincenzo il 29/11/2026, quando ha scelto di pubblicare la 0.1.49): muri
  e pilastri che scendono dalla volta sopra i passaggi; cunicolo basso sotto la terrazza; lesene del muro di fondo poco
  leggibili; pareti grandi e vuote; raggi di luce dall'alto senza una finestra in vista; acqua con i bordi dritti. Prima
  della 12.1 diventano regole scritte e controlli automatici in `test/prova.gd` per ogni stanza nuova; nella stanza di
  prova si correggono quando la si tocca per i punti 8.1-8.3.
