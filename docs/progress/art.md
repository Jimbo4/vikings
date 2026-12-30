# Avanzamento: ART

**Fatto:** M1, M2 (gruppi A, B, S) e **gruppo G**, il ridisegno a tre quarti (D-043), approvato da GM ed esportato in una volta: terreno, 9 torri nei 3 gradi, tutti i nemici e i Guardiani, segni delle élite, runa che cade, Raidho e Uruz, colpi. `hold` vuoto di fatto: in `sprites/next` non c'è nulla. Tolto ciò che non serve più, d'accordo con DEV: `towers/lookout`, `towers/menhir`, `tiles/pine`, `effects/link`, `ui/rotate` e le scene con il vecchio schermo.

**In corso:** niente.

**Prossimo passo:** DEV ha adattato il gioco (d2ab7ba); QA guarda i simboli nuovi (D-006): rune `raidho` e `uruz`, bindrune `wild_hunt`, `flock`, `long_wave`, `effects/elite_*`, `status_slowed`. Se un simbolo non passa si corregge il sorgente e si riesporta.

**Fatto:** suoni propri di Lanciere, Arciere, Idolo e Totem (`fire_<id>`, `hit_<id>`) e del Draugr (`kill_draugr`). I colpi stanno in `sounds/shots.toml`. Da ascoltare, in quest'ordine con mezzo secondo di pausa: `uv run snd preview --first --pause .5 --to sounds_new fire_spearman hit_spearman fire_archer hit_archer fire_stone_idol hit_stone_idol fire_storm_totem hit_storm_totem kill_draugr`.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene field_1`, `field_2`, `field_3`; interfaccia `panel*`, `menu*`, `edda_*`, `tree_*`, `level_cards*`, `end_*`. `_match.toml` è la parte condivisa di `end_*`.
- Un ridisegno futuro passa da `sprites/next` (README, "next"): non si esporta finché non è approvato.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`. `fire_lookout` e `hit_lookout` non suonano più: si tolgono insieme a `SHARED` di `sound_bank.gd`, d'accordo con DEV.
- `ui/shake_on` e `ui/shake_off` sono usati: il pannello di pausa compone il nome, cercandoli nel codice non si trovano.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
- Guardiani: la torre a bordo è lo sprite vero, preso con `sprite = "towers/<id>"` in una parte. Se la torre cambia, il Guardiano si aggiorna da solo.
- Montagne: la forma dipende da riga e colonna del blocco; la formula in `Scene.mountains` deve restare uguale a quella di `game/src/view/mountains.gd`.
