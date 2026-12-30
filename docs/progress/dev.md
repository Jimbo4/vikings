# Avanzamento: DEV

**Fatto:** M1 e M2 gruppi A, B e R, online (bf7aeb3).

**In corso:** M2, gruppo S (`docs/m2.md`, regole in `docs/vision.md` e D-042), un commit con push per passo, solo i test della parte toccata:
- [x] 1) solo il Lanciere, 5 monete, torri dei Guardiani estratte dal seme; via la mano
- [x] 2) 20 ondate, volanti dalla 4, immersioni dalla 8, élite a caso con garanzia
- [x] 3) rotte casuali, mappe nuove, zattere dopo la prima torre
- [x] 4) via il conto alla rovescia, ritmo al 75%; QA avvisato
- [x] 5) spiegazione al tocco, nomi, ciurma sparsa, storia, rubini a un numero; GM avvisato
- [x] 6a) pannello unico in basso (`panel`, `panel_pause`, `panel_tower`)
- [x] 6b) livelli a rettangoli (`level_cards*`), via la carta nautica
- [x] 6c) Yggdrasil che si scopre (`tree_1`-`3`), `TREE_SEASON` alzato, via la riassegnazione
- [x] 6d) Edda perduta (`edda_*`), via l'Enciclopedia; poi dire ad ART quali asset non servono più
- [x] 7) prova finale unica: avvio vero e browser

**Prossimo passo:** gruppo S finito, con i valori di D-044 applicati; GM pubblica. Aspettare il gruppo G. ART ha consegnato le nove torri di tre quarti (2095319): quando GM lo chiede, collegarle e svuotare `src/view/stand_ins.gd`.

**Non provato:** telefono vero, suoni nuovi (nessuno li ha ascoltati), Guardiano girato a sinistra con la torre a bordo.

**Da sapere:**
- Mano delle zattere: almeno una non supera `raft_small_cells` quadretti (`rules.json`); l'ultima pescata è piccola se le altre non lo sono.
- Un dito manda due pressioni (mouse simulato e tocco vero): ciò che si chiude con un tocco va chiuso al rilascio, altrimenti la seconda arriva a quello che c'è sotto (era successo con la storia).
- `tests/qa/real_launch.gd` va adeguato da QA a schede dei livelli e storia; provato con una copia adattata fuori dal repository.
- Prove con finestra e tocchi veri: serve `root.mouse_passthrough = true`, altrimenti il mouse vero annulla il tocco simulato (era questo il tocco perso su "Medio", trovato da QA).
- Grafica e suoni mancanti usano quelli di altre torri: `src/view/stand_ins.gd`, da svuotare quando ART consegna torri e nemici (prospettiva ancora da scegliere). Arciere e Totem cambiano un colore, per non sembrare Lanciere e Quercia.
- Livelli: `LevelsScreen` (scorrimento) e `LevelCard` (una scheda, con le viste vere della partita ferme all'inizio). Un livello di `voyage.json` senza dati ha una mappa finta e "In arrivo".
- Pannello: `BattleLayout` (misure di ART a 480 e 585, in mezzo si interpola), `Hud` prima riga, `HomePanel` le altre due, `PausePanel` in pausa. Un tocco su chi arriva spiega l'ondata; lì sta anche il cambio di runa di Ripensamento. "Ricomincia" chiede conferma al primo tocco.
- Spiegazione al tocco: `Battle.explained` e `src/ui/info_panel.gd`; numeri delle rune in `rune.<id>.numbers`, riempiti dai dati per una e due copie. Il gioco non si ferma.
- Storia: `src/ui/story.gd`, frasi `story.<livello>.<n>`, chi parla in `narrator` del livello. Si racconta entrando dalla scelta dei livelli, non con "Riprova". Nelle prove `ScreenPlayer.hear_story()` la salta.
- Posti e pose della ciurma: `CREW` in `src/view/shore_view.gd`, dalle scene `intro` e `intro_compact` di ART.
- Runa di Eredità: si sceglie nel pannello di Yggdrasil dopo l'acquisto, ogni tocco passa alla successiva.
- Edda perduta: `EddaScreen` (libro, pagina che gira, scorrimento), `EddaIndex`, `EddaPage`, `EddaScene` (una vera partita di laboratorio), `Seen` (voci viste, nel salvataggio). I testi restano in `encyclopedia.csv`: le parti tra graffe si riempiono dai dati con `RealTime.fill`, le righe `.short` sostituiscono la descrizione `.desc`. Una fusione già scoperta non riapre la finestra nelle partite seguenti.
- Élite: `data/elites.json` e `src/sim/sim_elites.gd`. È l'ultimo nemico del primo gruppo che può portarla, o quello indicato da `elite` nell'ondata; mai un serpente. Segni provvisori: anello d'oro e runa sopra la testa.
- Immersione: campo `dive` di nemici ed élite, `src/sim/sim_diving.gd`. Fulmini e schegge delle rune rispettano l'acqua; un colpo già partito arriva comunque; il fuoco addosso continua anche sotto.
- Runa errante: una volta per pausa una runa torna dalla torre alla sacca (tocco sulle rune nel pannello della torre), poi si trascina dove si vuole.
- Yggdrasil: `after` in `yggdrasil.json` dice chi scopre un nodo (`WorldTree.is_known`), i posti sono in `TreeScreen.PLACES` a 585 e si avvicinano sugli schermi bassi. Un nodo con effetto `coming` (Arpione) resta nascosto.
- `TREE_SEASON` in `src/app/save_game.gd`: alzarlo restituisce una volta tutti i rubini spesi.
- Difficoltà e durata: misure in `qa/reports/m2-group-r.md`, valori decisi in D-040. Portata sulle zattere: `raft_reach` in `data/rules.json` (quota in più, 0.25), `ShotProfile.reach`.
- Torri di un livello: `towers` (da subito); quelle dei Guardiani le estrae `Loadout.entrust` dal seme, tra tutte le possedute. `guardian.answers` nel livello e `answers` nella torre dicono a quale quota rispondono; `ContentChecks` rifiuta volanti e immersioni prima della risposta (`SimWaves.threat_from`).
- Rotte: `src/sim/sim_routes.gd` trova i modi diversi di passare intorno a ogni isola (zattere e ghiaccio compresi, al massimo 6 isole), `SimGrid.ways` li tiene pronti, `SimWaves._choose_way` li sorteggia. Un nemico tiene la sua rotta (`enemy.way`) fino in fondo. `Simulation.routes()` le dà tutte, la più breve per prima.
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
- Scelte di DEV non scritte in `vision.md`: i tre colpi di Berkano si dividono l'armatura, altrimenti contro la Nave scudata varrebbero meno di uno; il ghiaccio appena formato non si frantuma nello stesso istante; con la runa sulla singola torre, vendere la torre restituisce le rune; `hp_factor` nelle ondate aumenta la vita dei nemici.
- La striscia sotto la barra mostra la prossima ondata con gli sprite ritagliati; se esiste `ui/enemy_<id>` (al massimo 26x17 px) usa quello.
- `game/build/web` è la versione condivisa: per le prove usare `game/tools/web.sh build CARTELLA` e `serve CARTELLA`.
- `shoot.gd --title=1` parte dalla schermata iniziale. Il nome in `project.godot` ora è Next Stop Valhalla: `user://` ha cambiato cartella.
- Icona adattiva di Android (M3): chiedere ad ART il primo piano trasparente, `app_1024` verrebbe tagliata.
- Misurare la velocità: `godot --path game --script res://tools/bench.gd`, a macchina scarica. Se si tocca la simulazione solo per velocizzarla, `play.gd --history --out=FILE` deve dare un file identico a prima.
- `play.gd` è andato in crash una volta su centinaia dentro il motore, in un thread di lavoro: causa non trovata, il rapporto non ha simboli.
