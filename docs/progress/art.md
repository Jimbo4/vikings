# Avanzamento: ART

**Fatto:** A1, A2; nello stile D-018 caselle, torri, nemici, vichinghi, colpi, effetti, rune e bindrune (approvate da QA, `hold` vuoto).

**Fatto anche:** A3 (approvata da GM): interfaccia, font, logo, drago, serpente, rune in tre misure.

**Fatto anche:** M1-A4, i suoni (strumento `snd`, 44 suoni). Manca l'ascolto di una persona.

**Fatto anche:** logo A scelto dall'utente (D-025): `ui/logo` 202x102, icona dell'app `icon/app_1024.png` e `icon/app_192.png`; icone di nemici, audio e scosse.

**Fatto anche:** terzo giro (D-026): schermate a 270 px approvate da GM, con i tre ritocchi (scuro sull'oro, croce solo dove serve, montagne varie); quattro Guardiani; `ui/lock` con `open`, `effects/unlock`, suono `tower_unlocked`; animazione `talk` dei vichinghi.

**Fatto anche:** M2, gruppo A (approvato da GM): carta nautica, fine livello, rubini, lastre `tiles/floe`, sciamano, nave incendiaria e i loro suoni. Scene: `levels`, `end_win`, `end_loss`, `ice`.

**In corso:** niente. Finiti i compiti ART del gruppo B di `docs/m2.md`:
1. [x] Torri `sacred_oak` e `war_horn` in 3 gradi, colpi `leaf` e onda `effects/horn_wave`, suoni. Scena: `new_towers`.
2. [x] Schermate finte `yggdrasil` e `hand` (più le `_compact`) approvate da GM.
3. [x] Runa Laguz in tre misure, `layer_laguz`, bindrune Marea di Thor (Thurisaz + Laguz): approvati da QA (`qa/reports/m2-symbols.md`) ed esportati; fondo `L` per distinguerla da Isa. Anche `effects/surge` e suono `push`. Scena: `laguz`.
4. [x] Tappa del Mare di ghiaccio a colori: `stops/fjord_02` è già esportata.
5. [x] Elementi di Yggdrasil e della mano esportati (`tree/*`, suoni `node_bought` e `tree_reset`), DEV avvisato.
6. [x] Abitanti, uno per ramo completato: aquila (Asgard), cervo (Midgard), drago (Niflheim), in `tree/guest_*`. Scena: `yggdrasil_full`.
7. [x] Guardiani senza torre: `enemies/<id>_back` e `_front` con `mounts`, torri a bordo in `carried/`. Formato in `art/README.md`.

**Fatto:** gruppo S (D-042) esportato: pose `sit`, `back`, `sit_back` dei vichinghi, `ui/page*`, `ui/book`, `ui/layer_*`, `tree/paws`, icone `node_rich_prey`, `node_wandering_rune`, `node_heavy_gaze`, `node_extra_spark`, punteggiatura di `skald`. Regole in `STYLE.md`, "Gruppo S". Tolte le scene superate (carta dei livelli, vecchio albero, mano, Enciclopedia).

**Fatto:** tolto cio' che il gioco non usa piu' dopo il passo 6 di DEV: vecchio albero e abitanti, carta dei livelli, `ui/locked_*`, `ui/feat`, suono `tree_reset`. `ui/locked_eagle_peak` e' ora una bozza, serve solo al confronto delle prospettive. Nuovo suono `page_turn` per l'Edda. `pix build --verify` segnala anche i file esportati senza sorgente.

**Appunti di GM per gli asset:** prati un po' vuoti: pochi ciuffi e sassolini, senza trama.

**In corso, gruppo G (D-043):** ridisegno a tre quarti. Sorgenti in `sprites/next` con il nome definitivo, in `hold`: **nessuna esportazione prima del via di GM**. Un commit per famiglia.
1. [x] Terreno: `skerry`, `scree`, `raft`, `shore`, `meadow` (nuovo), `cliff` e `mountain_*`. `water`, `coast` e `floe` vanno gia' bene.
2. [x] Nove torri nei 3 gradi. GM ha approvato lo stile (tavola `sheet_g_1`) e chiesto l'Arciere di legno al grado 1 e la bandierina sulla Catapulta: fatti.
3. [x] Nemici in ogni direzione: barche, Draugr, serpente in pezzi, corvo, drago, sagoma immersa (`effects/sunk`) e i quattro Guardiani. I volanti portano la torre **in groppa**, le navi sul ponte (`carries`).
4. [x] `effects/elite_<runa>` (animazioni `small` e `large`), `rune_drop`, `rune_trail`, `status_slowed`, `sink`; `projectiles/spear`, `eagle`, `layer_raidho` (sotto), `layer_uruz` (sopra); Raidho e Uruz in tre misure; bindrune `wild_hunt`, `flock`, `long_wave`; `ui/enemy_draugr`. Le altre icone `ui/enemy_*` combaciano già. **Simboli nuovi da far vedere a QA (D-006).**
5. [ ] Tavole pronte (`field_1`, `field_2`, `field_3` con élite e colpi), **in attesa del via di GM**; poi spostamento dei file ed esportazione unica.

**Per DEV, all'esportazione:** `scree` e `skerry` senza `coast` in mezzo (tra roccia ed erba niente acqua); `tiles/meadow` sulle caselle `R` con `n = (37c + 71r + 13cr) % 19 < 4`; le navi si allungano di lato, quindi i riquadri cambiano. `spearman` lancia `spear`; `elite_*` si disegna sopra il nemico, `large` da `shield_ship` in su; `rune_drop` una volta sotto la runa che cade; i Guardiani volanti portano la torre in groppa; `horn_wave` resta tonda perché mostra il raggio vero.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene battle` (270x585), `battle_compact` (270x480), `battle_rune`, `battle_rune_odin`, `battle_tower`; `beasts` per drago e serpente. I file `_*.toml` sono le parti condivise; la mappa 11x15 è scritta in `_match.toml`; quando DEV aggiorna il livello si può tornare a `level = "fjord_01"`.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- I simboli nuovi vanno in `hold` dentro `art/export.toml` finché QA non li approva. Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- I pezzi del serpente sono gobbe tonde: a 0,8 caselle si toccano a qualsiasi angolo, quindi le curve non hanno disegni propri.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
- Guardiani: la torre a bordo è lo sprite vero, preso con `sprite = "towers/<id>"` in una parte. Se la torre cambia, il Guardiano si aggiorna da solo. Scena: `guardians`.
- Montagne: la forma dipende da riga e colonna del blocco; la formula in `Scene.mountains` deve restare uguale a quella di `game/src/view/mountains.gd`.
