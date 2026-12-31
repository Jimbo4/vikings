# Avanzamento: ART

**Fatto:** M1, M2 (gruppi A, B, S) e **gruppo G**, il ridisegno a tre quarti (D-043), approvato da GM ed esportato in una volta: terreno, 9 torri nei 3 gradi, tutti i nemici e i Guardiani, segni delle élite, runa che cade, Raidho e Uruz, colpi. `hold` vuoto di fatto: in `sprites/next` non c'è nulla. Tolto ciò che non serve più, d'accordo con DEV: `towers/lookout`, `towers/menhir`, `tiles/pine`, `effects/link`, `ui/rotate` e le scene con il vecchio schermo.

**In corso, gruppo T (D-048, `docs/m2.md`):**
1. [x] Quattro gradini per le dieci torri: semplice, blu, viola con bandiera a punta, oro (`idle_1..4`, `attack_1..4`). `ui/upgrade` (freccia sopra la torre, perno alla base), `ui/slot_empty`, `projectiles/layer_ansuz`. Esportati.
2. [x] Ansuz in tre misure, `bindrunes/odin_spear`, `bindrunes/open_sky`, `tree/node_big_clan`: approvati da QA ed esportati.
   - **Colore delle rune (D-050):** dato unico in `art/runes.toml`, esportato in `game/assets/runes.json` (`{"kenaz": "#d23a47", ...}`). Lo usano già le tessere.
   - [x] Archi delle élite cancellati (sorgenti ed esportati): tinta e aura le disegna il gioco.
3. [x] Tavola di prova dei tre mondi: approvata da GM (correzioni in fondo a `docs/m2.md`).
4. [x] **Scelta del livello (T1), esportata.** Riferimenti: `uv run pix scene level_choice_1` (schermo corto), `_2`, `_3` (lungo), `_locked`, `_tablet`.
   - `views/home_fjord`, `views/ice_sea`, `views/kraken_mouth`: 360x640. Orizzontale: centrate. Verticale: la riga 466 dell'illustrazione coincide con il bordo superiore dei pannelli, così barca e Kraken restano sempre visibili. Se lo schermo è più grande, fuori si continua con il colore della prima e dell'ultima riga.
   - Il Kraken è lo sprite animato `enemies/kraken` (`down`), 34 px sopra i pannelli e 7 a sinistra del centro.
   - `ui/level_arrow` 35x45: `idle` e `off` (oltre non c'è nulla), specchiata per la destra. `ui/level_dot`: `idle` e `current`.
   - Oro solo sulla difficoltà consigliata, con le fiamme `on_gold`. Livello chiuso: illustrazione moltiplicata per (0.42, 0.40, 0.55), `ui/lock` e cosa vincere.
5. [x] **T2, esportato.** Si vede con `uv run pix scene world_spring` (`world_winter`, `world_volcano`).
   - [x] Scogliere della primavera senza verde: roccia nuda e petali. Tre sponde per mondo, dettagli animati (`drift`, `petal`, `flake`, `spark`, `smoke`), rive (`shore`, 360x72, alla scala dell'interfaccia).
   - [x] Lastre del giocatore (`winter/slab`, D-051 e D-052): un pezzo solo in ogni forma, un fotogramma per maschera dei vicini come le zattere. `whole`, `crack`, `melt_0..3`, `trace`; quando si riforma, `melt` al contrario.
   - [x] Torre sott'acqua: la disegna il gioco, sprite vero tinto di blu; da qui viene solo l'increspatura `effects/tower_under`, stesso riquadro e perno delle torri. **Già esportata**: serve in T1.
   - [x] Sprite entro A-08: torri 28x32, nemici comuni 28, grandi 36 (stesso riquadro e stesso perno di prima). Più stacco dall'acqua: schiuma più larga per ammiraglia, contrabbandiere e brulotto, bordo chiaro per brulotto e drago.
   - [x] Tavola finale per GM: `art/build/sheet_t_3.png`, tre schermate nelle proporzioni vere.
   - [x] Quattro correzioni di GM alla tavola (docs/m2.md): torre vera sott'acqua, niente sopra le caselle edificabili, cenere chiara nel vulcano, pulsante dell'ondata senza "+1".
   - [x] Effetti a misura di casella: `zone_*` e `horn_wave` a 32 px, stessi nomi.
   - [x] Esportazione: sorgenti al loro posto, classi di `sizes.toml` ai valori di A-08, STYLE aggiornato. Tolti `tiles` (anche da `game/assets`), `pix/gen/terrain.py`, le scene `field_1` e `field_2`; `field_3` ora è `battle`. Tutte le scene con il fiordo usano i mondi nuovi.
   - [x] `ui/cell_mark`, `cell_ok`, `cell_no` a 32 px, perché stanno nel campo. `cell_mark` ha il contorno: sulla neve il solo bianco spariva.
   - [x] Guardato nel gioco vero, tre mondi e menu. Per rifarlo: `godot --audio-driver Dummy --path game --script res://tools/shoot.gd -- --help` (senza `--audio-driver Dummy` può restare fermo; dopo un `pix build` serve `--import`).

6. [x] **Gruppo U: boss a tacche (D-054).** Riferimenti: `uv run pix scene boss_2` (2 tacche, i due boss con lo stendardo) e `boss_5` (Kraken).
   - [x] Barra, segno da boss e suono, esportati.
   - [x] Guardati nel gioco (c6748ae): mappe nuove 1 e 2, barra con 2 e 5 tacche, stendardo, anteprima e scheda dell'ondata. Nulla da correggere.
   - [x] U2: ali di tutti i volanti e dell'aquila nel verso del volo, piume o membrana frastagliate dietro. Stessi nomi, fotogrammi e perni. Tavola: `art/build/sheet_flyers.png`.
   - [x] U3: `enemies/eel`, `enemies/eel_under`, `ui/enemy_eel`, suono `kill_eel`; `ui/heart` per i cuori.
   - [x] Tolti i file del Draugr dopo la rinomina di DEV (8f184fd).
   - [x] Stendardo sulle navi boss (D-057): `enemies/fire_ship` e `shield_ship` restano interi per le navi normali; `_back` e `_front`, con `mounts`, servono al boss. Guardate nel gioco, insieme ad Ammiraglia.
7. [x] **Gruppo V (D-056, `docs/m2.md`):** si vedono con `uv run pix scene beasts_spring` (`beasts_winter`, `beasts_volcano`). Larghezza di lupo e balena al massimo 44 px (classe `brute`). Parti grandi scritte con `shapes` (`pix/shapes.py`). A ogni voce: sprite, ritratto `ui/enemy_*`, suoni, esportazione, avviso a DEV.
   - [x] Lupo mannaro: tre direzioni, `pose` (una volta, 1,5 s, unica per ogni verso), `effects/flex_wave` (`play`, ultimo fotogramma 64 px), `effects/stars` (`loop`) in cima alle torri spente, che si scuriscono come quelle avvolte dal Kraken.
   - [x] Balena: tre direzioni, `whale_under`, `effects/spout` (`play`, 1 s, stesso punto della balena).
   - [x] `ui/feather`: piuma infuocata per l'anteprima dell'ondata, annuncia la fenice.
   - [x] Fenice: tre direzioni, `effects/phoenix_tail` (`loop`, perno al centro della piuma), `effects/phoenix_rise` (`play`, perno ai piedi: il vichingo compare al terzo fotogramma).
   - [x] Re Castoro: tre direzioni, `gnaw` (in ciclo, uguale per ogni verso), `effects/king_beaver_sunk` (`sink`, poi `hat`: resta a galla la corona). `spring/raft_gnawed`: `bite_0`, `bite_1`, `bite_2`, un fotogramma per ognuna delle 16 maschere di `raft`; tre tappe nei 4 secondi, poi la zattera sparisce.
   - [x] Gran Tricheco: tre direzioni, `aim_*` e `slide_*` in tre direzioni (dicono dove andrà), `stun` unico con sopra `effects/stars_big` (perno al centro, circa 66 px sopra il perno del Tricheco), `effects/great_walrus_sunk` (resta a galla il berretto).
   - Niente stendardo sui due boss: hanno già corona e slittino. Suoni in `sounds/beasts.toml`, mai ascoltati.
   - [x] Tolte le bozze e la scena `ideas_v`.
   - [x] Guardato tutto nel gioco: posa e onda, tuffo e spruzzo, coda della fenice, morsi alla zattera, mira, scivolata e stordimento, resti del Castoro. Non ancora visti: ritorno del vichingo con la fenice, resti del Tricheco, `stars` sulle torri spente (arriva con il passo 4 di DEV).
8. [ ] **Gruppo W (`docs/m2.md`, D-058).** Tavola approvata da GM. Parere favorevole di QA su Algiz.
   - [x] `next/towers/ragnarok` (nome provvisorio): quattro gradi, carica sugli artigli, onda e dissolvenza bianca.
   - [x] `next/towers/little_kraken`: quattro gradi, in acqua. Entrambe sul campo: scena `towers_new`.
   - [x] Yggdrasil in tre momenti: scene `yggdrasil_1`, `_2`, `_3` e `_compact`. I rami lasciano il tronco ad altezze diverse: tre bracci da un punto solo sarebbero la runa Algiz, diritta e rovesciata (D-006). Da mostrare a QA prima dell'esportazione.
   - [x] Tavola unica `art/build/sheet_w.png`, poi messaggio a GM.

**Per DEV, dal gruppo U** (tutto alla scala dell'interfaccia, tranne lo stendardo):
- **Targa:** `ui/plane` tinta `ink_soft`, alta 35, 3 px sotto il margine sicuro, centrata, 6 px più larga del contenuto per lato. Nome in `saga` 5 px sotto il suo bordo. `ui/boss` a cavallo del bordo sinistro, perno 2 px fuori e 10 px sotto il bordo alto.
- **Tacca:** `ui/boss_notch`, nove parti, alta 13, 17 px sotto il bordo della targa; larga 70 con 2 tacche, 28 con 5. A destra la testa `ui/boss_viking`, perno a 5 px dalla fine della tacca e 6 px sotto il suo bordo alto. Passo: larghezza + 15.
- **Vita:** `ui/boss_fill`, nove parti, alta 7, dentro la tacca a 3 px da ogni lato: si accorcia da destra, minimo 4 px finché la tacca è viva. Si svuota prima l'ultima tacca a destra.
- **Tacca spezzata:** `ui/boss_notch_broken` al posto di quella intera (nove parti con il centro vuoto: restano i monconi), `effects/notch_break` una volta con il perno al centro della tacca, `ui/boss_viking` passa da `held` a `saved` (una volta) e poi a `free`. Suono `notch_break`.
- **Stendardo:** `carried/war_banner` (`idle`) sta dove starebbe la torre: stesso punto `mounts`, tra `_back` e `_front`. Per ogni boss che ha `mounts`; il Kraken non ne ha bisogno. Non va specchiato oltre a ciò che già fa la torre.
- **Anguilla:** `enemies/eel` con `side`, `down`, `up` (4 fotogrammi invece di 2, stesso perno di prima). Sott'acqua `enemies/eel_under`, stesse animazioni: si vede tutto il corpo; `draw_under_water` lo trova già da solo. Di `eel_under` esiste anche `up`, non va capovolto.
- **Cuori:** `ui/heart` 5x5, perno al centro, passo 6 px.
- **Altrove:** `ui/boss` accanto al ritratto nella prossima ondata e nella scheda (nell'angolo copriva metà del Kraken). Con la barra in alto, sopra la testa del boss la barra piccola non serve.

**Per DEV, da T2** (riferimento nel codice: `pix/world.py`):
- Ogni mondo è una cartella: `spring`, `winter`, `volcano`, con gli stessi nomi. Ordine: `sea` (96x96, si ripete), `deep`, `coast` (`step_0..3`), `cliff` sotto le caselle `X` e `R`, `bank_1..3` sotto le `R`, `boulder`, `drift`, zattere o lastre, poi oggetti per riga con i blocchi delle scogliere.
- Griglia doppia come oggi, con 32 maschere: 16 + 16 per la seconda variante, alternata con `(c * 3 + r) % 2`. Tutta la terra si disegna **6 px più in basso** delle caselle; `deep` no.
- Tipo di sponda: `World.kind`; massi dove il tipo cambia: `World.seams`; blocchi `block_LxA`, perno al centro delle caselle coperte.
- Blocchi delle scogliere: animazione `tall` solo se tutte le caselle subito sopra il blocco sono `X` o fuori mappa, altrimenti `low`, che resta dentro le sue caselle. Il fumo esce solo dai `tall` che hanno libere anche le caselle della seconda riga sopra (`World.mountains`). L'acqua conta come edificabile: può arrivarci una zattera.
- Scala dell'interfaccia, sopra tutto il campo, come oggi: numeri del danno, rune ai piedi delle torri, runa delle élite, freccia del potenziamento, barre della vita. Tutto il resto sta nel campo, a 3/4.
- `horn_wave`: 11 fotogrammi invece di 7, primo raggio e crescita uguali (16 e 9 px), quindi `WAVE_START` e `WAVE_GROWTH` non cambiano. Ora copre anche la portata del quarto grado (3,2 caselle), che oggi supera l'ultimo fotogramma.
- `shore` (360x72, 4 fotogrammi) è alla scala dell'interfaccia, centrata: sostituisce la sabbia.
- Aria: `spring/petal`, `winter/flake`, `volcano/spark` cadono o salgono a caso, pochi; `volcano/smoke` esce dai crateri, posizioni in `mounts` di `volcano/block_*.json`: una voce per fotogramma, `tall` poi `low`, `[x, y]` nel fotogramma o `null`. I `low` sono tutti `null`: il fumo coprirebbe la casella sopra. Lo sbuffo nasce 6 px sopra quel punto.
- `phase`: 0 in primavera, 0 in inverno, 1 nel vulcano.
- Niente `raft` in inverno: c'è `winter/slab`. Una lastra in stato `trace` non ha `coast` intorno; sopra la traccia `effects/tower_under`.

**Fatto, gruppo C (`docs/m2.md`):** tutto disegnato ed esportato. Scene: `kraken_up`, `kraken_down`, `kraken_side`, `kraken_beaten`. Suoni in `sounds/kraken.toml` e `sounds/shots.toml`.

**Simboli approvati da QA** (`qa/reports/m2-group-c.md`) ed esportati: `node_harpoon`, `node_master_axeman`, `node_carpenters_eye`. La corda dell'Arpione non deve mai incrociare l'asta.

**Per DEV, dal gruppo C:**
- `<mondo>/deep`: griglia doppia sotto `coast`, sulle caselle `P`.
- `enemies/kraken`: `down`, `side` (verso destra), `up`. Sott'acqua si usa `enemies/kraken_under`, stesse animazioni, **senza** la tinta dei sommersi: il cappello resta a galla.
- `effects/kraken_sunk`, stesso perno del Kraken: `sink` una volta (8 fotogrammi, circa 1,1 s), poi `hat` in ciclo finché serve.
- `enemies/tentacle`, **sopra tutte le torri** e non in ordine di riga (come `effects/tentacle_cut`), altrimenti la torre nella casella sotto lo copre; sullo stesso perno della torre avvolta (5 px più in basso, come le torri): `water_rise` o `land_rise` una volta, poi `water` o `land` in ciclo. Specchiato se esce a destra. Quando è tagliato: `effects/tentacle_cut`, `water` o `land` una volta. La torre avvolta si scurisce con 0,68 0,64 0,74.
- `towers/harpoon`; `projectiles/harpoon` verso destra, stesso riquadro degli altri colpi; `effects/rope` si ripete ogni 24 px e si gira come `effects/arc`, dalla balestra alla coda dell'arpione (21 px dietro il perno).
- `ui/enemy_kraken`, `ui/enemy_tentacle`. Scheda del livello 3: il Kraken sott'acqua sta fermo al centro del bacino.
- Suoni: `kraken` (arrivo), `tentacle` (spunta), `kill_tentacle` (taglio), `kill_kraken` (sconfitta), `fire_harpoon`, `hit_harpoon`.
- La bevanda è una **noce di cocco con l'ombrellino**: nei testi si chiama così.

**Fatto:** suoni propri di Lanciere, Arciere, Idolo e Totem (`fire_<id>`, `hit_<id>`) e del Draugr (`kill_draugr`). I colpi stanno in `sounds/shots.toml`. Da ascoltare, in quest'ordine con mezzo secondo di pausa: `uv run snd preview --first --pause .5 --to sounds_new fire_spearman hit_spearman fire_archer hit_archer fire_stone_idol hit_stone_idol fire_storm_totem hit_storm_totem kill_draugr`.

**Da sapere:**
- Schermate: da `art/`, `uv run pix scene world_*`, `battle`, `kraken_*`; interfaccia `panel*`, `menu*`, `edda_*`, `tree_*`, `level_choice_*`, `end_*`. `_match.toml` è la parte condivisa di `end_*`.
- Un ridisegno futuro passa da `sprites/next` (README, "next"): non si esporta finché non è approvato.
- Font: `saga` per titoli e numeri, `skald` (tratto di 1 px, minuscole e accenti) per le frasi.
- L'aquila guarda a destra e non ha ombra: DEV la specchia e disegna l'ombra.
- Per `discharge`: mai 4, 6 o 12 bracci, mai un anello, mai pieghe tutte nello stesso verso.
- Suoni: ART non può ascoltarli. `snd` misura durata, volume, scatti, asprezza e resa sul telefono; il giudizio all'ascolto serve da una persona, con `art/build/sounds.wav` e `battle.wav`.
- `ui/shake_on` e `ui/shake_off` sono usati: il pannello di pausa compone il nome, cercandoli nel codice non si trovano.
- Logo (QA): mai una V bianca senza ali, mai strisce arancioni e nere, niente al centro delle ali. La somiglianza con marchi registrati non è verificata.
- Icona adattiva di Android: non ancora fatta. La maschera rotonda taglierebbe le punte delle ali se usasse `app_1024` come primo piano: serve una V più piccola su fondo trasparente (`logo.mark`).
- Guardiani: la torre a bordo è lo sprite vero, preso con `sprite = "towers/<id>"` in una parte. Se la torre cambia, il Guardiano si aggiorna da solo.
- Montagne: la forma dipende da riga e colonna del blocco; la formula in `World.covered` (`pix/world.py`) deve restare uguale a quella di `game/src/view/mountains.gd`.
   - [x] Correzioni di D-058: nodi chiusi come dischi scurissimi, Potenza al posto di Torri, titoli staccati. Regole in `art/STYLE.md`.
   - [x] Suoni in `sounds/towers.toml`: `fire_ragnarok`, `ragnarok_step` (a ogni passo della carica, il gioco alza l'altezza), `fire_little_kraken`, `hit_little_kraken`. Mai ascoltati.
   - [x] Approvati da QA ed esportati: `towers/ragnarok` (`idle_N`, `charge_N` con 5 passi, `attack_N`), `towers/little_kraken`, `tree/node` (`idle`, `owned`, `closed`), `tree/chosen`, `tree/leaves`, `tree/node_hard_hitting`, `node_ragnarok`, `node_little_kraken`. Cancellate le scene `tree_*`.
   - [ ] **Prossimo passo:** guardare tutto nel gioco quando il codice di DEV è pronto.
   - Posizioni dei nodi dal centro del Tesoretto, in px (x, y verso il basso): `nest_egg` +0,+0; `foundations` -90,-70 da `nest_egg`; `master_axeman` -112,-118 da `foundations`; `rich_prey` -68,-118 da `foundations`; `big_clan` -112,-166 da `master_axeman`; `njords_beard` -68,-166 da `rich_prey`; `second_thoughts` +0,-86 da `nest_egg`; `laguz` -22,-134 da `second_thoughts`; `odins_eye` +22,-134 da `second_thoughts`; `heritage` -22,-182 da `laguz`; `wandering_rune` +22,-182 da `odins_eye`; `aim` +90,-80 da `nest_egg`; `hard_hitting` +68,-128 da `aim`; `carpenters_eye` +112,-128 da `aim`; `last_farewell` +68,-176 da `hard_hitting`; `restless_waters` +112,-176 da `carpenters_eye`; `sacred_oak` -90,+81 da `nest_egg`; `heavy_gaze` -112,+129 da `sacred_oak`; `extra_spark` -68,+129 da `sacred_oak`; `war_horn` +0,+86 da `nest_egg`; `ragnarok` +0,+182 da `war_horn`; `harpoon` +90,+71 da `nest_egg`; `little_kraken` +112,+119 da `harpoon`.
   - Rami dal tronco: curva quadratica da (0, ±f) a (nodo), tirata da (0,6 · x, ±(f + 14)); f vale 24 a sinistra e 40 a destra in alto, 40 a sinistra e 24 a destra in basso, 30 al centro (tirato da x = 9 in alto e -9 in basso). Gli altri: dal nodo precedente, tirati da (x del nodo, metà altezza).
9. [ ] **Musica (A-05, D3 nel backlog).** Partiture di testo in `art/music/`, strumento `snd/music.py`, file in `game/assets/audio/music/`.
   - [x] Strumento: partitura, ciclo circolare, controlli (stacco, volume, note che stridono), figura.
   - [x] Quattro brani: `menu`, `preparation`, `battle`, `boss`; stesso tempo, tonalità, accordi e durata.
   - [x] Misure: effetti in media 5 dB sopra il momento più forte del brano, tema almeno 5 dB sopra l'accompagnamento, 1,22 MB compressi da Godot, ciclo continuo dentro Godot. Esportati.
   - [ ] **Prossimo passo:** correzioni dopo l'ascolto dell'utente. Mai ascoltata da nessuno del team. Volume di ogni brano: `level` in `art/music/<brano>.toml`.
10. [x] **Balena boss (D-057).** `whale_back` e `whale_front` con appoggio per lo stendardo; `carried/war_banner` ha `afloat`, la punta che resta fuori dall'acqua, da disegnare sul perno di chi è immerso. Icone `ui/music_on` e `music_off`; scene `panel_pause*` con Musica, Effetti e Scosse.
    - [x] Giro nel gioco sul gruppo V (31/12, solo a 270x585): nessuna correzione ai disegni. A DEV: freccia di potenziamento sopra le stelle, spruzzo sopra la punta dello stendardo, monete a tre cifre contro la bandierina. Musica mai ascoltata.
    - [ ] **Prossimo passo:** guardare l'albero, Ragnarok e il piccolo kraken nel gioco quando DEV li ha integrati.
11. [x] **Gruppo X (D-061, `docs/m2.md`), prima di W.** Bozze in `sprites/next`, una tavola per GM, poi esportazione.
    - [x] Tre mappe proposte a DEV (scene `mouths_spring|winter|volcano`); le griglie definitive le decide DEV con `tools/straits.gd`: se cambiano, rifare le scene.
    - [x] Ingresso chiuso nei tre mondi (`<mondo>/gate`: `closed`, `open`, 0,8 s) e segno `effects/mouth_mark` (`down`, `side` da sinistra, specchiato per la destra).
    - [x] Lupetto `enemies/wolf_cub` (`down`, `side`, `up`, `pose` di 1 s), ritratto `ui/enemy_wolf_cub`, onda `effects/howl_wave` da 48 px.
    - [x] Tavola approvata da GM senza correzioni; sì alla bandierina `ui/wave` con il numero dell'ondata sotto l'ingresso chiuso (la mette DEV).
    - [x] Suoni in `sounds/mouths.toml`: `entry_opened`, `howl`, `kill_wolf_cub`. Esportato tutto.
    - [x] Scene `mouths_*` sulle mappe definitive; giro nel gioco (270x585 e 270x480, tre mondi): mappe, blocchi, apertura, segno e bandierina a posto. Chiesto a DEV: il segno compaia dopo l'apertura (0,8 s), ora copre il blocco che si rompe.
    - [x] Ululato alla sconfitta (D-062): `effects/wolf_cub_last` (animazione `last`, 2,1 s, ululato da 0,6 a 1,2 s: l'onda parte a 1 s), onda `howl_wave` da 64 px. Parti condivise in `sprites/_wolf_cub.toml`.
    - [x] Ululato e segno guardati nel gioco nei tre mondi (14e50fe): a posto. Tolta `pose` da `enemies/wolf_cub`.
12. [x] **Giro sulla schermata dell'albero** (27b75de, `--next`), 270x585 e 270x480, primo acquisto fotogramma per fotogramma: fedele alle scene, ombre dei nodi chiusi sempre visibili. Chiesto a DEV: frecce fuori dai nodi, niente segni degli ingressi dietro il logo. Scene `yggdrasil_*` allineate alle sue scelte (Compra, danno a un grado, prezzo di Ragnarok a destra).
13. [ ] **Gruppo Y, il bazar (D-063, fondo di `docs/m2.md`).** Bozze in `sprites/next`, una tavola per GM, poi esportazione.
    - [x] Quattro bottiglie `potions/<id>` (`raging_mead`, `heimdalls_eye`, `wax_earplugs`, `bottled_rune`; la runa `runes/<id>` va 3 px sotto il centro) e i segni sulla torre `effects/potion_<id>` (`idle` in ciclo; i tappi hanno anche `block`), `effects/potion_drunk`.
    - [x] Posto vuoto ("?" e bandierina, come le torri non estratte), cambio dei tre posti, prezzo della torre che sale. Scene `bazaar`, `bazaar_empty`: usano la mappa 1 con le rive non edificabili, da riallineare quando DEV la mette su main.
    - [x] Tavola approvata da GM; bottiglie strette a 18 px: 6 px d'aria dal prezzo accanto, 4 dal proprio.
    - [x] Suoni in `sounds/potions.toml`, con i nomi degli eventi: `bazaar_changed`, `potion_poured`, `tower_unmoved`. Esportato tutto.
    - [x] Guardato nel gioco con `--next` (73a9a48) a 270x585 e 270x480: segni, cambio dei posti, prezzi. `block` dei tappi ridisegnato con onde chiare: in viola si perdeva nell'ululato.
    - [x] Bevuta riguardata dopo i ritocchi di DEV (81fc29f): niente freccia davanti alla bottiglia, la runa resta visibile. Gruppo Y finito per ART; suoni mai ascoltati.
14. [x] **Rive non edificabili ai livelli 1 e 2** (2dfb59e), guardate nel gioco: massi e ciliegi contro prato, pini e montagne contro neve liscia, si capisce. I blocchi invernali bassi 2x1 e 1x2 si ripetevano: ora hanno quattro varianti diverse (`_winter_low`). Chiesto a DEV un fondo scuro sotto il numero dell'ondata, che sulla neve si perde.
15. [ ] **Gruppo AA (D-067, fondo di `docs/m2.md`).** Una tavola per GM, poi esportazione.
    - [x] Riepilogo dei rubini: scene `end_win`, `end_loss` e le `_compact` a 270x480. Righe icona, numero, "1 ogni N", rubini; il totale sale sopra i pulsanti. Una riga ogni 0,4 s, un tocco le mostra tutte.
    - [x] Yggdrasil a 0,75 (vista intera a 270x480), 1 (vista intera a 270x585) e 2; bozze `ui/zoom_out`, `zoom_in`, `zoom_whole` in `sprites/next`. Bordo: 48 px di notte oltre l'albero, poi torna indietro.
    - [x] Tavola approvata da GM: pulsante "Livelli" nella sconfitta, albero trascinabile anche a vista intera. Icone esportate; suono nuovo `rubies_total`, le righe usano `ruby` sempre più acuto.
    - [x] Guardati nel gioco (4db0655) a 270x585 e 270x480: riepilogo in vittoria, sconfitta, inglese e col tocco che salta; albero a ogni scala, trascinato, lanciato, con due dita simulate. Va bene anche il prezzo di Ragnarok a sinistra. Chiesto a DEV: scegliere Ragnarok a vista intera non deve spostare l'albero di 2 px. Scene `yggdrasil_*` allineate; tolte le `_compact`: lo schermo basso ora mostra lo stesso albero a 0,75.
16. [x] **Gruppo AC, tutorial giocato (fondo di `docs/m2.md`).** Una tavola per GM, poi esportazione.
    - [x] Bozze in `sprites/next/ui`: `hand` (`point`, `press`, `hold`; perno sulla punta del dito) e `hint_corner` (un angolo d'oro che respira, da girare di 90 gradi; solo gli angoli esterni della forma).
    - [x] Regole: il pezzo sta una casella sopra il dito, come nel gioco, quindi la mano non copre mai la casella; la mano passa dietro la vignetta di Ketil; la vignetta parte da x 36 se c'è "Annulla".
    - [x] Tavola approvata da GM, due frasi cambiate; `hand` e `hint_corner` esportati, misure mandate a DEV.
    - [x] Cinque momenti guardati nel gioco (bbafa53) a 270x480 e 270x585, dito e mouse: a posto. Nuova `ui/hand_small` per "Rivedi il tutorial" nella pausa (il libro è già l'Edda perduta); scene `panel_pause*` con la riga nuova.
    - [x] Riguardate nel gioco le due correzioni di DEV (90a6526): mano intera sulla carta della torre a 270x480, `hand_small` nella pausa. Gruppo AC finito per ART.
17. [x] **Gruppo AD, accessibilità (fondo di `docs/m2.md`).** Una tavola per GM, poi esportazione.
    - [x] Comando `pix sight`: una scena o una schermata come la vedono i tre tipi di daltonismo.
    - [x] Tavola mandata a GM: `art/build/sheet_ad_1..4.png` (carta scelta, testo grande, daltonismo, inverno e vulcano). Le misure del testo grande sono in `STYLE.md`.
    - [x] Approvata tutta. Esportati per primi `card_chosen`, `turn`, `tower_mark`, che escono con Elefante Rosa.
    - [x] `skald_large` esportato, misure a DEV (`STYLE.md`).
    - [x] Elefante Rosa partita: esportati `cell_no` con croce bianca, `status_bleeding` con riflesso, `zone_boiling_steam` con fiammelle, e le icone `large_on`, `large_off`. Escono con Koala Blu.
    - [x] Carta scelta, freccia, angoli e avvisi guardati nel gioco (331175e): giusti. `tower_mark` stretto a 32 px, perché tra torri affiancate gli angoli si incrociavano.
    - [x] Guardati nel gioco: le tre correzioni (ec359eb), il danno forte e il testo grande (f222722), a 270x480 in italiano e inglese e a 270x585 in italiano. A posto; non visto il pulsante "Togli" della lastra. Gruppo AD finito per ART.
    - [x] `status_bleeding` con contorno bianco: con il riflesso le gocce si perdevano ancora sulle vele rosse (visto da DEV).
