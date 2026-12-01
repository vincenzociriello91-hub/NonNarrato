# Issue #25: Riferisci 25 (01/12): versione completa e definitiva di tutte le decisioni di stamattina (riunisce e completa #23 e #24)

**Versione completa e definitiva** delle decisioni di Vincenzo del 01/12/2026 (mattina), scritta per esteso come chiede la sua regola dello stesso giorno ("niente riassunti, scrivere sempre tutto per esteso"). Riunisce e completa le issue #23 e #24: **per questi punti vale questa issue**. Le #23 e #24 vanno lette come anticipazioni, e dove sono più corte vale questa.

## Ordine generale (decisione di Vincenzo)

1. Prima tutte le modifiche qui sotto, dopo quelle ancora in corso (riga 48, restyling).
2. Poi la **Revisione Fable**.
3. Poi la **Grande Pulizia**.
4. Solo alla fine il **Mondo 1**, con l'ok di Vincenzo.

In roadmap vanno messe come righe nuove prima dello stop del Mondo 1, in quest'ordine, con il conteggio aggiornato delle righe che mancano. Valgono sempre le regole fisse: "si corregge il difetto, non si toglie ciò che funziona", "difficile ma giusto", "prima cercare, poi fare a mano" (le movenze mancanti si fanno a mano e si tiene sempre la migliore, o si migliora quella che c'è), memoria mai azzerata, una prova in `test/prova.gd` per ogni punto, foto e controllo da giocatore prima di ogni versione.

---

## A. Difetti, da fare per primi

### 1. Armi impugnate al contrario o a rovescio
- Succede sia al personaggio sia ai nemici. Era già capitato con la spada nella 0.1.40 (issue #1), ed è tornato.
- Causa probabile, da verificare: il ripasso delle animazioni (riga 11b, 0.1.72-0.1.75). Le clip Mesh2Motion (`M2M_`) potrebbero avere l'osso della mano orientato in modo diverso dalle clip di prima, e così i pezzi attaccati alla mano (`ATTACCHI`, handslot → hand) ruotano male. Oppure sono le pose nuove fatte a mano.
- Trovare la causa vera e correggere quella, non girare a mano un'arma alla volta (regola "si corregge il difetto").
- Controllare ogni arma, del personaggio e dei nemici, comprese quelle nuove (trovate nei forzieri, migliorate, l'ascia da lancio), in tutte le animazioni, fotogramma per fotogramma (strumento `foglio_armi.gd`).
- Una prova automatica in `test/prova.gd` misura il verso della lama rispetto al braccio: punta lontana dal polso, filo verso il bersaglio. Se un'arma è rovesciata la prova fallisce, così il difetto non torna più.

### 2. Dardi e frecce enormi
- Le parole di Vincenzo: "sembrano dei missili lanciati da un carro armato, sono abnormi".
- Riportarli a misure vere, proporzionate al personaggio (scala 24 px per unità e regola delle proporzioni dell'issue #3): dardo di balestra circa 35-40 cm, freccia circa 70-80 cm, entrambi sottili.
- Stesso controllo per sfere magiche, ascia da lancio, colpi dei nemici (dardi del Balestriere, sfere del mago) e scie.
- Una prova automatica controlla le misure dei proiettili rispetto all'altezza del personaggio.

---

## B. Regole di gioco

### 3. Tiri solo con l'arma giusta in mano
- Bastone o bacchetta da mago o stregone: magie.
- Balestra: dardi.
- Arco: frecce.
- Con spada, ascia, pugnale, spadone, bipenne, mani nude e simili non si possono tirare magie, frecce o dardi.
- L'ascia da lancio si lancia solo quando si impugna un'ascia (deciso da Vincenzo).
- Conseguenze da sistemare: arco e balestra diventano armi da impugnare, con le loro animazioni (e i loro colpi da vicino, se servono). Il tasto "Tira" e il tasto "Arma" seguono l'arma in mano. L'HUD mostra solo le munizioni dell'arma impugnata. Il cambio d'arma va dal menu di pausa e dal tasto. Il bottino delle munizioni segue l'arma. Il bot e le prove (fasi delle armi a distanza) vanno aggiornati.
- Per i nemici è già così: tirano solo quelli con l'arma adatta (mago, Balestriere).

### 4. Scritte sui nemici più corte
- Le parole di Vincenzo: le scritte a comparsa quando sconfiggi un nemico o un nemico ti sconfigge "sono troppo lunghe, sembrano dei temini; devono essere più sintetiche, più riassuntive". Preferisce più scritte per la storia e la narrativa che per i nemici, "senza nulla togliere ai mob".
- Diventano una riga breve: per esempio il nome della nemesi, una frase corta e cosa ha imparato in poche parole.
- Ai nemici non si toglie niente: memoria, nemesi e lezioni restano, e i dettagli si leggono nel diario, nel bestiario e nel riepilogo del sogno.
- Più testo invece per storia e narrativa: dialoghi, incisioni, introduzione, diario.

---

## C. Base grafica

### 5. Forward+ sempre, su tutti i dispositivi
- È il renderer più potente di Godot. Si usa sempre, su tutti i dispositivi Pixel compreso, mai più Mobile.
- Decisione di Vincenzo: "non ti preoccupare del Pixel, mi preoccupo io del Pixel; dobbiamo spingere al massimo tutto quello che abbiamo". I numeri del Pixel restano nei rapporti e li guarda lui, ma non frenano niente.
- **Retroattivo su tutto il gioco**, con le parole di Vincenzo: "che nulla sia stato lasciato al caso, dal primo pixel all'ultimo pixel, dal primo byte all'ultimo byte; dalla cima ai piedi deve essere tutto quanto base Forward+". Ogni luce, ombra, materiale, effetto, shader, sfondo, menu e HUD va ricontrollato e, se serve, rifatto per sfruttare Forward+, non solo adattato. Niente deve restare pensato per Mobile.
- Dopo il passaggio: foto di tutte le zone e partita completa del bot; si regola tutto ciò che appare diverso (luci più forti o più deboli, colori, effetti pensati per Mobile).

### 6. Più pixel: scala ×2 su tutti i dispositivi
- Il mondo si disegna a metà esatta della risoluzione dello schermo e si ingrandisce ×2:
  - Pixel 8 Pro: schermo 2992×1344, mondo a **1496×672** (oggi 748×336 ×4).
  - Odin 2 Portal: schermo 1920×1080, mondo a **960×540** (oggi 640×360 ×3).
  - Altri schermi: il ×2 intero più vicino, scelto in automatico (`Dispositivo.risoluzione_interna`).
- Perché ×2 (scelta di Vincenzo dopo il confronto): il doppio dei dettagli (volti, armature, mantelli, sfondi) restando pixel art, come Dead Cells e Blasphemous. A risoluzione piena sembrerebbe un altro gioco, in alta definizione, e perderebbe la sua identità.
- Fogli di personaggi, nemici, oggetti e sfondi rifotografati dai modelli 3D a scala doppia (`px_per_unita` 24 → 48), senza lavoro a mano.
- Scritte, HUD e menu alla risoluzione piena dello schermo, sempre nitidi.
- Prezzo: più memoria e APK più grande (da misurare nel rapporto). Ricontrollare proporzioni, telecamera, distanze di gioco e prove (le misure in pixel del mondo raddoppiano o si scalano).

---

## D. Mondo e personaggi

### 7. Profondità del mondo
- Le parole di Vincenzo: "il mondo sembra ancora troppo piatto, manca di tridimensionalità il mondo sullo sfondo; sembra che gli elementi che si vedono a sfondo siano attaccati uno sull'altro, appoggiati uno sull'altro, come quando si disegnava tramite Paint. Invece ci deve essere tridimensionalità, più layout, in modo che il mondo sembri più profondo".
- Da 5 a 7 strati di sfondo, ognuno con la sua velocità: i lontani scorrono lenti, i vicini veloci.
- Prospettiva atmosferica: più una cosa è lontana, più è sbiadita, nebbiosa e tendente al blu.
- Sfondo lontano sfocato, come la messa a fuoco di una macchina fotografica.
- Sagome in primo piano davanti al personaggio.
- Nebbia e raggi di luce che passano fra uno strato e l'altro.
- Sfondi costruiti da modelli 3D veri resi in pixel, non disegnati piatti.
- Controllo: nessun elemento dello sfondo deve sembrare "incollato" sopra un altro; ogni strato ha la sua luce, la sua ombra e un bordo che si fonde con quello dietro.

### 8. Luce, acqua e riflessi
- Ombre morbide.
- Luce di taglio sui bordi di armature, armi e corpi, come nei video di riferimento.
- Raggi di luce e nebbia volumetrica, bagliore sulle fonti di luce, colori calibrati per ogni mondo.
- Acqua vera: riflessi, rifrazione (quello che sta sotto il pelo dell'acqua si deforma), onde, schiuma. Serve soprattutto per lo Stretto sommerso del Mondo 1.

### 9. Animazioni più fluide
- Oggi le figure vanno ad almeno 24 fotogrammi al secondo (`fps_minimo`). Le mosse principali (colpi, schivate, rotolate, salti, corsa, mosse dei nemici e dei boss) passano a 30 o 60, così sembrano più morbide.
- I tempi di gioco non cambiano: il colpo fa male nello stesso istante, aumentano solo i disegni in mezzo (`SpriteAnimato.densita`).
- Vale anche per le figure ×2 del punto 6: memoria e peso dei fogli da misurare.

### 10. Mondo, menu, schermata d'avvio e HUD vivi
- Le parole di Vincenzo: "il mondo deve essere più vivo, il menu deve essere più vivo, gli elementi a schermo devono essere più vivi; si deve dare la sensazione che, qualsiasi cosa stai facendo o non stai facendo, il mondo e i personaggi senza di te vivono. Non deve essere statico, deve essere tutto molto più vivo: il menu, la schermata d'avvio, il mondo in sottofondo, tutto quanto vivo".
- Niente di fermo nel mondo: torce che tremano, stendardi mossi dal vento, gocce che cadono, polvere, catene che oscillano, corvi e topi.
- Vita lontana: figure e creature che passano negli strati di sfondo, cose che succedono anche quando chi gioca non le guarda.
- Nemici con una loro routine finché non vedono chi gioca: dormono, fanno la ronda, parlano fra loro, mangiano.
- Menu e schermata d'avvio vivi: vento, braci, nebbia, il Non Narrato che respira, l'occhio che si muove.
- HUD che respira: piccole fiamme e luci sulle icone, barre che pulsano quando si è in pericolo.

### 11. NPC vivi
- Le parole di Vincenzo: "gli NPC devono essere più vivi, perché è capitato che quando li ho incontrati sembravano semplicemente delle belle statuine sullo sfondo".
- Vale per ogni NPC: la Velata, gli ospiti del rifugio, la Lavandaia e quelli futuri.
- Animazioni d'attesa proprie e varie: respirano, fanno gesti, piccole azioni del loro mestiere.
- Si girano a guardare chi gioca quando si avvicina e reagiscono: saluto, sguardo, passo indietro se arriva armato o ferito.
- Hanno una routine: si spostano, lavorano, si siedono, dormono, cambiano posto secondo il momento del sogno o del rifugio.
- Dicono brevi frasi d'ambiente spontanee, una riga, coerenti con il loro umore e con quello che ricordano di chi gioca.
- L'atteggiamento cambia con l'umore e con le scelte morali.
- Animazioni secondo la regola "prima cercare, poi fare a mano" (issue #21): pronte (Mesh2Motion) migliorate, o fatte a mano quelle che mancano.

### 12. L'occhio
- Le parole di Vincenzo: "non si deve capire se è un occhio femminile o un occhio maschile, se è destro o sinistro. Quell'occhio si evolve, cambia, in modo in cui tu giochi: le tue scelte morali, quante volte sei morto. Fondamentalmente ti deve creare un senso di inquietudine. Deve essere un occhio che potrebbe essere umano, ma c'ha un qualcosa che non lo rende umano, un qualcosa che ti fa dubitare che sia umano". Può essere l'occhio del Dormiente che ti sogna.
- Dove: schermata d'avvio e menu (e gli occhi nel buio dell'atmosfera, se coerente).
- Ambiguo: perfettamente simmetrico, senza il lato della lacrima (non si capisce se è destro o sinistro), niente ciglia lunghe o trucco che facciano pensare a un uomo o a una donna.
- Quasi umano:
  - la pupilla a volte si restringe nel modo sbagliato, o per un istante diventa a fessura;
  - l'iride ha disegni che si muovono piano, come acqua o fumo;
  - sbatte le palpebre a un ritmo strano, e ogni tanto si vede una seconda palpebra trasparente;
  - segue il dito sullo schermo;
  - nella pupilla si riflettono cose che sullo schermo non ci sono.
- Cambia con chi gioca (dati da `Memoria`, salvataggi, scelte morali, statistiche):
  - morti: più muori, più si arrossa, si stanca e si crepa;
  - scelte morali: l'iride va verso il bianco e l'oro se ti avvicini a completare il sigillo, verso il buio e un verde malato se lasci svegliare il Dormiente;
  - nemesi: nella pupilla compaiono i riflessi dei nemici che ti danno la caccia;
  - tempo lontano dal gioco: quando torni dopo tanto, è più aperto, come se ti avesse aspettato.

---

## E. Rifinitura finale

### 13. Schermo veloce, upscaling e livello Ultra
- Opzione a 90 o 120 Hz nelle impostazioni per gli schermi che li supportano (Pixel 8 Pro e Odin sì), oltre ai 60. Sul Pixel i 120 FPS funzionano già (rapporti 0.1.18 e 0.1.20).
- Upscaling tipo FSR: il mondo si disegna a risoluzione più bassa e si ingrandisce in modo intelligente, per guadagnare fotogrammi senza perdere qualità. Il filtro SGSR di oggi (`shader/vista.gdshader`) va portato al livello di un FSR vero, compatibile con il ×2 del punto 6.
- Livello "Ultra" fra le qualità grafiche, con tutto al massimo. Decisione di Vincenzo: si spinge tutto al massimo, senza frenare per il Pixel.
- Si fanno per ultimi perché si regolano quando tutta la grafica nuova è pronta.

---

## In mezzo, appena possibile: Godot 4.8

- Si resta su Godot (oggi 4.7.2). Unreal Engine 5 e Unity sono stati valutati con Vincenzo e scartati: bisognerebbe riscrivere tutto da zero, e per un 2D in pixel art il salto di qualità viene da luci, strati, animazioni e dettagli, non dal motore.
- Passaggio alla 4.8 appena esce in versione stabile. Al 01/12/2026 l'ultima uscita sul sito ufficiale è la beta 4 del 18/11/2026, forse l'ultima beta. Nessuna data ufficiale per la stabile, prevista entro fine 2026.
- Il passaggio si fa con le prove complete del bot e le foto di tutte le zone, perché la 4.8 ha alcune modifiche che rompono la compatibilità. Se esce presto, va fatto prima del punto 8 (luce, acqua e riflessi), visto che cambia proprio la grafica.

---

## Dopo tutti i punti qui sopra

### Revisione Fable
- Controllo di tutto il progetto con il modello Fable 5.2, impegno Alto; impegno più alto solo sulle parti delicate (salvataggi, memoria e nemesi, crescita), con la regola degli aiutanti già in uso.
- Si fa prima della pulizia perché dice cosa va pulito: codice doppio, file mai usati, prove che non controllano niente, regole vecchie in contraddizione. Così la pulizia sa cosa togliere e rispetta la regola "si corregge il difetto, non si toglie ciò che funziona".
- Il risultato è l'elenco di cosa correggere e di cosa pulire.

### Grande Pulizia (refactoring a comportamento invariato)
- Il gioco resta identico per chi gioca, ma dentro diventa più ordinato e leggero.
- Codice morto: via le funzioni, le variabili e i pezzi vecchi che nessuno usa più, come i resti delle prime versioni.
- Doppioni: le parti scritte due volte in posti diversi diventano una sola, così una correzione vale ovunque.
- File e risorse non usati: modelli, immagini e suoni non più usati escono dal gioco, l'APK diventa più piccolo e si carica prima.
- File troppo lunghi divisi in parti più piccole, con nomi chiari, più facili da leggere e da correggere.
- Calcoli inutili tolti: controlli ripetuti a ogni fotogramma quando basterebbe farli ogni tanto. Meno lavoro per il telefono, meno calore, più batteria.
- Messaggi di prova spenti nella versione normale.
- Regole e istruzioni di `CLAUDE.md` riordinate, senza regole vecchie in contraddizione con quelle nuove.
- Garanzia che non peggiori niente: dopo ogni passo girano le prove automatiche e la partita completa del bot; se qualcosa cambia rispetto a prima, quel passo si annulla. Alla fine una verifica leggera (prove e bot), senza rifare tutta la revisione con Fable.

### Mondo 1
- Dopo l'ok di Vincenzo, come previsto dallo stop in roadmap.


---
_Generated by [Claude Code](https://claude.ai/code)_
