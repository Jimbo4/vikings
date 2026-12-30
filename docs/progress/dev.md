# Avanzamento: DEV

**Fatto:** M1 e M2 gruppi A, B, R, S e G, D-045, online.

**In corso:** M2, gruppo T, uscita T1 (`docs/m2.md`, D-048), un commit con push per passo. Il gruppo C (Kraken) esce insieme. Tutto fatto, da pubblicare.
- [x] 1) prezzo fisso, tre potenziamenti, via `raft_reach`, Clan numeroso, portata +10% da 7 monete; già qui tre incavi (`rune_slots`) e cadenza di Raidho
- [x] 2) Ansuz con élite (`veil`) e fusioni (`odin_spear`, `open_sky`: id concordati con ART)
- [x] 3) fulmine a catena, via `conduct`
- [x] 5) via l'armatura (D-049), testi pronti in `docs/m2.md`
- [x] 8) mappa del livello 3: rotta media 24,3 passi, 51 caselle di terra, 8 affacciate sul bacino
- [x] 11) lastre di ghiaccio del giocatore nel livello 2 (D-051 e D-052, passo 10 di `m2.md`)
- [x] 9) élite tinte del colore della runa al posto degli archi (D-050), attenti al costo sul web con 80 nemici
- [x] 4) scheda della torre posata e freccia (`ui/upgrade`, `ui/slot_empty` di ART)
- [x] 6) scelta del livello
- [x] 7) Yggdrasil: prima si guarda, poi si compra; poi scrivere a GM (t6)
- [x] 10) valori di D-053 e prova finale unica: serie 30 su 30, livelli 1, 2 e 3 vinti a facile dall'avvio vero, torre che affonda e riemerge con le rune, annuncio del Kraken intero a 270x480, browser a 60-61 fps con il Kraken

**Prossimo passo:** la pubblicazione di T1 la lancia GM. Dopo, con il suo via: T2 (sotto).

**Velocità** (`tools/bench.gd`, sul Mac, velocità doppia, circa 265 colpi, torri su ogni casella): 80 nemici 14,8 ms a fotogramma, 80 nemici tutti élite 17,3 ms (oltre i 16,7 dei 60 fps), 30 élite e 100 colpi 6,2 ms. In partita c'è un'élite per ondata, tre con Berkano.

**Non provato:** telefono vero, suoni nuovi (nessuno li ha ascoltati), Guardiano girato a sinistra con la torre a bordo.

**T2, preparato senza cambiare il gioco:** `BattleLayout.FIELD_CELL` (pixel di una casella nei disegni, oggi 24) e `FIELD_SCALE` (quanto si rimpicciolisce il campo, oggi 1); `for_field()` dà le misure alle viste del campo; `world` nei dati del livello è la cartella dei terreni (oggi `tiles`). Provato in una copia con 32 px: caselle, tocchi, mano, riva ed Edda sono al posto giusto. Quando T1 è pubblicata: portare `FIELD_CELL` a 32 insieme ai terreni di ART, riscrivere `TerrainView` con le sue regole (`docs/progress/art.md`, "Per DEV, da T2"). Vita, danno, rune delle élite e frecce sono già alla scala dell'interfaccia, sopra il campo (`SignsView`, deciso con ART). Da fare allora: portare lì anche le rune ai piedi delle torri (`ActorsView._draw_runes`), che oggi passano dietro a chi sta davanti; `effects/zone_*` e `horn_wave` arrivano da ART a 32 px insieme ai terreni, con gli stessi nomi (rivedere `EffectQueue.WAVE_START` e `WAVE_GROWTH`).

**Da sapere:**
- Lastre (D-052): zattere con un conto di ondate (`SimState.slabs`, `SimIce`), regole nel README di `game/`. Scelta mia: Isa ferma il conto solo finché la lastra è intera, altrimenti disegnarla su una torre sott'acqua la terrebbe lì per sempre. Su una lastra sciolta non si costruisce.
- Colore delle rune: `RuneColours` legge `assets/runes.json` (tinta e aura delle élite, luce della runa che cade). Niente shader: `SpriteSheet.find_shape` dà la sagoma bianca e `find_filling` la stessa senza inchiostro per il velo (idea di ART): 14 disegni, solo per le élite (`EnemyPainter._draw_body`). Costo con 80 nemici da misurare nella prova finale.
- Fulmine: `SimLightning`, un salto ogni 2 passi, quindi il danno arriva quando si vede il lampo.
- Tentacoli: `SimTentacles`, campi `limbs` (chi li mette fuori) e `grips` (chi avvolge), `Tower.held_by`. Il Kraken è un Guardiano con `"boss": true`. `wide` nei dati = solo rotte senza strozzature di una casella (`SimGrid.wide_ways`): nella mappa 3 nessuna rotta ammette un corpo 2x2, agli angoli si stringono.
- Acque profonde: simbolo `P` della mappa, `SimGrid.is_deep`; regola delle immersioni in `SimDiving`, zattere in `SimCommands.raft_cell_error`.
- Se `godot` con finestra resta fermo prima del primo fotogramma, è il servizio audio del Mac bloccato: aggiungere `--audio-driver Dummy`.
- Una ondata alla volta: `SimWaves.can_start` accetta solo `ready` e `intermission`. Il pulsante aspetta anche l'ultimo nemico ancora visibile a riva (`Battle.can_call_wave`).
- Vista del campo: `ActorsView` (ordine di disegno, torri, zone), `EnemyPainter`, `ShotPainter`, `SignsView`, `Motion` (posizioni tra due passi, volanti alzati dall'ombra).
- `Motion.raised` passa per ogni evento: non deve scorrere tutti i nemici (triplicava il tempo di disegno). Dopo una modifica alle viste confrontare `bench.gd` con la versione precedente.
- Mano delle zattere: almeno una non supera `raft_small_cells` quadretti (`rules.json`); l'ultima pescata è piccola se le altre non lo sono.
- Un dito manda due pressioni (mouse simulato e tocco vero): ciò che si chiude con un tocco va chiuso al rilascio, altrimenti la seconda arriva a quello che c'è sotto (era successo con la storia).
- `tests/qa/real_launch.gd` va adeguato da QA a schede dei livelli e storia; provato con una copia adattata fuori dal repository.
- Prove con finestra e tocchi veri: serve `root.mouse_passthrough = true`, altrimenti il mouse vero annulla il tocco simulato (era questo il tocco perso su "Medio", trovato da QA).
- Montagne: sporgono di 14 px sulla casella dietro, quindi prati e zattere si disegnano dopo (`TerrainView._draw_land`): una casella libera non è mai coperta.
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
- `TREE_SEASON` in `src/app/save_game.gd`: alzarlo restituisce una volta tutti i rubini spesi.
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
