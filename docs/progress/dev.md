# Avanzamento: DEV

**Fatto:** M1-D1 (simulazione, dati, test, interfaccia per il bot), approvata da GM.

**Fatto anche:** M1-D2 da a) a e): una partita si gioca dall'inizio alla fine.

**In corso:** secondo giro (D-019, D-020), un commit per passo:
- [x] 1) percorso nascosto, zattere a pagamento con pesca; un colpo per generazione e per tipo di effetto
- [x] 2) torre `eagle_peak` e stato `bleeding`
- [x] 3) `hel_drake` e `sea_serpent` a pezzi; livello 1 con le cinque classi; `game/README.md`; avvisare QA (t7) e GM (t6)
- [x] 4) nuova interfaccia (D-021), una partita intera giocata a tocchi simulati e prova dall'avvio normale nel browser

**Fatto anche:** f) versione web. `game/tools/web.sh build` e poi `serve`: basta http, il motore senza thread non chiede https. Provata in Chrome emulando un telefono (tocchi, 60 fps); manca la prova su un telefono vero. I template sono già in `game/build/templates` (fuori da git).

**Terzo giro finito** (D-026, D-027, D-028): oro intero e 10 ondate, mappa 11x15 su base 270x480, trascinamento e annullamento, Guardiani e torri da conquistare, battute dei vichinghi. Il passo 5 (GitHub Pages) l'ha scritto GM: provata la build con numero di versione e `noindex`.

**Fatto anche:** M2, gruppo A, online (e65d6c1).

**Fatto anche:** M2, gruppo B, passi 1-5 (c2357ce). Non esce da solo: esce con il gruppo R (D-038).

**In corso:** M2, gruppo R (`docs/m2.md`, regole in `docs/vision.md`), un commit con push per passo, solo i test della parte toccata:
- [x] 1) rune sulla singola torre, sacca nel pannello, incisione trascinando; via le offerte
- [x] 2) Lanciere, Arciere, Idolo, Totem; via Vedetta, Menhir e limite per tipo; simboli delle quote
- [x] 3) élite e rune che cadono; Raidho, Uruz e le nuove bindrune
- [x] 4) immersione: Draugr, Serpente, élite di Laguz
- [ ] 5) mappe e ondate dei due livelli, menù, Enciclopedia, nodi cambiati; poi avvisare QA (t7)
- [ ] 6) grafica di ART, una sola prova finale: avvio vero e browser, con la lista qui sotto

**Prossimo passo:** resta del passo 5: menù (`src/ui/title_screen.gd`) ed Enciclopedia (`src/ui/encyclopedia_screen.gd`, voci viste in `src/app/seen.gd`), sulle schermate `menu`, `encyclopedia_*`, `entry_*` di `art/scenes`; testi in `locale/encyclopedia.csv`. Poi avvisare QA e GM.

**Da provare nel passo 6:**
- Avvio vero (`tests/qa/real_launch.gd`, da solo, `--max-fps 60`) con le regole nuove.
- Browser a 390x844: mai provato con il gruppo B.
- Mai visti a schermo: lastre incrinate e cambio del ghiaccio, Braciere che scioglie, cura dello sciamano, esplosione della nave incendiaria, runa cambiata con Ripensamento, zattera tolta, schermi larghi (tablet) per albero e mano, Guardiani con la torre scelta a bordo (anche girati a sinistra). Suoni nuovi mai ascoltati.
- Bilanciamento di nodi, Quercia, Corno, Laguz e livello 2: valori miei, da misurare da QA. Durata delle partite vinte con il bot di esempio a medio (40 semi, velocità normale): 8,8 minuti il livello 1, 9,5 il livello 2; G-27 ne chiede 4-6.

**Da sapere:**
- Prove con finestra e tocchi veri: serve `root.mouse_passthrough = true`, altrimenti il mouse vero annulla il tocco simulato (era questo il tocco perso su "Medio", trovato da QA).
- Grafica e suoni mancanti usano quelli di altre torri: `src/view/stand_ins.gd`, da svuotare quando ART consegna. Le quote sono disegnate da `src/ui/layer_marks.gd` finché mancano `ui/layer_air`, `ui/layer_water`, `ui/layer_deep`.
- Élite: `data/elites.json` e `src/sim/sim_elites.gd`. È l'ultimo nemico del primo gruppo che può portarla, o quello indicato da `elite` nell'ondata; mai un serpente. Segni provvisori: anello d'oro e runa sopra la testa.
- Immersione: campo `dive` di nemici ed élite, `src/sim/sim_diving.gd`. Fulmini e schegge delle rune rispettano l'acqua; un colpo già partito arriva comunque; il fuoco addosso continua anche sotto.
- Runa errante: una volta per pausa una runa torna dalla torre alla sacca (tocco sulle rune nel pannello della torre), poi si trascina dove si vuole.
- `TREE_SEASON` in `src/app/save_game.gd`: alzarlo restituisce una volta tutti i rubini spesi.
- Ondate nuove, misura con il bot di esempio (16 partite, senza nodi): facile sempre vinto; medio 5/16 nel livello 1 e 12/16 nel 2; difficile mai, con l'albero intero 2-3/16. Le partite durano 6-8 minuti contro i 4-6 di G-27 (il bot non anticipa le ondate). Un élite affondato dà 2 monete (`elite_gold`), si parte con 20.
- Torri di un livello: `towers` (da subito), Guardiani, `more_towers` (affidabili in più: l'Idolo nel livello 2, dove il Braciere viene dal Guardiano).
- Fino all'avviso dopo il passo 5 i test in `tests/qa` possono fallire: QA adegua il suo bot allora.
- Le regole delle rune sono in `src/sim/sim_runes.gd`. Con una runa per torre il bot di esempio perde verso l'ondata 5: si riequilibra al passo 5.
- Salvataggio: una partita nuova sostituisce quella in corso alla prima ondata, senza avviso; quella ripresa parte in pausa. Se cambiano i dati del gioco la partita in corso si scarta, progressi e rubini restano. Test e strumenti impostano `SaveGame.file`, per non toccare il file del giocatore.
- A riva la simulazione toglie subito nemico e vichinghi; `src/view/arrivals.gd` li mostra ancora. Notizie che rovinerebbero il salto passano da `VikingVoices.holds_back`.
- I Guardiani si disegnano in tre strati, `enemies/<id>_back`, `carried/<torre>`, `enemies/<id>_front`, con la torre scelta nella mano. `enemies/<id>` con la torre dipinta non serve più.
- Il clan (`big_clan`) e la runa di Eredità si scelgono nel pannello di Yggdrasil, dopo l'acquisto: ogni tocco passa al successivo.
- La griglia legge le misure dalla mappa (`grid.width`, `grid.height`); in memoria le righe sono lunghe 16.
- Torri di partenza e Guardiani sono dati del livello (`towers`, `guardian`). Si può incidere una runa su una torre ancora bloccata.
- I test usano il livello fisso `TEST_LEVEL`: i valori veri si cambiano liberamente.
- `tests/qa/real_launch.gd` (di QA) va lanciato con `--max-fps 60`; dal gruppo A va adattato: `SaveGame.file` prima di aprire la scena, tocco su `level_easy` nella mappa, `FieldTouches.finger_offset(piece)` per le zattere, `ui.next` o `ui.map` alla fine, `is_visible_in_tree()` in `_open_window`.
- `tools/screen_player.gd` (`ScreenPlayer`) gioca la schermata vera a tocchi, anche con un bot: lo usano i test e `shoot.gd` (passi `bot:` e `window:`).
- Il conto alla rovescia tra le ondate si ferma mentre si posa una zattera, come durante la scelta delle rune.
- La pesca delle zattere ha un generatore casuale proprio: dipende dal seme e dagli acquisti, non dai combattimenti.
- La finestra di incisione supporta solo `rune_target = "type"`; con `"tower"` la simulazione funziona ma manca l'interfaccia.
- `godot --path game --script res://tools/shoot.gd -- --help`: gioca una sequenza di tocchi e salva schermate. `tests/unit/test_battle_screen.gd` prova la schermata con tocchi simulati, senza finestra.
- Gli elementi dell'interfaccia sono segnaposto disegnati in `src/ui/icon.gd`: un file `game/assets/ui/<nome>` con lo stesso nome li sostituisce da solo.
- Dopo un clone, o dopo aver aggiunto uno script con `class_name`, serve `godot --headless --path game --import`. Al primo import Godot segnala che mancano le traduzioni: è normale, le sta creando.
- Per D2, da ART: terreno a griglia doppia sfalsata di 12 px, vichinghi su una striscia sotto la riga 11 (`art/STYLE.md`, `art/pix/scene.py`). Le animazioni delle torri finiscono col grado: `idle_1`, `attack_1`. Il Menhir ha solo `idle_*`.
- Per D3, da ART: ogni colpo sceglie il fotogramma iniziale degli strati dal proprio id, non dal tempo (D-006).
- Tutti i nemici di M1 occupano una casella; percorsi e zattere funzionano già anche con nemici 2x2.
- Stato `chilled`: esiste sui nemici, non sulle caselle, perché nessuna reazione lo usa a terra.
- Prima taratura con il bot di esempio, 40 semi: difese miste con rune sulla Vedetta 100%, sola Vedetta 75%, solo Braciere 0%, sola Catapulta 12%, rune incise sul Menhir isolato (cioè senza effetto) 0%. Da correggere con i dati di QA (M1-Q2): la Vedetta resta la torre migliore su cui concentrare le rune.
- Scelte di DEV non scritte in `vision.md`: i tre colpi di Berkano si dividono l'armatura, altrimenti contro la Nave scudata varrebbero meno di uno; il ghiaccio appena formato non si frantuma nello stesso istante; con la runa sulla singola torre, vendere la torre restituisce le rune; `hp_factor` nelle ondate aumenta la vita dei nemici.
- La striscia sotto la barra mostra la prossima ondata con gli sprite ritagliati; se esiste `ui/enemy_<id>` (al massimo 26x17 px) usa quello.
- Le rune si scelgono e si incidono nello stesso foglio: la runa offerta è presa solo quando si tocca una torre. Chiudendo il foglio resta in attesa nel pannello.
- `game/build/web` è la versione condivisa: per le prove usare `game/tools/web.sh build CARTELLA` e `serve CARTELLA`.
- `shoot.gd --title=1` parte dalla schermata iniziale. Il nome in `project.godot` ora è Next Stop Valhalla: `user://` ha cambiato cartella.
- Icona adattiva di Android (M3): chiedere ad ART il primo piano trasparente, `app_1024` verrebbe tagliata.
- Misurare la velocità: `godot --path game --script res://tools/bench.gd`, a macchina scarica. Se si tocca la simulazione solo per velocizzarla, `play.gd --history --out=FILE` deve dare un file identico a prima.
- `play.gd` è andato in crash una volta su centinaia dentro il motore, in un thread di lavoro: causa non trovata, il rapporto non ha simboli.
