# Issue #6: Riferisci 6 (28/11): quadrati neri, oggetti sovrapposti, tasti; riferimenti da internet; siti bloccati

Copia fedele dall'issue #6 di GitHub (closed, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Comando di Vincenzo dalla chat di dialogo ("riferisci", 28/11/2026, ore 17:10). Si segue dopo le issue precedenti, in ordine. Vale la regola contro i doppioni (prima si guarda `ROADMAP.md`).

**Nota:** l'issue 3 risulta ancora aperta e senza commento di chiusura, anche se i suoi punti sono già nella roadmap (punto 11). Va chiusa con il resoconto punto per punto.

## 1. PRIORITÀ: difetti visti da Vincenzo sul Pixel con la 0.1.43 (insieme alle proporzioni dell'issue 3)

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

## 2. Regola nuova (da scrivere in CLAUDE.md): riferimenti da internet per architettura e paesaggio

- Prima di progettare o rifare un livello, un mondo o una stanza, Code raccoglie da internet tutto ciò che serve come riferimento per **proporzioni e composizione**: dati, foto, video, piantine, misure reali di architetture e paesaggi, e come i giochi di riferimento (Dead Cells, Blasphemous, Hollow Knight) riempiono le loro stanze.
- Obiettivo: **nessuna zona troppo vuota né troppo piena**. Densità di oggetti, spazi per muoversi e combattere, punti di interesse a distanze giuste.
- I riferimenti servono **solo per studiare** e non entrano nel repository. Nel gioco va solo materiale CC0 o fatto da Code.
- Nel resoconto della versione si scrive quali riferimenti sono stati usati e per cosa.

## 3. Regola nuova (da scrivere in CLAUDE.md): siti bloccati

- Se un sito utile non si può aprire perché il dominio non è fra quelli consentiti dell'ambiente, Code **si ferma prima di andare avanti** su quella parte e scrive a Vincenzo il **nome esatto del dominio** da aggiungere.
- Non si salta il riferimento e non si va avanti senza: si aspetta che Vincenzo aggiunga il dominio.
- Il dominio aggiunto vale solo nelle sessioni aperte dopo la modifica: lo si scrive a Vincenzo quando lo si chiede.

## Commento del 2026-11-28

Unita all'issue #5 nell'issue #7, su richiesta di Vincenzo. Il testo è riportato lì senza cambi (parte A). Questa si chiude: il lavoro si segue nella #7. L'issue #3, citata qui come aperta, è già chiusa con il resoconto punto per punto.
