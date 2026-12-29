# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**Fatto anche:** A3 (approvata da GM): interfaccia, font, logo, drago, serpente, rune in tre misure.

**Fatto anche:** M1-A4, i suoni (strumento `snd`, 44 suoni). Manca l'ascolto di una persona.

**In corso:** nuovo logo con le ali (D-025).
- [x] tre proposte in `art/sprites/logos/` (`pix/gen/wordmark.py`), in `hold`
- [x] controllo di QA: A e C approvate; la B va corretta se scelta (V più larga, punta piatta, colore pieno, fondo blu)
- [ ] GM ne approva una: diventa `ui/logo`, più `ui/mark` per l'icona; via le altre e `pix/gen/logo.py`
- [x] icone per DEV: `ui/enemy_<id>` (al massimo 26x17), `ui/sound_on`, `sound_off`, `shake_on`, `shake_off`

**Prossimo passo:** il primo punto non spuntato.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa viene da `game/data/levels/fjord_01.json`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
