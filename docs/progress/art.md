# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**Fatto anche:** A3 (approvata da GM): interfaccia, font, logo, drago, serpente, rune in tre misure.

**Fatto anche:** M1-A4, i suoni (strumento `snd`, 44 suoni). Manca l'ascolto di una persona.

**Fatto anche:** logo A scelto dall'utente (D-025): `ui/logo` 202x102, icona dell'app `icon/app_1024.png` e `icon/app_192.png`; icone di nemici, audio e scosse.

**In corso:** terzo giro (D-026, `docs/m1.md`). Pochi controlli, tutti alla fine (D-027); due messaggi a GM: schermate e fine lavoro.
- [x] scene a 270 px con mappa 11x15: `battle`, `battle_compact`, `drag_tower`, `drag_raft`; pezzi nuovi in `ui`: `cell_ok`, `cell_no`, `undo`, `lock`, `locked_<torre>`
- [x] immagine unica per GM (in attesa di approvazione; i pezzi nuovi di `ui` si esportano a fine giro)
- [ ] Guardiani `smuggler`, `flagship`, `raven_chief`, `elder_drake`, con la torre a bordo; icone `ui/enemy_<id>`
- [ ] festa dello sblocco `effects/unlock`, animazione `open` del lucchetto, suono
- [ ] animazione `talk` dei vichinghi

**Prossimo passo:** il primo punto non spuntato.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa 11x15 è scritta in `_match.toml`; quando DEV aggiorna il livello si può tornare a `level = "fjord_01"`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
