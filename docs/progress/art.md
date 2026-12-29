# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**Fatto anche:** A3 (approvata da GM): interfaccia, font, logo, drago, serpente, rune in tre misure.

**In corso:** M1-A4, i suoni (D-024). File in `game/assets/audio/<id>.wav`.
- [x] a) strumento `snd`: sintesi da testo, controlli su volume, durata e tagli, anteprima
- [x] b) torri e colpi (`art/sounds/towers.toml`)
- [x] c) nemici, vichinghi, ondate, zattere, rune (`art/sounds/battle.toml`)
- [x] d) interfaccia, vittoria, sconfitta (`art/sounds/interface.toml`)

**Prossimo passo:** M1-A4 finita: correggere i suoni dopo l'ascolto di una persona, poi il prossimo compito da GM. I nomi seguono gli eventi di `game/README.md`.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa viene da `game/data/levels/fjord_01.json`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
