# Avanzamento: DEV

**Fatto:** M1-D1 (simulazione, dati, test, interfaccia per il bot), approvata da GM.

**Fatto anche:** M1-D2 da a) a e): una partita si gioca dall'inizio alla fine.

**In corso:** secondo giro (D-019, D-020), un commit per passo:
- [x] 1) percorso nascosto, zattere a pagamento con pesca; un colpo per generazione e per tipo di effetto
- [x] 2) torre `eagle_peak` e stato `bleeding`
- [x] 3) `hel_drake` e `sea_serpent` a pezzi; livello 1 con le cinque classi; `game/README.md`; avvisare QA (t7) e GM (t6)
- [x] 4) nuova interfaccia (D-021), una partita intera giocata a tocchi simulati e prova dall'avvio normale nel browser

**Fatto anche:** f) versione web. `game/tools/web.sh build` e poi `serve`: basta http, il motore senza thread non chiede https. Provata in Chrome emulando un telefono (tocchi, 60 fps); manca la prova su un telefono vero. I template sono già in `game/build/templates` (fuori da git).

**Poi, nell'ordine di GM:**
- [x] suoni di ART con interruttore (si vede in pausa, sul bordo destro) e tre note di GM sull'interfaccia
- [x] schermata iniziale (`src/ui/title_screen.gd`), icona e nome dell'app; versione web rigenerata
- [x] D3 b) scosse, lampi, fermi immagine, numeri, raggio del Valhalla (`src/view/impact_feel.gd`, `damage_numbers.gd`); U-06 misurato in `test_impact_feel.gd`
- [x] D3 c1) atlante unico degli sprite (`src/view/sprite_atlas.gd`): da 1336 a 34 chiamate di disegno; numeri dei danni senza scansioni
- [x] sei problemi di QA (`qa/reports/m1-interface.md`)
- [ ] D3 c2) `SimCombat.step` (circa 3,5 ms con 80 nemici e 250 colpi) e disegno in GDScript. Misura: `godot --path game --script res://tools/bench.gd`, a macchina scarica. La simulazione deve restare identica: confrontare gli esiti di `play.gd` prima e dopo
- [ ] D3 d) riordino (`battle.gd` supera le 400 righe)

**Prossimo passo:** il primo non spuntato.

**Da sapere:**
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
