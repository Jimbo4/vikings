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

**In corso, gruppo R (D-038):** punto 1, camera unica a 45 gradi.
1. [x] Consegnati, in attesa del via: regola in `STYLE.md` e schermata finta `view45` con le bozze di `art/sprites/draft` (in `hold`). GM ha approvato; non rifare gli asset prima del parere dell'utente.
2. [x] Schermate finte di menù ed Enciclopedia (`menu`, `encyclopedia_*`, `entry_*`, con le `_compact`) e pannello con la sacca a 480 (`view45_compact`), mandate a GM e DEV.

**Fatto, in attesa della scelta dell'utente:** confronto tra tre quarti (A) e dall'alto (B): `uv run pix views` scrive `build/compare_views.png`. Le scene `view45` e `view_top` hanno in comune `scenes/_view.toml`: cambia solo il disegno. Bozze B in `sprites/draft/*_top.toml` e `crest_*`, in `hold`. Scelta la prospettiva, le bozze dell'altra si cancellano.

**Fatto, in attesa del via di GM:** gruppo S (D-042), punti 2 e 3. Schermate finte 270x585 e 270x480 con gli sprite attuali, regole in `STYLE.md` ("Gruppo S"): `panel`, `panel_tower`, `panel_pause`, `intro`, `level_cards`, `level_cards_next`, `tree_1`-`3`, `edda_index`, `edda_tower`, `edda_monster`, `edda_torn`, `edda_turn_1`-`4`. Pezzi nuovi in `sprites/draft`, in `hold`: `crew_*`, `page*`, `paws`.

**Dopo il via del gruppo S:**
1. Portare le pose `sit`, `back`, `sit_back` in `sprites/vikings` ed esportarle; esportare `page*`, `paws` e `ui/layer_*`.
2. Togliere le scene superate: `levels`, `yggdrasil*`, `hand`, `encyclopedia_*`, `entry_*` e le loro `_compact`.
3. Se GM vuole: nel font `skald` il punto e i due punti stanno 1 px troppo in alto (difetto vecchio, trovato ora).
4. Icone ancora provvisorie nell'albero: Preda ricca, Runa errante, Sguardo pesante, Scintilla in più.

**Appunti di GM per gli asset:** prati un po' vuoti: pochi ciuffi e sassolini, senza trama.

**Prossimo passo dopo la scelta della prospettiva:** punti 2 e 3 di `docs/m2.md`, gruppo R. Prima era: aspettare il prossimo compito da GM. Per il gruppo C mancano le rune Raidho e Uruz: i loro nodi mostrano una pietra vuota.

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
