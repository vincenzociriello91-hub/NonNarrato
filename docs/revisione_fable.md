# Revisione Fable (riga 62): cosa correggere e cosa pulire

Fatta il 02-03/12/2026 sulla versione 0.1.135. È un controllo di sola lettura di tutto il progetto: non cambia il gioco.
Serve a due lavori che vengono dopo: la correzione dei difetti e la Grande Pulizia (riga 63).

Questo file è l'indice. Ogni voce ha un codice (zona e numero, per esempio `01 C-02`): il dettaglio, con file, righe,
scenario e proposta, sta nel file della zona in `docs/revisione_fable/`.

## Come è stata fatta

- Dodici zone. Undici le hanno lette aiutanti Fable 5.2 (impegno Alto; più alto su salvataggi e memoria), ognuno con lo
  stesso compito scritto; la dodicesima (aspetto delle armi e controlli meccanici) l'ha fatta la sessione principale con
  foto ingrandite e script.
- **Niente è stato eseguito dagli aiutanti**: ogni voce viene dalla lettura del codice e ha la sua certezza (certa,
  probabile, dubbia). Le voci segnate "verificata" qui sotto le ha ricontrollate la sessione principale sul codice.
  Prima di correggere una voce "probabile" va vista succedere nel gioco.
- Molti difetti gravi sono stati trovati da due o tre revisori che non si parlavano: sono i più sicuri.

## Numeri

| Zona | File | Da correggere | di cui gravi | Da pulire |
|---|---|---|---|---|
| 00 Aspetto delle armi, controlli meccanici | `00_aspetto_e_meccanica.md` | 10 | 0 | 4 |
| 01 Salvataggi e crescita | `01_salvataggi.md` | 21 | 3 | 10 |
| 02 Memoria e nemesi | `02_memoria.md` | 19 | 2 | 10 |
| 03 Nemici | `03_nemico.md` | 24 | 0 | 11 |
| 04 Giocatore e armi | `04_giocatore.md` | 23 | 1 | 10 |
| 05 Stanza, livelli, oggetti | `05_stanza.md` | 24 | 2 | 11 |
| 06 Ossatura e telefono | `06_sistema.md` | 26 | 4 | 20 |
| 07 Interfaccia e disegno | `07_interfaccia.md` | 21 | 2 | 22 |
| 08 Bot e navigatore | `08_bot.md` | 20 | 3 | 7 |
| 09 Prove, prima metà | `09_prove_a.md` | 21 | 1 | 10 |
| 10 Prove, seconda metà | `10_prove_b.md` | 17 | 1 | 7 |
| 11 Regole, documenti, strumenti | `11_regole_strumenti.md` | 30 | 0 | 19 |
| **Totale (con i doppioni fra zone)** | | **256** | **19** | **141** |

Tolti i doppioni (lo stesso difetto visto da più zone) i gravi sono 15; in tutto circa 230 difetti distinti: 15 gravi,
un centinaio medi, il resto minori.

## Da correggere: i 15 gravi

**Stato (03/12/2026, versione 0.1.136): tutti e 15 corretti**, ognuno con una prova in `test/prova.gd` che fallisce senza
la correzione, tranne tre da sapere: l'8 non si riproduce sul computer (simulato l'evento doppio: da confermare sul Pixel);
il 13 era già protetto per caso da `Equipaggiamento` (la prova passa anche senza: ora non dipende più da quello); l'11 è
provato solo leggendo il codice (dieci punti di uscita dopo lo stop). Fatte anche le scelte 3-7.

**Medi (03/12/2026, versione 0.1.137): corretti per tema** (salvataggi, combattimento, nemici, memoria, mondo,
interfaccia, telefono e compilazione, aspetto, regole e documenti, prove che non provano), ognuno con la sua prova che
fallisce senza la correzione. Quelli che restano a comportamento invariato (doppioni, codice morto) vanno nella Grande Pulizia.
Restano aperti: 10 C-12 alle righe della prova dello sfondo 3D (`atteso`) e della 7307, senza una correzione proposta; i
controlli del bot che si vedono solo nella partita completa (armi imparate, rapporto, `prova_mossa`, forziere con
`vita_massima`, HUD del bottino, misura degli effetti) non hanno la controprova su una copia rotta; le lotte della prova
dei colpi del bot contano ancora come disturbo. Si riguardano nella Grande Pulizia.

Per chi gioca:

1. **«Continua» nel rifugio fa passare una notte ogni volta** (`01 C-02`, `06 C-01`; verificata). Riaprire il gioco dentro
   il rifugio richiama la notte: una notte in più e il rischio di furto dei materiali a ogni riapertura.
2. **Entrando dal titolo restano accesi "sono nel rifugio" e "sono nell'area segreta"** (`01 C-04`, `06 C-02`). Dopo
   rifugio → titolo → Nuovo sogno il salvataggio dice ancora "rifugio"; dopo area segreta → titolo → Continua la porta dei
   sigilli non fa più entrare; l'altare del riposo si perde.
3. **Cambiando livello si perdono le monete e le fiasche tornano piene** (`01 C-08`, `04 C-04`, `06 C-05`). Fra una stanza
   e l'altra si portano solo vita, energia e munizioni. Tre cure gratis prima del boss segreto. Vedi scelta 1.
4. **Nell'area segreta il Custode rinasce** (`05 C-01`; verificata sul codice). Le ondate restano accese: quattro secondi
   dopo la sua caduta "Seconda ondata" e il boss torna, con la ricompensa ridata ogni volta.
5. **Un'arena può non finire mai** (`05 C-02`, probabile). Nell'arena con la parete che avanza la seconda ondata nasce
   dietro la parete: grate chiuse per sempre.
6. **Giù + salto con una direzione premuta** (`04 C-01`, probabile). Si riprende la piattaforma appena lasciata e le
   piattaforme passanti smettono di reggere fino alla stanza dopo.
7. **«Sposta i tasti a schermo» fa ripartire il gioco** (`07 C-01`; verificata). Il gioco gira mentre si trascinano i
   tasti e "Fatto" riapre il menu senza pausa: si può morire col menu aperto.
8. **Sul telefono ogni tocco può valere doppio** (`07 C-02`, probabile: da confermare sul Pixel). Un tocco salta due
   pagine di introduzione, dialoghi e finali; nella modifica il tasto si sposta del doppio.
9. **La scrittura sicura dei salvataggi accetta un file vuoto o tagliato** (`01 C-01`, `02 C-02`, probabile). La verifica
   è solo "il file si legge": a disco pieno un file a zero diventa quello buono e, al salvataggio dopo, anche la copia.

Per il bot sul telefono di chi gioca:

10. **Bot fermato durante un velo nero o una morte** (`06 C-04`, `08 C-01`). Niente titolo e la partita di chi gioca non
    si salva più per tutta la sessione.
11. **Bot fermato durante la misura degli effetti** (`08 C-09`). Continua a lavorare da solo, cambia le impostazioni e alla
    fine fa scrivere i salvataggi di chi gioca nel file del bot.
12. **Bot avviato dal rifugio o da un livello** (`01 C-12`, `06 C-03`, `08 C-10`; verificata). Fa le prove lì dentro con la
    mappa della stanza di prova e si blocca.
13. **Bot interrotto con il posto 2 o 3** (`01 C-03`). Alla riparazione la crescita finisce nel file del posto 1.
14. **Nodi usati dopo un'attesa** (`08 C-02`, probabile). Se il bot muore e la stanza riparte, usa oggetti già spariti:
    errore e bot fermo.

Per il computer di lavoro (regola "la memoria non si azzera mai"):

15. **Le prove scrivono memoria e crescita vuote sui file veri** (`01 C-11`, `02 C-01`, `09 C-01`, `09 C-08`, `10 C-01`,
    `10 C-02`, `10 C-04`, `10 C-08`). Quelle vere restano solo in memoria fino alla fine: prova interrotta = memoria dei
    nemici del computer persa. Inoltre cancellano il posto 3 e lasciano nel salvataggio vero il sigillo della Penitenza.
    Lo stesso fanno undici strumenti delle foto, che partono con "Nuovo sogno" sui dati veri (`11 C-19`, `11 C-20`).

## Da correggere: i medi, per tema

**Salvataggi e «Continua»**
- «Continua» taglia la vita a 8 e le munizioni al massimo di base (`01 C-07`, `04 C-03`).
- «Continua» in spedizione riporta nella stanza di prova; con le ondate finite fa partire un sogno nuovo (`01 C-05`, `01 C-06`).
- Riposare all'altare del rifugio fa rinascere nel posto sbagliato (`05 C-03`).
- La memoria non si salva quando l'app va in secondo piano: missione della Velata pagata due volte (`02 C-03`).
- L'orologio del sogno conta la pausa e riparte a ogni stanza (`01 C-09`, `06 C-08`, `06 C-09`).
- Ogni impostazione cambiata riscrive il file e riapplica tutta la grafica; "ripristina" lo fa 75 volte (`06 C-14`): è la
  causa degli scatti all'avvio del bot visti nei rapporti del Pixel.

**Combattimento e nemici**
- Il tasto Arma vale in ogni stato: cambiando arma mentre si tira il personaggio resta bloccato (`04 C-02`; verificata).
- Il Giuramento fa rinascere una volta per stanza invece che per sogno (`04 C-05`).
- Forza, veglia e migliorie danno al massimo +1 a colpo e il resto si accumula senza limite (`04 C-06`).
- Frenesia del ghoul interrotta: riprende senza ululato (`03 C-01`). Giuramento della Penitenza interrotto: non resta
  scoperta (`03 C-02`). Il Boia risulta scoperto ogni volta che si ferma contro un ostacolo (`03 C-03`).
- Colpi senza animazione: Sepolto aggrappato, ghoul che nuota (`03 C-06`, `03 C-07`).
- Nei livelli un nemico che ha inseguito chi gioca in un'altra stanza sparisce e si ferma (`03 C-05`, `05 C-04`).
- La contromisura "lunga portata" dei boss fa andare il colpo a vuoto (`02 C-11`).

**Memoria e nemesi**
- La leggenda non conta mai le nemesi a riposo: chiave sbagliata (`02 C-08`; verificata).
- Un colpo parato o schivato conta come "riuscito" per la tattica (`02 C-04`).
- Col bot invincibile gli esiti sono falsati nella memoria unica (`02 C-05`, `08 C-16`).
- Una nemesi nuova di potere 1 può buttare fuori una nemesi forte (`02 C-06`).
- I veterani dei livelli hanno un id che cambia a ogni sogno: non crescono e riempiono il file (`02 C-07`).

**Mondo**
- Meteo "silenzio": la musica non torna più al suo volume (`05 C-08`, `06 C-11`).
- Il Dormiente si agita anche nel rifugio (`05 C-09`); il nemico "strano" può nascere nella roccia (`05 C-10`).
- Nei livelli le stanze costruite dopo l'ingresso non ricevono il profilo grafico (`05 C-06`).

**Interfaccia**
- La pausa non sa dei dialoghi: chiudendo il menu il gioco riparte col dialogo aperto (`06 C-06`, `07 C-03`).
- Riassegnazione dei tasti: l'ascolto non si annulla e accetta anche Esc e Start (`07 C-04`).
- Testi dei dialoghi ingranditi due volte con la grandezza dei testi (`07 C-07`).
- Una morte durante un'altra transizione viene ignorata (`06 C-07`).

**Telefono e compilazione**
- File-segnale della frequenza: gioco chiuso nei 2,5 secondi = 90/120 Hz mai più chiesti (`06 C-13`).
- Aggiornamento: senza impronta si installa lo stesso (lo fermano comunque firma e Android) (`06 C-17`).
- Compilazione: gli errori di script nella prova non la fanno fallire (`06 C-21`); `--solo-prova=` con un nome che non
  esiste dice "falliti: 0" (`09 C-09`; verificata), quindi il controllo dell'HUD può passare senza controllare niente.
- Da verificare (certezza dubbia, non toccati): `claude.yml` parte per chi scrive "@claude" in un'issue del repository
  pubblico (`06 C-23`); ricevitore del plugin aperto sotto Android 13 (`06 C-19`). Permessi e segreti sono di Vincenzo.

**Prove che non provano**
- Controlli che non possono fallire: una ventina, elencati in `08 C-15`, `08 C-18`, `09 C-02`, `09 C-10`, `09 C-11`,
  `10 C-03`, `10 C-05`, `10 C-06`, `10 C-12`.
- Nove blocchi si saltano in silenzio senza schermo (SSAO, acqua, HDR, FSR, menu, occhio, carboncino) (`10 C-11`).
- Funzioni senza nessuna prova: danno da maestria, gorgo, rete, trazione, sacca d'aria, muro finto, Dormiente (`10 C-17`).

**Aspetto** (foto ingrandite, zona 00)
- Scudi tondi e chiodati piatti e grigi, che sembrano trasparenti; scudi di taglio (il tondo da fermo, il chiodato in
  parata); scudo a torre chiaro da fermo e scuro in parata.
- Bacchetta larga un pixel; pugnale di 4-6 pixel che sparisce nell'ultimo colpo.
- Spadone e bipenne che finiscono sul petto; lama dello spadone "a catena".
- Gigante: testa nascosta per tutto il pugno, chiazze nere sulle gambe.
- "Armi sul cappuccio arrampicando": nel gioco le armi si ripongono, lo mostrava solo lo strumento delle foto (da
  confermare con una foto nel gioco).

**Regole e documenti** (zona 11)
- `CLAUDE.md` ha regole superate ancora scritte accanto a quelle nuove: Odin, "equilibrio" dei nemici, "aspettare via",
  renderer Mobile e OpenGL nelle procedure, foto a 1496x672, strumenti "nello scratchpad".
- `README.md` fermo a fine novembre.

## Scelte che spettano a Vincenzo (risposte del 03/12/2026)

1. **Monete — Sì (Vincenzo).** Monete e pozioni in corso si portano dietro passando di livello e partendo dal portale; le
   fiasche si riempiono solo all'altare.
2. **«Continua» e premi — No (Vincenzo).** Forzieri e altari restano come oggi (si richiudono riprendendo): `01 C-10` è
   accettata come scelta di gioco, non si corregge.
3. **Posti di salvataggio — scelta di Claude, che Vincenzo può cambiare.** Un posto mai giocato mostra l'introduzione; armi
   e armature non trovate in quel posto tornano a quelle di partenza; ogni posto ha il suo numero del sogno. Memoria dei
   nemici e Velata restano comuni (regola di Vincenzo).
4. **Dopo un finale — Sì (Vincenzo).** La soglia si riapre solo dopo aver ribattuto i boss in quel ciclo.
5. **Mimic — scelta di Claude.** Prima del morso si accuccia come il ghoul (`CARICA_BALZO`): "difficile ma giusto".
6. **Ondate nei livelli — scelta di Claude.** Niente ondate nei livelli del percorso; restano nella stanza di prova e nelle
   arene (come Dead Cells e Blasphemous).
7. **Custode — scelta di Claude.** Una volta per sogno: battuto, la porta dei sigilli resta spenta fino al sogno dopo.
8. **"Fatto" e rapporti del Pixel — scelta di Claude.** Si leggono i rapporti che ci sono, non si aspettano.

## Da pulire: piano per la Grande Pulizia

In quest'ordine, un passo alla volta, con prove e partita del bot dopo ogni passo.

1. **Mettere al sicuro prima di toccare**: le prove e gli strumenti devono lavorare su file loro (Memoria, Crescita,
   Partita, posti) e mai su quelli veri (`09 P-06`, `10 P-06`, `11 C-19`). Senza questo la pulizia stessa mette a rischio
   la memoria.
2. **Un elenco solo delle prove**: oggi tre elenchi a mano, e 80 prove partono dal fondo di una prova (`09 P-01`, `10 P-01`).
3. **Transizioni**: dieci cambi di stanza scritti dieci volte e "cosa porta con sé chi gioca" scritto quattro volte, ogni
   volta con campi diversi (`06 P-02`, `06 P-03`, `01 P-10`). È la radice di cinque difetti gravi: va fatta insieme alla
   loro correzione.
4. **File troppo lunghi**, con i tagli già indicati riga per riga: `prova.gd` in 10-11 file (`09 P-09`, `10 P-02`),
   `bot.gd` in 6 (`08 P-07`), `nemico.gd` in due passi (`03 P-01`), `stanza.gd` in 7 (`05 P-11`), `giocatore.gd`
   (`04 P-09`), `menu.gd` e `hud.gd` (`07 P-21`, `07 P-22`), `principale.gd` in 3 (`06 P-04`), `memoria.gd` (`02 P-10`).
5. **Codice morto**: funzioni, costanti e variabili mai usate (`00 P-M1`, `02 P-03`, `03 P-03`, `04 P-01`, `05 P-01`,
   `06 P-01`, `06 P-06`, `07 P-03`, `08 P-01`); 9 composizioni morte del manichino e 5 capacità mai usate degli strumenti
   dei fogli (`11 P-07`, `11 P-08`); circa 30 sorgenti 3D non più letti (`11 P-10`).
6. **Doppioni**: giocatore e nemico (`04 P-08`), dentro bot e fra bot e prove (`08 P-02`, `08 P-03`), aiuti comuni delle
   prove (`09 P-03`, `10 P-03`), colori fuori da `Stile` (`07 P-08`), elenco dei campi della memoria scritto quattro
   volte (`02 P-01`).
7. **Calcoli a ogni fotogramma**: ricerche per ogni nemico (`03 P-02`, `03 P-11`), menu ricaricato da chiuso (`07 P-01`),
   ombre dei corpi fermi (`07 P-12`), sfondo 3D ridisegnato in pausa (`07 P-13`), consigli (`07 P-11`), tasti a schermo
   (`07 P-06`), stanza e giocatore (`05 P-06`, `04 P-04`), rapporto salvato ogni 30 secondi nel fotogramma (`06 P-10`).
8. **Shader doppi** (scatti di compilazione sul telefono): occhio 15 shader per 5 sorgenti (`07 P-09`), uno per ogni
   acqua (`05 P-08`), uno per ogni colore del contorno (`07 P-19`).
9. **Messaggi di prova** accesi nella versione normale (`08 P-05`).
10. **Peso dell'APK** (164 MB): 71 MB di libreria del motore non compressa, 53 MB di fogli, 31 MB di manichino con dentro
    le clip di tutti i nemici (`00 P-M3`). Tre strade, da misurare una per una.
11. **`CLAUDE.md`**: da 2076 righe a circa 300, senza perdere nessuna regola valida: la struttura nuova, le 45 regole fisse
    da tenere e ciò che va in un file di storia sono in `11_regole_strumenti.md`. `NOVITA.md` ha 130 sezioni intitolate
    tutte "0.1" (`11 P-13`).
12. **Macchina di lavoro**: `.claude/worktrees/` (1,3 GB), `prova_m2m/`, `__pycache__` (fuori da git).

## Ordine proposto

1. Le scelte di Vincenzo qui sopra (bastano poche parole per ognuna).
2. Correzione dei difetti: prima il punto 15 (prove e strumenti sui file veri), poi i gravi per chi gioca (1-9), poi il
   bot (10-14), poi i medi per tema. Ogni correzione con la sua prova vera, come sempre.
3. Grande Pulizia (riga 63), nell'ordine del piano.
