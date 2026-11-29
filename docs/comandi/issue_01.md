# Issue #1: Roadmap: comando di Vincenzo del 28/11 (priorità: spada capovolta)

Copia fedele dall'issue #1 di GitHub (closed, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Comando di Vincenzo dalla chat di dialogo (parola "riferisci", 28/11/2026). Va letto da Code **dopo** aver finito il lavoro in corso (0.1.40): non interrompere niente per questo.

## Come procedere

1. Finisci e pubblica il lavoro in corso.
2. Leggi questo elenco e controlla nel codice cosa esiste già. Diverse idee sono già presenti in parte, per esempio trappole, accessibilità, nemesi, adattamento al calore e vibrazione: lì si **completa e migliora**, non si rifà da capo.
3. Metti tutto in `ROADMAP.md` come nuovi punti, divisi in fasi, rispettando la regola "una stanza perfetta, poi si cresce". I boss dei mondi veri, gli NPC e la storia vengono dopo la base, come dice CLAUDE.md.
4. Per ogni fase dai a Vincenzo impegno, modello e Ricerca, poi aspetta la parola "via".
5. Valgono tutte le regole di CLAUDE.md. In particolare: si corregge il difetto, non si toglie ciò che funziona; la memoria non si cancella mai; i nemici non vanno mai in pausa durante il bot.
6. **Regola nuova da scrivere in CLAUDE.md:** da ora in poi, alla fine di ogni versione, controlla le issue aperte su GitHub e segui quelle di Vincenzo. Sono i comandi che arrivano dalla chat di dialogo con la parola "riferisci". Quando un'issue è stata messa in roadmap o fatta, scrivilo nell'issue con un commento e chiudila.

7. **Regola nuova da scrivere in CLAUDE.md: modello e impegno scelti da Code per ogni pezzo di lavoro.** Vincenzo non vuole cambiare a mano modello e impegno. Modello e impegno della sessione si cambiano solo dalla pagina: Vincenzo li imposta una volta al massimo e li lascia così. Code divide il lavoro e affida i pezzi ad aiutanti interni (subagenti), scegliendo per ognuno **sia il modello sia l'impegno**, col criterio "miglior resa, minimo costo":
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

## A. Boss e struttura (decisione di Vincenzo)

- **Livello di prova:** quattro ondate, poi un **mid boss** alla fine della quarta.
- **Mondi veri:** ogni mondo ha il suo boss e un **boss segreto**.
- **Finali:** un **final boss** porta al finale normale. Un **secret final boss** porta al finale vero, quello segreto. Sono due boss diversi.
- **Boss segreti, stile Final Fantasy X:**
  - In ogni mondo ci sono tre frammenti di sigillo, ognuno in una stanza segreta diversa: una dietro un muro da rompere, una in un passaggio sommerso, una dopo una stanza sfida.
  - Ogni frammento ha un indizio scritto, un pezzo di filastrocca o di leggenda.
  - La porta del boss segreto si vede subito, sigillata. A ogni frammento trovato si accende un simbolo.
  - Ogni boss segreto è una versione corrotta della leggenda di quel mondo, "riscritta" dal Dormiente. È più forte di tutto il resto.
  - Ricompensa: un'arma o reliquia unica e una pagina segreta del diario sulla verità del Dormiente. Battuti tutti i boss segreti si apre il secret final boss.
- **Subito, nel livello di prova:** un piccolo esempio con un frammento nascosto e una porta segreta, per provare il sistema.

## B. Intelligenza e memoria di tutti (decisione di Vincenzo)

- **Nemesi per tutti:** protagonista, nemici semplici, mid boss, boss, boss segreti, final boss, secret final boss e, più avanti, NPC. Tutti ricordano e imparano.
- **Unire i due sistemi:**
  - Dal bot di Minecraft si prendono le **regole scritte**. Dopo ogni scontro il personaggio annota cosa ha funzionato e cosa no, per esempio "contro questo giocatore la schivata a sinistra fallisce", e la volta dopo rilegge quelle regole e le usa.
  - Dal Nemesis System si prendono memoria personale, rancori, cicatrici e crescita nel tempo.
  - Ogni personaggio ha il suo quaderno di regole, mai cancellato, e una storia che cresce.
- **NPC, più avanti:** mercanti, missioni, personaggi che sbloccano funzioni, come nei classici giochi di ruolo. Anche loro con memoria:
  - il mercante cambia i prezzi se torni spesso;
  - chi ti ha dato una missione sa se l'hai tradito;
  - un NPC salvato può aiutarti contro quel boss.

## C. Crescita del protagonista (decisione di Vincenzo)

Obiettivo di Vincenzo: i nemici sono intelligenti e duri, e il gioco non si finisce alla prima partita, ma chi gioca deve poter crescere per combattere alla pari.

- **Essenza:** si ottiene uccidendo nemici, soprattutto nemesi e boss. Con l'essenza si sale di livello e si mettono punti in vita, forza, agilità, resistenza e mente (la magia).
- **Albero delle abilità:** rami guerriero, cacciatore con l'arco, mistico con la magia e acrobata con schivate e arrampicate. I rami si possono mescolare.
- **Armi e armature:** si migliorano con materiali presi dai nemici e possono ricevere effetti (fuoco, sanguinamento, veleno).
- **Magie:** si trovano o le insegnano gli NPC, e crescono con l'uso.
- **Equilibrio:** più cresci, più i nemici si adattano. Il gioco non diventa mai facile, ma si sente la crescita.
- **Quando muori:**
  - Restano livelli, statistiche, abilità, magie imparate e miglioramenti fissi di armi e armature.
  - Si perdono pozioni, reliquie, potenziamenti temporanei e l'essenza non spesa.
  - L'essenza persa resta nel punto della morte. Ritrovandola scegli fra due cose:
    1. **Recuperarla tutta.**
    2. **Liberare il fantasma:** un'ombra del Non Narrato combatte al tuo fianco per qualche secondo. La forza cresce in proporzione all'essenza: con 1000 è molto più forte che con 100. Il fantasma combatte con lo stile imparato dalle tue partite e dal bot. Si può tenere da parte e chiamare più tardi, per esempio contro il boss.

## D. Idee per le prossime versioni (Vincenzo: "tutte")

1. **Suoni veri:** pacchetti CC0 (per esempio Kenney) per colpi, passi, ossa e acqua, al posto di musica e suoni fatti al computer.
2. **Parata e contrattacco** alla Blasphemous: la parata al momento giusto apre la guardia del nemico.
3. **Vibrazione sul Pixel** per colpi, atterraggi e danni subiti.
4. **Mini-boss nemesi:** il nemico che ti ha ucciso torna più forte, con nome e cicatrice.
5. **Adattamento al telefono:** con calore o batteria bassa la grafica scende da sola senza scatti.
6. **Mappa dei segreti:** si disegna esplorando e segna i muri sospetti, senza svelare cosa c'è dietro.
7. **Colpi più sentiti:** schizzi e scintille diversi per ossa, pietra e legno; il nemico barcolla in modo diverso secondo l'arma.
8. **Nemici che collaborano:** l'arciere resta indietro mentre lo scheletro blocca; il mago cura i feriti.
9. **Ambiente che reagisce:** le torce si spengono con colpi o acqua; al buio i nemici vedono meno, e anche tu.
10. **Statistiche di fine sogno:** come sei morto, chi ti ha ucciso, cosa hanno imparato i nemici.
11. **Armi che si evolvono:** usandole si sbloccano mosse nuove.
12. **Reliquie a scelta** come in Hades: cambiano le regole del sogno, per esempio colpi che bruciano o una schivata che lascia un'eco che colpisce.
13. **Meteo dei sogni:** nebbia, pioggia, sangue o silenzio a caso, con effetti su luci, suoni e nemici.
14. **Esecuzioni** alla Blasphemous sui nemici storditi.
15. **Trappole da usare contro i nemici:** spuntoni, lame e pavimenti che crollano.
16. **Dormiente che si agita:** più resti nel sogno, più il mondo trema e arrivano nemici strani.
17. **Accessibilità completa:** daltonismo, sottotitoli dei suoni, mira assistita, velocità regolabile.
18. **Bot spettatore:** replica accelerata della partita del bot, con le scritte delle sue decisioni.
19. **Fantasmi delle partite passate:** vedi la parte C.
20. **Combo con l'ambiente:** un nemico spinto in acqua, sugli spuntoni o giù da una piattaforma prende un colpo critico.
21. **Nemici con paura:** i deboli, soli o feriti, scappano e tornano con rinforzi.
22. **Altari del patto:** vita massima in cambio di un potere forte.
23. **Colpi caricati:** tenendo premuto l'arma si carica, con una luce che cresce, e il colpo sfonda le difese.
24. **Musica che segue le azioni:** tamburi sui colpi riusciti, suono grave quando sei quasi morto.
25. **Stanze sfida:** a tempo, senza danni o solo con l'arco, con ricompense rare.
26. **Telecamera da regista:** zoom sui colpi forti, rallentatore sull'ultimo nemico dell'ondata, inquadratura larga nelle stanze grandi.
27. **Diario del Non Narrato:** si scrive da solo con imprese e morti.
28. **Salvataggio nel cloud** fra dispositivi. Nota: per ora la Odin non si considera, quindi solo predisposizione.
29. **Rivalità fra nemici:** chi è stato abbandonato da un compagno poi non lo protegge.
30. **Prede che diventano predatori:** un nemico semplice che ti uccide più volte sale di grado, cambia aspetto e diventa un mini-boss con nome.
31. **Boss preparati:** prima dello scontro il boss legge le regole imparate dai nemici di quel mondo.
32. **Sfuggire alle abitudini:** il gioco mostra, senza numeri, quali mosse di chi gioca sono prevedibili.
33. **Voci di corridoio:** gli NPC raccontano chi ti dà la caccia.
34. **Vendette su misura:** se gli hai rubato l'arma torna con una che contrasta la tua; se l'hai bruciato evita il fuoco.
35. **Ferite che restano:** protezione o meno uso della parte colpita, cicatrici visibili.
36. **Il protagonista impara:** contro i nemici battuti spesso colpisce un po' più forte e legge prima i loro attacchi.
37. **Osservatori:** nemici che guardano senza attaccare e scappano a "riferire" agli altri; uccisi prima, il gruppo resta impreparato.
38. **Leggende di chi gioca:** dopo imprese rare, per esempio un boss battuto senza essere colpito, alcuni nemici scappano al primo sguardo.
39. **Mercante della nemesi:** vende informazioni sui nemici che ti cacciano.
40. **Alleanze fra boss:** un boss segreto lasciato in vita può comparire nello scontro col boss del mondo dopo.

## Commento del 2026-11-28

Punto per punto:

- Spada capovolta (priorità): **fatto** nella 0.1.42. La causa era la regola "il lato più largo è la punta" (nelle spade il lato largo è la guardia). Ora il verso della punta è scritto per ogni arma; corrette spade, spadone, pugnali, lama dei sepolti e bacchetta, anche in mano ai nemici. Controllo completo di armi e armature in tutte le animazioni: l'unico altro difetto, l'elmo con le corna tutto bianco, è corretto. Prova automatica `_prova_impugnature` in `test/prova.gd` (provata girando apposta la spada: se ne accorge). Voce "armi impugnate al contrario, armature fuori posto o girate" aggiunta al controllo da giocatore. Nota della versione scritta.
- Regola delle issue a fine versione: **fatto** (CLAUDE.md).
- Regola modelli e impegni per i subagenti: **fatto** (CLAUDE.md).
- A. Boss e struttura: **messo in roadmap** (punto 8 per il mid boss e l'esempio di frammento e porta segreta, punto 9 per mondi, boss segreti e finali).
- B. Intelligenza e memoria di tutti: **messo in roadmap** (punto 6; NPC nel punto 9).
- C. Crescita del protagonista: **messo in roadmap** (punto 7).
- D. Le 40 idee: **messo in roadmap** (punti 5-9, divise in fasi; dove una cosa c'era già in parte si completa).
- Guida di stile: **messo in roadmap** con l'issue #2 (punto 10).
