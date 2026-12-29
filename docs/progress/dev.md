# Avanzamento: DEV

**Fatto:** M1-D1 (simulazione, dati, test, interfaccia per il bot), approvata da GM.

**In corso:** M1-D2, un commit per passo:
- [x] a) campo e nemici a schermo: `src/view/` disegna lo stato, `src/app/battle.gd` fa scorrere il tempo
- [x] b) costruzione con soli tocchi, miglioramento, vendita, ondata, pausa, velocità.
- [x] c) zattere con anteprima del percorso e rotazione
- [x] d) scelta e incisione delle rune, annuncio delle bindrune, "???"
- [x] e) vichinghi sulla riva, grido nel fumetto (G-21), vittoria e sconfitta. Nomi e gridi in `strings.csv` restano come sono (GM); in più, l'ultimo rimasto, chiunque sia, grida `viking.last_farewell`
- [ ] f) esportazione web servita solo sulla rete locale; template ufficiali di Godot 4.8

**Prossimo passo:** `godot --path game`, poi il primo passo non spuntato.

**Da sapere:**
- `tools/screen_player.gd` (`ScreenPlayer`) gioca la schermata vera a tocchi, anche con un bot: lo usano i test e `shoot.gd` (passi `bot:` e `window:`).
- Il conto alla rovescia tra le ondate si ferma mentre si posa una zattera, come durante la scelta delle rune.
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
