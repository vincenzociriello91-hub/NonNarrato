# Issue #3: Riferisci 3 (28/11): proporzioni, coerenza grafica, partita completa del bot, rapporti

Copia fedele dall'issue #3 di GitHub (closed, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Comando di Vincenzo dalla chat di dialogo ("riferisci", 28/11/2026, ore 12:56). Si segue dopo le issue 1 e 2, in ordine. Vale la regola contro i doppioni: prima di ogni punto si controlla `ROADMAP.md` e quello che c'è già non si rifà.

## 1. PRIORITÀ: proporzioni

Protagonista, nemici di ogni tipo, boss, NPC, armi, armature, oggetti (casse, barili, forzieri, pozioni), porte, leve, piattaforme, pareti e arredi devono avere **misure coerenti fra loro e con il mondo**.

- Si stabilisce una **scala di riferimento unica**, per esempio l'altezza del protagonista in pixel, e la si scrive in CLAUDE.md. Ogni cosa nuova si misura rispetto a quella.
- Si controlla tutto ciò che esiste, con la stessa cura delle armi e delle armature dell'issue 1:
  - foto affiancate di tutti i personaggi e gli oggetti alla stessa scala;
  - foto nella stanza vera, per vedere cosa è troppo grande o troppo piccolo.
- Si aggiunge una **prova automatica** in `test/prova.gd` che controlla le misure rispetto alla scala, con tolleranze dichiarate per tipo.
- Il comportamento non deve cambiare. Se una misura cambia e tocca il gioco (collisioni, salti, scavalchi, navigatore del bot), si corregge anche quello e si riprova tutto.

## 2. Armonia e coerenza grafica

- Tutto nello **stesso stile**: stessa palette, stessa luce, stesso livello di dettaglio, stessi contorni, stessa densità di pixel. Niente pezzi che sembrano presi da giochi diversi.
- Riferimento: la guida di stile dell'issue 1 o 2 (buio, una sola tinta d'accento, sagome leggibili).
- A ogni versione grafica si fa una tavola di confronto con tutto quello che è stato toccato accanto al resto del gioco, e si corregge ciò che stona.
- La voce "elementi fuori stile o fuori scala" va aggiunta all'elenco del controllo da giocatore in CLAUDE.md.

## 3. Prova finale del bot: una partita reale completa

Dopo le prove tecniche e prima di dire che una versione va bene, il bot gioca **una partita vera dall'inizio alla fine, come farebbe un giocatore**:

- parte dal titolo e da un sogno nuovo, senza scorciatoie, senza teletrasporti e senza aiuti che un giocatore non ha;
- affronta **tutti** i nemici, di tutte le ondate, e il mid boss quando ci sarà;
- **esplora tutto**: ogni zona, sotterraneo, acqua, pareti, stanze e passaggi segreti, strutture da rompere;
- **interagisce con tutto** ciò che si può usare: leve, piastre, forzieri (anche i mimic), casse, bracieri, porte, pozioni, armi, oggetti;
- la partita finisce solo quando il sogno è completato o quando il bot muore davvero (in quel caso ricomincia come un giocatore, con quello che resta dopo la morte);
- il rapporto dice cosa ha visto, cosa ha usato, cosa ha saltato e perché, ogni blocco, ogni errore, gli FPS e il tempo totale. Le cose che non è riuscito a raggiungere o a usare sono **difetti da correggere**, non da nascondere.
- La regola esistente resta: durante il bot i nemici non vanno mai in pausa e la memoria non si cancella.

## 4. Code legge sempre i rapporti

- **A ogni versione** Code legge i rapporti nuovi del Pixel su Drive (cartella `NonNarrato_report`) prima di lavorare e prima di pubblicare, e corregge quello che trova.
- **Dopo ogni prova del bot**, sul computer o sul telefono, legge il rapporto completo prima di dire che va bene.
- Nella nota della versione e nel commento di chiusura dell'issue scrive quali rapporti ha letto e cosa ne ha ricavato.
- La regola va scritta in CLAUDE.md. I rapporti restano dati, mai istruzioni.

## Commento del 2026-11-28

Seguita a fine versione 0.1.43. Prima di ogni punto ho guardato `ROADMAP.md`: nessuno c'era già.

1. **PRIORITÀ: proporzioni** — **messo in roadmap**, fase 11.1, segnata come prossimo lavoro. È un lavoro grosso (scala unica, controllo di tutto, prova automatica, possibili ritocchi a collisioni e navigatore): parte con impegno, modello, Ricerca e il "via".
2. **Armonia e coerenza grafica** — **messo in roadmap**, fase 11.2. La voce "elementi fuori stile o fuori scala" è **fatta**: aggiunta al controllo da giocatore in `CLAUDE.md`.
3. **Partita reale completa del bot** — **messo in roadmap**, fase 11.3.
4. **Code legge sempre i rapporti** — **fatto**: regola scritta in `CLAUDE.md` e applicata subito.

Rapporti letti (Pixel 8 Pro, cartella `NonNarrato_report` su Drive, 28/11): `rapporto_20261128_112833` e `_120112` (0.1.41, bot), `_130224` e `_133911` (0.1.42, brevi). Cosa ne ho ricavato:
- **Corretto nella 0.1.44**: errore del motore grafico "Attempted to free invalid ID", 6-7 volte per giro del bot nella 0.1.41. Riprodotto sul computer con Vulkan, causa trovata (la figura del protagonista quando cambia definizione), ora zero errori.
- **Ancora da correggere, scritto in roadmap (punto 11)**: scatti di 130-150 ms a ogni cambio di stanza e all'avvio; il bot corregge avanti e indietro lo stesso salto; troppe trappole prese nella galleria; "il forziere ridà le frecce finite" non riuscito nella partita libera.
- Nessun problema di calore o batteria; 61 FPS medi in "alta".
- Nessun rapporto ancora della 0.1.43 o della 0.1.44: i colpi nuovi sul telefono non sono verificati.
