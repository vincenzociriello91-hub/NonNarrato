# Issue #7: Riferisci 5+6 unite (28/11): difetti del Pixel, regole nuove, Mondo 1 "Lo Stretto sommerso"

Copia fedele dall'issue #7 di GitHub (closed, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Issue unica che riunisce le issue #5 e #6, su richiesta di Vincenzo (28/11/2026). I testi sono quelli delle due issue, senza cambi. Le issue #5 e #6 sono chiuse come unite qui.

Ordine di lavoro: prima la **parte A** (dall'issue #6: difetti visti sul Pixel, priorità insieme alle proporzioni dell'issue #3, e le due regole nuove), poi la **parte B** (dall'issue #5: Mondo 1, che parte dopo le priorità in coda). Vale la regola contro i doppioni (prima si guarda `ROADMAP.md`).

Nota: l'issue #6 diceva che l'issue #3 era ancora aperta. Ora è chiusa, con il resoconto punto per punto.

---

# Parte A (ex issue #6): quadrati neri, oggetti sovrapposti, tasti; riferimenti da internet; siti bloccati

Comando di Vincenzo dalla chat di dialogo ("riferisci", 28/11/2026, ore 17:10).

## A1. PRIORITÀ: difetti visti da Vincenzo sul Pixel con la 0.1.43 (insieme alle proporzioni dell'issue 3)

Cinque foto della partita del bot (sogno 13, bot livello 2, fasi "partita" e "sotterraneo").

**a) Quadrati neri sullo schermo**
- In certe zone della mappa compaiono **rettangoli neri pieni e squadrati**, soprattutto lungo il bordo basso dello schermo: nel sotterraneo, vicino all'acqua e anche nella sala sopra, dove ce n'è uno sul bordo sinistro.
- Causa probabile da verificare: le **sagome in primo piano** (`PrimoPiano`, `_sagome_sopra` e `_sagome_sotto` in `Stanza._sagome_per_zona`) disegnate come blocchi neri invece che come sagome sfumate di rocce o colonne. Forse si sono rotte con i nuovi ambienti della 0.1.41. Potrebbe trattarsi anche di altro (velo, occlusori, pezzi senza texture): va trovata la causa vera.
- Si corregge il difetto e non si tolgono le sagome, come da regola. Vanno fatte foto di ogni zona: cripta, galleria, sotterraneo, acqua, montacarichi, alcova.

**b) Troppe sovrapposizioni di oggetti**
- Nella sala del montacarichi:
  - un forziere aperto sporge nel vuoto dal bordo della piattaforma;
  - due bracieri sono appoggiati sopra lo stendardo e la sua cornice di legno;
  - la mensola delle pozioni è attaccata alla porta.
- Nella sala con le mensole:
  - un cespuglio copre lo stendardo;
  - barili e candelabro sono ammassati sulla mensola;
  - un forziere è tagliato dal bordo.
- Ogni oggetto e arredo deve avere il suo spazio, senza toccarne altri se non apposta, e deve poggiare su qualcosa di solido.

**c) Interfaccia**
- Il tasto del cambio d'arma mostra **"Frecc" invece di "Frecce"**: è un testo tagliato.
- I tasti a schermo coprono cose importanti: "Frecc" sta sopra un braciere e "Salto" nasconde un nemico in basso a destra. Serve almeno un controllo: la telecamera o la disposizione dei tasti non devono lasciare nemici nascosti sotto i tasti.

**d) Rafforzare il controllo da giocatore**
- Questi difetti dovevano essere trovati prima di pubblicare. Va aggiunto in modo fisso:
  - foto di **ogni zona della mappa** a ogni versione, comprese sotterraneo e acqua, e nei formati di schermo dei telefoni (per esempio 1496x672 del Pixel);
  - una **prova automatica** in `test/prova.gd` che segnala:
    - oggetti e arredi sovrapposti o sospesi nel vuoto;
    - rettangoli neri pieni sullo schermo;
    - testi dei tasti tagliati;
    - nemici coperti dai tasti a schermo.
- Le voci "quadrati neri / sagome rotte" e "oggetti sovrapposti o sospesi" vanno aggiunte all'elenco del controllo da giocatore in CLAUDE.md.

## A2. Regola nuova (da scrivere in CLAUDE.md): riferimenti da internet per architettura e paesaggio

- Prima di progettare o rifare un livello, un mondo o una stanza, Code raccoglie da internet tutto ciò che serve come riferimento per **proporzioni e composizione**: dati, foto, video, piantine, misure reali di architetture e paesaggi, e come i giochi di riferimento (Dead Cells, Blasphemous, Hollow Knight) riempiono le loro stanze.
- Obiettivo: **nessuna zona troppo vuota né troppo piena**. Densità di oggetti, spazi per muoversi e combattere, punti di interesse a distanze giuste.
- I riferimenti servono **solo per studiare** e non entrano nel repository. Nel gioco va solo materiale CC0 o fatto da Code.
- Nel resoconto della versione si scrive quali riferimenti sono stati usati e per cosa.

## A3. Regola nuova (da scrivere in CLAUDE.md): siti bloccati

- Se un sito utile non si può aprire perché il dominio non è fra quelli consentiti dell'ambiente, Code **si ferma prima di andare avanti** su quella parte e scrive a Vincenzo il **nome esatto del dominio** da aggiungere.
- Non si salta il riferimento e non si va avanti senza: si aspetta che Vincenzo aggiunga il dominio.
- Il dominio aggiunto vale solo nelle sessioni aperte dopo la modifica: lo si scrive a Vincenzo quando lo si chiede.

---

# Parte B (ex issue #5): si costruisce solo il Mondo 1, Lo Stretto sommerso (progetto completo dalla ricerca)

Comando di Vincenzo dalla chat di dialogo ("riferisci", 28/11/2026, ore 16:28). Questa parte **approfondisce il Mondo 1 dell'issue 4** sulla base di una ricerca fatta nella chat di dialogo. Dove le due issue non coincidono, vale questa.

## B0. Decisione: si costruisce solo il primo mondo

- Per ora si costruisce **davvero solo il Mondo 1, "Lo Stretto sommerso"**: i suoi 3 livelli, il livello del boss, l'area segreta, i nemici, i suoni e le musiche. Gli altri 5 mondi restano solo progetti in roadmap finché il primo non è finito.
- Ordine: si parte **dopo** le priorità già in coda (proporzioni e coerenza grafica dell'issue 3) e quando la base della stanza di prova è solida.
- Il lavoro va diviso in fasi, una versione per fase. Per ogni fase: impegno, modello, Ricerca e il "via" di Vincenzo.
- I testi del gioco si scrivono da zero. Omero, Ovidio, Pitrè, Wagner e il folklore anonimo sono di pubblico dominio. Sono invece protetti, quindi niente copie né nomi presi da lì: Calvino ("Fiabe italiane"), D'Arrigo ("Horcynus Orca", con la sua "Orcaferone"), i versi di Maria Costa, le registrazioni di Lomax e Carpitella, Pirati dei Caraibi (Davy Jones) e One Piece.

## B1. Il mondo

- Lo Stretto di Messina inghiottito dal mare: si va dalla Sicilia alla Calabria e poi giù nell'abisso.
- Colore d'accento: **azzurro abisso**. Solo nella fase 3 di Colapesce compare un secondo colore, il rosso del fuoco sotto l'isola.
- **Cariddi è il "motore" dell'acqua** (Fame → Voracità). Non è un boss: è il gorgo che governa il livello dell'acqua in tutto il mondo, con **tre "respiri" per ciclo** come nel mito. Quando l'acqua scende si aprono passaggi; quando sale si chiudono e servono nuoto e apnea. Nel livello del boss o nell'area segreta diventa un gorgo vivente, cioè un ostacolo da evitare e non un nemico da battere.

## B2. I livelli

**Livello 1, "Messina delle 5:20"** (città crollata e allagata → Sirene)
- Chiese e palazzi crollati, orologi fermi alle 5:20, campane che suonano da sole sott'acqua, nebbia. Si va dal porto verso Capo Peloro.
- Meccanica: la terra trema (Colapesce cambia spalla) e qualche secondo dopo arriva un'onda che allaga la parte bassa. Il giocatore impara: "quando trema, salgo".
- Frammento 1, dietro un muro da rompere: in un palazzo crollato, una crepa a forma di colonna **sana**.
- **Delicatezza:** il terremoto di Messina del 1908 è una tragedia vera, con discendenti ancora vivi. Va usato solo come atmosfera di lutto e memoria. Niente cadaveri né vittime riconoscibili: gli annegati restano figure di leggenda.

**Livello 2, "La riva del miraggio"** (costa reggina → Fata Morgana)
- È un mattino caldo e calmo, con il mare piatto come uno specchio e una città sospesa all'orizzonte. È l'unico livello luminoso, ma di una luce falsa e lattiginosa.
- Meccanica: piattaforme vere e finte. **Gli oggetti veri si specchiano nell'acqua, i miraggi no.**
- Frammento 2, nel passaggio sommerso: sta sotto un palazzo-miraggio. Chi si fida dell'illusione cerca in alto e non trova niente.

**Livello 3, "Chianalea e la Rupe"** (borgo di Scilla → Scilla)
- Vicoli che finiscono in acqua, barche sotto le case, reti appese e il castello con il faro in alto. La luce del faro passa a intervalli come un riflettore e illumina i nemici.
- Meccanica: la marea entra nei vicoli e si sale di casa in casa arrampicandosi mentre l'acqua cresce.
- Frammento 3, nella stanza sfida: la **"Camera della Morte"**, ispirata alla tonnara. È una serie di stanze di rete che si chiudono una dopo l'altra, con ondate di nemici mentre un "rais" spettrale stringe la camera. Il frammento è sul fondo.

**Livello del boss, "Sotto Capo Peloro":** si scende nell'abisso passando davanti alla colonna sana, poi a quella scheggiata, poi a quella rotta che brucia. Il percorso stesso racconta la leggenda.

**Area segreta, "Il gorgo di Cariddi":** si apre con i tre frammenti. Il gorgo trascina verso il mare aperto in tempesta, dove compare l'Olandese Volante.

**Filo dei frammenti:** colonna **sana, scheggiata, rotta**, dalla leggenda di Colapesce. Un oggetto, "le lenticchie che affiorano", può segnalare le stanze segrete sommerse.

## B3. Mid boss e boss

**Le Sirene, mid boss 1 (Consolazione → Inganno)**
- Come nel mito antico sono **donne-uccello velate con le ali spezzate**, non donne-pesce. Sono tre sorelle, ognuna con il suo strumento e un colore di luce di taglio diverso:
  - Ligea, con la lira: le corde diventano fili che trascinano;
  - Leucosia, con il flauto: le note volano come proiettili lenti;
  - Partenope, con la voce: un'onda che tira verso l'acqua.
- Arena: gli scogli di Capo Peloro su tre altezze, con l'acqua che sale quando cantano.
- **Meccanica chiave:** nel mito le Sirene perdono quando qualcuno resiste al canto. Quando il giocatore resiste a una trazione, aggrappandosi o tenendo un tasto "àncora", la sorella che canta resta stordita e scoperta.
- Il trio entra **scaglionato**: prima una sola sorella, poi le altre due. Mai tutte e tre attive dall'inizio.
- Reliquia: **"La Cera di Ulisse"**, che riduce trascinamenti e confusione.

**Fata Morgana, mid boss 2 (Speranza → Illusione)**
- Arena: la "piazza di cristallo", che si frantuma tra una fase e l'altra.
- **Telegrafo:** prima di ogni cambio di realtà lancia **tre sassi** che rimbalzano sull'acqua. Dove cadono si accendono tre cerchi, e lì le piattaforme sono vere.
- Copie: solo la Morgana vera ha il riflesso nell'acqua.
- **"Il rifiuto di Ruggero":** dopo un certo numero di illusioni distrutte offre una scorciatoia luminosa. Chi la prende cade in acqua. Chi la rifiuta e passa dalla strada vera, più lunga, la trova scoperta.
- Reliquia: **"Il Sasso di Morgana"**, che mostra per qualche secondo le piattaforme e i muri finti.

**Scilla, mid boss 3 (cambiato: Innocenza → Ferocia)**
- Come in Ovidio, era una ninfa innocente trasformata in mostro dalla gelosia di Circe. È una vittima diventata mostro.
- Arena: la grotta verticale sotto la rupe. Scilla è incastrata nella parete e le teste di cane escono da buchi diversi mentre il giocatore si arrampica con la stamina.
- **Telegrafo:** ogni testa prima ringhia e gli occhi si accendono nel buco; c'è tempo per cambiare appiglio. Una testa che manca il morso resta fuori ed è la finestra per colpirla. Le teste non devono mai uscire da buchi fuori schermo.
- Le sei teste sono sei vittime: tagliandone una si libera un marinaio fantasma.
- **Glauco** come NPC (guida o mercante): piange Scilla e dà indizi sul frammento del livello 3.
- Riferimento visivo: sullo scoglio di Cariddi cresce un grande fico, da usare come segno della stanza segreta.

**Colapesce, boss (Dovere → Schiavitù)**
- Fase 1, "Il ritmo", cioè le tre prove del re:
  - la **coppa** è un proiettile ad arco che rimbalza;
  - la **corona** ruota e torna indietro come un boomerang;
  - l'**anello** è piccolo e veloce e passa nelle fessure.
  Ognuno ha un tintinnio diverso.
- Fase 2, "Il peso": regge la colonna e ogni tanto **cambia spalla**. Lo schermo trema e cadono detriti. Il segnale è un gemito lungo con una crepa luminosa lungo la colonna. Durante il cambio ha la schiena scoperta.
- Fase 3, "L'abisso": la colonna rotta brucia dal basso, l'arena si allaga e in fondo compare il rosso del fuoco, che sale a ondate. Fra le macerie ci sono **sacche d'aria** per il respiro, e la fase non deve durare troppo.
- **Finale:** il colpo finale non lo uccide ma lo **libera**. Colapesce torna a reggere la colonna per scelta, con la virtù ritrovata, e il sigillo si rompe.
- Lascia: **"La Coppa di Federico"**, un'arma da lancio che torna indietro, oppure **"La Spalla di Cola"**, un'armatura che riduce i danni da schiacciamento. Lascia anche una magia d'acqua e il primo sigillo.

**L'Olandese Volante, boss segreto (Ritorno → Ossessione)**
- Legame con lo Stretto: la Morgana corrotta ha "richiamato" la nave dal mare lontano attraverso il miraggio.
- Arena: il ponte della nave nella tempesta, che beccheggia **a ritmo regolare**, mai a caso. Il segnale è un'onda che si vede arrivare all'orizzonte, insieme alla campana di bordo.
- Fasi:
  1. l'equipaggio fantasma;
  2. il capitano "giura" e ferma il tempo per un istante, e dopo resta vulnerabile;
  3. la nave affonda e il duello finale si fa sull'albero maestro, con l'acqua che sale.
- Lascia: **"Il Giuramento del Capo"**, che permette di rinascere una volta per partita, e la pagina segreta del diario.

## B4. Nemici del mondo (deboli: lasciano un po' di essenza)

- **Annegati con le reti** (Attesa → Rancore): lanciano la rete e trascinano sott'acqua.
- **Mirmidoni-pesce spada** (Fedeltà → Vendetta): dalla leggenda dello Stretto dei soldati di Achille trasformati in pesci spada. Caricano in linea retta, con un bagliore sulla spada come segnale.
- **Rais e tonnaroti spettrali** (Guida → Tirannia): il rais comanda gli altri e va battuto per primo; i tonnaroti chiudono le porte delle stanze.
- **Marabbecca delle cisterne** (Prudenza → Rapimento): una mano che spunta dalle cisterne sommerse se ti avvicini al bordo. È documentata poco, quindi va presentata come "si racconta che".
- **Pesci abissali con la lanterna** (Curiosità → Avidità): attirano e mordono, ottimi per il buio.
- Granchi di ossa, meduse luminose e marinai fantasma, come già previsto.

## B5. Regole di combattimento per il telefono

1. Ogni attacco ha un **segnale visivo e un suono**. Due attacchi non hanno mai lo stesso segnale.
2. I segnali sono lunghi e ben visibili, al centro o in alto dello schermo, lontano dai pollici. Si parte da circa mezzo secondo fra segnale e colpo, poi si regola con le prove.
3. Mai più di **2 minacce attive insieme** nei boss multipli.
4. Nessun proiettile impossibile da evitare e nessuna fase in cui il boss non si può colpire per più di pochi secondi. Esempi da evitare: Exposito e Isidora di Blasphemous, Uumuu di Hollow Knight.
5. Quando l'acqua sale c'è sempre un avviso chiaro (risacca crescente, una linea sulla parete) e almeno una sacca d'aria raggiungibile.
6. Niente comandi di precisione: solo azioni a un tocco.
7. Fasi brevi o punti di ripresa fra le fasi lunghe, per non dover rifare tutto.
8. Nemesi: un boss può anticipare la schivata preferita di chi gioca, ma sempre con un segnale nuovo e riconoscibile, mai a sorpresa.

## B6. Suoni e musica

- Ispirazione, solo come idea e scrivendo musica originale:
  - la **cialoma della tonnara**, canto a domanda e risposta fra solista e coro, per la Camera della Morte e per Colapesce;
  - il **marranzano** rallentato e riverberato per le Sirene;
  - un **bordone basso di zampogna** per Colapesce;
  - la cantilena greca dei pescatori di pesce spada, riportata da Pitrè, come indizio scritto o "parola" che calma i Mirmidoni.
- **Suoni CC0** da verificare uno per uno al momento di scaricarli, perché la licenza cambia da suono a suono:
  - Freesound: cori senza parole (Diboz "choir_aah", DiArchangeli "Choir", Uzbazur "Voice Choir OOOH"); campane ("Italian church bell close up" di Paul368, registrata a Palermo); legno di nave (craigsmith "Large Wood Ship Creaking", Walter_Odington "ship_creak"); ambienti sott'acqua (Fission9, Tim_Verberne, jhumbucker); tempesta (GirlWithSoundRecorder).
  - OpenGameArt: "Ship sinking" di Thimras, i pacchetti CC0 di rubberduck, onde, bolle, gocce.
- **Da non usare:** il Sonniss GDC Bundle, che non è CC0 e non si può ridistribuire, e i pacchetti solo CC-BY se si vuole restare "solo CC0".

## B7. Grafica CC0 per questo mondo

- **Kenney Pirate Kit**: navi, una nave fantasma, un relitto, barche, rocce, barili, forzieri. È la base per l'Olandese Volante e per i relitti.
- **Kenney Watercraft Kit**: barche e navi.
- **Quaternius Pirate Kit**: modelli animati fra cui scheletri, squalo, tentacolo, capitano, àncora, teschi, rocce, molo e navi. È la base per marinai fantasma, annegati e teste di Scilla. Il tentacolo può servire per Scilla o per la Marabbecca.
- Mancano coralli, meduse e creature abissali CC0 verificati: vanno cercati su OpenGameArt con il filtro CC0, oppure fatti con forme semplici e uno shader luminoso.
- Prima di usarli si ricontrolla la licenza sulle pagine ufficiali, KayKit compreso.

## Commento del 2026-11-28

Seguita nella versione **0.1.45**. Prima di ogni punto ho guardato `ROADMAP.md`.

**Parte A**
- A1a, quadrati neri: **fatto**. Erano le sagome in primo piano: una colonna dritta e un drappo che, in controluce, dalla 0.1.41 diventavano blocchi pieni. Ora sono rocce frastagliate in basso ed edera in alto; le sagome non sono state tolte. Corretti anche due "buchi neri" piatti nei muri: il muro sfondato e l'apertura ad arco.
- A1b, oggetti sovrapposti: **fatto**. Spostati edera, libreria, stendardo, monete, torce, forziere del tesoro, una colonna e i libri della mensola. I bracieri e le trappole restano dove sono, perché bot e prove li usano. Il forziere che "sporge nel vuoto" non l'ho riprodotto: il controllo dice che ogni oggetto poggia su qualcosa. Ora è controllato a ogni versione.
- A1c, interfaccia: **fatto**. "Frecce" è scritto per intero. Un tasto con un nemico o il personaggio sotto diventa quasi trasparente.
- A1d, controllo rafforzato: **fatto**. `strumenti/foto_zone.gd` fotografa 18 zone a 1496x672 con i tasti a schermo. Le prove automatiche controllano: oggetti sovrapposti o sospesi, sagome irregolari, rettangoli neri in ogni zona (con lo schermo vero), scritte dei tasti, nemici sotto i tasti. Le voci sono nell'elenco del controllo da giocatore.
- A2, riferimenti da internet: **fatto**, regola scritta in `CLAUDE.md`. In questa versione non ho progettato stanze nuove, quindi non ho raccolto riferimenti.
- A3, siti bloccati: **fatto**, regola scritta in `CLAUDE.md`.
- Insieme alle proporzioni dell'issue 3 (fase 11.1): **fatto**. Scala unica di 25 pixel per metro (un umano di 1,8 m è alto 45 pixel), una misura ammessa per ogni oggetto e una prova automatica. Forziere e mimic, cassa, braciere, libreria, torcia, candelabro e botte grande sono stati riportati in scala.

**Parte B (Mondo 1, Lo Stretto sommerso)**: **messo in roadmap**, punto 12, diviso in fasi da 12.1 a 12.6, con le regole di combattimento per il telefono e i limiti sui testi protetti. Parte dopo armonia, HUD (issue #8) e partita completa del bot.

Rapporti letti (Pixel, Drive): `rapporto_20261128_164020` (0.1.43, bot), `_164001`, `_171438` e `_163952` (aggiornamenti e secondo piano). Nella 0.1.43 c'erano 7 errori grafici (corretti nella 0.1.44) e scatti ai cambi di stanza (ancora in roadmap). L'aggiornamento dentro l'app funziona. Le cinque foto su Drive non le ho trovate: ho lavorato dalla descrizione.
