# Avanzamento: ART

**Fatto:** M1, M2 (gruppi A, B, S) e **gruppo G**, il ridisegno a tre quarti (D-043), approvato da GM ed esportato in una volta: terreno, 9 torri nei 3 gradi, tutti i nemici e i Guardiani, segni delle élite, runa che cade, Raidho e Uruz, colpi. `hold` vuoto di fatto: in `sprites/next` non c'è nulla. Tolto ciò che non serve più, d'accordo con DEV: `towers/lookout`, `towers/menhir`, `tiles/pine`, `effects/link`, `ui/rotate` e le scene con il vecchio schermo.

**In corso, gruppo T (D-048, `docs/m2.md`):**
1. [x] Quattro gradini per le dieci torri: semplice, blu, viola con bandiera a punta, oro (`idle_1..4`, `attack_1..4`). `ui/upgrade` (freccia sopra la torre, perno alla base), `ui/slot_empty`, `projectiles/layer_ansuz`. Esportati.
2. [x] Ansuz in tre misure, `bindrunes/odin_spear`, `bindrunes/open_sky`, `tree/node_big_clan`: approvati da QA ed esportati.
   - **Colore delle rune (D-050):** dato unico in `art/runes.toml`, esportato in `game/assets/runes.json` (`{"kenaz": "#d23a47", ...}`). Lo usano già le tessere.
   - [ ] Quando DEV ha tolto gli archi: cancellare `sprites/effects/elite_*` e i file esportati.
3. [x] Tavola di prova dei tre mondi: approvata da GM (correzioni in fondo a `docs/m2.md`).
4. [x] **Scelta del livello (T1), esportata.** Riferimenti: `uv run pix scene level_choice_1` (schermo corto), `_2`, `_3` (lungo), `_locked`, `_tablet`.
   - `views/home_fjord`, `views/ice_sea`, `views/kraken_mouth`: 360x640. Orizzontale: centrate. Verticale: la riga 466 dell'illustrazione coincide con il bordo superiore dei pannelli, così barca e Kraken restano sempre visibili. Se lo schermo è più grande, fuori si continua con il colore della prima e dell'ultima riga.
   - Il Kraken è lo sprite animato `enemies/kraken` (`down`), 34 px sopra i pannelli e 7 a sinistra del centro.
   - `ui/level_arrow` 35x45: `idle` e `off` (oltre non c'è nulla), specchiata per la destra. `ui/level_dot`: `idle` e `current`.
   - Oro solo sulla difficoltà consigliata, con le fiamme `on_gold`. Livello chiuso: illustrazione moltiplicata per (0.42, 0.40, 0.55), `ui/lock` e cosa vincere.
5. [ ] **T2.** Tutto in `sprites/next`: si esporta quando DEV ha le caselle da 32 px. Si vede con `uv run pix scene world_spring` (`world_winter`, `world_volcano`).
   - [x] Scogliere della primavera senza verde: roccia nuda e petali. Tre sponde per mondo, dettagli animati (`drift`, `petal`, `flake`, `spark`, `smoke`), rive (`shore`, 360x72, alla scala dell'interfaccia).
   - [x] Lastre del giocatore (`winter/slab`, D-051 e D-052): un pezzo solo in ogni forma, un fotogramma per maschera dei vicini come le zattere. `whole`, `crack`, `melt_0..3`, `trace`; quando si riforma, `melt` al contrario.
   - [x] Torre sott'acqua: `effects/tower_under`, stesso riquadro e perno delle torri, uguale per tutte. **Già esportata**: serve in T1.
   - [ ] Tavola delle rive con la ciurma, nelle proporzioni vere.
   - [ ] Sprite entro A-08: torri 28x32, nemici comuni 28, grandi 36. Più stacco dall'acqua per ammiraglia, contrabbandiere, brulotto e drago.
   - [ ] Tavola finale per GM, poi esportazione d'accordo con DEV.

**Fatto, gruppo C (`docs/m2.md`):** tutto disegnato ed esportato. Scene: `kraken_up`, `kraken_down`, `kraken_side`, `kraken_beaten`. Suoni in `sounds/kraken.toml` e `sounds/shots.toml`.

**Simboli approvati da QA** (`qa/reports/m2-group-c.md`) ed esportati: `node_harpoon`, `node_master_axeman`, `node_carpenters_eye`. La corda dell'Arpione non deve mai incrociare l'asta.

**Per DEV, dal gruppo C:**
- `tiles/deep`: griglia doppia sotto `coast`, sulle caselle `P`.
- `enemies/kraken`: `down`, `side` (verso destra), `up`. Sott'acqua si usa `enemies/kraken_under`, stesse animazioni, **senza** la tinta dei sommersi: il cappello resta a galla.
- `effects/kraken_sunk`, stesso perno del Kraken: `sink` una volta (8 fotogrammi, circa 1,1 s), poi `hat` in ciclo finché serve.
- `enemies/tentacle`, **sopra tutte le torri** e non in ordine di riga (come `effects/tentacle_cut`), altrimenti la torre nella casella sotto lo copre; sullo stesso perno della torre avvolta (5 px più in basso, come le torri): `water_rise` o `land_rise` una volta, poi `water` o `land` in ciclo. Specchiato se esce a destra. Quando è tagliato: `effects/tentacle_cut`, `water` o `land` una volta. La torre avvolta si scurisce con 0,68 0,64 0,74.
- `towers/harpoon`; `projectiles/harpoon` verso destra, stesso riquadro degli altri colpi; `effects/rope` si ripete ogni 24 px e si gira come `effects/arc`, dalla balestra alla coda dell'arpione (21 px dietro il perno).
- `ui/enemy_kraken`, `ui/enemy_tentacle`. Scheda del livello 3: il Kraken sott'acqua sta fermo al centro del bacino.
- Suoni: `kraken` (arrivo), `tentacle` (spunta), `kill_tentacle` (taglio), `kill_kraken` (sconfitta), `fire_harpoon`, `hit_harpoon`.
- La bevanda è una **noce di cocco con l'ombrellino**: nei testi si chiama così.

**Fatto:** suoni propri di Lanciere, Arciere, Idolo e Totem (`fire_<id>`, `hit_<id>`) e del Draugr (`kill_draugr`). I colpi stanno in `sounds/shots.toml`. Da ascoltare, in quest'ordine con mezzo secondo di pausa: `uv run snd preview --first --pause .5 --to sounds_new fire_spearman hit_spearman fire_archer hit_archer fire_stone_idol hit_stone_idol fire_storm_totem hit_storm_totem kill_draugr`.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene field_1`, `field_2`, `field_3`; interfaccia `panel*`, `menu*`, `edda_*`, `tree_*`, `level_choice_*`, `end_*`. `_match.toml` è la parte condivisa di `end_*`.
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
