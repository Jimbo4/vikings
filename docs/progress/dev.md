# Avanzamento: DEV

**Fatto (M1-D1):** progetto Godot in `game/`; dati in `game/data/` controllati da `src/content/`; simulazione a 20 passi al secondo in `src/sim/` (percorsi, zattere, torri, nemici, rune, reazioni); partite automatiche con `tools/play.gd`.

**In corso (M1-D1), in ordine:**
1. Allineare il motore a D-011 e alla vision nuova: berkano e `muspell_fan`, regola della somma, `vikings` al posto di `villagers`, stati sulle caselle d'acqua, zattere solo senza nemici in campo, copie +25%, massimo 2 copie di una runa, sostituzione delle rune, opzione runa sul tipo / sulla torre.
2. Test automatici in `game/tests/` e comando unico per eseguirli.
3. `game/README.md` con l'interfaccia per il bot, poi avviso a QA.
4. Testi in italiano e inglese in `game/locale/strings.csv`.

**Prossimo passo:** punto 1, da `src/sim/shot_profile.gd` e `src/sim/sim_combat.gd`.

**Da sapere:** dopo un clone, o dopo aver aggiunto uno script con `class_name`, serve `godot --headless --path game --import`. Al primo import Godot segnala che mancano le traduzioni: è normale, le sta creando.
