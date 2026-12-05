# Novità di NonNarrato

## 0.1 — Pulizia, prima parte

- **Sul telefono il bot non scrive più messaggi di prova**: restano solo nelle prove sul computer.
- **Corretto: errore se i dardi del ripiano erano già stati raccolti** quando il ripiano si rompeva.
- **La partita di prova del bot ha più tempo di scorta**: finiva a volte a metà (due livelli fatti, rifugio no) perché il tetto era stretto. Nemici e memoria non cambiano.
- **Due brani nuovi di sottofondo** (scuri, senza ritmo, di libero uso) si aggiungono alla musica nelle stanze tranquille e si ritirano nella lotta e nel rifugio.
- **Grana di pellicola nel buio**: con «Colori del film» acceso, le zone più scure hanno un velo di grana che si muove piano (shader di libero uso, adattato). Si spegne con «Colori del film».
- **L'aria ondeggia sopra i miraggi**: piattaforme, muri e figure finte tremano piano, come l'aria calda; si fermano quando la pietra veggente li rivela. Con la nebbia spenta (o col caldo del telefono) non c'è.
- **Un po' meno lavoro per il telefono**: l'acqua e i contorni usano uno shader solo invece di uno per ogni vasca o pezzo, lo sfondo 3D si ferma quando il gioco è in pausa e il menu non si ricarica mentre è chiuso. Niente è stato tolto.
- Dietro le quinte (non si vede): 14 pezzi di codice mai usati tolti, le prove automatiche hanno un elenco solo e sono
  divise in otto file, menu, HUD, stanza e nemici spezzati in più file ciascuno, il file delle istruzioni di lavoro è passato da 2221 a circa 380 righe.

## 0.1 — Il bot gioca come te

- **Corretto: chiusi dentro l'arena.** Vinta l'arena del Cuore della cripta, la parete che stringe tornava indietro ma
  restava lì, davanti alla porta d'uscita: non si poteva più uscire. Ora rientra nella pietra appena è tornata al suo posto.
- **Il bot di prova gioca una partita intera**: finito il sogno nella cripta va all'uscita e attraversa i livelli dopo,
  parla con chi incontra, legge lapidi e ricordi, cerca i frammenti e i muri crepati, usa altari e postazioni, compra dal
  mercante quando gli serve, torna al rifugio da un altare e riparte dal portale. Non fa mai le cose nello stesso ordine.
- **Il suo rapporto dice, posto per posto, cosa c'era da usare e cosa è rimasto mai toccato**: così si vede subito una
  porta che non si apre o una cosa che nessuno raggiunge.

## 0.1 — Un menu pulito

- **La pausa ha quattro voci**: Riprendi, Mappa e inventario, Impostazioni, Salva e torna al titolo. La voce scelta si
  accende con una piccola fiamma e un filo sottile; l'occhio guarda dal fregio, dietro c'è la stanza nella nebbia.
- **Mappa e inventario in quattro schede**: la mappa, la crescita (punti e abilità, prima nascosti fra le impostazioni),
  l'inventario con l'equipaggiamento che hai trovato (si cambia da qui) e il diario col bestiario.
- **Impostazioni più chiare**: in ogni scheda solo le voci che servono a chi gioca, ordinate e spiegate. "Indietro" in
  basso torna su di un livello, anche col tasto Indietro del telefono. Le schede scorrono con LB e RB.
- **La schermata iniziale ha solo Continua, Nuovo sogno, Impostazioni** (ed Esci sul computer), con il posto di
  salvataggio in una riga piccola sotto.
- **Le cose da sviluppatore stanno in un menu nascosto**: il bot, l'aspetto e le mosse da provare, il debug, le misure del
  telefono e le voci tecniche della grafica. Si apre con sette tocchi sul numero della versione (o premendo le due levette
  insieme) e resta aperto finché non lo richiudi da lì.

## 0.1 — Il rifugio, finito

- **Un rifugio vero**: muro con finestre da cui entra la luna, l'altare in un'alcova fra due stendardi, un focolare acceso
  con fiamme, faville, fumo e l'aria che trema (e si sente crepitare), il tavolo della crescita col libro aperto, un leggio,
  la bancarella del mercante, letti per gli ospiti, panche, barili, l'incudine. Drappi ed edera si muovono nell'aria.
- **Il rifugio cambia con te**: una tacca graffiata nel muro per ogni sogno vissuto; lumini accesi davanti all'altare per
  ogni gesto di pietà, crepe e muffa se sei crudele; una luce sulla mensola delle memorie per ogni boss battuto; ragnatele
  negli angoli col passare delle notti; il letto di chi se n'è andato resta freddo.
- **Gli ospiti hanno la loro giornata**: al rifugio si arriva di sera e il tempo passa mentre resti. La sera siedono al
  focolare, poi lavorano, la notte dormono nel loro letto (ci vanno a piedi, anche per le scale), all'alba si rialzano.
  Parlano di quello che è successo: un furto nella notte, gli incubi, la tua morte, un boss battuto, chi se n'è andato.
- **Il mercante ha una merce che finisce**: ogni notte torna; non vende fiasche se le tue sono già piene e ti dice quando non
  bastano le monete. Ogni postazione si sente quando la usi.
- **Musica e suoni del rifugio**: un tema suo, a tempo con la musica del gioco, e un ambiente di fuoco, vento, gocce e voci
  lontane (suoni liberi CC0 da OpenGameArt).
- **La frase di una nemesi non ti segue più** nella stanza dopo.
- **Rifugio rifinito dopo il controllo delle foto**: arrivi accanto al tavolo, non più dentro il fuoco; gli ospiti siedono
  sulla panca e dormono sul materasso; la notte si vede (penombra più fonda e fredda, torce più basse); i letti hanno
  cuscino e coperta; la scala ha i pali sotto i pianerottoli; il portale è un varco scuro con l'orlo di luce dentro la
  porta; i lumini hanno la fiammella; la luna si ferma sul pavimento del piano di sopra; la telecamera mostra i due piani
  interi; la leva a schermo si fa trasparente sopra l'altare e le cose da usare; topi più piccoli e scuri.

## 0.1 — Correzioni dalla revisione completa del gioco

- **Monete, fiasche e pozioni passano con te**: cambiando livello, entrando e uscendo dalla porta dei sigilli e partendo dal
  portale del rifugio le monete restano, le pozioni in corso continuano e le fiasche non si riempiono più da sole (solo
  all'altare del riposo).
- **«Continua» riprende davvero da dove eri**: riaprire il gioco nel rifugio non fa più passare un'altra notte (né furti),
  l'altare del riposo resta, e la porta dei sigilli non resta bloccata dopo essere tornati al titolo.
- **Nei livelli i caduti restano caduti**: niente più ondate fuori dalla cripta di prova. Il Custode del Nome, battuto, non
  si rialza più quattro secondi dopo; la porta dei sigilli si addormenta fino al sogno seguente.
- **L'arena con la parete che avanza finisce sempre**: la seconda ondata nasce davanti alla parete, mai dietro.
- **Giù + salto tenendo una direzione** ti fa scendere dalla piattaforma senza riprenderla con le mani, e dopo le
  piattaforme reggono come sempre.
- **Spostando i tasti a schermo il gioco resta in pausa**, e «Fatto» riapre il menu sempre in pausa.
- **Un tocco vale una volta sola**: nei dialoghi, nell'introduzione e nei finali un tocco passa una riga, non due.
- **Salvataggi più sicuri**: un file rimasto vuoto o tagliato (telefono spento di colpo, memoria piena) non prende più il
  posto di quello buono e non rovina la copia di riserva.
- **Ogni posto di salvataggio è una partita sua**: un posto nuovo comincia con l'introduzione e dal primo sogno, e le armi e
  le armature che quel posto non ha ancora trovato tornano quelle di partenza. I nemici ricordano tutto, in ogni posto.
- **Il mimic si accuccia prima del morso**: come il ghoul, ora il suo balzo si vede arrivare.
- **La soglia dei finali si riapre solo ribattendo i boss**: dopo un finale, il ciclo nuovo chiede di nuovo i sigilli.
- **Il bot di prova**: fermato durante uno schermo nero torna sempre al titolo e la tua partita si salva di nuovo; avviato
  dal rifugio fa le prove nella cripta; fermato durante le misure non cambia più niente.
- **«Continua» tiene tutto**: i cuori in più, la faretra, la spedizione in corso e il sogno con le ondate già finite;
  l'altare del rifugio non lascia più un punto di ripresa sbagliato nei livelli. L'orologio del sogno conta solo il tempo
  giocato.
- **I nemici ricordano meglio**: la memoria si salva anche quando il telefono mette il gioco da parte; le vendette non
  cacciano più le nemesi forti; i veterani dei livelli tengono il loro posto.
- **Combattimento più giusto**: l'arma non cambia a metà di un tiro o di un colpo; frenesia del ghoul e giuramento della
  Penitenza si interrompono davvero; il Boia resta scoperto solo dopo la carica; i boss con la lunga portata colpiscono
  dove si vede; nessun colpo arriva a schermo nero.
- **Dialoghi e menu**: il menu di pausa non si apre più sopra un dialogo o una scelta; riassegnando un tasto si può
  annullare con Indietro e non si ruba un tasto già usato altrove; i testi dei dialoghi non escono più ingranditi due volte.
- **Il silenzio del sogno resta silenzio**, il Dormiente non si fa sentire nel rifugio, i nemici strani nascono sul
  pavimento e le stanze dei livelli costruite dopo prendono la grafica scelta.
- **Aggiornamento più sicuro**: un file scaricato senza impronta o rifiutato si cancella e si riscarica.
- **Armi più belle**: scudo tondo con borchie e assi, scudo chiodato girato dal lato giusto, bacchetta e pugnale più
  spessi, spadone liscio, il gigante senza macchie scure e l'Eremita col suo cappello.
- Da confermare sul telefono: il tocco che valeva doppio non si riproduce sul computer (corretto simulandolo).

## 0.1 — Il bottino ti segue sempre

- **Tutto ciò che si raccoglie ti viene incontro**: anche le pozioni dei forzieri e i dardi del ripiano di legno volano verso
  di te quando sei vicino (prima restavano fermi). Mai attraverso la pietra: i dardi sul ripiano intero aspettano che lo rompi.

## 0.1 — Nessun nemico si perde nel vuoto

- **Ondate che finiscono sempre**: un nemico poteva cadere fuori dal mondo, sotto la galleria, e l'ondata restava aperta
  per sempre. Ora i rinforzi e gli alleati dei boss nascono dalla parte giusta del muro, su un pavimento, e chi cade sotto il
  fondo torna dove stava in piedi.

## 0.1 — Ronde più naturali, schermo che riposa

- **Ronde più naturali**: i nemici di ronda non si fermano più di colpo a fine giro (il gioco li credeva incastrati).
- **In secondo piano** il gioco smette di disegnare e riprende appena torni: meno lavoro per il telefono e niente errori
  dello schermo quando Android lo toglie.
- **Il bot di prova** misura gli effetti cambiando le impostazioni a schermo coperto (niente scatti visibili) e la
  compilazione controlla anche l'HUD con uno schermo virtuale.

## 0.1 — Mosse delle armi, nemici che salgono, musica dei boss

- **Una mossa in più per ogni arma**: giù + Attacca, da terra. Affondo con la spada, spaccaguardia con l'ascia, passo
  dell'ombra col pugnale, mulinello con lo spadone, schianto con la bipenne, spinta col bastone, scintilla con la bacchetta,
  calcio a mani nude, colpo di legno o di calcio con arco e balestra. Si impara trovando nel sogno un'arma di quella
  famiglia; costa un po' di fiato. Il menu le elenca nell'inventario.
- **Musica dei boss**: quando arriva un boss, sopra la lotta entra un coro grave con colpi pesanti e una campana.
- **I nemici si aggrappano ai bordi**: il Sepolto e il ghoul saltano verso il bordo dove sei salito, lo afferrano e ci si
  issano; se il salto è corto lo prendono al volo. Se li colpisci mentre si tirano su, cadono. E per inseguirti sanno
  anche scendere.
- **Cose da usare più distanti**: la lapide della sala, il frammento della torre e la tavoletta del guardiano non stanno
  più attaccati all'altare o ai forzieri (Afferra prendeva la cosa sbagliata).
- **Corvi** sempre lontani da forzieri e oggetti.
- **Musica del boss**: se un boss sparisce senza essere battuto, la sua barra e la sua musica finiscono.
- **Inglese**: tradotte tutte le frasi dei dialoghi, delle pagine e dei ricordi.
- **Il bot di prova** ora spinge i nemici su trappole, acqua e vuoti, usa la pietra veggente, fa il giro del rifugio, prova
  ogni arma e misura gli FPS con molti nemici svegli.

## 0.1 — Armi che lasciano il segno

- **Armi con effetti**: la lama e l'ascia dei sepolti e il pugnale fanno sanguinare, il bastone dei sepolti avvelena (e
  chi è avvelenato cammina più piano), l'esplosione della magia brucia.
- **Gli oggetti si portano a casa**: un'arma o un'armatura trovata resta tua solo se arrivi a un altare (o al livello
  dopo); se muori prima, resta nel sogno.
- **Il mercante**: nel rifugio, accanto al portale, un banco dove spendere le monete (fiasca, materiali, pozioni).
- **Boss più svegli**: nella seconda fase la nemesi più forte che ti conosce risponde alla chiamata del boss; e la
  Penitenza copia le tue abitudini (se rotoli tanto, schiva; se attacchi per primo, para).
- **Il Custode del Nome** lascia la Lama del Nome, che nessun forziere dà, e una pagina segreta del diario.
- **Musica**: ogni livello ha il suo tono; quando arriva un boss, un attimo di silenzio, poi la musica torna più grave.
- **Spedizioni più vive**: col passare delle notti più nemici, il Dormiente più inquieto, e a volte una leggenda da
  salvare in fondo al luogo.
- **Anche in inglese**: molte più scritte tradotte.
- **Granelli tondi** negli effetti (scintille, polvere, sangue), al posto dei quadratini.

## 0.1 — Il pesce degli abissi e le vedette

- **Un pesce abissale nuovo**: lungo, scuro, con zanne su tutte e due le mascelle (quelle di sotto si aprono quando
  morde), la lanterna su uno stelo curvo e occhi lattiginosi. Quando muore si gira a pancia in su.
- **Le vedette**: a volte un nemico che ti vede per primo non attacca, ma corre ad avvisare i compagni lontani. Se lo
  fermi prima che arrivi, gli altri non sanno niente.
- **Il soffitto che crolla resta**: dopo un terremoto il masso grande resta a terra; lo scavalchi o lo rompi a colpi.
- **Le nemesi imparano anche dalle trappole**: chi hai battuto spingendolo sugli spuntoni o giù di sotto torna e non ci
  ricasca più.
- **Il bestiario racconta**: per ogni nemico dice cosa ha capito di te e quale mossa gli conviene.
- **Aggiornamenti più sicuri**: se lo scaricamento si interrompe riprende dal punto in cui era arrivato, aspettando un po'
  di più a ogni tentativo.
- **Più leggibile**: la tavoletta dei bracieri si legge anche accanto alla torcia, la porta segreta è di pietra con i
  simboli incisi, gli ospiti si vedono al buio, la scala del rifugio ha la sua struttura, i corpi a terra non hanno più
  il contorno chiaro, in alto a sinistra niente più spazio vuoto fra la vita e le risorse.
- **Salvataggi**: cambiare posto di salvataggio non rischia più di cancellare i dati.

## 0.1 — Il cuore della cripta

- **Un livello nuovo**: dopo "Le gallerie sepolte" arriva "Il cuore della cripta", con un'arena, una stanza di riposo con
  l'altare e la Velata, e in fondo la Penitenza che chiude le porte finché non cade.
- **I livelli hanno tutto**: altari, segreti, la Velata, le leggende da salvare, i viandanti, il meteo del sogno, la mappa
  e l'essenza persa ora funzionano anche nei livelli, non solo nella prima cripta. L'essenza persa morendo si ritrova
  nella stessa stanza anche quando le stanze si rimescolano.
- **Più rispetto per chi parla con te**: accanto alla Velata, agli ospiti e ai viandanti il Non Narrato abbassa la spada.
  Le loro frasi ora si leggono bene anche vicino alle torce.
- **La bipenne si lancia**: come l'ascia, ma più grande e pesante.
- **Nemici di guardia**: chi ha poco spazio per la ronda (il balestriere sulla balconata) sta di guardia e si gira ogni
  tanto, invece di camminare avanti e indietro sul posto. Anche chi esitava fra un passo e l'altro senza muoversi ora si
  ferma.
- **Più leggibili**: la Velata (col bastone piantato a terra) e la Penitenza (più grande e più chiara) si vedono meglio
  al buio; i fantasmi delle partite passate hanno l'aspetto del Non Narrato di oggi.
- **Consigli più chiari**: il consiglio dice il nome vero del tasto che hai vicino e, durante un boss, sale in alto per
  non coprire la barra.

## 0.1 — Luce HDR anche in Alta

- **Fuochi e magie più vivi anche in qualità Alta**: la misura fatta dal bot sul telefono dice che la luce HDR costa
  pochissimo, quindi ora è accesa di serie anche in Alta. Lo sfondo 3D resta acceso di serie solo in Ultra (in Alta
  costa troppo); si può accendere a mano in Grafica.

## 0.1 — Ultra sui telefoni di oggi

- **Riconosciuti i telefoni di punta più recenti**: con le schede video Mali-G1, Xclipse 950 e 960 (Exynos) e PowerVR
  (Tensor G5) il gioco ora sceglie da solo la qualità Ultra, con tutti gli effetti accesi. Prima sceglieva Alta o Media.
  Ultra viene scelta anche quando Android dice che il telefono è di ultima generazione.

## 0.1 — Aggiornamenti che non si perdono

- **L'aggiornamento riprende da solo**: se scarichi una versione nuova e il gioco va in secondo piano (o la rete salta),
  lo scaricamento non resta più fermo su "errore": riparte da solo appena torni nel gioco.

## 0.1 — Fuochi che brillano

- **Luce HDR**: in qualità Ultra fuochi, magie e scintille brillano oltre il bianco col bagliore vero della scheda video;
  tutto il resto resta com'era. In Alta si accende a mano in Grafica ("Luce HDR").

## 0.1 — Più fluido, più nitido

- **FSR 1 di AMD**: nuovo filtro di ingrandimento in Grafica, per chi abbassa la risoluzione interna (bordi netti senza
  scalini).
- **Ultra davvero al massimo**: in qualità "ultra" il gioco chiede allo schermo la frequenza più alta che regge (90 o
  120 Hz); si può sempre scegliere a mano in Schermo.
- **Sfondo lontano in 3D solo in Ultra**: in "Alta" il gioco era più lento del dovuto; si riaccende a mano in Grafica.
  Il bot ora misura quanto costa ogni effetto, per decidere coi numeri veri.

## 0.1 — L'occhio ti guarda

- **Un occhio che non è di nessuno**: all'avvio, nel menu e nella schermata del titolo un occhio né destro né sinistro
  segue il tuo dito, sbatte a ritmo strano e riflette cose che non ci sono.
- **Si ricorda di te**: dopo tante morti è rosso e stanco, se sei stato crudele si fa verde e malato, se sei stato
  pietoso si accende d'oro; se torni dopo tanto tempo si spalanca.

## 0.1 — Chi incontri è vivo

- **La Velata, gli ospiti e i viandanti non stanno più fermi**: respirano, lavorano, si siedono, dormono quando il sogno
  è tardi, si girano verso di te e ti salutano.
- **Ricordano chi sei**: se sei armato e ferito fanno un passo indietro; se li hai traditi o sei stato crudele restano
  freddi. Ogni tanto dicono una frase breve secondo l'umore e quello che hai fatto.

## 0.1 — Il mondo vive senza di te

- **Niente di fermo**: stendardi, edera, gabbie e lampadari si muovono con l'aria; gocce cadono dai soffitti; topi
  zampettano sul pavimento e scappano quando arrivi; corvi passano lontano e qualcuno con una lanterna attraversa le sale
  oltre i muri.
- **Nemici con le loro abitudini**: finché non ti vedono, due nemici vicini si fermano a parlare fra loro e il ghoul
  mangia vicino alle ossa. Appena ti vedono o ti sentono, tornano a cercarti.
- **Menu e avvio vivi**: braci e nebbia dietro il menu e il titolo, l'occhio dell'avvio che si guarda intorno, sbatte
  e respira.
- **HUD che respira**: piccole fiamme sulle icone, la barra della vita che batte quando sei in pericolo.

## 0.1 — Le sale oltre i muri

- **Uno sfondo vero in 3D**: dalle brecce, dagli archi e dalle grate si vedono sale di colonne in prospettiva, una sopra
  l'altra, con torce lontane che accendono la nebbia. Spostandoti le colonne vicine scorrono più veloci di quelle in fondo.
  In qualità "alta" e "ultra" (in "ultra" anche la luce che rimbalza sulle pietre); si può spegnere in Grafica.

## 0.1 — Movimenti più fluidi, tutto Forward+

- **Nemici e boss a 30 fotogrammi al secondo** nelle loro mosse, **il Non Narrato a 60**: movimenti più morbidi, stessi
  tempi di gioco (nessun colpo arriva prima o dopo).
- **Ombre di contatto**: personaggi, nemici e oggetti hanno le ombre fra braccia e busto, nelle pieghe e dove l'arma tocca
  la mano, calcolate dal motore Forward+.

## 0.1 — Luce e acqua

- **Acqua vera**: sotto il pelo si vede quel che c'è dietro, mosso dalle onde; luci che danzano sul fondo, creste chiare
  sulle onde e un riflesso che sfuma piano.
- **Fiamme nella foschia**: ogni torcia, candela e braciere accende l'aria attorno, con un alone caldo che tremola.
- **Il Non Narrato si legge al buio**: un filo di luce fredda sui bordi del corpo, dell'armatura e delle armi, come i nemici.
- **Ombre dei muri più morbide**: niente più rettangoli di luce tagliati di netto.

## 0.1 — Il mondo ha profondità

- **Dietro i muri c'è un mondo**: da archi, grate, cancelli e brecce nel muro si vedono gallerie lontane, una dietro
  l'altra, con colonnati, statue, sarcofagi e ossa. Ogni strato scorre alla sua velocità: i lontani lenti, i vicini veloci.
- **Più lontano, più sbiadito**: gli strati lontani sono più chiari, nebbiosi, azzurrini e sfocati; fra uno strato e
  l'altro passano nebbia e raggi di luce. Il colore degli strati segue la zona (cripta, galleria, sotterraneo).
- **Brecce nel muro**: il muro di fondo ha squarci con lo spessore della pietra, da cui guardare il fondo.

## 0.1 — Il doppio dei dettagli

- **Scala ×2 su tutti i dispositivi**: il mondo si disegna a metà della risoluzione dello schermo e si ingrandisce due
  volte, con personaggi, nemici, oggetti e muri a doppia definizione in ogni qualità grafica (prima solo in "alta").
  Sul Pixel 8 Pro il mondo è a 1496×672, sulla Odin a 960×540 (si vede un po' meno di stanza, ma tutto è più grande e
  dettagliato). Scritte, HUD e menu restano a risoluzione piena.
- Chi vuole più velocità può spegnere "Figure dettagliate" in Grafica.

## 0.1 — Forward+

- **Motore grafico Forward+ su tutti i dispositivi**, anche sui telefoni (prima "Mobile"): è la base per le luci, le ombre,
  l'acqua e i riflessi nuovi delle prossime versioni. Oggi il gioco si vede uguale a prima.
- Se un telefono vecchio va più lento, abbassa la qualità nelle impostazioni (Grafica).

## 0.1 — Poche parole, più storia

- **Scritte dei nemici corte**: quando una nemesi ti riconosce compare una riga sola, col suo nome, una frase breve e cosa
  ha imparato in poche parole (per esempio "para i colpi"). Anche "cade, tornerà" e la vendetta stanno in una riga.
  Frasi nuove, più corte e più varie (cinque per nemico).
- **I dettagli non si perdono**: tutto quello che una nemesi sa di te si legge nel bestiario (menu, Mappa e diario), nel
  diario e nel riepilogo di fine sogno. Ai nemici non si toglie niente.
- **Più storia**: a ogni sogno nuovo il Dormiente ti accoglie con una frase diversa (trenta in tutto).
- Il bottino dei boss sta in una riga sola.

## 0.1 — Arco e balestra in mano

- **Si tira solo con l'arma giusta**: magie con bastone o bacchetta, dardi con la balestra, frecce con l'arco, l'ascia da
  lancio solo con l'ascia in mano. Con spada, spadone, pugnale, bipenne o a mani nude non si tira.
- **Arco e balestra si impugnano**: l'arco si tende in verticale col braccio teso, la balestra si punta come i
  Balestrieri. Da vicino colpiscono col legno o col calcio, ma fanno poco male.
- **Tasto Arma**: cambia l'arma in mano (anche dal menu di pausa). Il tasto dice l'arma che hai, e "Tira" compare solo se
  quell'arma tira. L'indicatore mostra solo le munizioni dell'arma in mano.
- **Munizioni**: forzieri, barili e nemici battuti lasciano le munizioni dell'arma che hai in mano.
- Bacchetta, balestra e arco ci sono fin dall'inizio.

## 0.1 — Frecce e dardi a misura vera

- **Frecce, dardi e asce della misura giusta**: la freccia è lunga circa 75 cm e il dardo 40 cm, sottili (prima sembravano
  missili). Anche le balestre nei muri e il Balestriere tirano dardi veri, l'ascia da lancio è più piccola, la piuma
  dell'arpia è una piuma.
- **Munizioni a terra**: la faretra e il fascio di dardi hanno la loro grandezza vera.
- I colpi colpiscono come prima: cambia solo quello che si vede.

## 0.1 — Armi dalla parte giusta

- **Armi impugnate bene**: camminando, correndo, nuotando, saltando, rotolando o da fermi la lama punta sempre in avanti.
  Prima, in alcune animazioni, il polso girava e spada, ascia o bastone finivano rivolti all'indietro o verso terra. Vale
  per il personaggio e per tutti i nemici armati (Sepolto, Eremita, Balestriere, Boia, ghoul, gigante, Penitenza, Custode),
  e anche per l'arma nella mano sinistra.
- **Secondo colpo nuovo**: con le armi a una mano il secondo colpo è un affondo in avanti (prima era un fendente in giro che
  finiva con la lama dietro la schiena). Tempi del colpo uguali a prima.
- **Tiro con lo scudo**: tirando, lo scudo resta davanti invece di finire dietro la schiena.
- **Balestriere**: cammina con la balestra alzata, non più a penzoloni fra le gambe. **Boia**: quando lo colpisci barcolla,
  non cade più all'indietro.

## 0.1 — Un occhio nel buio

- **Schermata d'avvio**: nel buio un grande occhio si apre piano, fra tentacoli che ondeggiano. Tocca (o premi un tasto)
  per svegliarti.
- **Nuovo aspetto di titolo, menu, impostazioni, dialoghi e mappa**: caratteri incisi, voci di solo testo con un segno
  cremisi su quella scelta, un solo colore d'accento. Le scritte sopra il gioco non hanno più il riquadro nero: si
  leggono dal contorno e da un'ombra che sfuma.
- **Niente sfondo nero sotto l'HUD**.
- **Il bottino viene da te**: monete, pozioni, munizioni, essenza e materiali entro due metri volano verso il personaggio
  (non se sono munizioni già piene).
- **Creature dell'acqua rifatte**: l'occhio dell'abisso (un pesce scuro con un grappolo di occhi che si accendono prima
  dello scatto), il velo che punge (una medusa nera con occhi pallidi e tentacoli lunghi) e, sulla riva, una tessitrice a
  otto zampe al posto del granchio.
- **Qualcosa ti guarda**: nelle zone buie si aprono occhi che ti seguono e si chiudono se ti avvicini o se arriva la luce;
  a volte un sussurro. In primo piano, tra le rocce, salgono tentacoli scuri.
- **Il bot non resta bloccato**: se muore troppe volte o non riesce ad andare avanti, solo il bot diventa invincibile
  per finire la partita di prova. Per chi gioca non cambia niente.

## 0.1 — La mappa dei sogni

- **Mappa dei sogni al portale**: la strada principale e le spedizioni brevi (l'ossario crollato, il pozzo secco, la
  cappella muta), ognuna con cosa si trova, quanto è pericolosa e quanto è lunga. Le spedizioni compaiono col passare
  delle notti, si svuotano a ogni visita e diventano più pericolose col tempo. In fondo a una spedizione si torna a casa.
- **Tornare senza morire**: all'altare del riposo puoi scegliere di tornare al rifugio portando a casa lo zaino e le monete.
- **Le notti al rifugio**: a ogni ritorno passa una notte. Mentre sei via qualcosa può far visita al rifugio (materiali
  spariti, un ospite ferito): ripara la porta sbarrata e tieni contenti gli ospiti.
- **Due ricordi nuovi** da trovare nelle spedizioni.

## 0.1 — Il rifugio si ricostruisce, le scelte pesano

- **Leggende da salvare**: nel sotterraneo ci sono Il Cantore e La Lavandaia. Portali al rifugio: ognuno ha la sua
  storia, a ogni sogno ti chiede qualcosa (monete, materiali, essenza) e il suo umore sale o scende. Contento ti fa un
  dono (il Dormiente si agita più piano, un cuore in più); trascurato, o se sei crudele, se ne va per sempre.
- **Scelte senza punti**: un nemico ferito che scappa puoi lasciarlo andare (tornerà coi compagni) o finirlo. In certi
  sogni un viandante ferito ti chiede un sorso: aiutalo, ignoralo o derubalo. Anche le leggende si possono derubare.
  Il sogno se lo ricorda: le frasi del risveglio, il diario, gli ospiti e il finale cambiano.
- **Ricordi**: lettere e quaderni di chi c'era prima, sparsi nella cripta. Si rileggono al leggio del rifugio.
- **Il diario racconta**, in prima persona. Quando succede qualcosa di grave, per qualche secondo tutto diventa un
  disegno a carboncino.
- **Ogni leggenda ha il suo epilogo** nel finale, secondo come è andata.

- **Il rifugio è su due piani**, visto in sezione. Alcune stanze sono crollate: si riparano coi materiali e restano.
  Il focolare dà una fiasca in più, la scala porta al piano di sopra, la dispensa raddoppia lo zaino.
- **Lo zaino ha pochi posti**: i materiali raccolti vanno messi al sicuro all'altare del riposo (o superando un
  livello). Morendo restano laggiù. Pieno, non raccoglie più: torni indietro o vai avanti?
- **La veglia**: al portale, prima di partire, scegli come passare la notte (una fiasca in più, l'arma affilata o più
  essenza). Vale fino alla prossima morte.

## 0.1 — Materiali e magie che crescono

- **I nemici forti lasciano materiali** (ossa e cenere): nel menu, scheda Gioco, migliorano l'arma in mano (tre
  livelli). I boss ne lasciano di più.
- **Le magie crescono con l'uso**: dopo un po' costano meno, poi esplodono più larghe.

## 0.1 — Tasti dove vuoi, tre posti, inglese

- **Sposta e ingrandisci i tasti a schermo** uno per uno (menu, scheda Gioco).
- **Tre posti di salvataggio** dalla schermata iniziale.
- **English**: menu, titolo, tasti e introduzione si possono avere in inglese (menu, scheda Gioco, "Lingua").

## 0.1 — Tasti tuoi, traguardi, licenze

- **Riassegna i comandi** (menu, scheda Gioco, "Tasti e pulsanti"), per tastiera e controller; "Tasti predefiniti"
  rimette tutto com'era. La fiasca sul controller è passata a Back.
- **Traguardi e statistiche** nella pagina "Mappa e diario", senza rete.
- **Licenze e crediti** dentro il gioco.

## 0.1 — I comandi si imparano giocando

- **Consigli brevi** in basso: muoversi, saltare, colpire, rotolare... Ognuno sparisce appena hai usato la mossa.
- **Si riaccendono** dal menu (scheda Gioco) e ricominciano da capo.

## 0.1 — Mappa e diario

- **Nel menu di pausa, "Mappa e diario"**: la mappa del sogno, l'inventario (reliquia, fiasche, monete, sigilli,
  abilità, oggetti trovati), il bestiario coi nemici battuti e le tue nemesi, e il diario.

## 0.1 — Il rifugio

- **Morendo ti risvegli nel rifugio**: altare del riposo, il tavolo dove crescere, il diario, chi hai salvato, e un
  portale da cui scegli il sogno da cui ripartire.
- **Monete**: le lasciano i nemici forti e pagano i mercanti (la Velata ora vende in monete). Morendo si perdono;
  l'essenza invece ti fa crescere.

## 0.1 — Riposo e fiasca

- **La fiasca di cura**: tre sorsi che ridanno vita (R, Back sul controller, o il tasto "Fiasca"). Bere richiede un attimo:
  se ti colpiscono mentre bevi, il sorso è perso.
- **L'altare del riposo** nella sala della cripta riempie la fiasca, ti cura e segna il punto da cui riprendere.
- **Una scorciatoia**: in cima alla torre puoi calare una catena. Da quel momento da sotto si sale, per sempre.

## 0.1 — La soglia del Dormiente

- **Nel salone c'è una soglia** con un occhio chiuso nella pietra. Coi sigilli dei boss si apre e puoi scegliere
  come finisce: Il Sogno, oppure, con i sigilli dei boss segreti, Il Dormiente.
- **Dopo un finale** il sogno ricomincia più duro, e puoi indossare il colore "Velo del Dormiente".

## 0.1 — La Velata

- **Un'NPC sulla terrazza della cripta**: vende pozioni per essenza, e a chi torna spesso fa lo sconto.
- **Sa chi ti dà la caccia**: le voci di corridoio sono gratis, cosa ha imparato la tua nemesi si paga.
- **Insegna le magie** e ti chiede un favore. Se la aiuti, ti aiuterà contro la Penitenza.
- **Ricorda**: se la colpisci, non lo dimentica.

## 0.1 — La porta dei tre sigilli

- **Tre frammenti di sigillo** sono nascosti nella cripta, nel sotterraneo e in cima alla torre. Tre lapidi incise
  dicono dove cercarli.
- **La porta della galleria** accende un simbolo per ogni frammento. Con tutti e tre si entra.
- **Il Custode del Nome** aspetta oltre la porta: tre fasi, e ti conosce. Battuto, si torna indietro.

## 0.1 — I boss si preparano

- **La Penitenza conosce le tue abitudini**: se tiri spesso para metà dei tuoi tiri, se rotoli colpisce più lontano,
  se attacchi per primo para da vicino. Te lo dice quando arriva.
- **Seconda fase**: chiama due fedeli. Sotto la barra si legge cosa era: la Fede fatta Fanatismo.
- **Ricompensa**: pozioni grandi, essenza, un oggetto nuovo che resta, e un sigillo che si spezza per sempre.

## 0.1 — Livelli in fila

- **Un varco di luce** si apre quando il sogno si quieta: attraversalo (Afferra) per scendere nelle gallerie sepolte.
- **Il nome del livello** compare sul nero a ogni passaggio; vita, munizioni e arma vengono con te.
- **Continua** riprende dal livello raggiunto. I salvataggi delle versioni vecchie restano validi.

## 0.1 — La storia comincia

- **Introduzione**: al primo sogno, poche pagine sul nero raccontano chi sei e chi dorme sotto le leggende.
- **Dialoghi da leggere**: un riquadro con il nome di chi parla e un verso al posto della voce. Un tocco
  finisce la frase, il secondo passa alla prossima. La velocità del testo si cambia nel menu (scheda Gioco).
- **Le incisioni** sulle lapidi ora si leggono con calma nello stesso riquadro.

## 0.1 — Il sogno si racconta

- **Quando cadi** leggi com'è andato il sogno: quanto è durato, quanti nemici, chi ti ha preso, cosa hanno capito.
- **Il diario del Non Narrato** (menu, scheda Gioco) si scrive da solo.
- **Il meteo dei sogni**: nebbia, pioggia, una pioggia di sangue o un silenzio innaturale.
- **Il Dormiente si agita**: più resti nel sogno, più il mondo trema, e arrivano nemici strani.
- **Guarda il bot**: una partita del bot a velocità doppia, con le sue scelte scritte in alto.

## 0.1 — Segreti e sfide

- **Un frammento di sigillo** è nascosto nella cripta: un indizio inciso sul muro ti dice dove cercarlo. Trovato, da
  qualche parte una porta si accende.
- **Mappa dei segreti** (menu, scheda Gioco): si disegna dove passi e segna i muri che suonano vuoti.
- **Stanze sfida**: leggi la lapide e affronta i nemici con una regola (a tempo, senza farti toccare, solo con l'arco).
  Se vinci, un forziere d'oro.

## 0.1 — La Penitenza

- **Il primo mid boss**: dopo l'ultima ondata, al centro della cripta si alza La Penitenza, un cavaliere che non ha mai
  finito la sua leggenda. A metà vita si inginocchia per curarsi: colpiscila subito per interromperla.

## 0.1 — Veleni, fuoco e un giuramento

- **Effetti su di te**: la puntura della medusa ti rallenta per qualche secondo; un segno colorato sulla testa ti
  dice cosa ti tiene.
- **Tipi di danno**: fuoco, schiacciamento e annegamento. Alcuni vestiti ti proteggono da uno di questi.
- **Il Giuramento**: una reliquia che ti fa rialzare una volta, la prima volta che dovresti morire nel sogno.

## 0.1 — Armi da trovare, reliquie e patti

- **Armi e armature si trovano nel sogno**: si comincia col viandante; i forzieri danno armi, armature ed elmi che
  poi restano tuoi per sempre (pagina Aspetto).
- **Le armature contano**: una corazza ti protegge ma ti rallenta, un cappello da eremita fa costare meno la magia.
- **Reliquie**: il forziere d'oro ne dà una che cambia le regole fino alla prossima morte.
- **Altari del patto**: un cuore in meno in cambio di colpi più forti, fino al prossimo sogno.

## 0.1 — Abilità e armi che crescono

- **Albero delle abilità** (menu, scheda Gioco): guerriero, cacciatore, mistico e acrobata, tre abilità per ramo.
  Ogni abilità costa un punto di livello, come le statistiche: mescola i rami come preferisci.
- **Le armi si evolvono con l'uso**: dopo tanti colpi con la stessa arma impari un colpo finale in fondo alla
  combinazione, e più avanti il colpo caricato diventa più rapido.

## 0.1 — Essenza e livelli

- **I nemici lasciano essenza**: raccoglila per salire di livello e assegna i punti (menu, scheda Gioco) a vita,
  forza, agilità, resistenza o mente.
- **Morendo l'essenza resta lì**: tornaci per riprenderla, oppure (giù + Afferra) libera il fantasma del Non Narrato
  e chiamalo col tasto Fantasma quando serve: combatterà con te per un po'.
- **Dove sei morto le volte prima** restano sagome pallide che si sfaldano quando ti avvicini.

## 0.1 — Anche tu impari

- **Più ne batti, meglio li conosci**: contro i tipi di nemico che hai battuto tante volte colpisci un po' più
  forte e vedi un lampo sulla loro testa appena cominciano ad attaccare.
- **Cosa i nemici sanno di te** (menu, scheda Gioco): le tue abitudini che hanno capito.

## 0.1 — Le nemesi crescono

- **Chi ti uccide tre volte diventa un capobanda**: più grande, più forte, con il suo nome.
- **Le ferite restano**: una nemesi che hai battuto torna con la cicatrice del tuo colpo e quella parte se la
  protegge.
- **La tua leggenda**: dopo tante imprese, alcuni nemici deboli scappano appena ti vedono.

## 0.1 — I nemici fanno gruppo

- **Il mago cura i compagni feriti**: quando alza il bastone e si accende la luce viola, colpiscilo prima.
- **Il Balestriere si ripara dietro ai compagni** che ti tengono a distanza.
- **I deboli, feriti e soli, scappano**: e poco dopo tornano con altri. Chi viene lasciato solo da un compagno che
  scappa, poi non lo aiuta più.

## 0.1 — I nemici prendono appunti

- **Ogni tipo di nemico tiene un quaderno**: si segna cosa funziona contro di te secondo come giochi (se rotoli
  spesso, se ti allontani, se salti) e la volta dopo lo usa. Si ricorda anche la vostra storia.

## 0.1 — La modalità che aiuta

- **Modalità che aiuta** (Impostazioni, Accessibilità): i danni che ricevi calano del 20%, e un po' di più a ogni
  morte, fino all'80%. Una sola voce, da accendere quando vuoi.
- **Batteria quasi scarica**: sotto il 15% (senza caricatore) il gioco abbassa da solo la grafica per durare di più.

## 0.1 — Le arene

- **Arene**: in certe stanze, appena entri, grate di ferro chiudono le uscite e arrivano i nemici a ondate. Le porte
  si riaprono solo quando hai vinto. In alcune la parete avanza e lo spazio si stringe; in altre le porte le tiene
  chiuse un custode: batti lui.

## 0.1 — Riflessi e inganni

- **L'acqua riflette** ciò che le sta sopra (si può spegnere in Grafica, "Riflessi nell'acqua").
- **Non tutto è vero**: piattaforme che non reggono, muri che si attraversano, figure che svaniscono. Un miraggio non si
  riflette nell'acqua.
- **La pietra veggente**: guardala (tasto Afferra) e per qualche secondo vedi ciò che è finto.

## 0.1 — La terra trema

- **Terremoti**: in alcune stanze la terra rimbomba, cade polvere dal soffitto e a terra compaiono le ombre dei sassi.
  Spostati prima che cadano: fanno male anche ai nemici.
- **Il faro**: un fascio di luce passa avanti e indietro; chi ci sta dentro si vede (e ti vede) meglio.
- **Il ponte che ondeggia**: appeso a due corde, scricchiola e poi si inclina per qualche secondo. Tieniti in equilibrio.

## 0.1 — L'ascia che torna

- **Ascia da lancio**: una nuova arma a distanza (tasto Arma). La tiri, colpisce tutti quelli che trova sulla strada
  e torna in mano da sola; non servono munizioni, ma finché vola non puoi tirarla di nuovo.
- **I dardi rimbalzano** una volta sui muri e passano fra le sbarre delle grate.
- **Si tira anche nuotando e aggrappati alla parete**.

## 0.1 — Colpi in acqua e sulla parete

- **Si combatte anche nuotando**: premi Colpo in acqua e il Non Narrato affonda la lama davanti a sé (l'acqua lo frena
  un poco). Pesci e meduse ora si possono colpire.
- **E aggrappati alla parete**: con Colpo cali la lama di lato e sotto i piedi, verso chi sale o chi vola accanto.
  Costa un po' di stamina, quindi attento a non restare senza fiato.
- **I Sepolti e i ghoul ti seguono**: in acqua nuotano verso di te e ti colpiscono, e se ti arrampichi salgono sulla
  parete dietro di te. Colpiti mentre scalano, cadono.

## 0.1 — Correnti e reti

- **Correnti, gorghi e reti** ti spingono o ti trattengono: si riconoscono dalla polvere o dalle bolle che corrono,
  e la rete di corda è tesa fra due pali.
- **Tasto Àncora** (F sulla tastiera, levetta sinistra premuta sul controller, o il tasto a schermo che compare
  solo quando sei dentro una corrente): tienilo premuto e quasi non ti sposti, ma consuma la stamina.

## 0.1 — L'acqua che sale

- **Una stanza nuova, la cisterna**: l'acqua del pozzo sale e scende. Prima di salire ti avvisa (si sente la risacca, la
  superficie trema e il segno sulla parete lampeggia), poi allaga la stanza; dopo un po' torna giù.
- **Il forziere in fondo al pozzo** sta dietro una grata che si apre solo quando l'acqua è bassa.
- **Una sacca d'aria** nel pozzo: lì si riprende fiato anche sott'acqua (si riconosce dalle bolle).

## 0.1 — L'ambiente come arma

- **Spingi i nemici nelle trappole**: un nemico che hai appena colpito e che finisce sugli spuntoni, sotto il pendolo, in
  acqua o giù da una piattaforma prende un **colpo critico** (lampo e colpo sordo).
- **Spegni le torce**: un colpo o un tiro sulla fiamma la spegne (si riaccende dopo un po'). Al buio i nemici ti vedono
  da meno lontano: puoi avvicinarti senza farti scoprire.

## 0.1 — Suoni veri

- **Colpi, parate, passi, porte, forzieri e leve hanno suoni veri** (registrati, liberi da usare) al posto di quelli fatti
  al computer, e ognuno ha più varianti: due passi o due colpi di fila non suonano più uguali.
- **Quando sei quasi morto senti il cuore battere** e la musica si fa lontana.
- **Un tamburo grave** quando abbatti un nemico (più forte per i nemici grossi e le nemesi).
- Nel sotterraneo la musica è un po' più grave.

## 0.1 — Cenere e risveglio

- **I nemici sconfitti si dissolvono in cenere**: il corpo si scurisce e poi si sfalda, invece di restare a terra.
- **Dopo la morte ti risvegli in ginocchio**, stremato. Ti alzi da solo dopo poco, oppure subito appena ti muovi.

## 0.1 — Rifiniture

- I tasti a schermo diventano trasparenti anche sopra casse, barili e grate.
- Libri della libreria in toni più caldi e spenti, legno meno arancio, statue su una base di pietra squadrata.
- I segni della tavoletta dei bracieri sono più sbiaditi (si leggono ancora), le crepe del muro non sono più tutte uguali.

## 0.1 — Atmosfera

- **Ogni zona ha il suo colore**: la nebbia della cripta è blu notte, quella della galleria e del salone color brace, quella
  del sotterraneo verde malato. Passando da una zona all'altra il colore cambia piano.
- **Cade la cenere**, piano, e si vede vicino alle torce.
- **Corvi** sulle sporgenze alte: quando ti avvicini o combatti lì vicino prendono il volo.
- **L'acqua del sotterraneo** ha una luce fredda appena sotto il pelo e la schiuma dove tocca i muri: non sembra più un buco nero.
- Colori un po' più spenti: l'accento di ogni zona spicca di più.
- La luce di taglio dei nemici è più forte, i tasti a schermo diventano trasparenti anche sopra la tua testa e i tuoi piedi,
  la colonna di luce del mago è meno accecante.
- Bot di prova: prima di una prova ripulisce la zona dai nemici, e quelli battuti non tornano se la prova va rifatta; non
  resta più bloccato a ritirarsi contro un muro.

## 0.1 — Movimenti più naturali

- **Il Sepolto si muove meglio**: il colpo dal basso, il fendente, la rotolata (ora una vera capriola) e la schivata
  vengono da una libreria di animazioni libere e hanno più peso. I tempi sono gli stessi: il colpo fa male nello stesso istante.
- **Il pugno del gigante** è ora un gancio ampio e pesante, con il braccio tirato indietro prima (sempre col contorno cremisi).
- **Gli artigli del ghoul** sono graffi più bestiali.
- **Il Non Narrato si arrampica davvero**: ginocchia su e mani che si alternano, e quando è appeso tiene le braccia tese.
- **I nemici si vedono anche al buio**: un filo di luce fredda sui bordi alti della sagoma (testa, spalle, armi), come la
  luce di taglio della luna. Le lame non spariscono più sul muro.
- Le mosse fatte a mano che rendevano meglio restano (stoccata e parata del Sepolto, il Boia, lo schianto del gigante,
  mago e Balestriere).

## 0.1 — L'arpia

- **Un nemico nuovo, l'arpia**: corpo d'uccello e volto di donna, in una stanza alta del livello di prova (le stanze
  cambiano a ogni sogno). Dorme appollaiata su una sporgenza e prende il volo quando ti vede, poi ti gira sopra.
  - **la picchiata**: si ferma a mezz'aria, alza le ali e **grida**; i suoi **occhi si accendono di cremisi**. Quando il
    grido finisce scende dritta su dove eri: rotola o scatta via in quel momento. Dopo risale piano: colpiscila allora;
  - **gli artigli**: se le passi sotto ti graffia (le zampe si accendono di rosso prima);
  - quando cresce lancia **un ventaglio di piume** e, se la picchiata va a vuoto, **grida ancora e ripete** dall'altra parte.
- Le animazioni dell'arpia e la camminata del gigante vengono da una libreria libera (Mesh2Motion), non sono fatte a mano.
- Rapporto: un colpo ricevuto dopo aver parato o schivato i chiodi del Balestriere poteva essere contato come "chiodi".

## 0.1 — Il gigante

- **Un nemico nuovo, il gigante**, alto il doppio di te, in una stanza nuova del livello di prova (le stanze cambiano a
  ogni sogno). È lento ma resiste a molti colpi e picchia forte:
  - **il pugno**: carica il braccio dietro la spalla e il suo **contorno si accende di cremisi**; quando si spegne, il
    pugno parte. Spostati o schiva mentre è acceso;
  - **lo schianto**: alza le due mani sopra la testa (contorno cremisi e una stella bianca), poi le abbatte a terra e
    un'onda corre lungo il pavimento. **Salta** o sali sulle piattaforme per evitarla.
- I suoi passi sollevano polvere e fanno tremare la terra quando è vicino.
- La polvere dello schianto (anche quella del Boia) ora è scura e a filo del pavimento.
- I tasti a schermo diventano trasparenti anche sopra la testa e i piedi dei nemici molto alti.

## 0.1 — Difficile ma giusto

- **I nemici tornano duri come prima**: la sfera che insegue del mago e la stoccata del Sepolto non sono più rallentate
  né più rare. Il gioco vuole essere difficile come i Souls.
- **Il mago e il Balestriere svegliati dal sonno ora tirano**: prima a volte ti inseguivano a piedi e non tiravano più.
- **Ogni mossa dei nemici si vede in partita**: provano presto le mosse che non hanno mai usato; il Sepolto rotola e
  schiva anche mentre si riprende da un colpo, il Ghoul scava la tana più spesso, la stoccata parte da più distanze.
- Un dardo ancora in volo quando il Balestriere muore non dà più errore.
- **Il bot si guarda intorno prima degli enigmi**: se ci sono nemici svegli vicini li affronta prima, e se sono più
  d'uno con poca vita si ritira.

## 0.1 — Il kraken e l'idra

- **Due creature grandi, fatte di più pezzi**, nel livello di prova (le stanze cambiano a ogni sogno):
  - nella **voragine** tre tentacoli di un kraken nascosto sotto il pavimento escono dai buchi e ti sferzano quando
    passi; il kraken muore quando li tagli tutti;
  - nella **tana** un'**idra a tre teste**: chi si avvicina viene morso. Il corpo non si può ferire finché ha una testa;
    **una testa tagliata ricresce** una volta dopo qualche secondo, quindi conviene tagliarle in fretta.
- Prima di colpire, tentacoli e teste si accendono di rosso: quello è il momento di spostarsi.

## 0.1 — Equilibrio dei nemici

- **La sfera che insegue del mago** è più lenta, vira meno e il mago la lancia più di rado (al massimo una ogni pochi
  secondi): era la cosa che colpiva di più.
- **La stoccata del Sepolto** arriva meno spesso.
- **Il Balestriere getta i chiodi anche dalla balconata**, giù sul pavimento dove sei tu.
- Le mosse speciali del mago (colonna di luce) e del Balestriere (tiro mirato) ora si vedono quando c'è l'occasione.
- **Il bot gioca meglio la partita**: mentre fa un enigma affronta chi gli viene incontro o lo sorvola, e spezza la sfera
  che insegue con un colpo invece di provare a schivarla. In una partita di 25 minuti muore meno della metà di prima.

## 0.1 — Creature della vasca

- **Nel sotterraneo ci sono creature nuove**, le prime che non hanno forma umana:
  - il **granchio gigante** delle grotte, sulla riva est della vasca: zampe lunghe e chele che alza e abbatte su chi gli sta davanti;
  - il **pesce abissale**, nel fondo della vasca: gira con la sua lanterna accesa; se ti vede nuotare si ferma e **la
    lanterna lampeggia**, poi scatta a morderti. Allontanati quando lampeggia;
  - la **medusa**, vicino alla riva est: pulsa e va alla deriva; se le arrivi vicino **i tentacoli si accendono di rosso**, poi punge.
- Pesce e medusa restano sempre nell'acqua e si vedono anche al buio, come chi nuota. Sott'acqua non si combatte ancora
  (arriverà più avanti): si possono colpire coi tiri quando sono a tiro. Il pesce colpito a morte sale a galla.
- **Il bot non si tuffa alla cieca**: aspetta sulla riva se il pesce sta per scattare o la medusa è vicino al punto dove
  entra o esce.

## 0.1 — Il Ghoul impara a combattere

- **Il saltatore (il Ghoul) ha mosse nuove** che impara crescendo: l'**artigliata** (da vicino alza gli artigli e colpisce
  due volte; il secondo artiglio fa un passo avanti per prendere chi arretra) e la **tana** (si rannicchia, sparisce sotto
  il pavimento e un dosso di terra ti segue; quando si ferma e trema, **spostati**: un attimo dopo esce di colpo e morde).
- **La sua mossa speciale, la frenesia**: ulula a testa all'indietro con gli occhi rossi, poi ti salta addosso tre volte di
  fila; l'ultimo balzo morde forte. Dopo resta scoperto.
- Artigliata dalla seconda ondata, tana dalla terza, frenesia dalla quarta (o subito, se è una nemesi con la pelle dura);
  ne tiene due insieme e sceglie quelle che con te funzionano.
- **Il bot impara a non farsi prendere dalla tana**: resta in movimento mentre la terra lo segue e si sposta quando trema.
- Con il Ghoul tutti i nemici umani hanno ora le loro mosse e la loro mossa speciale.

## 0.1 — Il Balestriere impara a combattere

- **L'arciere (il Balestriere incappucciato) ha mosse nuove** che impara crescendo: il **salto indietro tirando** (se gli
  vai addosso balza via e ti tira un dardo mentre è in aria) e i **chiodi a terra** (si china e li sparge davanti a sé:
  per qualche secondo pungono chi ci cammina sopra; saltali o aspetta che spariscano).
- **La sua mossa speciale, il tiro mirato**: si accuccia e punta la balestra; un filo di luce ti segue, poi si ferma e
  lampeggia. **Salta o rotola** appena si ferma: il dardo parte dritto lungo il filo e fa male il doppio.
- Salto indietro dalla seconda ondata, chiodi dalla terza, tiro mirato dalla quarta (o subito, se è una nemesi che chiama
  rinforzi); ne tiene due insieme e sceglie quelle che con te funzionano.
- **Il bot impara a saltare il dardo mirato** e tratta i chiodi come una trappola: ne esce e aspetta che spariscano.

## 0.1 — L'Eremita impara a combattere

- **Il mago (l'Eremita col bastone) ha mosse nuove** che impara crescendo: il **passo d'ombra** (se gli vai addosso si
  accuccia, svanisce in un fumo e riappare lontano: mentre è sparito non lo si colpisce), la **sfera che insegue** (più
  grande e pulsante, lenta, ti segue per qualche secondo: si spezza con un colpo di spada o si schiva contro un muro).
- **La sua mossa speciale, la colonna di luce**: alza il bastone sopra la testa e sotto i tuoi piedi compare un sigillo
  di luce che ti segue per un attimo, poi si ferma e si accende. **Esci dal sigillo**: poco dopo una colonna di luce sale
  da terra e fa male il doppio.
- Passo d'ombra dalla seconda ondata, sfera che insegue dalla terza, colonna dalla quarta (o subito, se è una nemesi
  furiosa); ne tiene due insieme e sceglie quelle che con te funzionano.
- **Il bot impara a uscire dal sigillo**, aspetta girato verso dove il mago riappare e prova a tirargli da lontano.

## 0.1 — Il Boia impara a combattere

- **Il bestione (il Boia con ascia e scudo) ha mosse nuove**: il colpo d'ascia ora parte con l'ascia alzata dietro la
  testa e si vede arrivare; la **carica di spalla** è annunciata (raspa il terreno a testa bassa e ruggisce) e la fa
  con lo scudo avanti; crescendo impara il **colpo di scudo**, che ti respinge lontano se gli stai addosso.
- **La sua mossa speciale, la mazzata**: alza l'ascia con una stella bianca sopra, poi la pianta a terra e un'onda di
  polvere corre lungo il pavimento: ti prende anche lontano dall'ascia, se resti a terra. **Salta** (o rotola) per
  evitarla. Dopo la mazzata resta scoperto.
- Le mosse arrivano con l'esperienza o con le ondate (colpo di scudo dalla seconda, mazzata dalla quarta o se è una
  nemesi furiosa); il Boia ne tiene fino a tre e sceglie quelle che con te funzionano.
- **Il bot impara a saltare l'onda** e ricorda come difendersi dal Boia.

## 0.1 — Il Sepolto impara a combattere

- **Il Sepolto ha mosse nuove**: un fendente dall'alto diverso dal primo colpo (si alterna nelle combinazioni), uno
  scatto basso con cui ti passa attraverso e ti colpisce alle spalle, e la sua mossa speciale, la **stoccata**: porta la
  lama accanto alla testa, una stella bianca sulla punta la annuncia, poi affonda a gambe larghe e fa male il doppio. Dopo la
  stoccata resta scoperto.
- **Le mosse si imparano crescendo**: all'inizio il Sepolto sa solo colpire, schivare e parare; il secondo colpo
  arriva con l'esperienza o dalla seconda ondata, lo scatto basso dalla terza, la stoccata dalla quarta (o subito, se è
  una nemesi che ha imparato le combinazioni). Ne tiene al massimo due insieme, e sceglie quelle che con te hanno
  funzionato di più.
- **La schivata e la parata ora si vedono**: balzo all'indietro e posa di guardia hanno la loro animazione.
- **Il bot impara a battere chi para**: prova il colpo caricato, la rotolata alle spalle o l'attesa, e ricorda cosa
  funziona; quando il Sepolto rotola non colpisce a vuoto e si gira verso di lui.
- **Il colpo del Sepolto si vede arrivare**: abbassa la lama dietro di sé, si ferma un attimo e poi colpisce dal basso
  verso l'alto (prima i primi fotogrammi erano senza spada e alla fine la lama finiva nel corpo). Ogni mossa ha una
  sagoma sua, così da lontano capisci cosa sta per fare.
- I colpi concatenati dei nemici ora hanno il disegno veloce quanto il colpo.

## 0.1 — Livelli grandi senza scatti

- **Le stanze di un livello si costruiscono a pezzi**: solo quella dove sei e le vicine; le altre si preparano
  quando ti avvicini, una alla volta, così entrare in una stanza non fa scattare il gioco.
- **Le stanze lontane restano spente**: niente disegno e nemici fermi finché non torni vicino. Tornando indietro la
  stanza non si ricostruisce: si riaccende com'era.
- Sui telefoni più potenti (qualità ultra) restano accese due stanze per lato invece di una.
- Il rapporto del bot dice ora quanti fotogrammi al secondo fa ogni stanza del livello.
- **Nessun nemico cammina più sul posto** a lungo, in qualunque stato (anche arretrando davanti a te).

## 0.1 — Correzioni dalla revisione (avvio del bot sulla Odin)

- **Il bot non riparte più da solo** riaprendo il gioco dalle app recenti dopo un giro chiesto da fuori.
- Ronda dei nemici: le tre regole contro il "camminare sul posto" ora misurano il tempo allo stesso modo.

## 0.1 — Livelli fatti di stanze che cambiano a ogni sogno

- **Livelli come dati**: un livello ora è una scheda con il suo tema, la sua traccia e le sue stanze fatte a mano.
  A ogni sogno le stanze si mescolano, ma solo dentro lo stesso livello, e le parti fisse (ingresso, stanza del
  frammento, uscita) restano sempre al loro posto. È la base su cui verranno costruiti i mondi.
- **Telecamera per stanza**: in un livello la telecamera mostra la stanza dove sei, con le sue pareti, e passa alla
  successiva quando attraversi il varco.
- **Un livello d'esempio della cripta** (9 stanze, 35 combinazioni diverse su 40 sogni): per ora lo gioca solo il bot,
  che lo attraversa dall'ingresso all'uscita combattendo. La stanza di prova resta quella di sempre.
- **Anche il tasto pausa diventa trasparente** quando c'è un nemico sotto.
- **Nemici in ronda spinti contro un bordo** si fermano invece di camminare sul posto.

## 0.1 — Il bot può giocare solo la partita vera

- **Bot: solo partita**: nel menu di pausa un tasto nuovo fa giocare al bot soltanto la partita vera, come una persona,
  senza le prove tecniche (che la compilazione fa già a ogni versione). Il rapporto alla fine è completo come sempre.
- **Avvio a distanza**: lo stesso giro si può chiedere all'avvio dell'app (serve alle prove sulla Odin).
- **Nemici in ronda chiusi da due parti** si fermano un attimo invece di camminare sul posto girandosi avanti e indietro.
- **Rapporto del bot più preciso**: ogni colpo subito è contato nel momento in cui arriva (prima due colpi ravvicinati
  potevano contare come uno).

## 0.1 — Oggetti e arredi rifiniti

- **Sarcofago scolpito**: sul coperchio c'è la figura distesa del defunto con la spada sul petto (prima era una cassa liscia).
- **Libreria con libri di colori diversi** su ogni ripiano, un po' storti come in una libreria vera.
- **Staffe degli stendardi in ferro scuro e in bronzo** (prima chiare e tutte uguali).
- **Lampadario con le candele accese**, e la sua luce viene dalle candele.
- **Montacarichi**: in basso le assi entrano nella fessura del pavimento, bordata di ferro, invece di sembrare piantate nella pietra.
- **Chiodi delle assi messi a mano**, un po' storti, qualcuno arrugginito o perso.
- **Segni della tavoletta dei bracieri** dipinti e sbiaditi sulla pietra, non più accesi come lampadine (il colore si riconosce ancora).
- **Muro crepato rifatto**: una crepa vera che si dirama, al posto delle linee nere sottili e dei buchi squadrati.
- **Forzieri un po' più leggibili al buio**, **dardi del ripiano più chiari** e **freccia in volo più leggibile** (punta di ferro, asta chiara, piume).
- **Sotterraneo meno vuoto**: ossa, una catena caduta e qualche moneta.
- **Una gabbia appesa sopra l'acqua** e una catena con l'uncino, al posto di due catene che finivano nel vuoto.
- **Fessura del montacarichi** con la pietra del vano e un bordo chiaro: con la piattaforma in alto non è più una striscia nera.
- **Catena del pendolo più spessa e scura**, si vede anche sul muro chiaro.
- **Legno degli stendardi meno arancione**, figura del sarcofago più chiara e coperchio largo quanto la cassa.
- **Torce meglio distribuite**: quella sopra la vasca non è più attaccata all'altra, quella della balconata non tocca la trave del montacarichi.
- **Sagome di roccia in primo piano frastagliate** come cumuli di massi (da lontano sembravano triangoli lisci).
- **Tasti a schermo trasparenti anche sopra forzieri e leve** ancora da usare (prima solo sopra i nemici).
- **Armi e armature con colori più giusti**: bastone senza verde acceso, bacchetta e coltelli più leggibili, elmi e scudi meno chiari, grimorio color cuoio; lunghezza di ogni arma controllata rispetto al corpo.
- Restano da rifare nel Mondo 1 (composizione della stanza di prova, decisione di Vincenzo): muri vuoti nella torre e in fondo al sotterraneo, il grande blocco di mattoni del salone, la posizione di sosta del montacarichi in cima alla torre.

## 0.1 — Stanza più leggera e controlli più onesti (revisioni esterne)

- **Stanza più leggera da disegnare**: bordi, contorni e ombre di blocchi, piattaforme e pilastri, e le maglie delle catene, ora li disegnano pochi pezzi invece di uno per ogni rettangolo o maglia. La stanza è passata da circa 2200 a circa 1400 pezzi, con lo stesso aspetto: conta per i livelli grandi che arriveranno.
- **Luci d'atmosfera legate alla qualità grafica**: le luci fredde dei pozzi e della vasca si spengono in qualità "bassa", insieme alla luce di riempimento.
- **Il lampo rosso delle munizioni finite non resta più acceso** se cambi arma in fretta.
- **Avvio più sicuro**: se la stanza cambia mentre il gioco prepara le zone dietro lo schermo nero, la preparazione si ferma senza errori.
- **Il bot impara meglio i salti**: quando due punti di stacco valgono uguale, prova quello che conosce meno invece di restare sempre sullo stesso.
- **Controlli automatici più onesti**: la prova delle porte del muro ora usa dati indipendenti (prima ripeteva la stessa regola del gioco e non poteva mai fallire).

## 0.1 — Il bot gioca meglio: affronta i nemici prima degli enigmi e finisce il sogno

- **Il bot non si fa più colpire alle spalle mentre fa altro**: prima di cominciare un enigma o di andare a prendere qualcosa affronta chi gli sta venendo incontro e chi gli tira da lontano. Prima prendeva più di un colpo per ogni nemico battuto, quasi sempre mentre camminava; ora meno di uno, e in una partita è arrivato in fondo al sogno senza morire.
- **Il rapporto dice chi colpisce il bot e mentre fa cosa**: nemico, da vicino o con un tiro, cosa stava facendo, quanti nemici aveva intorno. Serve a capire se il gioco è troppo duro o se sbaglia il bot.
- **Niente più corse verso munizioni che non può prendere** perché ne ha già il massimo (in una partita ci era andato più di cento volte).
- **Il bot prova anche lo scudo e la presa delle casse**, che prima nella partita non capitavano mai.
- **Il bot rompe il ripiano di legno in alto nel sotterraneo da qualsiasi lato arrivi**: prima, arrivando da destra, tirava verso l'alto guardando il bordo e il colpo usciva dal ripiano.

## 0.1 — Il bot gioca una partita vera, dal titolo alla fine del sogno

- **A galla si respira**: fermi in acqua, senza toccare niente, il personaggio ora resta con la testa fuori. Prima restava qualche pixel sotto: il respiro calava piano piano e il salto per uscire dall'acqua non partiva.
- **Partita completa del bot**: dopo le prove tecniche il bot parte dalla schermata iniziale e tocca «Nuovo sogno» come chi gioca, con un salvataggio tutto suo (il tuo sogno non viene mai toccato). Gioca fino alla fine del sogno, affronta le ondate, scende nel sotterraneo, nuota, si arrampica, rompe muri e assi, apre forzieri e prova tutte le armi; se muore ricomincia dal sogno nuovo.
- **Le armi il bot le cambia dal menu di pausa**, come faresti tu, senza scorciatoie.
- **Il rapporto dice cosa ha visto, usato e saltato**: zone, meccanismi, nemici, armi, pozioni, mosse e ondate, con il perché di ciò che manca.
- **Il bot non resta più bloccato**: non insegue più all'infinito un pipistrello che sta in un'altra zona (lo va a cercare là), riesce a uscire dall'acqua (restava sotto accanto alla riva), usa l'arma a distanza che ha colpi per rompere il ripiano in alto, e va anche al forziere dello stanzino nel sotterraneo.

## 0.1 — Meno scatti e un bot più sveglio (difetti dai rapporti del Pixel)

- **Niente più scatti scendendo nel sotterraneo**: all'avvio, dietro il velo nero, il gioco passa un attimo da ogni zona e il telefono prepara subito luci, disegni e texture. Lo stesso per il primo mimic, le prime pozioni lasciate dai nemici e la cenere dei nemici battuti (sul Pixel davano scatti da 66 a 117 ms).
- **Rapporto più onesto**: i fotogrammi lenti a schermo nero (cambi di stanza, rinascita) chi gioca non li vede. Restano nel rapporto, ma contati a parte, così gli scatti che si vedono davvero non si confondono con quelli.
- **Il bot raccoglie i dardi del ripiano dove cadono davvero** (prima andava a un punto fisso e spesso li mancava: era la prova ripetuta più spesso).
- **Il bot non resta sopra gli spuntoni** mentre combatte: se stanno per scattare ne esce dal lato più vicino.
- **Il bot impara meglio i salti**: tiene il punto di stacco che gli riesce di più, e un colpo nemico a metà salto non gli fa più cambiare idea (prima il punto oscillava avanti e indietro).
- **Ferito, il bot si ripara da maghi e arcieri** dietro un muro o un blocco quando c'è, invece di allontanarsi allo scoperto.
- **Prove del bot più solide**: prima delle prove che si muovono in un'area larga (colpi, armi a distanza, sotterraneo, trappole) il bot sistema i nemici su un raggio più ampio.
- **Il rapporto dice anche perché** una cosa non è riuscita nella partita libera del bot.

## 0.1 — Interfaccia rifatta: vita, munizioni, tasti e messaggi che si leggono

- **Vita, stamina e respiro nello stesso stile**: tre barre uguali una sotto l'altra in alto a sinistra, con cornice d'argento e la loro icona (rombo, fulmine, bolla). La vita è a tacche, una per punto, e lampeggia quando ne resta una. Quando perdi vita, stamina o respiro, la parte persa resta per un attimo come una scia chiara: si vede subito quanto hai perso. Stamina e respiro compaiono solo quando servono, sempre nello stesso posto.
- **Munizioni e sogno con le icone**: sotto le barre il numero del sogno (una luna) e le armi a distanza con icona e numero. L'arma scelta ha una cornice d'argento con una riga rossa sotto; un'arma scarica ha il numero rosso. Niente più parentesi quadre.
- **Tasti a schermo** con un anello d'argento e il fondo scuro: si vedono anche sulla pietra chiara. Il tasto del cambio d'arma e quello della pausa sono più grandi. Le scritte restano (più chiare delle icone per chi inizia) e non vengono mai tagliate.
- **Didascalie dei suoni** in alto a destra, sotto la pausa, ognuna larga quanto il suo testo. Prima erano fasce scure larghe metà schermo che coprivano i messaggi e la scritta del bot.
- **Messaggi delle nemesi** in una fascia loro in alto al centro: le frasi lunghe vanno a capo lì dentro e non coprono più la scritta del forziere. La scritta del forziere va a capo sotto le munizioni.
- **Scritta del bot** più piccola e discreta, in argento su una striscia scura.
- **Vita al minimo**: con un solo punto la barra e la sua cornice pulsano di rosso; da esausto pulsa di rosso la cornice della stamina.
- **Tasti sopra un nemico**: sbiadiscono di più, così il nemico sotto si vede; Colpo e Salto restano più visibili perché servono in combattimento. I nemici stesi a terra non li fanno più sbiadire, e la pausa resta sempre piena. Il segno della pausa è più grande, le scritte dei tasti più grandi, "Apri" più lontano da "Salto".
- **Icone più chiare**: il dardo è corto e grosso, la freccia lunga con le penne; i colori delle pozioni sono smorzati e il numero della loro forza è più leggibile; una lineetta separa il sogno dalle armi.
- **Il messaggio delle nemesi** ha una fascia scura sotto le sue righe e si legge anche sui mattoni chiari. Sugli schermi più stretti, o con l'interfaccia al massimo, scende sotto l'angolo invece di andare a capo troppe volte.
- **Nuove impostazioni** (Gioco, "Interfaccia"): grandezza e visibilità di vita e munizioni, con il ritorno ai valori consigliati.
- **Controllo automatico nuovo**: con tutto acceso insieme (vita al minimo, stamina, respiro, quattro pozioni, didascalie, messaggio lungo, forziere, tasti) nessuna parte ne copre un'altra, tutto resta dentro lo schermo e nessuna scritta è tagliata, anche con l'interfaccia più grande e per i mancini.

## 0.1 — Muri, luce e acqua che si leggono (revisione da critico, secondo gruppo)

- **Blocchi di pietra piena** (pavimenti, terrazze, sponde, archi di roccia) in conci grezzi e irregolari con malta scura, un labbro chiaro in cima, il contorno e un'ombra morbida sul muro: prima avevano le stesse pietre del muro di fondo e sembravano toppe rettangolari.
- **Piattaforme** con piano di pietra, spigolo chiaro, testate e ombra sotto (prima sembravano trasparenti); anche quelle che crollano nella torre. La terrazza poggia su due pilastrini.
- **Pilastri** in un solo fusto di conci dal pavimento al bordo o al soffitto che reggono, con zoccolo e capitello (prima finivano tutti alla stessa altezza a mezz'aria). I muri e i pilastri che scendono dalla volta sopra un passaggio finiscono su una mensola.
- **Grate** sotto un blocco di pietra con il varco dritto (prima l'arco finiva dentro la pietra); **archi e porte del muro** solo dove sotto c'è un pavimento.
- **Acqua** che si fa torbida scendendo, nebbia bassa sul pelo dell'acqua, una colonna che sale dal fondo della vasca, catene spezzate che pendono dalla volta e una torcia sopra la vasca.
- **Luce**: torce nuove vicino al forziere della torre e nella cima della torre; luce fredda che scende nei pozzi sotto la cripta; buchi nel pavimento con la pietra che sfuma nel buio; veli delle stanze segrete a bordo spezzato.
- Controlli automatici nuovi: archi e porte del muro con un pavimento sotto.
- **Restano per il Mondo 1**, dove le stanze si disegnano nuove con i riferimenti: muri e pilastri che scendono dalla volta sopra i passaggi, il cunicolo basso sotto la terrazza, lesene del muro di fondo poco leggibili, pareti grandi e vuote, raggi di luce che entrano dall'alto senza finestra in vista, acqua con i bordi dritti.

## 0.1 — Meccanismi veri, tutto attaccato a qualcosa (revisione da critico, primo gruppo)

- **Prima di questa versione due revisori separati hanno guardato ogni zona a grandezza piena**: hanno trovato 76 difetti, poi altri 34 al secondo giro e altri ancora al terzo, quarto e quinto. Questa versione corregge quelli di oggetti, meccanismi e posizioni, e a ogni giro aggiunge controlli automatici per non rifarli.
- **Leva**: base di mattoni e braccio di legno con fasce di ferro. La catena, maglia per maglia, parte dal pomello del braccio e lo segue quando lo tiri, sale a una carrucola, passa lungo il muro e scende fino alla grata: si vede cosa muove. Tutte le catene ora sono grigio ferro sia al buio sia vicino alle torce (prima sparivano al buio e sotto la torcia sembravano perline).
- **Grate dentro un arco di pietra** con il passaggio buio dietro: prima erano appoggiate al muro pieno. Sbarre quadre di ferro battuto.
- **Pendolo**: una scure bipenne di ferro più grande, appesa per il manico a una catena che pende da un mozzo di ferro su una trave murata con staffe.
- **Balestra murata**: una balestra che sporge da una feritoia stretta nella pietra, con arco di ferro, corda e dardo pronto. Prima sembrava una scatola nera.
- **Porte di legno** centrate nel loro arco di pietra e di legno caldo (prima quasi nere e spostate di lato). **Spuntoni** di ferro arrugginito più chiaro, che si vedono anche al buio. **Piastre**: lastre di pietra incassate con una runa incisa.
- **Gabbia e lampadario** appesi al soffitto con una catena e un gancio; la gabbia ha cupola e fondo.
- **Tavoletta dei bracieri**: tre fiammelle incise sopra tre coppe, non più gocce colorate che sembravano pozioni.
- **Statue di pietra chiara su un piedistallo**, lontane dalle trappole e dalle colonne del muro (quella della cripta è passata nella camera est del sotterraneo): non si scambiano più per nemici.
- **Montacarichi**: trave di legno con due carrucole di ferro e corde di canapa scura (non più cavi arancioni); gabbia e stendardo spostati dalla sua strada.
- **Niente più cose attaccate a niente**: l'edera, verde e presa dalle luci, folta sotto il bordo e sfrangiata in basso, pende sempre da un bordo di pietra o da una piattaforma, non arriva fino a terra e sta lontana dalle torce (tolta quella disegnata a metà muro dentro i mattoni crepati); archi, finestre e porte dei muri non sono più tagliati da sporgenze; la torcia del sotterraneo non sta più sopra una finestra né tagliata a metà dalla roccia.
- **Sotterraneo**: legno vecchio e grigio con bordo scuro e chiodi (prima lastre arancioni, le cose più accese del sotterraneo); le assi sono alla stessa altezza della pietra accanto, la mensola poggia su due mensoloni.
- **Oggetti**: forzieri meno girati, libreria con i libri, braciere di ferro annerito, sarcofago di pietra grigia più lungo, monete dorate, pozioni dai colori smorzati, pipistrello e scudo del boia meno chiari, lastra che crolla piena e non solo un contorno, dardi conficcati invece che incrociati.
- Controlli automatici nuovi: edera appesa, mai a terra e lontana dalle fiamme, nessuna edera dentro i riquadri del muro, torce lontane dalla pietra piena, torce e stendardi lontani da archi e finestre, aperture dei muri non tagliate, oggetti coperti contati con la profondità vera.
- **Restano per le prossime versioni** (segnalati dai revisori come minori): sarcofago ancora liscio, piattaforma del montacarichi che in basso entra nel pavimento, staffe degli stendardi troppo chiare e tutte uguali, libreria con libri tutti uguali, segni della tavoletta ancora troppo colorati, base della statua poco netta, dardi sulla mensola troppo scuri, chiodi delle assi troppo regolari, candele del lampadario spente, forzieri al buio poco leggibili, mattoni crepati da rifare nella texture del muro, zone del sotterraneo ancora vuote.

## 0.1 — Leva, trappole e arredi da cripta medievale

- **Leva rifatta**: braccio di legno con fasce di ferro e impugnatura a T, su un plinto di pietra scura. Una catena di ferro sale fino alla carrucola sopra la grata: si vede cosa apre. Prima era un bastoncino con una pallina rossa su un blocco grigio.
- **Trappole rifatte**: gli spuntoni sono pali di ferro battuto arrugginiti, di altezze diverse; da rientrati non spuntano più sotto il pavimento. Il pendolo è una lama a mezzaluna appesa a una catena di ferro con un gancio murato (prima una lama circolare e un'asta chiara). La balestra murata è una feritoia nella pietra con la punta del dardo. La piastra è una lastra di pietra incisa.
- **Niente più sovrapposizioni**: la statua della cripta non sta più dietro la piattaforma, lo scudo è al centro dello stendardo, gli stendardi non coprono più archi e muri rotti, l'edera del sotterraneo non sta più sull'arco di roccia.
- **Muro rotto** con crepe e mattoni mancanti, non più una macchia nera. **Statua** di pietra chiara: non si scambia più per un nemico.
- **Blocchi di pietra** (pavimenti, arco di roccia, muri pieni) con le stesse pietre irregolari dei muri: niente più toppe di mattoncini nel sotterraneo. **Legno** di casse e barili di nuovo marrone.
- Controlli automatici nuovi: oggetti mezzi nascosti da piattaforme o pietra, stendardi ed edera davanti ad aperture del muro.

## 0.1 — Tutto nello stesso stile (armonia grafica)

- **Stessa definizione per tutto**: con le figure dettagliate (qualità alta e ultra) anche muri, pavimenti, casse, barili, forzieri, arredi, trappole e pozioni hanno il doppio dei pixel, come personaggio e nemici. Prima gli oggetti erano più "a quadretti" delle figure accanto.
- **Nemici di nuovo coi loro colori**: dalla 0.1.40 i colori dei nemici non venivano più applicati (il balestriere era scuro la metà, i sepolti senza la pelle pallida, il mago senza la veste lilla). Ora si leggono meglio al buio.
- **Colori della stessa famiglia**: legno di casse, barili, libreria, forzieri e porte meno arancione; edera spenta invece che verde acceso; statua di pietra scura invece che dorata e chiara; stendardi cremisi scuro; ossa meno bianche. Restano accesi solo gli accenti voluti: pozioni, oro e fuoco.
- **Assi di legno del sotterraneo** con le venature del legno vero, non più strisce arancioni piatte.
- **Aperture nei muri** (archi, finestre con le sbarre, cancello) con un fondo che si legge, non un buco nero.
- Controllo automatico nuovo: ogni immagine deve avere la doppia definizione e colori dentro la famiglia del gioco.

## 0.1 — Niente più quadrati neri, oggetti al loro posto, tutto in scala

- **Quadrati neri sullo schermo corretti**: erano le sagome in primo piano (colonne e drappi in controluce) che dalla grafica nuova sembravano blocchi pieni. Ora sono cumuli di rocce frastagliati in basso ed edera che pende in alto. Anche il muro sfondato e le aperture ad arco hanno bordi e profondità, invece di buchi neri piatti.
- **Ogni oggetto al suo posto**: niente più bracieri sopra lo stendardo, libreria attaccata alla tavoletta dei bracieri, edera sopra lo stendardo, forziere del tesoro schiacciato fra torcia, monete e barile, forziere dentro una colonna. Meno roba ammassata sulla mensola della cripta.
- **Tutto in scala**: forziere e mimic ora sono alti circa un metro (prima quanto un uomo). Torce, candelabri, bracieri, libreria e botte grande hanno misure vere. La cassa è alta quanto il suo corpo: salendoci sopra non ci si affonda più dentro.
- **Tasti a schermo**: il tasto dell'arma scrive "Frecce" per intero (prima "Frecc"). Un tasto con sotto un nemico o il personaggio diventa quasi trasparente, così non si perde mai di vista niente.
- Controlli automatici nuovi: oggetti sovrapposti o sospesi nel vuoto, rettangoli neri in ogni zona, scritte dei tasti tagliate, nemici sotto i tasti, misure di ogni oggetto.

## 0.1 — Errore grafico sul Pixel corretto

- Dai rapporti del Pixel: durante il giro del bot il motore grafico segnava 6-7 errori ("Attempted to free invalid ID") ogni volta che cambiava la qualità. Venivano dalla figura del protagonista quando passa alle figure dettagliate. Corretto: ora zero errori, provato sul computer con lo stesso motore grafico del telefono (Vulkan).
- Nessun cambiamento per chi gioca: stessi colpi caricati, parate a tempo ed esecuzioni della versione di prima.

## 0.1 — Colpi che si sentono (combattimento, fase 5.2)

- **Colpo caricato**: tieni premuto Attacca. Una luce cresce sull'arma; quando lampeggia la carica è piena. Lasciando parte un colpo pesante: a carica piena fa più male, stordisce e sfonda le parate. Con le armi rapide la carica è più corta.
- **Parata a tempo** (con lo scudo): se alzi lo scudo proprio mentre arriva il colpo, il nemico resta con la guardia aperta e tu puoi colpire subito.
- **Deviazione** (senza scudo): se il tuo colpo arriva un attimo prima del suo, il suo colpo salta e la sua guardia si apre. Vale anche contro il boia da davanti.
- **Nemici storditi**: stelle che girano sopra la testa; colpirli fa un danno in più. Quando le stelle diventano rosse il nemico è allo stremo: un colpo da vicino lo **giustizia** (cenere, rallentatore, primo piano) e ti ridà un punto di vita.
- **Schizzi e scintille diversi** secondo ciò che colpisci: ossa, carne, stoffa, metallo, pietra, legno.
- **I nemici barcollano secondo l'arma**: un sussulto col pugnale, un passo indietro con la spada, una spinta lunga con la polvere sotto i piedi con spadone, bipenne e colpi caricati.
- **Vibrazione con un ritmo per ogni cosa**: colpo leggero, medio, pesante, carica piena, parata, esecuzione, ferita, atterraggio, ultimo nemico.
- **Telecamera da regista**: piccolo zoom sui colpi forti, primo piano sulle esecuzioni, rallentatore sull'ultimo nemico dell'ondata, inquadratura più larga nella torre e nel salone (solo con le figure dettagliate). Si spegne da Impostazioni, Gioco, "Telecamera da regista".
- **Il bot** usa le mosse nuove e ha una prova in più ("colpi caricati e parate").
- Corretto: un nemico stordito accanto a una cassa o a un forziere scivolava via di lato.

## 0.1 — Armi impugnate dal manico

- **Spade, spadone, pugnali e lama dei sepolti** ora si tengono per l'elsa, con la lama verso fuori: prima erano capovolte in mano (anche quelle dei nemici). Corretta anche la bacchetta, che si teneva dalla punta.
- **Elmo con le corna**: metallo scuro e corna color osso, prima usciva tutto bianco.
- Ogni arma e ogni armatura sono state controllate in tutte le animazioni (corsa, salto, attacchi, arrampicata, nuoto, issata, rotolata).

## 0.1 — Muri, pavimenti, oggetti e arredi nello stesso stile (grafica, quinta tappa)

- **Muri e pavimenti nuovi**: pietre irregolari sul muro di fondo, mattoni squadrati nei blocchi e nelle lastre su cui si cammina, colonne di pietra. Archi bui, finestre con le sbarre, porte di legno, cancelli, muri sfondati ed edera, tutti con la stessa pietra.
- **Oggetti della stanza rifatti**: casse, barili, torce di ferro, candelabri, stendardi appesi ai bracci di legno, forziere con le borchie e forziere dorato, bracieri a calderone, montacarichi di assi, leva e balestra murate nella pietra.
- **Il mimic** è fatto con lo stesso forziere di quelli veri: da fuori non si distingue più.
- **Arredi nuovi**: statue, sarcofagi, gabbie e un lampadario appesi alle catene, libreria e libri, monete nella stanza del tesoro, ossa, rocce, edera e catene a terra. Solo aspetto: non intralciano.

## 0.1 — Armi, scudi, elmi e pozioni nello stesso stile (grafica, quarta tappa)

- **Armi nuove, con forme vere**: spade, spadone, pugnali, asce, ascia bipenne, bastone, bacchetta, balestra e libro di magia sono rifatti da un'unica raccolta di armi medievali, con legno, ferro e cuoio. Nessuna arma da cartone animato.
- **Scudi ed elmi nuovi**: scudo di legno, scudo a goccia con lo stemma, scudo lungo, scudo tondo e scudo chiodato; elmo chiuso da cavaliere, elmo tondo, elmo con le corna, maschera a teschio dei sepolti, cappello a tesa larga dell'eremita e cappello a punta del negromante.
- **Anche i nemici** impugnano le armi nuove: lama di bronzo per il sepolto, bastone con la gemma verde per il mago, balestra vera per il balestriere, ascia e scudo chiodato per il boia.
- **Pozioni**: tre bottiglie diverse per piccola, media e grande, ognuna del colore del suo effetto.
- **Pipistrello nuovo**, scolpito: ali vere che battono, si richiudono quando dorme appeso a testa in giù.
- Coltelli da lancio, faretre e mazzetti di coltelli a terra rifatti con gli stessi modelli delle armi.

## 0.1 — Nemici nello stesso stile del protagonista (grafica, terza tappa)

- **Nemici nuovi, con proporzioni vere**: sono fatti con gli stessi corpi, vestiti e mosse del Non Narrato, così tutto ciò che si muove nella cripta ha lo stesso stile.
- **Il sepolto risorto** prende il posto dello scheletro: veste logora, sudario stracciato, capelli grigi, si trascina come un morto e si rialza da terra quando ti sente.
- **Il mago** è un vecchio dalla barba bianca con veste viola e bastone; **il balestriere** ha il cappuccio, occhi color ambra che brillano nel buio e una balestra; **il bestione** è un boia incappucciato, più grosso, con ascia e scudo chiodato.
- **Il ghoul** prende il posto del saltatore: pallido, quasi nudo, sta accovacciato, corre e balza addosso.
- Pipistrelli e mimic restano come prima: il mimic nasce dal forziere e cambierà insieme agli ambienti, nella prossima tappa.

## 0.1 — Il Non Narrato con proporzioni vere (grafica, seconda tappa)

- **Corpo nuovo, da adulto**: il Non Narrato non è più un pupazzo dalla testa grande. Ha proporzioni vere, come i personaggi di Blasphemous e Dead Cells, con vestiti che hanno pieghe, cuciture, cinture e borchie: le torce ci disegnano sopra luci e ombre vere.
- **Mosse nuove e più naturali**: camminata, corsa, salto, colpi di spada in sequenza, rotolata vera, spinta delle casse, lancio, magia, pugni e nuoto disteso vengono da una raccolta di animazioni pensata per corpi adulti. Tutte le altre mosse di prima (schivate, scavalchi, arrampicata, colpi a due mani, con lo scudo e con due armi) sono state adattate al corpo nuovo. I tempi del combattimento non cambiano.
- **Mantelli che ondeggiano**: cinque mantelli rifatti in stoffa e cuoio, che seguono il passo; quello dei sepolti ha l'orlo stracciato.
- **Aspetto**: cappuccio del viandante oppure testa scoperta con capelli corti, rasati, lunghi o con la barba; giubba, casacca o veste; maniche con o senza bracciale; stivali o scarpe basse. Elmi, cappelli, armi e scudi restano tutti, rimpiccioliti per il corpo nuovo. Nel menu Aspetto ci sono sei azioni nuove da provare (bere una pozione, combinazione di spada, colpo pesante, aprire un forziere, carica con lo scudo, scivolata).
- I nemici per ora restano quelli di prima: passano allo stile nuovo nella prossima versione.

## 0.1 — Personaggio e nemici più dettagliati (grafica, seconda tappa)

- **Figure in doppia definizione**: il Non Narrato e tutti i nemici hanno ora il doppio dei pixel in larghezza e in altezza (quattro volte tanti in tutto). Restano grandi uguali e i tempi delle mosse non cambiano, ma spade, elmi, ossa, cappucci e mantelli sono molto più nitidi e la luce delle torce ci scivola sopra con più sfumature.
- **Il mondo si disegna al doppio della risoluzione**: è quello che permette di vedere i pixel in più. Si attiva da solo con la grafica "alta" e "ultra" (il Pixel 8 Pro è in "alta"); con "bassa" e "media" resta come prima, per risparmiare. Se il telefono si scalda, torna da solo alla definizione normale.
- **Nuova voce in Impostazioni > Grafica: "Figure dettagliate"** (automatico, sì, no). Anche l'anteprima nel menu Aspetto è in doppia definizione.
- **Fogli dei nemici più leggeri**: ogni fotogramma tiene solo la parte disegnata. Così la versione dettagliata occupa poco più memoria di prima, e quella normale meno della metà.
- **Corretto**: il ripristino dei valori consigliati della grafica risultava fallito nel rapporto del Pixel (il controllo non teneva conto dei colori del film della 0.1.36).

## 0.1 — Luce e atmosfera (grafica, prima tappa)

- **Bagliore di fiamme e magie**: torce, bracieri, magie e scintille ora brillano davvero, con un alone morbido che si posa sulla pixel art. Costa pochissimo: si calcola su un'immagine piccola a parte.
- **Raggi di luce dalle finestre**: dalle finestre a grata della cripta e della galleria entrano fasci di luce fredda, obliqui, che si fermano sul pavimento. Respirano piano come se passassero nuvole davanti alla luna, e dentro ci danza la polvere.
- **Colori del film**: ombre più fredde, luci delle torce più calde, colori più uniformi e bordi dello schermo appena più scuri. La stanza è più cupa e più "da console".
- **Nuovo livello di grafica "Ultra"**: per i telefoni più potenti del Pixel 8 Pro, con bagliore più ampio e più particelle. Sul Pixel resta "Alta", che ha già tutto il resto.
- **Tutto regolabile in Impostazioni > Grafica**: "Bagliore di fiamme e magie" (no, leggero, forte), "Raggi di luce" e "Colori del film". Con la grafica "bassa" bagliore e raggi restano spenti, per risparmiare.

## 0.1 — Arrampicata vera e passaggi morbidi fra le azioni

- **L'arrampicata non è più "da burattino"**: prima erano due pose che si alternavano mentre il corpo scorreva su a velocità fissa. Ora è un ciclo vero, pensato posa per posa. Una mano va su col ginocchio opposto alto sulla parete, poi quella mano tira e il corpo sale, mentre l'altra mano si stacca e va a prendere la presa successiva. Il corpo sale a strattoni, a ogni presa, e la mano appoggiata resta ferma sulla roccia. Fermandosi si resta nella posa in cui si è, e a ogni presa si sente la mano sulla pietra.
- **Niente scatti fra un'azione e l'altra**: fermarsi, partire, attaccare, atterrare, aggrapparsi, issarsi, lasciarsi andare. Il corpo del Non Narrato passa da una posa all'altra in un decimo di secondo invece di saltare di colpo.
- **Girarsi**: il Non Narrato e i nemici non si ribaltano più di colpo, ma si girano passando di fronte a chi guarda. Il bestione, pesante, ci mette il doppio.
- **Peso nei salti**: staccandosi da terra il corpo si allunga un attimo e atterrando si schiaccia, anche per i nemici che saltano e cadono.
- **Nuoto al passo**: le bracciate seguono la velocità vera, piano quando ci si muove poco e forte quando si nuota veloci.

## 0.1 — Movimenti fluidi e naturali

- **Animazioni molto più fluide**: il Non Narrato e tutti i nemici si muovono ad almeno 24 fotogrammi al secondo (prima 6-15). Corsa, salti, attacchi, rotolate, voli dei pipistrelli e balzi dei mimic sono più morbidi. Le mosse durano esattamente quanto prima.
- **Salto ad arco**: in aria la posa segue lo slancio, come in Dead Cells. Ci si spinge con le gambe tese, si raccolgono le ginocchia in cima e si allungano le gambe prima di atterrare. Tenendo premuto il salto si resta sospesi un attimo in cima, così è più facile mirare l'atterraggio.
- **Il corpo ha peso**: partendo ci si piega in avanti, frenando ci si tira indietro. I passi seguono la velocità vera, quindi i piedi non scivolano più. Con la leva appena inclinata si cammina invece di correre, e i passi si sentono più lenti.
- **Niente più testate sugli spigoli**: se saltando si sfiora con la testa lo spigolo di un ripiano, si scivola di lato e si sale lo stesso.
- **Issate alla Prince of Persia**: un bordo alto preso al volo e la cima di una parete non si scavalcano più di colpo. Ci si appende con le mani sul bordo, ci si tira su con un ginocchio e si sale in piedi.
- **Nemici più naturali**: partono e si fermano in un attimo invece che di colpo (il bestione, più pesante, ci mette di più), e la camminata segue la loro velocità.

## 0.1 — Tornano le ombre delle torce su muri e pilastri, corrette

- **Le torce fanno di nuovo ombra sui muri**: accanto ai pilastri e ai muri alti, dalla parte opposta alla fiamma, il muro di fondo resta in ombra. Le ombre sono corte e sfumate, come quelle dei personaggi, e svaniscono dopo pochi passi.
- **Corretto il difetto delle strisce nere**: nella 0.1.28 le ombre delle torce erano state spente perché partivano dalla fiamma e arrivavano fino al soffitto. Ora il difetto è corretto alla radice e le ombre sono accese in automatico con la grafica media e alta.
- **In Impostazioni > Grafica** la voce "Ombre di muri e pilastri" le accende o le spegne. "Ombre morbide" sfuma di più il bordo e "Dettaglio delle ombre" le rende più precise.

## 0.1 — Ombre corte e sfumate

- **Ombre vere sotto personaggio, nemici e oggetti**: il Non Narrato, i nemici, le casse, i barili, i forzieri e i bracieri hanno ora un'ombra morbida sul pavimento. Quando si salta l'ombra resta a terra, si stringe e sbiadisce.
- **Le torce proiettano la sagoma**: vicino a una fiamma l'ombra prende la forma di chi la fa (si vede perfino la spada), stesa per terra dalla parte opposta alla torcia, corta e sfumata. Più sei vicino al fuoco, più è scura; tra due torce le ombre sono due.
- **Niente coni neri**: le vecchie ombre delle torce, lunghe strisce scure fino al soffitto, restano spente. Le nuove ombre stanno solo sul pavimento.
- **Si regolano in Impostazioni > Grafica > "Ombre di personaggi e oggetti"**: solo a terra, dalla luce più vicina o dalle due luci più vicine. In automatico il gioco sceglie in base al telefono (con la grafica "bassa" resta solo l'ombra a terra).

## 0.1 — Nemici sempre svegli, bot e nemici che imparano e crescono

- **Durante il bot i nemici non vanno mai in pausa**: niente più nemici fermi o trasparenti. Restano svegli e attaccano in ogni prova; il bot si difende, combatte e, se un nemico gli ha rovinato una prova, la rifà.
- **Il bot non fa più sempre le stesse cose**: l'ordine delle prove cambia a ogni giro, e anche il lato da cui corre, l'ordine delle armi e dei gruppi di mosse, le schivate e le scelte nella partita libera.
- **Il bot cresce come quello di Minecraft**: cinque bravure (combattere, schivare, muoversi, enigmi, tirare) che salgono con l'esperienza di ogni giro e non si azzerano mai. Più cresce, più reagisce in fretta e più osa le combinazioni. Il livello si vede nella scritta in alto.
- **I nemici crescono con lui**: la loro memoria non si cancella più a ogni giro del bot. Veterani, nemesi, tattiche e abitudini si accumulano giro dopo giro e partita dopo partita, anche le tue. Le nemesi che non tornano restano nella cronaca del sogno.
- **Nel rapporto si vede la crescita**: livelli del bot, esperienza dei nemici e un riassunto di ogni giro.

## 0.1 — Schermata iniziale, salvataggi, musica che segue il combattimento

- **Schermata iniziale**: all'avvio trovi il nome del gioco sopra la stanza in penombra e i tasti Continua, Nuovo sogno, Impostazioni e Fai giocare il bot. Il tasto Indietro, premuto due volte, chiude il gioco.
- **Il sogno si salva da solo**: a ogni ondata, ogni 20 secondi, quando passi a un'altra app e quando torni al titolo. Con "Continua" riparti dall'inizio della stanza, all'ondata in cui eri, con la stessa vita, le stesse munizioni e la stessa arma. Nel menu di pausa c'è "Salva e torna al titolo".
- **Salvataggi più sicuri**: impostazioni, aspetto, memoria del Dormiente e partita si scrivono prima su un file a parte e solo alla fine prendono il posto di quello vecchio, di cui resta una copia. Se il telefono si spegne a metà, non si perde niente.
- **Musica nuova a strati**: in esplorazione suona un tappeto cupo con rintocchi lontani; quando ci sono nemici svegli vicino entra un battito con un coro lontano; quando combatti entrano tamburi e corde. Gli strati entrano in fretta ed escono piano, sempre a tempo.
- **Suoni d'ambiente nuovi**: vento e gocce nella cripta, acqua che scorre nel sotterraneo. Sott'acqua tutto si sente ovattato e nella pietra c'è un po' d'eco (l'eco si spegne con la grafica "bassa").
- **Colpi più pesanti**: la scossa dello schermo è più morbida e si somma se i colpi sono tanti; il colpo che uccide un nemico e quello che ricevi fermano il gioco per un istante; atterrando da un salto alto il personaggio si schiaccia un attimo. Le scosse si regolano in Accessibilità, i fermi si tolgono con "meno lampi".

## 0.1 — Niente più strisce dalle torce, il bot non si "teletrasporta"

- **Basta strisce scure dalle torce**: le ombre delle torce sono spente in automatico a ogni livello di grafica, e casse, barili, forzieri, porte, bracieri e muri rompibili non fanno più ombra. Chi le vuole può accenderle a mano in Impostazioni > Grafica > "Torce con ombra" (le fanno solo muri e pilastri).
- **Il bot non sparisce più da un punto per ricomparire all'inizio**: tra una prova e l'altra il bot rimette la stanza com'era (muri rotti, casse spostate, forzieri aperti) e lo riporta all'inizio. Prima succedeva di colpo e sembrava un teletrasporto. Ora lo schermo diventa nero per un attimo, con una scritta che dice cosa sta per provare ("Il bot prova il sotterraneo", "Partita libera: il bot gioca da solo"...). Per spostarsi nella stanza il bot cammina, salta, si arrampica e nuota sempre: non si teletrasporta mai.

## 0.1 — Quando gioca il bot si capisce quali nemici sono in pausa

- **Nemici "bloccati e intoccabili" mentre gioca il bot**: nella prima parte, quella delle prove tecniche (movimento, casse, menu, sotterraneo, bottino...), il bot mette in pausa i nemici apposta per provare le cose con calma. Restavano però congelati a metà passo, sembravano camminare sul posto e si potevano attraversare: sembravano rotti. Ora in pausa stanno fermi in posa di riposo e semitrasparenti, e in alto la scritta del bot dice "nemici in pausa per le prove". Nella partita libera del bot e quando giochi tu i nemici sono sempre normali.

## 0.1 — Nemici che non tremano, ombre pulite, frecce vere

- **I nemici non tremano più** quando urtano te, un compagno, una cassa o un muro: prima si fermavano e ripartivano a ogni fotogramma, come una gif impazzita. Ora, se la strada è chiusa, restano fermi davvero e riprovano dopo un po' (sempre più tardi se la strada resta chiusa).
- **Gli scheletri, i saltatori e i mimic saltano sopra le casse** che li separano da te, invece di sbatterci contro. Il bestione è troppo pesante: aspetta.
- **Niente più strisce scure dalle torce**: le ombre del personaggio, dei nemici e delle balconate viste di taglio diventavano lunghe strisce che partivano dalle fiamme. Ora fanno ombra solo pilastri, casse, barili, forzieri e muri, con ombre più morbide e non nere del tutto.
- **Frecce e dardi volano davvero**: puntano sempre nella direzione in cui vanno (la freccia dell'arciere prima restava orizzontale anche quando scendeva in diagonale) e cadono un po' durante il volo, con una parabola. Chi tira, tu o l'arciere, mira un po' più in alto per arrivare sul bersaglio. La magia vola dritta.

## 0.1 — Corretto: nemici che camminavano sul posto

- **I nemici non camminano più sul posto.** Da quando i corpi sono solidi, alcuni nemici continuavano a camminarti contro (o contro un compagno davanti a loro) senza mai attaccare: il saltatore, che prima ti passava attraverso per prendere la rincorsa, restava incollato a te; chi stava dietro un compagno lo spingeva all'infinito; chi provava a girarti attorno restava bloccato. Ora il saltatore salta indietro e ti balza addosso, chi è chiuso da un compagno o da te aspetta il suo turno, e chi non può girarti attorno combatte da dove si trova.
- **Chi fa la ronda non sfonda più i barili** senza motivo appena inizia il sogno: torna indietro. I barili si rompono ancora quando un nemico ti insegue.
- Un nemico chiuso fra due ostacoli resta fermo invece di girarsi di continuo.
- In più, se per qualunque altro motivo un nemico prova a camminare senza riuscire a spostarsi (contro una cassa, in un angolo), dopo mezzo secondo smette e cambia idea.

## 0.1 — Controllo da giocatore: tante piccole cose sistemate

- **Sott'acqua il personaggio si vede bene**: prima spariva quasi nel velo scuro della vasca; ora resta davanti all'acqua, tinto di blu.
- **Niente più colonne nere in mezzo al sotterraneo**: le sagome in primo piano della stanza cadevano proprio dentro il sotterraneo e coprivano la vista. Ora, quando scendi, lasciano il posto a quelle del sotterraneo, che stanno in basso.
- **I nemici non stanno più dentro forzieri e casse**: il mago della balconata non sta più piantato sopra il forziere, lo scheletro addormentato della galleria non è più steso sopra il forziere accanto, e un nemico fermo si scosta da solo se è finito dentro un forziere o una cassa.
- **Messaggi più comodi**: compaiono più in alto e più piccoli, così non coprono più il personaggio e i nemici. Aprendo un forziere gli oggetti stanno su una riga sola e la frase della storia sotto.
- **Quando un nemico giura vendetta** il messaggio dice con quale nome tornerà, invece della stessa frase ogni volta.
- **Quando muori** la scritta "Il Dormiente ti sogna di nuovo" ora si legge sullo schermo nero (prima restava nascosta).
- **Cuori e scritte in alto a sinistra** hanno un'ombra leggera dietro: si leggono anche davanti a una torcia accesa.
- **Menu**: gli interruttori acceso/spento sono ben visibili (prima erano un pallino grigio quasi invisibile) e le caselle più grandi. Se il telefono non dice la frequenza dello schermo il menu lo scrive a parole invece di "-1 Hz".
- **Il riquadro con i dati tecnici** (FPS e dispositivo) ora parte spento: si accende da Impostazioni → Gioco.

## 0.1 — Niente più corpi che si attraversano

- **Personaggio e nemici sono solidi**: non ti passano più attraverso e tu non passi attraverso loro, si spingono di lato. Il bestione è pesante e quasi non si sposta. Anche i nemici tra loro non stanno più uno dentro l'altro. Per passare oltre un nemico c'è il **rotolo** (o lo scatto): è fatto apposta per schivare.
- **I barili sono ostacoli veri**: non si attraversano più; li rompi con un colpo, e i nemici che ci finiscono contro li sfondano. Il barile che stava nell'alcova non c'è più, perché avrebbe chiuso la risalita dal pilastro.
- **Sulle pareti** mani e piedi toccano la roccia invece di entrarci.
- **Le armi non passano più dentro testa e busto**: l'arma in mano (anche la balestra e i dardi da lanciare) si disegna sempre davanti al corpo, sia per il personaggio sia per i nemici (lama degli scheletri, ascia del bestione, bastone del mago).
- Forzieri, leve e piastre restano oggetti davanti ai quali si passa, disegnati dietro al personaggio.

## 0.1 — Correzione: nemici bloccati dopo il bot

- **Corretto**: se fermavi il bot con la pausa mentre faceva le sue prove, i nemici restavano bloccati: camminavano sul posto, non ti vedevano e non si potevano ferire. Ora, quando il bot si ferma (o finisce), i nemici tornano normali e la stanza ricomincia pulita, senza i muri rotti e le casse spostate dal bot. Non conta come un sogno nuovo.

## 0.1 — Il gioco conosce meglio il tuo telefono

- **Riconoscimento del dispositivo più completo**: oltre a schermo, grafica, suono, batteria e calore, ora il gioco legge anche:
  - memoria totale e libera;
  - processore, col nome commerciale (per esempio "Snapdragon 8 Gen 2"), numero di core e frequenza massima;
  - versione di Android e classe di prestazioni che Android assegna al telefono;
  - spazio libero, giroscopio, tipo di vibrazione.
- **Si regola da solo anche con l'energia**: con il **risparmio energetico** attivo, o con la modalità gioco "batteria" di Android, la qualità automatica scende di un livello e il gioco va a 30 FPS. Se nella modalità gioco di Android scegli "prestazioni", quella vince. Le scelte fatte a mano non vengono toccate.
- **Nel menu**, scheda **Gioco**, la sezione "Il tuo dispositivo" mostra tutto quello che il gioco ha riconosciuto. Nella scheda **Grafica** c'è scritto perché ha scelto quel livello di qualità.
- Tutto finisce anche nel rapporto, per regolare meglio il gioco sui telefoni veri.

## 0.1 — Bottino, pozioni e mimic

- **Bottino dei nemici**: i nemici deboli non lasciano niente. Quelli forti (mago, bestione, le nemesi e chiunque sia cresciuto con le ondate o da veterano) lasciano quello che serve all'arma con cui li hai finiti: **dardi** se con la balestra, **frecce** se con l'arco, **pozioni di mana** se con la magia. A volte lasciano anche pozioni di salute, di stamina e, più di rado, di velocità.
- **Pozioni piccole, medie e grandi**, in quattro colori:
  - rossa: **salute**, ridà vita poco a poco;
  - verde: **stamina**, per arrampicarsi più a lungo;
  - blu: **mana**, ricarica la magia;
  - gialla: **velocità**, corri, sali e nuoti più in fretta, con una scia dorata.
- **Gli effetti si sommano**: ogni pozione dura qualche secondo; se ne prendi un'altra dello stesso tipo mentre la prima è ancora attiva, l'effetto diventa più forte e più lungo. In alto, accanto ai cuori, un cerchio colorato si svuota col tempo e mostra quanto è forte (×2, ×3...).
- **Forzieri con oggetti a caso**: ogni volta un contenuto diverso (vita, dardi, frecce, pozioni che saltano fuori). Se sei ferito ti curano, se hai finito dardi o frecce te ne ridanno. Due forzieri nuovi: uno sulla piattaforma alta della cripta e uno nella galleria.
- **Mimic**: a ogni sogno uno di quei due forzieri può essere un mimic. Lo apri e ringhia, spalanca la bocca piena di denti e ti salta addosso a morsi. Battuto, lascia sempre almeno due pozioni medie o grandi.
- **Suoni nuovi**: sorsi, boccette che cadono, il ringhio e il morso del mimic.
- **Il bot** apre i forzieri, raccoglie le pozioni, batte un mimic (contro i suoi balzi ha imparato a rotolargli attraverso) e nella partita libera va a cercare i forzieri chiusi.

## 0.1 — Il sotterraneo: muri da rompere, pareti da scalare, acqua da attraversare

- **Un sotterraneo sotto la cripta**, tutto da scoprire. La stanza resta di prova, ma ora è un platform su due livelli: sopra la cripta e la galleria, sotto un dedalo di camere collegate da pozzi, cunicoli e una vasca allagata.
- **Muri e legno che si rompono**: il muro crepato sotto il ripiano nasconde una stanzetta con le candele e un pozzo che scende nel buio. Sotto, le assi di legno coprono una fossa: da lì si rotola in un cunicolo fino a uno stanzino con un forziere. Un ripiano di legno in alto regge dei dardi: lo rompi con un tiro verso l'alto e i dardi cadono. Si crepano a ogni colpo (spada o tiri) e, rotti, svelano quello che c'è dietro.
- **Pareti ruvide da scalare**: salta verso la parete (oppure premi su accanto) e ti aggrappi. Su e giù per salire e scendere, salto per staccarti con un balzo, direzione opposta per lasciarti andare. In cima sali sul bordo da solo. A metà delle pareti più alte c'è una mensola: scendi sopra e riprendi fiato.
- **Stamina**: restare appesi stanca, salire stanca di più, il salto dal muro costa. A zero le mani scivolano e cadi; non ti riaggrappi finché non hai ripreso fiato. Torna con i piedi a terra (o a galla). La barra verde compare in alto solo quando serve.
- **Nuoto e respiro**: nella vasca allagata si nuota in ogni direzione; senza comandi si torna a galla. Sotto un arco di roccia si passa solo sott'acqua: con la testa sotto il respiro cala (le bolle in alto), a zero si perde vita. A galla torna in fretta. Con il salto si esce dall'acqua e il bordo si afferra da solo.
- **La telecamera segue** quando scendi: mostra il sotterraneo e torna su quando risali.
- **Suoni nuovi**: presa sulla parete, affanno, tuffo, bolle, respiro ripreso, muro che crolla, legno che si spezza, crepe.
- **Accessibilità**: due interruttori nuovi, **stamina infinita** e **respiro infinito**.
- **Il bot** scopre il sotterraneo da solo: rompe il muro, scende nel pozzo, rompe le assi, rotola fino al forziere, abbatte il ripiano coi dardi, nuota sotto l'arco, risale le pareti fermandosi sulle mensole per riprendere fiato ed esce dalla botola dell'alcova. Nella partita libera, se passa vicino a un muro crepato, la curiosità gli fa venire voglia di romperlo.

## 0.1 — Impostazioni a schede, suoni e aggiornamento dentro il gioco

- **Impostazioni a schede**: nel menu di pausa, in alto, cinque linguette, **Gioco**, **Schermo**, **Grafica**, **Audio** e **Accessibilità**. Con un controller si passa da una all'altra con LB e RB. Ogni scheda ha il suo tasto "Ripristina i valori consigliati". Le voci automatiche dicono tra parentesi cosa sta usando il gioco sul tuo telefono. Aspetto e mosse hanno un tasto a parte, sotto l'anteprima del personaggio.
- **Gioco**:
  - tipo di comandi (automatico, solo tasti a schermo, solo controller);
  - grandezza e visibilità dei tasti a schermo, disposizione per mancini;
  - zona morta delle leve, vibrazione e sua forza;
  - numeri dei danni, frasi delle nemesi, schermata di debug, aggiornamenti.
- **Schermo**, su misura per il tuo telefono:
  - modello, risoluzione, frequenze del pannello e grandezza del mondo di gioco;
  - quanto mondo vedere, pixel perfetti o sempre 360 righe, tutto lo schermo o 16:9;
  - risoluzione del pannello (se ne ha più di una);
  - limite FPS (solo i valori che lo schermo regge) e V-Sync;
  - luminosità, contrasto, margini dai bordi, orientamento, schermo sempre acceso.
- **Grafica**:
  - livello di qualità, e ogni dettaglio a mano: torce con ombra, ombre morbide, dettaglio delle ombre, luce di riempimento, rilievo del personaggio, nebbia, sagome in primo piano, particelle, filtro pixel art;
  - riduzione automatica se il gioco va a scatti, che si può spegnere (il calore abbassa comunque la qualità, per proteggere il telefono).
- **Ingrandimento come DLSS e FSR**: il gioco già disegna il mondo a bassa risoluzione e lo ingrandisce senza perdere nitidezza. Ora puoi scendere al 75% o al 50% di risoluzione interna per consumare meno. Il filtro di ingrandimento può essere nitido, liscio o **SGSR**, l'ingranditore intelligente di Qualcomm pensato per i telefoni. DLSS e FSR 2/3/4 su Android con un gioco 2D non si possono usare.
- **Suoni**: per la prima volta il gioco ha suoni, tutti creati da zero. Passi, salti, colpi delle armi, magie, dardi e frecce, esplosioni, nemici che si svegliano, che caricano il colpo e che muoiono, ruggito del bestione, stridio dei pipistrelli, forzieri, leve, grate, spuntoni, sega a pendolo, crolli, barili, bracieri, corno delle ondate. In più un sottofondo di caverna e una musica cupa.
- **Audio**:
  - volumi separati: generale, musica, effetti, ambiente, interfaccia;
  - modalità notte, bassi e mono;
  - silenzio quando il telefono è silenzioso;
  - musica più bassa in pausa.
  Il gioco riconosce da dove esce il suono (altoparlante, cuffie, Bluetooth, USB) e si regola da solo: sull'altoparlante abbassa i bassi e avvicina i suoni forti a quelli deboli.
- **Accessibilità**:
  - velocità del gioco, danni ricevuti (fino a invincibile), aiuto alla mira (spento, normale, forte);
  - tiri da caricare tenendo premuto oppure con due tocchi;
  - grandezza di testi e interfaccia, scosse dello schermo, meno lampi;
  - contorni chiari attorno a personaggio e nemici;
  - correzione dei colori per tre tipi di daltonismo;
  - didascalie dei suoni importanti, con la direzione da cui arrivano.
- **Aggiornamento dentro il gioco**: nella scheda Gioco il tasto "Aggiorna" scarica la versione nuova, la controlla e la installa da solo. Android chiede solo la prima volta il permesso "Installa app sconosciute". Il gioco poi si chiude da solo e va riaperto. Questa versione va ancora installata come sempre: il tasto funziona per gli aggiornamenti successivi.

## 0.1 — Il bot pensa da solo

- **Il bot non segue più un copione.** Prima fa le prove tecniche (comandi, menu, armi, qualità) a nemici fermi, poi gioca una partita libera di circa 7 minuti. Lì sceglie da solo cosa fare, in base a quello che vede: combattere o ritirarsi se ha poca vita, curarsi a un forziere, risolvere gli enigmi, esplorare le zone che non ha visto, raccogliere munizioni, provare armi nuove, aspettare la prossima ondata.
- **Ogni partita è diversa**: il bot ha un carattere che cambia ogni volta (più coraggioso, più prudente, più curioso, più avido) e un po' di caso nelle scelte.
- **Impara da una partita all'altra**: ricorda quali obiettivi gli riescono, quale arma ha funzionato contro ogni nemico (contro chi para prova le armi che rompono la guardia) e chi lo ha ucciso più spesso, così ci sta più attento.
- **Se resta bloccato si arrangia**: salta, tira da lontano o lascia perdere un nemico che non riesce a raggiungere; una cassa incastrata contro la grata la afferra e la tira invece di spingerla.
- Nel rapporto trovi il suo carattere, il diario delle scelte, cosa è riuscito, quali armi ha provato, chi lo ha ucciso e dove si è fermato a lungo.

## 0.1 — Armi vere, nemici più duri, nemesi che crescono e quattro ondate

- **Ogni arma ha i suoi attacchi**:
  - spada: tre colpi, l'ultimo più forte;
  - ascia: lenta, il secondo colpo rompe le parate;
  - pugnale: quattro colpi rapidissimi, doppio danno alle spalle;
  - spadone: lungo e pesante, rompe le parate;
  - ascia bipenne: la più forte, fa barcollare;
  - bastone e bacchetta: colpi deboli, ma la magia costa meno o parte prima;
  - pugni: rapidissimi, l'ultimo stordisce.
  Con una seconda arma nella mano sinistra la combinazione ha un colpo in più ed è più veloce. Con lo **scudo**, Schiva da fermo **para** i colpi da davanti, e chi ti colpisce resta scoperto. Nel menu, sotto l'aspetto, una scritta spiega l'arma che hai.
- **Le armi a distanza hanno il loro attacco**: tenendo premuto Tira la **magia si carica** e diventa una sfera che esplode e colpisce tutti attorno; i **dardi partono a raffica**; l'**arco va caricato** (più lo tieni, più la freccia è forte e veloce; a carica piena trapassa).
- **Nemici più duri e più furbi**: hanno più vita; chi ti vede chiama i compagni vicini; chi arriva secondo ti gira alle spalle; al massimo due ti attaccano nello stesso momento. Lo scheletro para e può colpire due volte di fila, il bestione fino a tre. Riconoscono la tua arma preferita: contro le armi pesanti arretrano mentre carichi e rispondono subito, contro quelle rapide parano di più.
- **Nemesi che si evolvono**: a ogni ritorno imparano una capacità nuova (parare, colpire due volte, chiamare rinforzi, pelle dura, furia quando sono ferite) e si difendono dall'arma con cui le hai battute. Te lo dicono quando ti rivedono.
- **Quattro ondate**: quando la stanza è vuota i caduti si rialzano, per tre volte, ogni volta più forti. Fra un'ondata e l'altra recuperi due cuori. Dopo la quarta il sogno si quieta.
- **Più vita**: il Non Narrato ora ha 8 cuori (prima 5) e i forzieri ne ridanno 3.
- **Veterani**: ogni nemico accumula esperienza a ogni morte e la conserva. Sale di livello piano piano, nel corso di mesi di gioco: più vita, più velocità, più riflessi, nuove capacità. I veterani esperti hanno gli occhi accesi.
- **Il bot non si fa più uccidere apposta**: muore solo se perde davvero, e se succede a metà di una prova la rifà. Prova tutte le armi con i loro attacchi e affronta le quattro ondate.

## 0.1 — Ingresso in galleria più fluido

- Entrando in galleria il gioco non dà più un piccolo scatto la prima volta che si vede la sega a pendolo: il telefono la prepara all'avvio.

## 0.1 — La galleria: trappole, enigmi, forzieri, armi a distanza e nemici nuovi

- **Una galleria nuova oltre la terrazza**, su tre piani: si scende dalla passerella, si sale su una torre e si arriva fino a un salone in alto.
- **Leve e grate**: una leva sotto la passerella apre la grata dell'alcova, una scorciatoia per tornare nella cripta.
- **Trappole**: spuntoni che escono dal pavimento a tempo (prima tremano), una sega a pendolo da passare al momento giusto, una piastra che fa scattare una balestra nel muro (la freccia si schiva saltando, rotolandole incontro o colpendola). Le trappole feriscono anche i nemici.
- **Piattaforme nuove**: un montacarichi che sale e scende da solo e lastre crepate che crollano poco dopo che ci sali, e poi tornano al loro posto.
- **Due enigmi**: spingi la cassa giù dalla balconata e mettila sulla piastra, così la grata del tesoro resta alzata; nel salone accendi i tre bracieri (colpendoli) nell'ordine della tavoletta incisa per far salire un gradino segreto. L'ordine cambia a ogni sogno.
- **Forzieri**: accanto a un forziere (o a una leva) premi **Afferra**; il tasto a schermo dice cosa fa ("Apri", "Leva"). I forzieri di legno ridanno vita e contengono frammenti della storia del Dormiente; il forziere d'oro nella nicchia segreta regala un **colore nuovo** per l'aspetto (in tutto ce ne sono tre, si trovano uno alla volta e restano per sempre).
- **Tre armi a distanza**: magia (consuma energia, che torna da sola; passa anche le corazze), dardi (veloci) e frecce (lente ma fanno più male). Si tira con **RB** o **RT** sul controller, **I** sulla tastiera, **Tira** sullo schermo. Con **su** si tira in alto.
- **Cambiare arma**: **LT** sul controller, **Q** sulla tastiera, **Arma** sullo schermo. In alto a sinistra vedi l'arma scelta e i colpi rimasti; se è scarica la scritta lampeggia in rosso.
- **Aiuto alla mira**: se un nemico è più o meno nella direzione del tiro, il colpo va dritto su di lui.
- **Munizioni**: i forzieri ridanno dardi e frecce; a volte un barile rotto ne lascia un po' a terra (ci passi sopra e le prendi). I tiri rompono anche i barili e accendono i bracieri.
- **Nemici nuovi in galleria** (oltre a due scheletri e un mago):
  - l'**arciere** sulla balconata, che tira dardi di balestra (dritti, dove andrai o due di fila);
  - i **pipistrelli**, che dormono appesi e poi scendono in picchiata (basta un colpo);
  - il **saltatore**, piccolo e veloce, che ti balza addosso;
  - il **bestione**, lento e corazzato: da davanti para la spada, quindi colpiscilo alle spalle (ci mette un attimo a girarsi), subito dopo un suo colpo, o con la magia. Colpisce forte e carica.
- Anche i nemici nuovi imparano da te: chi capisce che tiri spesso da lontano impara a schivare i tuoi colpi.
- **Schiva** ora è solo su **Y** (RB serve per tirare).
- **Il bot prova tutto**: aspetta le trappole e passa al momento giusto, salta le piastre che non deve calpestare, schiva le frecce, prende il montacarichi, risolve i due enigmi (sbagliando apposta una volta), apre i forzieri, scorre le armi, rompe un barile con una freccia, tira in alto, svuota la faretra e affronta ogni nemico nuovo. Alla fine rimette i tuoi tesori.
- Corretto un difetto del bot: a volte faceva un salto cortissimo invece di uno normale.

## 0.1 — Nemici che cambiano idea

- **Il mago non insiste più con quello che non funziona**: se una tattica imparata fallisce sempre (per esempio la raffica, schivata 9 volte su 9), la mette da parte e prova altro.
- **Il bot prova anche i tuoi FPS**: se hai scelto un limite sopra 60, alla fine il bot gioca anche con quel limite e controlla che il telefono li raggiunga davvero.

## 0.1 — Il sogno ricorda: nemici che imparano e un bot che gioca davvero

- **Nemesi**: il nemico che ti uccide torna nel sogno successivo più forte, con un nome, un titolo ("il Trionfante", "il Tiranno"…), occhi rossi e una frase che ricorda com'è finita. Se lo batti può tornare "lo Sfregiato", in cerca di vendetta; dopo tre sconfitte riposa per sempre. Anche un nemico normale battuto, a volte, giura vendetta.
- **Nemici più svegli**: non vedono attraverso i muri, sentono i rumori (colpi, rotoli, scatti), ti cercano dove ti hanno visto l'ultima volta. Lo scheletro sceglie tra quattro tattiche (diretto, attesa, affondo, finta) e a volte balza indietro quando attacchi; il mago tiene le distanze e mira dritto, dove andrai o a raffica.
- **Imparano da te**: il sogno nota le tue abitudini (rotoli spesso? scatti all'indietro? salti?) e i nemici si adattano, tenendo il conto delle tattiche che funzionano contro di te. Le nemesi ti dicono cosa hanno imparato.
- **Il bot gioca come una persona**: niente più teletrasporti. Cammina, scavalca le casse, salta, si aggrappa ai bordi, scende dalle piattaforme, rotola nel cunicolo e combatte leggendo i colpi dei nemici e schivandoli. Ricorda quali passaggi e quali schivate funzionano e non ripete gli stessi errori. Nel rapporto trovi cosa ha imparato. Alla fine le nemesi create dal bot spariscono: le tue restano.
- Le frasi lunghe a schermo ora vanno a capo.

## 0.1 — 120 FPS e pausa più fluida

- Con il limite a 90 o 120 FPS il gioco ora prova davvero ad andare oltre i 60 (prima lo schermo cambiava frequenza ma il gioco restava a 60).
- La prima apertura del menu di pausa non dà più un piccolo scatto: l'anteprima del personaggio si prepara all'avvio.

## 0.1 — Muoversi nell'ambiente

- **Scavalcare**: contro un ostacolo basso (per esempio una cassa) tieni su + la direzione e ci sali sopra.
- **Aggrapparsi**: saltando verso un bordo o una piattaforma poco più in alto, il personaggio si aggrappa e sale da solo.
- **Scatto in avanti e all'indietro**: Schiva con la direzione in cui guardi = scatto in avanti; con la direzione opposta = scatto all'indietro senza girarti (anche in aria). Senza direzione resta come prima.
- **Rotolo in avanti e all'indietro**: Rotola con la direzione opposta = rotolo all'indietro, continuando a guardare avanti.
- **Afferrare le casse**: accanto a una cassa tieni premuto **Afferra** (compare sullo schermo solo vicino alla cassa; LB sul controller, E sulla tastiera). Muovendoti la spingi o la tiri.
- Le nuove azioni si possono provare anche nel menu, in "Prova le mosse". Il bot ora prova anche tutte queste.

## 0.1 — Mosse da provare e bot che gioca da solo

- **Gruppi di mosse**: una mano, affondi, due mani, doppia arma, scudo, magia, a mani nude. Cambiano posa e attacchi del personaggio e si scelgono da soli in base all'arma (spadone = due mani, bastone = magia, scudo in mano sinistra = scudo…). Nel menu Aspetto puoi anche sceglierli a mano. Per ora cambia solo l'aspetto: i tempi dei colpi restano uguali.
- **Prova le mosse**: nel menu di pausa, l'anteprima del personaggio ora si muove. Con i tasti puoi provare tutte le azioni di gioco e 22 azioni extra (parata, colpo di scudo, colpo rotante, magia, calcio, lancio, saluto, raccogli…). L'anteprima resta sempre visibile a sinistra mentre scorri il menu.
- Nuova arma: "A mani nude".
- **Bot di prova**: nel menu di pausa, "Fai giocare il bot". Per circa 3-4 minuti gioca da solo tutta la stanza, prova ogni mossa, molti aspetti e le tre qualità, e misura la fluidità di ogni parte. Alla fine rimette le tue scelte, salva il rapporto (che arriva su Drive come gli altri) e chiude il gioco. Premi pausa per fermarlo prima.
- Corretto un errore interno del motore che compariva sul telefono quando il personaggio rinasce.

## 0.1 — L'aspetto del Non Narrato

- Nuova sezione **Aspetto** nel menu di pausa: per testa, copricapo, busto, braccia, gambe, mantello, arma e mano sinistra scegli cosa indossare (elmi, corazze, pellicce, vesti, mantelli, spade, asce, bastoni, scudi, grimorio…) e un colore (Cenere, Ossidiana, Sangue, Notte, Oro antico, Muschio, Ossa).
- Il cambio si vede subito addosso, con l'anteprima nel menu, in tutte le animazioni e con le luci delle torce. Ci sono anche "Casuale" e "Ripristina aspetto".
- Per ora cambia solo l'aspetto: armi e armature non cambiano ancora il combattimento.
- Il personaggio ora è "fotografato" mentre giochi, sempre nello stesso stile pixel art: alcune pose (colpito, morte, capriola) sono più pulite di prima.
- L'aspetto scelto viene ricordato e finisce nel rapporto.

## 0.1 — Correzioni dopo le prime prove sul Pixel

- Tasti a schermo grandi quanto serve: il gioco misura lo schermo e li fa di circa 13 mm. Se li hai già regolati a mano resta la tua scelta; "Ripristina i valori consigliati" torna alla misura automatica.
- 90 e 120 FPS: se li scegli nel menu, il gioco ora chiede ad Android di alzare la frequenza dello schermo (sul Pixel serve anche "Display fluido" acceso nelle impostazioni del telefono).
- All'avvio, dietro lo schermo nero, il gioco prepara tutti gli effetti, per evitare piccoli scatti la prima volta che compaiono.
- Il rapporto annota ogni fotogramma lento con cosa stava succedendo, per trovare la causa di eventuali scatti.

## 0.1 — La stanza di prova

Prima versione: una sola stanza, per capire se lo stile rende come vogliamo.

- Il Non Narrato corre, salta, attacca con due colpi in fila, rotola e schiva (a terra balza indietro, in aria scatta in avanti).
- Due nemici con comportamenti diversi: lo scheletro guerriero, che dorme a terra e si risveglia quando ti avvicini, e lo scheletro mago, che lancia sfere di luce da lontano (si possono spezzare con la spada).
- Più piani: piattaforme da cui si scende con giù + salto, un ripiano alto da raggiungere spingendo una cassa, una terrazza e un cunicolo in cui si passa solo rotolando.
- Barili che vanno in pezzi e casse che si spingono.
- Torce con luci e ombre vere, nebbia, pulviscolo e sfondi a più livelli.
- Personaggi e oggetti nascono da modelli 3D trasformati in pixel art.
- Il gioco riconosce il dispositivo, sceglie da solo la qualità e la abbassa se scalda o va a scatti.
- Controller o tasti a schermo: passa da solo dall'uno all'altro.
- Menu di pausa con le impostazioni e il tasto "Ripristina i valori consigliati".
- Schermata di debug con FPS e dati del dispositivo (si spegne dal menu).
- Rapporto completo salvato a ogni chiusura, anche in Download/NonNarrato_report.
- Controllo degli aggiornamenti dal menu.
- Manca ancora l'audio.
