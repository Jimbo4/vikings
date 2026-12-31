# Gioco

Progetto Godot 4.8. La simulazione è separata dalla grafica (D-002): stesso contenuto, livello, seme e mosse danno sempre la stessa partita.

## Comandi

Dalla radice del repository. Dopo un clone, o quando si aggiunge uno script con `class_name`, va eseguito prima l'import; la prima volta segnala che mancano le traduzioni, perché le sta creando.

```sh
godot --headless --path game --import     # prepara il progetto
godot --path game                         # avvia il gioco
game/tests/run.sh                         # tutti i test, in parallelo
game/tests/run.sh runes                   # solo i file di test che contengono "runes"
gh workflow run test.yml --ref main       # tutti i test su GitHub (x86), prima di pubblicare
godot --headless --path game --script res://tools/play.gd -- --help   # partite automatiche
godot --path game --script res://tools/shoot.gd -- --help             # tocchi simulati e schermate
game/tools/web.sh --help                  # versione web, servita solo sulla rete locale
```

## Struttura

| Cartella | Contenuto |
|---|---|
| `data/` | Contenuti e regole in JSON. Un file in `data/levels/` è un livello |
| `locale/` | Testi in inglese e italiano. `strings.csv`: `tower.<id>.name`, `rune.<id>.desc`, `error.<codice>`... `vikings.csv`: battute, `viking.<id>.tap.NN` e `viking.<id>.farewell.NN`, quante se ne vogliono |
| `src/content/` | Lettura e controllo dei dati. Errori del tipo `towers.spearman.cost: expected a value from 1 to 1000000, got -5` |
| `src/sim/` | Simulazione, senza nodi né grafica |
| `src/view/` | Disegno del campo, letto dallo stato della simulazione. `arrivals.gd` mostra il nemico a riva fino all'impatto, anche se la simulazione l'ha già tolto (D-034). Dimensioni e pivot degli sprite vengono dai loro JSON. `field_view.gd` mette in ordine gli strati: il campo ha caselle da 32 px e si mostra a 3/4 (`pixel_layer.gd`), scritte, barre e riva restano alla scala dell'interfaccia. `world` nei dati del livello (`spring`, `winter`, `volcano`) è la cartella dei suoi terreni, `bank_phase` il tipo di sponda da cui comincia |
| `src/ui/` | Barra in alto, pannelli in basso, fogli che salgono dal basso (`modal.gd`), secondo `art/STYLE.md`. `ui_kit.gd` ha tema, caratteri e piani |
| `src/audio/` | Suoni. `event_sounds.gd` ricava il nome dai campi dell'evento, `sound_player.gd` rispetta i limiti di `assets/audio/sounds.json`. Un nome assente è silenzio voluto. `music_player.gd` suona un brano di `assets/audio/music/music.json` alla volta: `Battle._track` dice quale, il cambio aspetta la fine della battuta e prosegue dalla stessa posizione. Sul web parte dopo il primo rilascio del dito (`Main`) e si ferma con la pagina nascosta. Volumi in `Settings`, da 0 a 3 |
| `src/app/` | `battle.gd` fa scorrere il tempo e esegue le mosse; `field_touches.gd` segue tocchi e trascinamenti; `placement.gd` è ciò che si sta trascinando e `dragged_piece.gd` come si vede; `main.gd` passa da titolo (`title_screen.gd`) a livelli (`levels_screen.gd`) e partita, che aspetta dietro (`Battle.cover`); `save_game.gd` è l'unico file del giocatore (sotto) |
| `tools/` | Partite automatiche, bot di esempio, giocatore a tocchi (`screen_player.gd`), schermate, misura delle prestazioni (`bench.gd`), versione web |
| `tests/unit/` | Test di DEV. Usano il livello fisso `TEST_LEVEL` di `test_case.gd`: cambiare i valori dei livelli veri non li rompe |
| `tests/qa/` | Bot e test di QA: i file `test_*.gd` vengono eseguiti da `run.sh` |

## Partite automatiche

```sh
godot --headless --path game --script res://tools/play.gd -- \
    --bot=res://tests/qa/my_bot.gd --bot-args='{"main":"catapult"}' --seeds=1-100 --out=/tmp/results.jsonl
```

- Una riga JSON per partita: esito, durata, vichinghi rimasti, rune, bindrune, statistiche e `state_hash`.
- `--set=towers.spearman.cost=6` cambia un valore dei dati solo per quella esecuzione, e si può ripetere. `--data=CARTELLA` usa un'altra cartella di dati.
- `--difficulty=easy|medium|hard` sceglie la difficoltà (`medium` se manca). Per provarne i valori: `--set=levels.fjord_01.difficulties.easy.gold=22`.
- `--history` aggiunge le mosse, da ripetere con `Simulation.replay()`.
- Codice di uscita 0 se le partite sono state giocate, 1 se opzioni, dati o bot non sono validi.
- Le partite usano tutti i core. 100 livelli con il bot di esempio richiedono circa 7 secondi.

### Scrivere un bot

```gdscript
extends Bot

func start(simulation: Simulation) -> void:   # una volta, prima dell'inizio
	print(arguments)                            # contenuto di --bot-args

func act(simulation: Simulation) -> void:     # ogni mezzo secondo di gioco
	var moves: Array[Dictionary] = simulation.legal_moves()
	simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
```

Per i numeri casuali usa `rng` del bot, mai quello della simulazione. `legal_moves()` prova tutte le posizioni e costa circa un millisecondo: se sai già che mossa fare, chiama direttamente `apply`. Esempio completo in `tools/example_bot.gd`.

## Interfaccia della simulazione

```gdscript
var content := Content.load_default()          # content.errors è vuoto se i dati sono validi
var simulation := Simulation.new(content, "fjord_01", seed, {"difficulty": "hard"})   # medium se manca
```

| Metodo | Uso |
|---|---|
| `apply(comando)` | Esegue la mossa. Restituisce `""` oppure un codice di errore, senza cambiare nulla |
| `check(comando)` | Stessa risposta, senza eseguire |
| `legal_moves()` | Tutte le mosse accettate in questo momento |
| `step(n)` | Avanza di n passi da 1/20 di secondo. Pausa e velocità si ottengono chiamandolo di meno o di più |
| `take_events()` | Eventi dall'ultima chiamata |
| `routes()` | Percorsi possibili adesso, un elenco di caselle per ogni strada di ogni ingresso, anche di quelli ancora chiusi. Serve ai bot: al giocatore non si mostra (G-22) |
| `preview_raft(zattera, casella, rotazione)` | `error`, `cells`, `blocked` (caselle che impediscono la posa) e nuovo percorso `routes` |
| `cell_states(casella)` | Stati della casella: `burning`, `frozen`, `wet`, `steam`, `boiling_steam` |
| `build_cost(tipo)`, `upgrade_cost(torre)`, `sell_value(torre)`, `raft_cost(zattera)`, `next_wave()`, `guardian_of(tipo)` | Informazioni per decidere |
| `is_over()`, `is_won()`, `summary()` | Esito e statistiche; `left` sono i vichinghi all'inizio di ogni ondata e alla fine, `bosses` i boss con `notches`, `broken` e `ashore` |
| `state_hash()` | Impronta dello stato, per confrontare due esecuzioni |
| `history`, `Simulation.replay(...)` | Mosse accettate e loro ripetizione |

### Mosse

Le caselle sono `Vector2i` oppure `[x, y]`, con `[0, 0]` in alto a sinistra.

| Comando | Campi |
|---|---|
| `{"type": "build"}` | `tower`, `cell` |
| `{"type": "upgrade"}`, `{"type": "sell"}` | `cell` |
| `{"type": "place_raft"}` | `raft` (indice in `state.rafts`), `cell`, `rotation` (quarti di giro). Costa `bazaar.raft_prices` per la sua grandezza. Un posto vuoto vale `""` |
| `{"type": "pour"}` | `cell` della torre che beve la pozione in vendita (`state.potion`), anche durante l'ondata |
| `{"type": "choose_rune"}` | `choice` (0 o 1, dalla prima offerta in attesa): solo con il nodo Occhio di Odino |
| `{"type": "reroll"}` | nessuno. Cambia la runa della prossima ondata, con il nodo Ripensamento |
| `{"type": "inscribe"}` | `rune` e `cell` della torre: `rune_slots` incavi, tre. `slot` è facoltativo e sostituisce la runa già presente, che va persa |
| `{"type": "start_wave"}` | nessuno. Solo quando non resta nessun nemico, Guardiano compreso (D-045) |
| `{"type": "undo"}` | nessuno. Annulla l'ultima posa di torre o zattera, a costo zero. Non più possibile quando parte un'ondata, per una zattera posata durante un'ondata, quando la torre ha già sparato o dopo un'altra posa |

I codici di errore sono in `SimCommands.ERRORS`, con il testo per il giocatore in `error.<codice>`.

### Stato

`simulation.state` si legge e non si modifica. Campi principali: `hand` (torri di questa partita), `loadout`, `boons`, `rerolls`, `tick`, `phase` (`ready`, `spawning`, `clearing`, `intermission`, `won`, `lost`), `gold`, `vikings` (id rimasti), `waves_started`, `intermission_ticks`, `enemies`, `towers`, `tower_at`, `projectiles`, `zones`, `rafts` (forme in mano, per id; almeno una non supera `raft_small_cells` quadretti), `rafts_bought`, `unlocked` (torri acquistabili), `runes` (nella sacca), `planned_runes` (una per ondata), `offers`, `known_bindrunes`, `grid`, `stats`. I campi di nemici, torri, colpi e zone sono commentati in `enemy.gd`, `tower.gd`, `projectile.gd` e `zone.gd`.

Le posizioni sono in caselle: il centro di `[4, 0]` è `(4.5, 0.5)`.

### Eventi

Ogni evento ha `type` e `tick`.

| Evento | Campi |
|---|---|
| `wave_started`, `wave_cleared` | `wave`, `gold` |
| `enemy_spawned`, `enemy_killed` | `enemy`, `enemy_type`, `pos`; l'arrivo aggiunge `elite` (la runa che porta, o vuoto); la morte aggiunge `part`, `gold`, `source`, `tower_type`, `howls` (sta per ululare) |
| `enemy_leaked` | `enemy`, `enemy_type`, `pos`, `vikings` (id partiti), `left` |
| `shot_fired` | `tower`, `projectiles` (più di uno con Berkano), `target` |
| `impact` | `projectile`, `kind`, `generation`, `pos`, `hits` |
| `damage` | `enemy`, `amount`, `source`, `tower_type`, `runes`, `generation`, `pos` |
| `lightning` | `from`, `to`, `enemy`, `generation` |
| `status_applied` | `enemy`, `status` |
| `reaction` | `reaction`, `pos` |
| `frozen_burst` | `pos` |
| `zone_added`, `zone_removed` | `zone`, `kind`, `cell` |
| `tower_built`, `tower_upgraded`, `tower_sold` | dati della mossa |
| `raft_placed` | `raft` (id della forma), `cells`, `gold`, `melts` (è una lastra) |
| `placement_undone` | `raft` (vero se era una zattera), `gold` |
| `heal` | `enemy` (chi cura), `healed`, `places` |
| `blast`, `howl` | `enemy`, `pos`, `range`, `towers` (torri spente) |
| `spout` | `enemy`, `pos`: sta per riemergere |
| `posed`, `pose_broken` | `enemy`, `pos`; se la posa riesce, `flex` con gli stessi campi di `blast` |
| `entry_opened` | `entry`, `pos`: un ingresso si apre per la prossima ondata |
| `gnawing`, `raft_eaten` | `enemy`, `pos`, `cells` della zattera |
| `aiming`, `sliding`, `crashed` | `enemy`, `pos`; l'urto aggiunge `slab` (vero contro una lastra) |
| `visitor_left` | `enemy`, `enemy_type`, `pos`: è passato e se n'è andato |
| `viking_back`, `gift_gold` | `pos` e `viking`, `left` oppure `gold`: il dono della fenice |
| `dived`, `surfaced` | `enemy` (la testa, per un serpente), `pos` |
| `dodged`, `crust_hit` | `enemy`, `pos`; la crosta aggiunge `left` |
| `tower_struck`, `carried` | `from`, `to`, `enemy`: fulmine del Tonante contro una torre, danno in eccesso di Caccia selvaggia |
| `rune_taken` | `rune`, `tower`, `pos`: runa tornata nella sacca (Runa errante) |
| `rune_rerolled` | `rune` |
| `rune_found` | `rune`, `pos`: entra nella sacca |
| `pushed` | `enemy`, `pos`, `way` (verso), `by_water` (true con Laguz) |
| `raft_removed` | `cells`, `gold` |
| `ice_cracking`, `ice_melted`, `ice_formed` | le ultime due `cells` |
| `guardian_coming` | `enemy_type`, `tower_type` (vuoto per un boss) |
| `notch_broken` | `enemy`, `enemy_type`, `left` (tacche ancora intere), `pos` |
| `tower_unlocked` | `tower_type`, `pos` |
| `tower_wrapped`, `tower_freed` | `enemy`, `tower`, `pos`; la liberazione aggiunge `enemy_type` e `side` (da che lato usciva, zero sulla terra) |
| `rune_offered`, `rune_chosen`, `rune_inscribed`, `bindrune_discovered` | dati della runa |
| `match_ended` | `won`, `vikings` |

`source` vale `shot`, `shard`, `lightning`, `burning`, `bleeding`, `boiling_steam`, `cut` (un tentacolo tagliato, pagato da chi lo ha messo fuori) oppure l'id della reazione (`shatter`). La generazione è 1 per il colpo, 2 e 3 per ciò che ne deriva, 0 per il danno nel tempo. In `stats`, `damage_by_rune` somma il danno di tutto ciò che portava quella runa: un colpo con due rune conta per entrambe.

### Laboratorio

Per misurare torri, rune e nemici scelti a mano, senza ondate, oro o fine partita:

```gdscript
var lab := Laboratory.create(content, 1)
Laboratory.add_tower(lab, "spearman", Vector2i(4, 6), ["kenaz", "berkano"], 1)
Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 5.0), {"speed": 0.0, "hp": 1000.0})
lab.step(200)
```

## Regole della simulazione

- 20 passi al secondo. La grafica interpola le posizioni.
- **Catene:** ogni colpo di torre apre una `HitChain`. Il colpo è la generazione 1; schegge, salti e frantumi sono la successiva, fino a 3. In ogni generazione ciascun tipo di effetto colpisce un nemico al massimo una volta, quindi salti e schegge non si ostacolano (D-020). A 300 colpi attivi si scartano prima le generazioni più alte (`stats.dropped_projectiles`).
- **Fulmine** (`SimLightning`): dal nemico colpito al più vicino della stessa quota, un salto ogni due passi, misurando la distanza dall'ultimo colpito e mai due volte lo stesso. Chi è bagnato gli dà `wet_jumps` salti in più, una volta sola. I fulmini in corso sono in `state.bolts`.
- **Colpi `guided`** (Vedetta, schegge): raggiungono sempre il bersaglio, ma si perdono se muore prima. I colpi `lob` cadono dove il bersaglio era al momento del lancio.
- **Colpi `swoop`** (Picco dell'aquila): sono le picchiate delle aquile in `tower.eagles`, una per colpo della raffica. La torre riattacca quando sono tornate tutte. Con `prefers` sceglie prima i nemici di quel livello.
- **Colpi `pierce`** (Arpione): vanno dritti fino in fondo alla portata e colpiscono una volta ciascuno tutti quelli sulla traiettoria, larga `area` per lato. Il primo arretra anche di `drag` caselle, che si sommano a `push`. Salti e schegge delle rune partono dal primo. Quelli di una raffica partono affiancati e si incrociano sul bersaglio; con Raidho curvano fino a raggiungerlo.
- **Colpi `slap`** (Piccolo kraken): un'area attorno al bersaglio, senza niente in volo.
- **Colpi `nova`** (Ragnarok): `Tower.charge` sale da 0 a 1 in `cooldown` secondi, solo con qualcuno in vista; si conserva tra due ondate e quando la torre è spenta. Poi un anello attraversa tutta la mappa in `flight_time` e colpisce una volta ciascuno chi è in vista, a ogni quota (`SimCombat._spread`). La portata è infinita, quindi Ansuz accorcia la carica (`charge` in `runes.json`). Evento `charge_step` a ogni quinto. Il bianco è in `ImpactFeel.whiten` e copre tutto lo schermo, pannelli compresi, ma i tocchi passano: mai due a meno di 12 secondi, al 20% con le scosse spente.
- **`in_water`** nella torre: si posa in acqua con le regole di una zattera (`SimCommands.water_error`); la sua casella vale `SimGrid.TAKEN`, chiusa ma non è una zattera.
- **Sanguinamento:** si somma fino a `max_stacks` ferite piene. Lo apre solo la picchiata, non schegge e salti.
- **Serpente:** con `segments` un nemico è fatto di pezzi, ognuno un `Enemy` in `state.enemies` con `part` (`head`, `body`, `tail`) e `serpent` in comune. I pezzi seguono la scia della testa; la velocità è la media di quella che gli stati lasciano a ciascuno, più `haste` per ogni pezzo perso. L'arrivo della testa conta per tutto il serpente.
- **Guardiani:** il campo `guardian` di un'ondata. Arriva quando il resto dell'ondata è finito; la torre in `unlocks` si sblocca quando muore o tocca riva. `kin` è il nemico comune di cui riprende il suono.
- **Capacità dei nemici** (`SimAbilities`): `heal` cura i vicini di una parte della loro vita massima, mai chi cura; `blast` scatta quando la nave affonda e ferma le torri nel raggio (`tower.disabled_ticks`), non quando tocca riva. `howl` è l'ultimo ululato di chi viene sconfitto (D-062): dopo `pose` secondi ferma le torri entro `range` da dove è caduto, salvo che fosse congelato o stordito. Una torre che si riaccende, anche liberata da un tentacolo, non si può spegnere di nuovo per `awake_seconds` (`rules.json`, `Tower.awake_ticks`), da nessuno; chi è già spento non lo resta più a lungo.
- **Boss:** un `guardian` con `"boss": true` arriva come gli altri ma non porta torri e non entra nel sorteggio. La sua vita è divisa in tacche, una per ogni vichingo che porterebbe via (`Enemy.notches`, quelle intere in `vikings`): ogni tacca spezzata ne salva uno, e nessuna cura la ripara. `hp_factor` nel guardiano moltiplica la vita, oltre a quello dell'ondata. `speed_factor` ne cambia la velocità: serve ai nemici che arrivano anche da comuni, per Castoro, Tricheco e Kraken vale `speed` in `enemies.json`. L'annuncio è `enemy.<id>.coming`.
- **Tentacoli** (`SimTentacles`): un nemico con `grips` sta fermo accanto a una torre e la spegne (`tower.held_by`, `Tower.is_off()`) finché non è tagliato. Sceglie la più vicina, prima quelle su zattera, e solo se una torre libera può colpirlo: non si resta mai senza nulla da fare. Le torri mirano prima a lui. Se la torre è venduta se ne va. Può arrivare con un'ondata, come anteprima (se nessuna torre è adatta non arriva), o da un nemico con `limbs`: uno ogni `interval` secondi, al massimo `most` insieme, e ognuno che è tagliato gli costa `toll` della vita massima. Se chi li ha messi fuori muore o arriva a riva, spariscono.
- **Gesti dei nemici** (`SimActs`): uno alla volta, in `Enemy.act`; il disegno usa l'animazione con lo stesso nome (`pose`, `gnaw`, `aim`, `slide`, `stun`), se c'è con la direzione (`gnaw_down`).
  - `flex`: dopo `first` secondi la prima volta e `interval` le altre, quando una torre è entro `range`, si mette in posa e alla fine spegne quelle vicine per `duration`. Gelo e spinte annullano la posa.
  - `gnaws`: fa la strada più breve come se le zattere senza torri fossero acqua; davanti a una si ferma quei secondi e la mangia. Se nel frattempo ci si costruisce una torre, cerca un'altra strada.
  - `charge`: prende la mira e scivola dritto fino alla prima sponda o lastra, poi resta stordito. Parte solo se la corsa è di almeno due caselle e lo porta più vicino alla riva, quindi non va mai avanti e indietro per sempre. L'urto rompe subito la lastra e la sua torre va sott'acqua (`SimIce.strike`, evento `ice_melted`). Una runa di gelo la salva.
- **Visitatore** (`SimVisitor`): `visitor` nel livello dice chi, con che probabilità e tra quali ondate; l'ondata dipende solo dal seme (`state.visitor_wave`) e non è mai quella di un boss. L'anteprima la annuncia con una piuma (`Hud.coming`, campo `visitor`) e chi colpisce i volanti mira prima al visitatore, appena è sopra la mappa (`SimCombat.pick_target`). Chi ha `crosses` vola da un lato all'altro e se ne va. `gift` è ciò che lascia se abbattuto: un vichingo caduto torna, o `gold` monete se la ciurma è completa.
- **Chi non è in nessuna ondata** di nessun livello resta fuori dall'Edda (`Content.enemies_in_play`).
- **Nemici fuori dal comune:** `steady` ignora le spinte, `frozen_pace` è la quota di velocità che il gelo lascia, `wide` sceglie solo rotte che non passano mai tra due rive (o zattere) distanti una casella, finché ce n'è una.
- **Mira:** le torri non mirano a chi è ancora fuori dallo schermo.
- **Reazioni:** sono in `data/reactions.json`. Quelle con `consume` sostituiscono l'effetto normale dell'elemento, le altre si aggiungono.
- **Terza copia di una runa:** incisa a mano è rifiutata (`rune_at_max`). Se arriva da un Menhir non ha effetto e compare in `tower.ignored_runes`.

## Salvataggio

`user://save.json` contiene progressi e rubini (`progress.gd`), impostazioni (`settings.gd`) e partita in corso (`saved_match.gd`). Resta sul dispositivo.

- Il contenuto è un testo JSON accompagnato da versione e SHA-256. Si scrive un file provvisorio e poi lo si rinomina. Un file che non si legge diventa `save_damaged.json` e si riparte da zero. Se cambia la struttura, alzare `SaveGame.VERSION` e convertire la precedente.
- La partita in corso è seme più mosse: riaprendola si rigioca in silenzio (circa 0,2 s) e si confronta `state_hash`. Se i dati del gioco sono cambiati l'impronta non torna e la partita si scarta, mentre progressi e rubini restano.
- Si salva a ogni inizio ondata, a ogni perdita, alle offerte di rune e quando il gioco va in secondo piano.
- Ogni fusione aggiunge alla sua torre `fusion_damage` (in `rules.json`) del danno che ha con le rune: +100%, due fusioni +200% (D-053). Scheda ed Edda leggono il numero da lì.
- Rubini in `rules.json`, voce `rubies` (D-067): `Progress.finish` paga a ogni partita, vinta o persa, una parte per vichinghi, ondate completate e monete risparmiate, più la prima vittoria. Le monete valgono al massimo `at_most` rubini (D-073). Le monete di ciò che si vende (`SimState.resold`) si spendono per prime e non contano come risparmiate, altrimenti converrebbe vendere tutto prima della fine. `EndWindow` mostra le voci una alla volta.
- Se cambiano i prezzi di Yggdrasil si alza `SaveGame.TREE_SEASON` e si scrivono i vecchi in `WorldTree.OLD_COSTS`: i nodi e i rubini da spendere restano.
- Ordine dei livelli in `voyage.json`: quelli senza file compaiono come "in arrivo".

## Aggiungere contenuti

Una torre, un nemico, una runa, una bindrune, una zattera o un livello con effetti già esistenti richiedono solo una voce nei dati e i testi in `strings.csv`. I tipi di effetto disponibili sono in `src/content/content_specs.gd`; un effetto nuovo va aggiunto anche in `src/sim/`.

Ogni livello dichiara `towers` (sbloccate dall'inizio) e i Guardiani che portano le altre. La griglia prende le misure dalla mappa, fino a 16x24 caselle; l'interfaccia è pensata per 11x15.

**Mappe:** `godot --headless --path game --script res://tools/straits.gd -- [LIVELLO o FILE]` dà i passi di ogni rotta e i posti in cui una zattera da 1 o 2 caselle allunga il giro (`--least=0.3`). Nei livelli 1 e 2 ogni barriera ha uno stretto vicino e un'apertura lontana (G-29).

**Difficoltà:** ogni livello descrive il medio; in `difficulties` si scrive solo ciò che cambia: `gold`, `hp_factor` (moltiplica la vita di ogni ondata), `thin_groups_from` (i gruppi da quel numero in su perdono un nemico), `final_waves` (sostituisce altrettante ondate alla fine), `shape` (la forma di `data/shapes.json`, comune a più livelli: vita di ogni ondata e gruppi più piccoli in alcune), `guardians` (Guardiani o boss al posto di quelli della loro `wave`, da 1) e `late_hp` (moltiplica la vita di altrettante ondate alla fine, lasciando uguale quella dei boss). `Difficulty.apply` ne ricava il livello completo, che la simulazione legge in `state.level`.

Nelle mappe: `.` acqua, `E` ingresso, `S` approdo, `R` roccia edificabile, `X` scogliera, `P` acque profonde.

**Ingressi e approdi (D-061, `SimEntries`):** una mappa può avere più `E`, sulla prima riga o sui lati, contate riga per riga da sinistra; `entry_waves` dice da quale ondata si apre ciascuna (vuoto = tutte subito). I gruppi di barche si dividono a turno tra gli ingressi aperti, in un ordine deciso dal seme che comincia da quello appena aperto; un gruppo con `follows` entra dietro alle barche del gruppo prima, dallo stesso ingresso, e il suo `delay` conta dall'ultima di loro; un guardiano ne ha uno suo, largo se il nemico è `wide`. `SimEntries.next_in_use` è ciò che il giocatore vede prima dell'ondata. Ogni ingresso deve sempre avere una strada, anche se è chiuso. Più `S` vicine sono un solo approdo; approdi separati hanno percorsi propri. Nessuna casella deve permettere a una torre di raggio 2,5 di coprire tutte le strade di due ingressi: lo controlla `test_no_spot_covers_every_way`, e `tools/straits.gd` misura percorsi e stretti.

**Acque profonde:** si attraversano come le altre, ma le zattere non ci si posano (`raft_on_deep`). Chi ha `dive`, nei dati del nemico o dell'élite, lì resta sempre sotto, anche con il vapore, e riemerge appena ne esce (`SimDiving`).

**Posa con due tocchi (U-04):** un tocco su una carta la mette in `Battle.chosen` e il campo mostra dove può andare (`Placement.open_cells`); un tocco sul campo la posa solo se la casella esatta sotto il dito va bene (`Placement.land`), altrimenti annulla. Il pezzo si vede appena il dito si appoggia e si posa quando si alza. Una zattera si gira dal secondo tocco sulla carta.

**Testo grande (U-05):** una scelta nella pausa (`Settings`, voce `large`), letta da `UiKit.is_large`. Cambia solo le frasi: chi scrive un paragrafo usa `UiKit.paragraph` o `UiKit.set_words`, conta le righe con `UiKit.line_count` e le moltiplica per `UiKit.row()`, mai per un numero fisso. Se il testo non ci sta, `InfoPanel` sale sulla spiaggia insieme alla X e `EddaPage` toglie altezza alla scena. `test_large_text.gd` controlla carte, finestre, fumetti, avvisi, Edda e albero in italiano e in inglese. Per vederlo: `shoot.gd` con il passo `large:1`.

**Tocchi a caso:** `test_random_touches.gd` tocca lo schermo senza criterio, sempre allo stesso modo, e controlla che non ci siano errori e che un pulsante riporti sempre al gioco.

**Tutorial (G-14):** `Lessons` ricorda nel salvataggio i gesti già fatti e se la prima partita è finita; `Tutorial` sceglie quale suggerire (`QUIET` e `THINKING` sono le attese senza tocchi, `PATIENCE` in quante pause un suggerimento ignorato torna); `TutorialHand` mostra angoli, mano e frase (`tutorial.*` in `story.csv`) e non prende tocchi. Nella partita con l'opzione `tutorial` le ondate con una runa sono le solite, ma fino alla 7 ogni runa si fonde con la precedente (`SimRunes.plan`). "Rivedi il tutorial" nella pausa lo riaccende in qualunque partita, fino alla fine di quella.

**Schermate prima della partita:** `Main` passa dal menù (`TitleScreen`) a livelli (`LevelsScreen`, una `LevelPage` ciascuno, con l'illustrazione `view` del livello), Yggdrasil (`YggdrasilScreen`) ed Edda perduta (`EddaScreen` è il libro, `EddaIndex` e `EddaPage` le pagine, `EddaScene` la scena animata; `Seen` ricorda le voci viste). `Swipe` distingue uno scorrimento da un tocco. Pannelli e finestre della battaglia stanno in `BattlePanels`. Un tocco sul nome della versione apre `NewsWindow`, che legge `changelog.json` (lo scrive GM, il primo elemento è la versione attuale; `pages.yml` si ferma se non è l'animale che si pubblica). Con `shoot.gd --title=1` i passi `marks:`, `seen:`, `nodes:` e `unlock:` portano in fretta alle schermate.

**Spinte:** Laguz e il Corno di guerra rimandano i nemici indietro lungo la loro rotta (`SimMovement.push`, valori in `rules.json`, `push`). Come per il gelo, ogni spinta sullo stesso nemico è più corta e tra due spinte c'è una pausa, quindi nessuno resta bloccato per sempre. Le barche grandi si spostano di meno, i serpenti non si spostano. Il Corno (`delivery: wave`) colpisce tutti nel raggio con un anello. Una spinta che arriva durante la pausa aspetta (`Enemy.push_next`, resta la più forte) e parte appena finisce, così una torre più veloce non spinge mai meno.

**Yggdrasil:** i nodi sono in `data/yggdrasil.json`: ramo, prezzo di ogni grado ed effetto (tipi in `ContentSpecs._node`). Torri e rune nominate da un nodo non sono disponibili dall'inizio. `WorldTree` compra e riassegna, `Loadout` è ciò che la partita riceve (`nodes`, `first_rune`) e `Boons` gli effetti pronti per le regole. La partita in corso conserva la propria copia. Per le prove: `play.gd --loadout=all` oppure un oggetto JSON.

**Schermata di Yggdrasil:** `YggdrasilScreen` (schermata, nodi, pulsanti), `PanZoom` (trascinare e ingrandire con una o due dita, mouse e rotella; `has_moved` dice a chi risponde a un tocco che il dito si è mosso), `TreeBranches` (posizioni, rami e crescita), `TreePanel` (Ratatoskr, testo e acquisto). Un nodo comprato resta anche se il suo ramo ora parte da un altro nodo (`WorldTree.is_known`). Stagioni dell'albero: vedi Salvataggio; per le più vecchie della 3 tornano tutti i rubini. Se un premio cresce, chi ha già vinto riceve la differenza una volta sola (`Progress.settle`).

**Bazar (D-063, `SimBazaar`, `bazaar` in `rules.json`):** `state.rafts` sono i posti in vendita. Cambiano tutti a fine ondata (evento `bazaar_changed`) e uno comprato resta `""` fino ad allora. `raft_weights` dice quanto spesso esce ogni grandezza, sempre con al massimo `raft_same_max` forme uguali e almeno una piccola. `same_type_price` è quanto costa in più una torre per ognuna dello stesso tipo in campo; il rimborso parte da `Tower.invested`.

**Pozioni (`SimPotions`, `data/potions.json`):** al massimo una per round, nell'ultimo posto, da `potions.first_wave` con probabilità `potions.chance`. Finisce in `Tower.potion` e dura le ondate scritte in `waves` (la prima è quella in corso o in arrivo); nell'ultima il segno sulla torre sfuma piano e ritorna (`ActorsView.potion_tint`). Effetti: `haste` (cadenza), `reach` (caselle di portata), `steady` (nessuno la spegne; se è spenta o avvolta si libera; evento `tower_unmoved`), `rune` (una runa oltre gli incavi, `SimPotions.runes_of`). `SimPotions.profile_of` è il colpo della torre con tutto ciò che ha. Si annulla solo prima dell'ondata; se non servirebbe a niente non si può versare.

**Battaglia libera (D-067, `SimTraffic`):** durante l'ondata si compra e si posa tutto. Zattere, lastre e torri in acqua non vanno su una casella dove c'è una barca o sta entrando (`enemy_in_the_way`), né dove lascerebbero un ingresso o una barca senza strada (`raft_blocks_path`). Chi trova chiusa la propria strada prende la più corta; gli altri tengono la loro. Chi vola non conta. Ogni nuovo ostacolo in acqua deve chiamare `SimTraffic.turn_away`.

**Lastre di ghiaccio (D-052):** in un livello con `raft_waves` le zattere sono lastre (`SimIce`): intere per quel numero di ondate, acqua per `raft_melted_waves`, poi si riformano nello stesso posto, e così via. Il cambio avviene a fine ondata, a campo vuoto; per una lastra posata durante un'ondata, quella in corso non conta. `simulation.raft_waves_left(cell)` dice quante ondate mancano al cambio, `simulation.is_melted(cell)` se ora è acqua. Una torre su una lastra sciolta è spenta (`Tower.sunk`, `is_off()`) e torna com'era. `grid.raft` contiene solo le lastre intere, `grid.melted` le altre; per posarne una nuova contano tutte come intere (`with_every_raft`). Il conto è fermo finché su una lastra intera c'è una torre con una runa di gelo.
