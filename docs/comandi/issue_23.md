# Issue #23: Riferisci 23 (01/12): difetti delle armi, tiri con l'arma giusta, grafica al massimo (Forward+, ×2), mondo e NPC vivi, l'occhio; poi Revisione Fable e Grande Pulizia

Copia fedele dall'issue #23 di GitHub (closed, aperta il 2026-12-01). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

---

Decisioni di Vincenzo (01/12/2026, mattina, a voce e per iscritto). Si fanno **dopo la riga 48** (restyling, in corso) e **prima** di Revisione Fable, Grande Pulizia e Mondo 1. Si seguono nell'ordine qui sotto, scelto con Vincenzo. Lo stop per il suo ok resta prima del Mondo 1.

Valgono le regole fisse: "si corregge il difetto, non si toglie ciò che funziona", "difficile ma giusto", "prima cercare, poi fare a mano" (con le movenze mancanti fatte a mano e sempre la migliore), memoria mai azzerata, una prova in `test/prova.gd` per ogni punto, foto e controllo da giocatore prima di ogni versione.

Vanno dopo la riga 48 in corso e PRIMA di: Revisione Fable (Fable 5.2, impegno Alto, più alto solo sulle parti delicate) → Grande Pulizia (refactoring a comportamento invariato, verificata con prove e bot) → Mondo 1.

## A. Difetti, per primi
1. DIFETTO, da fare per primo (Vincenzo, 01/12 07:54): molte armi, sia dei nemici sia del personaggio, vengono impugnate al contrario o a rovescio. Era già stato segnalato (issue #1, spada al contrario nella 0.1.40): è tornato. Causa probabile da verificare: il ripasso delle animazioni (riga 11b, 0.1.72-0.1.75) e le clip Mesh2Motion (M2M_) hanno l'osso della mano orientato in modo diverso dalle clip di prima, quindi i pezzi attaccati alla mano (ATTACCHI, handslot → hand) ruotano male; oppure le pose fatte a mano nuove. Cercare la causa vera e correggerla lì (regola "si corregge il difetto"), non girando a mano arma per arma. Poi: controllo di TUTTE le armi (personaggio e nemici, anche dalla riga 30: armi trovate, migliorate, ascia da lancio) in TUTTE le animazioni, fotogramma per fotogramma (strumento foglio_armi.gd), e una prova automatica in test/prova.gd che misuri la direzione della lama rispetto al braccio (punta lontana dal polso, filo verso il bersaglio) e fallisca se un'arma è rovesciata, così il difetto non torna più.
2. DIFETTO, proporzioni dei proiettili (Vincenzo, 01/12 07:56): dardi e frecce lanciati "sembrano missili di un carro armato", enormi. Riportarli a misure vere, coerenti con personaggi e armi (scala 24 px per unità, regola delle proporzioni dell'issue #3): un dardo di balestra circa 35-40 cm, una freccia circa 70-80 cm, sottili. Stessa verifica per sfere magiche, ascia da lancio, colpi dei nemici (dardi del Balestriere, sfere del mago) e scie. Prova automatica sulle misure dei proiettili rispetto all'altezza del personaggio.

## B. Regole di gioco
3. Tiri solo con l'arma giusta in mano (decisione di Vincenzo, 01/12 07:56): si tira soltanto se l'arma impugnata è compatibile. Bastone o bacchetta da mago/stregone = magie; balestra = dardi; arco = frecce. Con spada, ascia, pugnale, spadone, bipenne, mani nude ecc. niente magie, frecce o dardi. Conseguenze da sistemare: arco e balestra diventano armi da impugnare (con le loro animazioni e i loro colpi da vicino, se servono); il tasto "Tira" e "Arma" seguono l'arma in mano; HUD che mostra le munizioni solo dell'arma impugnata; cambio d'arma dal menu di pausa e col tasto; bottino delle munizioni secondo l'arma; il bot e le prove (fasi armi a distanza) aggiornati. L'ascia da lancio si lancia solo impugnando un'ascia (deciso da Vincenzo, 01/12 07:56). Vale anche per i nemici: tirano solo quelli con l'arma adatta (già così: mago, Balestriere).
4. Scritte a comparsa sui nemici più corte (Vincenzo, 01/12 07:48): quando sconfiggi un nemico o un nemico ti sconfigge le scritte a schermo sono "temini". Vanno riassunte in una riga breve (es. nome della nemesi + frase corta + lezione in poche parole). Niente si toglie ai nemici: memoria, nemesi, lezioni e dettagli restano (nel diario, nel bestiario, nel riepilogo del sogno). Le scritte lunghe vanno invece alla storia e alla narrativa (dialoghi, incisioni, introduzione, diario), dove Vincenzo ne vuole di più.

## C. Base grafica
5. Forward+ sempre, su tutti i dispositivi, Pixel compreso (decisione di Vincenzo: "non ti preoccupare del Pixel"; i numeri restano nei rapporti, non frenano niente). Retroattivo su TUTTO il gioco, "dal primo pixel all'ultimo byte": ogni luce, ombra, materiale, effetto, shader, sfondo, menu e HUD ricontrollato e, se serve, rifatto per sfruttare Forward+, non solo adattato; foto di tutte le zone + partita completa del bot; niente resta pensato per Mobile.
6. Più pixel, scala ×2 su tutti i dispositivi (decisione di Vincenzo, 01/12 08:11): il mondo si disegna alla metà esatta dello schermo, ingrandito ×2 (Pixel 8 Pro 2992×1344 → 1496×672; Odin 2 Portal 1920×1080 → 960×540; altri schermi: il ×2 intero più vicino, scelto in automatico da Dispositivo.risoluzione_interna). Fogli di personaggi, nemici, oggetti e sfondi rifotografati dai modelli 3D a scala doppia (px_per_unita 24 → 48) per avere il doppio dei dettagli restando pixel art (stile Dead Cells/Blasphemous). Scritte, HUD e menu alla risoluzione piena dello schermo. Ricontrollare proporzioni, telecamera, distanze di gioco e prove (le misure in pixel del mondo raddoppiano o si scalano). Memoria e peso dell'APK nel rapporto.

## D. Mondo e personaggi
7. Profondità: 5-7 strati di sfondo con parallasse, prospettiva atmosferica, sfondo lontano sfocato, sagome in primo piano, nebbia e raggi fra gli strati, sfondi da modelli 3D veri resi in pixel.
8. Luce di livello superiore (ombre morbide, luce di taglio, raggi e nebbia volumetrica, bagliore, colori per mondo); acqua con riflessi, rifrazione e onde.
9. Animazioni a 30-60 fotogrammi per le mosse principali.
10. Mondo, menu, schermata d'avvio e HUD vivi: niente di fermo, vita lontana sullo sfondo, nemici con routine, menu con vento/braci/nebbia e Non Narrato che respira, HUD che respira.
11. NPC più vivi (Vincenzo, 01/12 07:49): incontrandoli "sembravano belle statuine sullo sfondo". Ogni NPC (la Velata, gli ospiti del rifugio, la Lavandaia e i futuri) deve: avere animazioni d'attesa proprie e varie (respiro, gesti, piccole azioni del suo mestiere), girarsi e guardare chi gioca quando si avvicina, reagire (saluto, sguardo, passo indietro se arrivi armato o ferito), avere una routine (si sposta, lavora, siede, dorme, cambia posto secondo il momento del sogno o del rifugio), dire brevi frasi d'ambiente non richieste (una riga, coerente con il suo umore e la sua memoria di chi gioca), cambiare atteggiamento con l'umore e le scelte morali. Usare animazioni pronte (Mesh2Motion) migliorate o fatte a mano secondo la regola "prima cercare, poi fare a mano" (issue #21).
12. L'occhio (schermata d'avvio e menu): né maschile né femminile, né destro né sinistro; quasi umano (pupilla che si restringe male o a fessura, iride che si muove come fumo, ritmo di battito strano, seconda palpebra, segue il dito, riflessi di cose che non ci sono); cambia con morti, scelte morali, nemesi, tempo lontano dal gioco; deve dare inquietudine.

## E. Rifinitura finale
13. Per ultimi: opzione 90/120 Hz, upscaling tipo FSR, livello "Ultra".

## In mezzo, appena possibile
- Godot 4.8 appena esce stabile (al 01/12/2026 l'ultima uscita trovata sul sito ufficiale è la beta 4 del 18/11/2026, forse l'ultima beta; nessuna data ufficiale per la stabile, prevista entro fine 2026). Passaggio con prove complete del bot e foto di tutte le zone (la 4.8 ha alcune modifiche che rompono la compatibilità). Se esce presto, prima del punto 8 (luce, acqua e riflessi).

## Dopo tutti i punti qui sopra, in quest'ordine (decisione di Vincenzo)

1. **Revisione Fable**: controllo di tutto il progetto con Fable 5.2, impegno Alto (più alto solo sulle parti delicate: salvataggi, memoria e nemesi, crescita). Il risultato è l'elenco di cosa va corretto e di cosa va pulito.
2. **Grande Pulizia** (refactoring a comportamento invariato): il gioco resta identico per chi gioca, ma dentro diventa più ordinato e leggero. Via codice morto, doppioni, file e risorse non usati (APK più piccolo); file troppo lunghi divisi; calcoli ripetuti inutilmente tolti; messaggi di prova spenti nella versione normale; regole di `CLAUDE.md` riordinate senza contraddizioni. Dopo ogni passo prove automatiche e partita completa del bot: se qualcosa cambia rispetto a prima, quel passo si annulla. Alla fine una verifica leggera (prove e bot), senza rifare tutta la revisione.
3. **Mondo 1**, dopo l'ok di Vincenzo.

In roadmap mettere questi punti come righe nuove prima dello stop del Mondo 1, con il conteggio aggiornato delle righe che mancano.


---
_Generated by [Claude Code](https://claude.ai/code)_
