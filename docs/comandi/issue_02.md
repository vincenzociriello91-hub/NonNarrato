# Issue #2: Riferisci 2 (28/11): spada capovolta, modelli e impegni, guida di stile

Copia fedele dall'issue #2 di GitHub (closed, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Comando di Vincenzo dalla chat di dialogo (28/11/2026). Contiene le parti aggiunte all'issue 1 dopo la sua apertura, nel caso in cui Code l'avesse già letta prima. Quello che è già stato fatto o messo in roadmap si salta.

**Regola per le prossime volte (da scrivere in CLAUDE.md):** ogni "riferisci" di Vincenzo è un'issue nuova. Le issue si seguono in ordine di numero, una dopo l'altra, a fine di ogni versione. Un'issue già aperta non viene modificata dopo: le aggiunte arrivano in un'issue nuova. Quando un'issue è messa in roadmap o fatta, va scritto nell'issue con un commento e poi va chiusa.

**Regola contro i doppioni (da scrivere in CLAUDE.md):**
- Questa issue ripete alcune parti dell'issue 1: se l'issue 1 è già stata letta per intero, queste parti sono già fatte o già in roadmap e vanno **saltate, non rifatte**.
- Prima di iniziare qualsiasi punto di qualsiasi issue, controlla in `ROADMAP.md`: se il punto c'è già (fatto, in corso o in programma) non si rifà e non si duplica.
- Nel commento di chiusura di ogni issue si scrive punto per punto: "fatto", "messo in roadmap" oppure "già presente, saltato".

## Regole

- **Regola nuova da scrivere in CLAUDE.md:** da ora in poi, alla fine di ogni versione, controlla le issue aperte su GitHub e segui quelle di Vincenzo. Sono i comandi che arrivano dalla chat di dialogo con la parola "riferisci". Quando un'issue è stata messa in roadmap o fatta, scrivilo nell'issue con un commento e chiudila.

- **Regola nuova da scrivere in CLAUDE.md: modello e impegno scelti da Code per ogni pezzo di lavoro.** Vincenzo non vuole cambiare a mano modello e impegno. Modello e impegno della sessione si cambiano solo dalla pagina: Vincenzo li imposta una volta al massimo e li lascia così. Code divide il lavoro e affida i pezzi ad aiutanti interni (subagenti), scegliendo per ognuno **sia il modello sia l'impegno**, col criterio "miglior resa, minimo costo":
   - lavori difficili (architettura, intelligenza dei nemici, correzioni delicate): modello forte, impegno alto;
   - lavori semplici (controlli, foto, ricerche nei file, prove ripetitive): modello leggero, impegno basso o medio;
   - quando un pezzo fallisce o il risultato è dubbio, si ripete con modello o impegno più alti.
   Nel resoconto di fine versione Code scrive quali modelli e impegni ha usato e per cosa.

## PRIORITÀ: difetto grave nella 0.1.40 (prima di tutto il resto)

Segnalato da Vincenzo provando la 0.1.40 sul Pixel: **il personaggio tiene la spada dalla punta e non dall'impugnatura**, cioè l'arma è capovolta in mano. Per ora l'ha visto con la spada.

- **Causa probabile da verificare:** nei modelli nuovi delle armi il punto d'aggancio alla mano, oppure l'orientamento del modello, è sulla punta invece che sull'impugnatura.
- **Correzione:** si gira il modello o si sposta l'aggancio sull'impugnatura, con la punta verso fuori. Va corretta la causa e non va nascosta l'arma.
- **Controllo completo:** ogni arma e ogni pezzo di armatura, dalla testa ai piedi. Quindi elmi, spalle, petto, braccia, guanti, gambe, stivali, scudi e mantello, in tutte le animazioni e le pose (corsa, salto, attacchi, arrampicata, nuoto, issata). Per ognuno vanno verificati posto giusto, verso giusto e che il pezzo segua il corpo nei movimenti.
- **Perché non si ripeta:**
  - **Foto ingrandite fisse prima di ogni push:** ogni arma in mano e ogni pezzo d'armatura indossato, fotogramma per fotogramma, guardate una per una (vedi lo strumento `foglio_armi.gd`).
  - **Prova automatica in `test/prova.gd`:** per ogni arma l'impugnatura deve stare nella mano e la punta verso fuori; per ogni pezzo d'armatura il pezzo deve stare sull'osso giusto e nel verso giusto.
  - **Elenco del controllo da giocatore in CLAUDE.md:** aggiungere "armi impugnate al contrario, armature fuori posto o girate".
- Nella nota della versione si scrive cosa è stato corretto.

## Guida di stile (decisione di Vincenzo, 28/11)

Vincenzo ha mandato 52 brevi clip dark fantasy come **riferimento per protagonista, bot, nemici, NPC, ambienti, suoni, musica, tono e atmosfera**. Le clip non sono nel repository e non vanno messe: sono di altri e il repository è pubblico. Qui sotto c'è la loro analisi. Vale solo come ispirazione: niente copie, niente personaggi riconoscibili (per esempio un elmo a punte stile Sauron o lo spadone stile Berserk).

**Che cosa hanno in comune**
- **Colore:** 34 su 52 sono quasi in bianco e nero. Le altre hanno un solo colore dominante: blu notte (11), arancio di fuoco o di tramonto (7), qualche fiamma verde malata o rosa.
- **Luce:** buio quasi totale (luminosità media 23%), contrasto forte, luce di taglio che fa brillare solo i bordi dell'armatura. Le figure si leggono dalla sagoma.
- **Movimento:** lento e solenne, cioè mantelli, capelli, cenere, neve, braci e corvi. Pochi stacchi.
- **Tono:** sacro e decaduto, lutto, penitenza, regalità corrotta, silenzio. È vicino a Blasphemous e al mondo del Dormiente.

**Come tradurlo nel gioco (pixel art a circa 640x360: si traducono colori, sagome e luce, non il fotorealismo)**
- **Ambienti:** base grigia desaturata più un solo colore d'accento per zona o per "meteo dei sogni" (blu notte, arancio fuoco, verde malato per il Dormiente). Nebbia a strati, rovine, campi di spade conficcate, corvi, cenere che cade.
- **Protagonista (il Non Narrato):** armatura scura e logora con mantello, sagoma leggibile, luce di taglio sui bordi grazie alle mappe delle normali. La posa in ginocchio appoggiato alla spada va usata per la rinascita, il riposo e la schermata iniziale.
- **Bot:** gioca con il protagonista, quindi stesso stile. Quando compare come fantasma (fantasma dell'essenza, fantasmi delle partite passate) diventa una **sagoma bianca o pallida che si dissolve in polvere**.
- **Nemici:** cavalieri caduti in armatura pesante e figure incappucciate. Morendo si dissolvono in cenere o polvere.
- **Boss, mid boss e boss segreti:** re e regine con corone di spine o di punte, maschere di pietra spaccata, aureole spezzate, fiamme di un colore innaturale (verde, rosa). Sono le "leggende corrotte".
- **NPC:** figure velate o incappucciate, penitenti e pellegrini. Sagome tranquille, palette più calda (una candela, una lanterna) per distinguerli dai nemici.
- **Interfaccia e titolo:** nero, argento consumato, un solo colore d'accento, scritte sobrie.
- **Suoni e musica:** le clip sono mute, quindi contano solo l'atmosfera e il tono. Va bene: bordoni gravi, cori lontani, campane, archi bassi, metallo che stride, vento, braci. Il silenzio si usa come strumento: musica che sparisce prima dei momenti forti. Solo materiale CC0 o generato nel codice, come da regole.
- **Particelle:** cenere, braci, neve, corvi, polvere di dissoluzione. Sono legate a `Dispositivo.profilo`.
- **Controllo:** a ogni versione grafica, foto da confrontare con questa guida (buio, una sola tinta d'accento, sagome leggibili anche sul Pixel).

## Commento del 2026-11-28

Punto per punto:

- Regola "ogni riferisci è un'issue nuova, in ordine di numero, senza modifiche dopo l'apertura": **fatto** (CLAUDE.md).
- Regola contro i doppioni (prima si guarda `ROADMAP.md`, chiusura punto per punto): **fatto** (CLAUDE.md).
- Regola delle issue a fine versione: **già presente, saltato** (dall'issue #1).
- Regola modelli e impegni: **già presente, saltato** (dall'issue #1).
- Spada capovolta: **già presente, saltato** (fatto nella 0.1.42 con l'issue #1).
- Guida di stile: **messo in roadmap** (punto 10, con le fasi 10.1 atmosfera e 10.2 figure). Il confronto con la guida è aggiunto al controllo da giocatore in CLAUDE.md. Le clip non sono e non andranno nel repository.
