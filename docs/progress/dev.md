# Avanzamento: DEV

**Fatto (M1-D1):** checkpoint da a) a f). Dati validati, percorsi e zattere, torri e nemici, rune con regola della somma, reazioni e limiti, laboratorio, partite automatiche, test, testi in italiano e inglese, `game/README.md` con l'interfaccia per il bot.

**In corso:** prima taratura dei numeri in `game/data/` (la Vedetta è ancora troppo forte, Braciere e Menhir troppo deboli). Il bilanciamento vero arriva dal bot di QA in M1-Q2.

**Prossimo passo:** riferire a GM e aspettare M1-D2, checkpoint a): campo e nemici a schermo. Partire da `game/src/app/main.gd`.

**Da sapere:**
- Dopo un clone, o dopo aver aggiunto uno script con `class_name`, serve `godot --headless --path game --import`. Al primo import Godot segnala che mancano le traduzioni: è normale, le sta creando.
- Per D2, da ART: terreno a griglia doppia sfalsata di 12 px, vichinghi su una striscia sotto la riga 11 (`art/STYLE.md`, `art/pix/scene.py`). Le animazioni delle torri finiscono col grado: `idle_1`, `attack_1`. Il Menhir ha solo `idle_*`.
- Per D3, da ART: ogni colpo sceglie il fotogramma iniziale degli strati dal proprio id, non dal tempo (D-006).
- Tutti i nemici di M1 occupano una casella; percorsi e zattere funzionano già anche con nemici 2x2.
- Stato `chilled`: esiste sui nemici, non sulle caselle, perché nessuna reazione lo usa a terra.
