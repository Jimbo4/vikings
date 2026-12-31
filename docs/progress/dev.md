# Avanzamento: DEV

**Fatto:** M1 e M2 gruppi A, B, R, S e G, D-045, online. M2 gruppi C e T1 online (c594dcf). T2 online (2093efb).

**Online (4b24fac):** gruppo U (`docs/m2.md`, D-054, D-057).
1. [x] Boss a tacche: `hp_factor` del guardiano, `Enemy.notches`, evento `notch_broken`, barra in alto (`src/ui/boss_bar.gd`, sotto `BattleLayout.safe_top`), reazione di un vichingo (`viking.all.cheer`), testi. `summary()` ha `left` e `bosses` per QA.
2. [x] Medio e difficile secondo `qa/reports/m2-medium-shape.md`: la forma comune in `data/shapes.json`, i duelli nel livello.
3. [x] Mappe 1 e 2 con stretti (`tools/straits.gd`): tre barriere, ognuna con uno stretto da una casella vicino e un'apertura lontana. Da 22 passi in media a 30 con uno stretto chiuso, 33-35 con due.
5. [x] U1, cuori per classe (D-055): dati 1/2/3, cuori nella scheda dell'ondata e nell'Edda (`UiKit.hearts`).
6. [x] U3: `draugr` è `eel` ovunque. Il vecchio nome nei salvataggi si traduce in `Seen.RENAMED`.
4. [x] Valori approvati (D-057), navi boss con nome, annuncio e stendardo (`EnemyPainter.sprite_of`: metà `_back` e `_front` solo per chi porta qualcosa), prova finale.

**In corso, gruppo X** (`docs/m2.md`, D-061), prima dei passi 2 e 3 di W.
1. [x] Ingressi che si aprono: `SimEntries`, `entry_waves`, avviso, `Gate` (cancello, bandierina con l'ondata) e segno degli ingressi in uso. Regole nel README di `game/`.
2. [x] Tre mappe nuove, cercate con un programma partendo dalle bozze di ART: due approdi a riva ai lati, nessun punto da cui una torre di raggio 2,5 copra le strade di due ingressi, uno stretto utile per livello. I percorsi sono più corti di prima (15-18 passi il più breve, erano 18-20): QA misuri se serve compensare.
3. [x] Lupetto e lupo nelle ondate, al posto di barchette e navi scudo uno a uno, così vita e monete totali cambiano poco. Valori di partenza miei: Lupetto 40 di vita, velocità 1,3.
4. [x] D-062: il Lupetto ulula quando viene sconfitto (campo `howl`, `SimState.howls`), torri riaccese al sicuro per 3 s (`Tower.can_go_out`), lupo con `first` e in coda alle barche davanti a lui (campo `follows` dei gruppi: stesso ingresso, attesa contata dall'ultima), morti per terzo di percorso in `stats.kills_by_third` di `play.gd`, galleggianti e volanti separati.
5. [x] Valori di QA approvati, avvio vero sui tre livelli (e64c984, esce come Procione). Il boss finale ha sempre più vita salendo di difficoltà (test). **Numeri letti da file:** prima il limite, poi `int()`; al contrario un numero enorme cambia tra ARM e x86.

**Partita a metà non più giocabile dopo un aggiornamento:** sul menù lo dice Ketil (`TitleScreen.tell`, `story.match_lost`), non ancora online.

**Prima di dire a GM di pubblicare:** serie su x86 con `gh workflow run test.yml --ref main`, poi `gh run watch`; controllare che `headSha` sia il commit candidato.

**Gruppi W e Y accesi insieme** (D-058, D-063, D-065; esce come Scoiattolo). `next.json`, `--next`, `TreeScreen`, `coming` e `raft_extra_cost` non esistono più.
1. [x] Bazar: `SimBazaar`, prezzo delle torri che sale, pozioni (`SimPotions`, `BazaarPlace`). Una pozione inutile è rifiutata senza pagare; i tappi riaccendono la torre e la liberano da un tentacolo.
2. [x] Albero: `YggdrasilScreen`, `TreeBranches`, `TreePanel`; Ragnarok (`nova`) e Piccolo kraken (`slap`, `in_water`).
3. [x] Nodi: Clan solo sull'ultimo potenziamento (`Boons.last_upgrade`), Eredità a fine ondata 5 (`SimRunes.wave_over`, campo `wave`).
4. [x] Salvataggi di Procione: stagione dell'albero 4. Chi aveva due gradi di Mira riceve 1 rubino; chi ne aveva uno non paga la differenza, altrimenti `repair` avrebbe azzerato l'albero a chi non aveva rubini liberi. Provato con salvataggi scritti dal codice e64c984.
5. [x] Serie 41 su 41, anche su x86; avvio vero; online come Scoiattolo (f3ba54b).

**Prima mossa libera** (D-066, online come Lontra, 4f611ae): zattere e lastre senza torri. `undo` toglie solo l'ultima posa; anche spendendo tutto l'ondata parte, e dopo due ondate le monete bastano per una torre.

**Spinte in attesa** (D-066): una spinta che arriva nella pausa di 1 s aspetta in `Enemy.push_next` e parte alla fine. Prima, con più Raidho, si perdeva fino a una spinta su due (Piccolo kraken 73%, Braciere 74% del controllo). Accorciare la pausa spostava solo il difetto. Test: `test_more_raidho_never_pushes_less`, tutte le torri e i gradi. Con Laguz al primo grado il controllo sale: arciere +32%, quercia +38%, lanciatore +28%; le torri lente non cambiano. QA rimisura l'equilibrio. Le partite a metà in cui si era persa una spinta non si riaprono: lo dice Ketil.

**Online (26.12.31 Castoro): gruppo V** (`docs/m2.md`, D-056). L'Edda mostra solo chi è in qualche ondata (`Content.enemies_in_play`).
1. [x] Lupo, balena, fenice: campi `flex`, `dive.spout`, `crosses` e `gift` dei nemici, `visitor` del livello; `SimActs` (ciò che un nemico si ferma a fare: `Enemy.act`), `SimVisitor`, `src/view/returns.gd`. Anche una spinta annulla la posa.
2. [x] Re Castoro: campo `gnaws`, `SimActs.shortest_way` (zattere vuote come acqua, sempre la strada più breve: così si sa dove passa), `TerrainView.show_gnawed`. Guardato nel livello 1.
3. [x] Gran Tricheco: campo `charge` (`aim`, `slide`, `stun` in `SimActs`), `SimIce.strike` (l'urto rompe subito la lastra, salvo runa di gelo). Guardato nel livello 2; stelle `effects/stars_big` quando è stordito.
4. [x] Ondate: Castoro (livello 1) e Tricheco (livello 2) boss finali a ogni difficoltà, lupo dall'ondata 13 nei livelli 2 e 3, balena dall'11 nel livello 3 e una nel finale del 2, Mamma Balena nel duello 17 del livello 3 a medio. Fenice in circa metà delle partite, ondate 8-18, mai con un boss: piuma nell'anteprima, spiegazione al tocco, precedenza di mira. Edda, annunci, `effects/stars` sulle torri spente. Valori misurati da QA e approvati (`qa/reports/m2-group-v.md`): Castoro 15/20/6, Tricheco 11/13/4,5 (facile/medio/difficile), Balena 40, lupo `range` 3 e `duration` 4.
5. [x] Valori di QA approvati da GM, serie completa e avvio vero. Esce come "26.12.31 Castoro".
6. [x] Musica (U-10): `MusicPlayer`, quattro brani, volumi separati nella pausa; il pulsante del menù spegne o riaccende tutto. Provata nel browser registrando l'uscita e confrontandola con i brani: cambi entro 13 ms dalla posizione giusta, giro senza stacco, silenzio con la pagina nascosta e ripresa dallo stesso punto.

**In corso, gruppo AA** (`docs/m2.md`, D-067).
1. [x] Bradipo: ogni boss al 75% della vita che aveva in Procione (e64c984) e 20% più lento. Castoro, Tricheco e Kraken hanno `speed` più bassa in `enemies.json`; i nemici comuni promossi a boss usano `speed_factor` nel guardiano. Invariati: scivolata del Tricheco, tempi di mira e tentacoli, vita degli altri nemici. Aspetta il controllo di QA, esce insieme alle spinte.
2. [x] Battaglia libera (`SimTraffic`, regole nel README di `game/`): non sopra una barca, nessuna barca o ingresso senza strada, chi trova chiuso cambia rotta. Una zattera posata durante l'ondata non si annulla; una torre sì, finché non spara, come prima. Con la Barba di Njord le zattere vuote si tolgono anche durante l'ondata. Trascinare una zattera non calcola più le rotte (`preview_raft` con `wants_routes` falso).
3. [ ] Riepilogo dei rubini. Scene di ART `art/scenes/end_win.toml`, `end_loss.toml` e `_compact`, tavola `art/build/sheet_aa.png`. Misure in px da 270:
   - Fascia `k` a 102 px sotto il bordo alto del campo, alta 56 + 18 per riga. Titolo a +9 (scala 2), fiamme e nome del livello a +33, senza punteggio.
   - Riga i a y = 54 + 18i: icona x 48 (y+3); numero `saga` x 62 ("10/10", "34"); "1 ogni 5" `skald` colore 3, x 118; "+2" `saga` a destra a x 214; `ui/ruby` x 224 (y+4). Icone `viking`, `wave`, `coin`, `won`. "Prima vittoria" solo se c'è, `skald` x 62, senza regola. Voce a zero: riga spenta con "+0".
   - Totale nel pannello al posto dei rubini di oggi: scala 2 colore `j`, a destra a x 139, y 15; `ui/ruby_large` `shine` in 152,22.
   - Prima riga a 0,4 s, poi una ogni 0,4 s; il totale e i rubini in alto salgono a ogni riga. Un tocco fuori dai pulsanti mostra tutto; i pulsanti rispondono da subito.
   - Suoni: a ogni riga `ruby`, intonazione 1,12 elevato al numero della riga, niente per le voci a zero; 0,3 s dopo l'ultima `rubies_total`, se il totale non è zero. Saltando: solo `rubies_total`.
   - Regole dei rubini e prezzi dei nodi in D-067.
4. [ ] Vista dell'albero:
   - Scala da 0,75 a 2: con due dita libera attorno alle dita, poi al multiplo di 0,25 più vicino. Pulsanti 0,75 - 1 - 1,5 - 2 attorno al centro, in 0,2 s. Anche con la rotella (D-067).
   - Vista intera: 1 se la finestra è alta almeno 405 px, se no 0,75, albero al centro; si apre così. Scegliere un nodo sposta l'albero quanto basta, senza cambiare scala.
   - Trascinamento sempre, in ogni direzione: per asse fino a max(0, (albero*scala - finestra)/2) + 48 px di schermo; oltre segue il dito a un terzo e poi torna. Trascinare non compra e non seleziona.
   - Tre pulsanti sopra l'albero, 28x28, x 174, 206, 238, bordo basso 6 px sopra il pannello: `ui/zoom_out`, `zoom_in`, `zoom_whole`. Spenti a 0,75, a 2 e a vista intera centrata. Il tocco non passa ai nodi sotto.
   - Via le due frecce. Area di tocco dei nodi mai sotto 33 px di schermo. Le stelle del fondo restano ferme.
   - Quando si vede, scrivere ad ART.

**Prossimo passo:** passo 3, da `Progress.settle`/`earn` e `EndWindow`.

**Velocità** (`tools/bench.gd`, sul Mac, velocità doppia, circa 265 colpi, torri su ogni casella): 80 nemici 14,8 ms a fotogramma, 80 nemici tutti élite 17,3 ms (oltre i 16,7 dei 60 fps), 30 élite e 100 colpi 6,2 ms. In partita c'è un'élite per ondata, tre con Berkano.

**Velocità di T2:** sul Mac 80 nemici 20,3 ms a fotogramma contro 23,1 della versione precedente, misurate una dopo l'altra con altri processi attivi. Nel browser, campo pieno con il Kraken e processore rallentato 4 volte: 60 fps; rallentato 10 volte: 37, come prima. Con la macchina carica i valori oscillano del doppio: confrontare sempre le due versioni alternate.

**Velocità di U sul web:** campo pieno con Kraken e 45 nemici, uguale alla versione online (2093efb): 60 fps con processore rallentato 10 volte, 30 a 20 volte, 16 a 30. La scena di prova va messa in `PHASE_LAB` con nemici lenti, altrimenti la partita finisce e si misura uno schermo fermo.

**Non provato:** telefono vero, suoni nuovi (nessuno li ha ascoltati), Guardiano girato a sinistra con la torre a bordo.

**Da sapere:**
- Prove audio in Chrome su questo Mac: il servizio audio è bloccato e il contesto resta `suspended`; serve `--disable-audio-output`, che usa un'uscita finta.
- Lastre (D-052): zattere con un conto di ondate (`SimState.slabs`, `SimIce`), regole nel README di `game/`. Scelta mia: Isa ferma il conto solo finché la lastra è intera, altrimenti disegnarla su una torre sott'acqua la terrebbe lì per sempre. Su una lastra sciolta non si costruisce.
- Colore delle rune: `RuneColours` legge `assets/runes.json` (tinta e aura delle élite, luce della runa che cade). Niente shader: `SpriteSheet.find_shape` dà la sagoma bianca e `find_filling` la stessa senza inchiostro per il velo (idea di ART): 14 disegni, solo per le élite (`EnemyPainter._draw_body`). Costo con 80 nemici da misurare nella prova finale.
- Fulmine: `SimLightning`, un salto ogni 2 passi, quindi il danno arriva quando si vede il lampo.
- Tentacoli: `SimTentacles`, campi `limbs` (chi li mette fuori) e `grips` (chi avvolge), `Tower.held_by`. Il Kraken è un Guardiano con `"boss": true`. `wide` nei dati = solo rotte senza strozzature di una casella (`SimGrid.wide_ways`): nella mappa 3 solo la bocca al centro ne ha una, e il Kraken arriva sempre da lì.
- Acque profonde: simbolo `P` della mappa, `SimGrid.is_deep`; regola delle immersioni in `SimDiving`, zattere in `SimCommands.raft_cell_error`.
- Se `godot` con finestra resta fermo prima del primo fotogramma, è il servizio audio del Mac bloccato: aggiungere `--audio-driver Dummy`.
- Una ondata alla volta: `SimWaves.can_start` accetta solo `ready` e `intermission`. Il pulsante aspetta anche l'ultimo nemico ancora visibile a riva (`Battle.can_call_wave`).
- Vista del campo: `ActorsView` (ordine di disegno, torri, zone), `EnemyPainter`, `ShotPainter`, `SignsView`, `AirView` (petali, neve, scintille, fumo), `Motion` (posizioni tra due passi, volanti alzati dall'ombra).
- `Motion.raised` passa per ogni evento: non deve scorrere tutti i nemici (triplicava il tempo di disegno). Dopo una modifica alle viste confrontare `bench.gd` con la versione precedente.
- Mano delle zattere: almeno una non supera `raft_small_cells` quadretti (`rules.json`); l'ultima pescata è piccola se le altre non lo sono.
- Un dito manda due pressioni (mouse simulato e tocco vero): ciò che si chiude con un tocco va chiuso al rilascio, altrimenti la seconda arriva a quello che c'è sotto (era successo con la storia).
- `tests/qa/real_launch.gd` va adeguato da QA a schede dei livelli e storia; provato con una copia adattata fuori dal repository.
- Prove con finestra e tocchi veri: serve `root.mouse_passthrough = true`, altrimenti il mouse vero annulla il tocco simulato (era questo il tocco perso su "Medio", trovato da QA).
- Campo a 3/4: `BattleLayout.for_field()` dà le misure alle viste del campo, disegnate a 32 px per casella e rimpicciolite da `PixelLayer`. Due strati: terra e ghiaccio, ridisegnato solo quando qualcosa lì cambia (il mare 3 volte al secondo), e attori, trasparente, con la riva in mezzo alla scala dell'interfaccia. Lo shader tiene uguali tutti i pixel quando il rapporto con lo schermo non è intero; a 720 e 1080 px di larghezza non cambia nulla. Edda e pezzo in mano non passano da lì.
- Terreni: `TerrainView`, `Mountains`, `CellNoise` seguono `art/pix/world.py`; blocchi, tipi di sponda e detriti confrontati uno a uno nei tre livelli. `world` e `bank_phase` stanno nei dati del livello. Un blocco è `tall` solo con scogliera sopra, quindi non copre mai una casella edificabile: per questo resta nello strato della terra.
- Livelli: `LevelsScreen` (frecce, scorrimento, puntini) e `LevelPage` (illustrazione da `assets/views`, tenute fuori dall'atlante). Un livello di `voyage.json` senza dati mostra "In arrivo".
- Pannello: `BattleLayout` (misure di ART a 480 e 585, in mezzo si interpola), `Hud` prima riga, `HomePanel` le altre due, `PausePanel` in pausa. Un tocco su chi arriva spiega l'ondata; lì sta anche il cambio di runa di Ripensamento. "Ricomincia" chiede conferma al primo tocco.
- Spiegazione al tocco: `Battle.explained` e `src/ui/info_panel.gd`; numeri delle rune in `rune.<id>.numbers`, riempiti dai dati per una e due copie. Il gioco non si ferma.
- Storia: `src/ui/story.gd`, frasi `story.<livello>.<n>`, chi parla in `narrator` del livello. Si racconta entrando dalla scelta dei livelli, non con "Riprova". Nelle prove `ScreenPlayer.hear_story()` la salta.
- Posti e pose della ciurma: `CREW` in `src/view/shore_view.gd`, dalle scene `intro` e `intro_compact` di ART.
- Runa di Eredità: si sceglie nel pannello di Yggdrasil dopo l'acquisto, ogni tocco passa alla successiva.
- Edda perduta: `EddaScreen` (libro, pagina che gira, scorrimento), `EddaIndex`, `EddaPage`, `EddaScene` (una vera partita di laboratorio), `Seen` (voci viste, nel salvataggio). I testi restano in `encyclopedia.csv`: le parti tra graffe si riempiono dai dati con `RealTime.fill`, le righe `.short` sostituiscono la descrizione `.desc`. Una fusione già scoperta non riapre la finestra nelle partite seguenti.
- Élite: `data/elites.json` e `src/sim/sim_elites.gd`. È l'ultimo nemico del primo gruppo che può portarla, o quello indicato da `elite` nell'ondata; mai un serpente. Segni: `effects/elite_<runa>` (grande da 60 px di riquadro in su) e runa sopra la barra della vita.
- Immersione: campo `dive` di nemici ed élite, `src/sim/sim_diving.gd`. Fulmini e schegge delle rune rispettano l'acqua; un colpo già partito arriva comunque; il fuoco addosso continua anche sotto.
- Runa errante: una volta per pausa una runa torna dalla torre alla sacca (tocco sulle rune nel pannello della torre), poi si trascina dove si vuole.
- Yggdrasil: `after` in `yggdrasil.json` dice chi scopre un nodo (`WorldTree.is_known`), i posti sono in `TreeScreen.PLACES` a 585 e si avvicinano sugli schermi bassi.
- `TREE_SEASON` in `src/app/save_game.gd`: si alza quando cambiano prezzi o gradi dei nodi; `WorldTree.renew` converte gli alberi della stagione prima, i più vecchi riavono tutti i rubini.
- Difficoltà e durata: misure in `qa/reports/m2-group-r.md`, valori decisi in D-040.
- Torri di un livello: `towers` (da subito); quelle dei Guardiani le estrae `Loadout.entrust` dal seme, tra tutte le possedute. `guardian.answers` nel livello e `answers` nella torre dicono a quale quota rispondono; `ContentChecks` rifiuta volanti e immersioni prima della risposta (`SimWaves.threat_from`).
- Rotte: `src/sim/sim_routes.gd` trova i modi diversi di passare intorno a ogni isola (zattere e lastre comprese, al massimo 6 isole), `SimGrid.ways` li tiene pronti, `SimWaves._choose_way` li sorteggia. Un nemico tiene la sua rotta (`enemy.way`) fino in fondo. `Simulation.routes()` le dà tutte, la più breve per prima.
- Volanti: linea retta tra due colonne a caso, escluse le due per lato (`FLIGHT_MARGIN`).
- Ritmo: `pace` in `rules.json` (secondi di partita per secondo vero). `summary()["seconds"]` è già tempo vero a velocità normale. Nei dati durate, cadenze e velocità restano in secondi di partita; ogni numero mostrato passa da `RealTime.of` (`src/ui/real_time.gd`), che lo converte a tempo vero.
- Tra due ondate il tempo della partita scorre, ma quando non succede più nulla `Simulation.step(n)` salta in un colpo: riprendere una partita lasciata ferma non costa nulla.
- Le regole delle rune sono in `src/sim/sim_runes.gd`.
- Salvataggio: una partita nuova sostituisce quella in corso alla prima ondata, senza avviso; quella ripresa parte in pausa. Se cambiano i dati del gioco la partita in corso si scarta, progressi e rubini restano. Test e strumenti impostano `SaveGame.file`, per non toccare il file del giocatore.
- A riva la simulazione toglie subito nemico e vichinghi; `src/view/arrivals.gd` li mostra ancora. Notizie che rovinerebbero il salto passano da `VikingVoices.holds_back`.
- I Guardiani si disegnano in tre strati, `enemies/<id>_back`, `carried/<torre>`, `enemies/<id>_front` e la torre estratta in mezzo. `enemies/<id>` con la torre dipinta non serve più.
- La griglia legge le misure dalla mappa (`grid.width`, `grid.height`); in memoria le righe sono lunghe 16.
- Torri di partenza e Guardiani sono dati del livello (`towers`, `guardian`). Si può incidere una runa su una torre ancora bloccata.
- I test usano il livello fisso `TEST_LEVEL`: i valori veri si cambiano liberamente.
- `tests/qa/real_launch.gd` (di QA) va lanciato con `--max-fps 60`; dal gruppo A va adattato: `SaveGame.file` prima di aprire la scena, tocco su `level_easy` nella mappa, `FieldTouches.finger_offset(piece)` per le zattere, `ui.next` o `ui.map` alla fine, `is_visible_in_tree()` in `_open_window`.
- `tools/screen_player.gd` (`ScreenPlayer`) gioca la schermata vera a tocchi, anche con un bot: lo usano i test e `shoot.gd` (passi `bot:` e `window:`).
- La pesca delle zattere ha un generatore casuale proprio: dipende dal seme e dagli acquisti, non dai combattimenti.
- `godot --path game --script res://tools/shoot.gd -- --help`: gioca una sequenza di tocchi e salva schermate. `tests/unit/test_battle_screen.gd` prova la schermata con tocchi simulati, senza finestra.
- Dopo un clone, o dopo aver aggiunto uno script con `class_name`, serve `godot --headless --path game --import`. Al primo import Godot segnala che mancano le traduzioni: è normale, le sta creando.
- Tutti i nemici di M1 occupano una casella; percorsi e zattere funzionano già anche con nemici 2x2.
- Stato `chilled`: esiste sui nemici, non sulle caselle, perché nessuna reazione lo usa a terra.
- Scelte di DEV non scritte in `vision.md`: il ghiaccio appena formato non si frantuma nello stesso istante; con la runa sulla singola torre, vendere la torre restituisce le rune; `hp_factor` nelle ondate aumenta la vita dei nemici.
- La striscia sotto la barra mostra la prossima ondata con gli sprite ritagliati; se esiste `ui/enemy_<id>` (al massimo 26x17 px) usa quello.
- `game/build/web` è la versione condivisa: per le prove usare `game/tools/web.sh build CARTELLA` e `serve CARTELLA`.
- `shoot.gd --title=1` parte dalla schermata iniziale. Il nome in `project.godot` ora è Next Stop Valhalla: `user://` ha cambiato cartella.
- Icona adattiva di Android (M3): chiedere ad ART il primo piano trasparente, `app_1024` verrebbe tagliata.
- Misurare la velocità: `godot --path game --script res://tools/bench.gd`, a macchina scarica. Se si tocca la simulazione solo per velocizzarla, `play.gd --history --out=FILE` deve dare un file identico a prima.
- `play.gd` è andato in crash una volta su centinaia dentro il motore, in un thread di lavoro: causa non trovata, il rapporto non ha simboli.
