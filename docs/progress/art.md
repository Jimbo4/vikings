# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**Fatto anche:** A3 (approvata da GM): interfaccia, font, logo, drago, serpente, rune in tre misure.

**Fatto anche:** M1-A4, i suoni (strumento `snd`, 44 suoni). Manca l'ascolto di una persona.

**Fatto anche:** logo A scelto dall'utente (D-025): `ui/logo` 202x102, icona dell'app `icon/app_1024.png` e `icon/app_192.png`; icone di nemici, audio e scosse.

**Fatto anche:** terzo giro (D-026): schermate a 270 px approvate da GM, con i tre ritocchi (scuro sull'oro, croce solo dove serve, montagne varie); quattro Guardiani; `ui/lock` con `open`, `effects/unlock`, suono `tower_unlocked`; animazione `talk` dei vichinghi.

**In corso:** M2, gruppo A, compiti ART di `docs/m2.md`.
1. [x] Schermate finte `levels`, `levels_compact`, `end_win`, `end_loss`, mandate a GM. Le bozze sono in `hold`: si esportano solo dopo il suo via.
2. [ ] Dopo il via: rubino piccolo e grande, segni di difficoltà, vittoria e impresa, tappe, suono del rubino. Togliere le bozze da `hold`, avvisare DEV.
3. [ ] Subito, senza aspettare: caselle di ghiaccio (intera, incrinata, che si riforma), barca dello sciamano, nave incendiaria, con icone `ui/enemy_*` e suoni.

**Prossimo passo:** da `art/`, `uv run pix scene levels`; il punto 3 è indipendente.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (216x468), `battle_compact` (216x384), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa 11x15 è scritta in `_match.toml`; quando DEV aggiorna il livello si può tornare a `level = "fjord_01"`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
- Guardiani: la torre a bordo è lo sprite vero, preso con `sprite = "towers/<id>"` in una parte. Se la torre cambia, il Guardiano si aggiorna da solo. Scena: `guardians`.
- Montagne: la forma dipende da riga e colonna del blocco; la formula in `Scene.mountains` deve restare uguale a quella di `game/src/view/mountains.gd`.
