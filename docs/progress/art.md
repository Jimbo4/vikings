# Avanzamento: ART

**Fatto:** M1, M2 (gruppi A, B, S) e **gruppo G**, il ridisegno a tre quarti (D-043), approvato da GM ed esportato in una volta: terreno, 9 torri nei 3 gradi, tutti i nemici e i Guardiani, segni delle élite, runa che cade, Raidho e Uruz, colpi. `hold` vuoto di fatto: in `sprites/next` non c'è nulla. Tolto ciò che non serve più, d'accordo con DEV: `towers/lookout`, `towers/menhir`, `tiles/pine`, `effects/link`, `ui/rotate` e le scene con il vecchio schermo.

**In corso, gruppo C (`docs/m2.md`):** sorgenti in `sprites/next`, non esportati.
1. [x] Tavola di prova: `uv run pix scene kraken_up` e `kraken_down`; `tiles/deep`, `enemies/kraken` (solo `down`), `kraken_under`, `tentacle` (`water`, `land`), `towers/harpoon` nei 3 gradi. **In attesa del via di GM: non proseguire prima.**
2. [ ] Dopo il via: Kraken `side` e `up`, tentacolo che spunta e tagliato, arpione che vola con la corda, icona del nodo, ritratti `ui/enemy_*`, scheda del livello, suoni (arrivo, tentacolo, taglio, sconfitta, lancio e colpo dell'Arpione).
3. [ ] Facoltativi di QA: Mastro d'ascia con una lama sola, Occhio del falegname meno simile a una croce.

**Per DEV, dal gruppo C:** `tiles/deep` è una griglia doppia sotto `coast`, sulle caselle `P` (`Scene.terrain`). `kraken_under` si disegna com'è, senza la tinta dei sommersi: il cappello resta a galla. `tentacle` si disegna sopra la torre sullo stesso pivot, specchiato se l'acqua è a destra; la torre avvolta va scurita meno di `DISABLED` (nella scena 0,68 0,64 0,74), altrimenti non si riconosce.

**Fatto:** suoni propri di Lanciere, Arciere, Idolo e Totem (`fire_<id>`, `hit_<id>`) e del Draugr (`kill_draugr`). I colpi stanno in `sounds/shots.toml`. Da ascoltare, in quest'ordine con mezzo secondo di pausa: `uv run snd preview --first --pause .5 --to sounds_new fire_spearman hit_spearman fire_archer hit_archer fire_stone_idol hit_stone_idol fire_storm_totem hit_storm_totem kill_draugr`.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene field_1`, `field_2`, `field_3`; interfaccia `panel*`, `menu*`, `edda_*`, `tree_*`, `level_cards*`, `end_*`. `_match.toml` è la parte condivisa di `end_*`.
- Un ridisegno futuro passa da `sprites/next` (README, "next"): non si esporta finché non è approvato.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- `ui/shake_on` e `ui/shake_off` sono usati: il pannello di pausa compone il nome, cercandoli nel codice non si trovano.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
- Guardiani: la torre a bordo è lo sprite vero, preso con `sprite = "towers/<id>"` in una parte. Se la torre cambia, il Guardiano si aggiorna da solo.
- Montagne: la forma dipende da riga e colonna del blocco; la formula in `Scene.mountains` deve restare uguale a quella di `game/src/view/mountains.gd`.
