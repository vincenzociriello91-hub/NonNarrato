# Revisione Fable: aspetto delle armi e controlli meccanici (fatti dalla sessione principale)

Foto: `strumenti/foglio_armi.gd` con Forward+ (lavapipe), ingrandite ×3; fogli `_x2` dei nemici ingranditi.

## Da correggere (aspetto, le cose "da guardare per prime" della riga 62)

### C-A1  Scudo tondo e scudo chiodato: dischi grigi piatti che sembrano trasparenti
- Dove: `strumenti/crea_manichino.gd` (`SOSTITUZIONI` di `Cavaliere__Round_Shield`, `Cavaliere__Spike_Shield`), shader in `script/figura_viva.gd:24`
- Cosa: lo scudo è un disco grigio uniforme, senza bordo, borchia né ombra: si legge come un velo trasparente. Lo shader non mescola (scarta solo sotto alfa 0,5): non è trasparenza vera, è mancanza di disegno (texture di un colore, luce piatta).
- Gravità: media. Certezza: certa (foto).
- Proposta: dare allo scudo bordo e umbone (texture o colore per materiale), e un po' di forma (`forma` più alta) come le altre armi.

### C-A2  Scudi di taglio: il tondo a riposo, il chiodato in parata
- Dove: `crea_manichino.gd`, `faccia` nelle `SOSTITUZIONI` degli scudi e pose di parata
- Cosa: lo scudo tondo da fermo è una striscia sottile accanto al corpo e in parata si vede di faccia; il chiodato fa il contrario: da fermo di faccia, in parata è una riga con le punte. Parare con uno scudo che è una riga non si legge.
- Gravità: media. Certezza: certa (foto).
- Proposta: una sola regola per tutti gli scudi (stessa `faccia`): di tre quarti da fermo, di faccia in parata. Controllo automatico: larghezza visibile dello scudo in parata sopra una soglia.

### C-A3  Scudo a torre: chiaro da fermo, scuro in parata
- Dove: `Cavaliere__Rectangle_Shield` in `crea_manichino.gd`; shader `cull_disabled` in `figura_viva.gd:26`
- Cosa: da fermo si vede il lato quasi bianco, in parata il lato marrone scuro. Sono le due facce (o la luce calcolata sulla normale girata della faccia posteriore).
- Gravità: minore. Certezza: certa (foto); causa probabile.
- Proposta: stessa tinta sulle due facce (normale rivolta a chi guarda quando la faccia è quella dietro).

### C-A4  Bacchetta: una riga tratteggiata di un pixel
- Dove: `Mago__1H_Wand` in `crea_manichino.gd` (`lungo`, spessore del modello)
- Cosa: in mano è una linea di puntini larga un pixel; da fermo attraversa la cinta e non si vede. Non è solo corta: è troppo sottile per la griglia.
- Gravità: media (è un'arma che chi gioca sceglie). Certezza: certa (foto).
- Proposta: ingrossarla (scala sui due assi corti) e darle una punta chiara; prova: almeno 2 px di spessore pieni a densità 2.

### C-A5  Pugnale: 4-6 pixel, sparisce nell'ultimo colpo
- Dove: `Viandante__Knife` in `crea_manichino.gd`; clip di "attacco2" del gruppo di mosse del pugnale in `arte/figure/protagonista.json`
- Cosa: lama minuscola; nell'ultimo fotogramma dell'attacco non si vede affatto (coperta dal corpo o di punta verso chi guarda).
- Gravità: media. Certezza: certa (foto).
- Proposta: lama più lunga e larga (resta un pugnale: `LUNGHEZZE_ARMI` in prova), e posa finale con la lama di profilo.

### C-A6  Spadone e bipenne sul petto nell'ultimo fotogramma di attacco2
- Dove: clip di attacco2 a due mani in `arte/figure/protagonista.json`
- Cosa: l'ultimo fotogramma riporta l'arma di traverso sul petto, sopra il busto: il colpo finisce "abbracciando" l'arma.
- Gravità: minore. Certezza: certa (foto).
- Proposta: tagliare la clip prima (`a` più basso, stessi `frame` e `fps`) o posa finale con l'arma bassa davanti.

### C-A7  Spadone: lama a "catena"
- Dove: texture o normali dello spadone (`Cavaliere__2H_Sword`)
- Cosa: la lama ha un disegno a maglie chiare e scure, sembra una catena più che una lama.
- Gravità: minore. Certezza: probabile (foto ingrandita; va guardata nel gioco).
- Proposta: texture più uniforme sulla lama (o `"colore"` per il materiale della lama).

### C-A8  Gigante: la testa sparisce dietro il braccio per tutto il pugno; chiazze nere sulle gambe
- Dove: voce `gigante` in `strumenti/render_sprite.json` (clip `KK_Unarmed_Melee_Attack_Punch_A`, `ossa`, colori)
- Cosa: dal secondo fotogramma del pugno la testa non si vede più (spalla e braccio davanti al viso); sulle cosce e sulle ginocchia ci sono chiazze nere piene, come un buco nella texture.
- Gravità: media. Certezza: certa (foto del foglio `gigante_x2`).
- Proposta: pugno che parte più basso (o testa girata verso chi guarda); trovare da dove vengono le chiazze nere (regola `colori` o occlusione sulla texture scalata).

### C-A9  Lo strumento delle foto delle armi non ripone le armi come fa il gioco
- Dove: `strumenti/foglio_armi.gd` contro `FiguraViva.riponi_armi` (`script/figura_viva.gd`)
- Cosa: arrampicando e nuotando il gioco nasconde armi e scudi (`armi_riposte`); lo strumento no, e mostra lo scudo sul cappuccio. Il difetto "armi sul cappuccio arrampicando" della riga 49 nel gioco quindi non c'è, ma lo strumento lo fa sembrare vero (e non mostra ciò che il gioco mostra davvero).
- Gravità: minore. Certezza: probabile (da confermare con una foto nel gioco durante l'arrampicata).
- Proposta: lo strumento chiama `riponi_armi(true)` per arrampica, nuota, issata.

### C-A10  Volti di Sepolto ed Eremita quasi uguali
- Dove: voci `scheletro` e `mago` in `render_sprite.json` (stessa testa, stessa pelle chiara)
- Cosa: stesso volto grigio; si distinguono solo da postura e vesti. Minore, già nota (riga 13).
- Gravità: minore. Certezza: certa.
- Proposta: una differenza forte di sagoma della testa (cappuccio del Sepolto più chiuso, barba o copricapo all'Eremita).

## Da pulire (controlli meccanici)

### P-M1  Funzioni mai chiamate da nessuna parte
- `script/lingua.gd` `traduci`, `script/principale.gd` `_scordati_il_riposo`, `script/figura_viva.gd` `immagine_normali`, `script/rapporto.gd` `testo_completo`, `script/bot.gd` `_nemici_cripta`, `script/arena.gd` `tempo_restante`.
- Prova: il nome compare una volta sola (la definizione) in `script/`, `test/`, `strumenti/`, `dati/`, `livelli/`. Le fasi del bot (`_rifugio`, `_livello`, `_colpi`...) NON sono morte: si chiamano con `Callable(self, "_" + nome)`.
- Nota: `tempo_restante` è citata in `CLAUDE.md` come parte delle sfide a tempo: prima di toglierla capire se l'HUD doveva mostrarla (allora è un pezzo mancante, non codice morto).

### P-M2  32 funzioni del gioco usate solo dalle prove
- Per esempio `Hud.sovrapposizioni`, `fuori_schermo`, `scritte_tagliate`, `barre_scia`, `Evento.scuoti_ora`, `Nemico.issata_in_corso`, `Suoni.guadagni_musica`, `Salvataggio.da_pacchetto`.
- Restano (servono alle prove), ma nella pulizia vanno raggruppate e segnate "per le prove". `Salvataggio.da_pacchetto` è l'unica metà del formato per il cloud mai usata dal gioco.

### P-M3  APK di 164 MB: dove sta il peso
- `lib/arm64-v8a/libgodot_android.so` 71 MB non compressa (`gradle_build/compress_native_libraries=false`), `.godot/imported` 53 MB (quasi tutto fogli `_x2` e le loro normali), `modelli/manichino.scn` 31 MB, `classes.dex` 5 MB.
- Proposte da valutare (a comportamento invariato): (1) comprimere la libreria nativa: circa 40 MB in meno da scaricare, in cambio di più spazio dopo l'installazione; (2) `manichino.scn`: texture già a 512, ma dentro ci sono tutte le clip di tutti i nemici, che al gioco non servono (i nemici usano i fogli): un manichino "da gioco" con le sole clip del protagonista; (3) fogli: le normali `_n` pesano più dei colori (compressione senza perdita): provare un formato più stretto.
- `sorgenti3d/` NON entra nell'APK (ha `.gdignore`): le voci `sorgenti3d/...` in `exclude_filter` di `export_presets.cfg` sono inutili, e `CLAUDE.md` le descrive come necessarie.

### P-M4  File rimasti in giro
- `strumenti/controllo/__pycache__/` esiste in locale (ignorata da git: niente da togliere dal repository).
- `.claude/worktrees/` (1,3 GB, cinque copie del progetto di vecchi aiutanti) e `prova_m2m/`, `sorgenti3d/prova_m2m/` in locale: fuori da git, da cancellare dalla macchina di lavoro.
- Nessun `.uid` orfano; nessun suono `<nome>.wav` doppiato da `<nome>_1.wav`; ogni foglio e ogni suono è nominato dal gioco.
