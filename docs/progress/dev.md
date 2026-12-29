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

**In corso:** M2, gruppo A (`docs/m2.md`), un commit per passo:
- [x] 1) limite di torri per tipo (`rules.json`: `tower_type_max`) e 5 rocce; avvisare QA (t7)
- [x] 2) difficoltà nei dati del livello e nella simulazione; `play.gd --difficulty`
- [x] 3) salvataggio (T-05) e rubini, con i test su file rovinati e premi dati una volta sola
- [x] 4) scelta del livello, fine livello, pulsanti da 33 px; segnaposto senza la grafica di ART
- [x] 4b) D-032: il pezzo trascinato segue sempre il dito (`src/app/dragged_piece.gd`)
- [x] 4c) D-034: nemico visibile finché l'ultimo vichingo atterra, poi impatto, poi raggio; nemici grandi a 2 vichinghi
- [x] 4d) D-035: `tower_type_max` 3, `shield_ship.armor` 12, scintilla e suono per i colpi fermati dall'armatura
- [x] 5) serie completa, un avvio vero, una prova nel browser; avvisati GM (t6) e QA (t7)

**Prossimo passo:** gruppo A approvato da GM, corretti i due difetti lievi di QA; aspettare il prossimo compito. La pubblicazione la lancia GM.

**Da sapere:**
- Salvataggio: una partita nuova sostituisce quella in corso alla prima ondata, senza avviso; quella ripresa parte in pausa. Se cambiano i dati del gioco la partita in corso si scarta, progressi e rubini restano. Test e strumenti impostano `SaveGame.file`, per non toccare il file del giocatore.
- A riva la simulazione toglie subito nemico e vichinghi; `src/view/arrivals.gd` li mostra ancora. Notizie che rovinerebbero il salto passano da `VikingVoices.holds_back`.
- Da riordinare a fine M2: `src/app/battle.gd` supera le 400 righe.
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
