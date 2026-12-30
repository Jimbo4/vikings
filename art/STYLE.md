# Stile grafico

Schermata di riferimento: `uv run pix scene battle` (sorgente `scenes/battle.toml`). È composta solo con gli sprite veri, disegnati come dovrà fare il gioco. `uv run pix compare battle` la affianca alla prima versione.

**In una frase:** forme grandi e piatte, pochi colori, contorno netto, umorismo nelle facce.

## Prospettiva (D-038, in attesa del via)

**Una sola camera: alta, frontale, a 45 gradi.** Esempi: `uv run pix scene view45`, bozze in `sprites/draft`. Gli altri sprite sono ancora da rifare.

- **Ogni cosa è un solido con due facce.** Prima si disegna la faccia superiore vista dall'alto, poi la stessa sagoma scesa di N px: la parte che spunta sotto è il davanti. Mai un profilo, mai una punta: anche la roccia più alta ha una cima piana.
- **Chiaro sopra, scuro davanti.** Sopra il tono chiaro del materiale, davanti quello scuro. Le sfaccettature rivolte a destra sono ancora più scure.
- Il terreno non si accorcia: una casella resta 24x24. Gli oggetti sì: un cerchio diventa un'ellisse alta circa 0,6 volte la larghezza.
- **Ombra** piatta sotto l'oggetto, centrata, 2-3 px più larga e più bassa della base. Chi vola l'ha staccata. In acqua, al suo posto, un'ellisse di schiuma.

| Famiglia | Faccia superiore | Davanti |
|---|---|---|
| Ghiaccio | tutta la casella | 4 px |
| Zattera | tutta la casella | 6 px |
| Terra | tutta la casella | 9 px |
| Massiccio | cima piana, almeno metà dell'altezza | 12-20 px |
| Torre | piano largo 20-24 e profondo 12-14; chi combatte ci sta **sopra**, piedi compresi | 9-16 px, qui si vedono le rune incise |
| Barca | bordo, parete interna, ponte con l'equipaggio; la vela sta dietro e non copre il ponte | scafo di 6-8 px |
| Chi nuota | dorso o testa dall'alto | circa un terzo, poi schiuma |
| Chi vola | schiena e ali aperte; la testa si china verso chi guarda | solo muso e becco |
| Persone | cappello o capelli | viso e corpo, come oggi |

## Semplicità

Le regole segnate con ✓ sono controllate da `pix check`.

- ✓ Massimo **2 toni per materiale** in ogni parte di uno sprite, più il contorno.
- ✓ Nessun dettaglio più piccolo di **2x2 px**, salvo gli occhi (1x2).
- ✓ Massimo 14 colori per sprite.
- Niente trama: erba, sabbia, roccia e legno sono campiture piatte. Niente puntini, venature, chiodi, retinature.
- Se togliendo un dettaglio il soggetto si riconosce ancora, il dettaglio va tolto.

## Dimensioni

**Una sola densità di pixel:** un pixel di sprite è un pixel dello schermo base, sempre. Mai ingrandire o ridurre uno sprite, nemmeno nelle carte o nelle icone: se serve più piccolo si ridisegna. L'unica trasformazione ammessa è ruotare i colpi sulla griglia a bassa risoluzione.

Le classi sono in `sizes.toml`. Le misure comprendono il contorno ma non ombra, scia e oggetti sottili.

| Classe | Largo x alto (px) | Chi |
|---|---|---|
| `person` | 10-14 x 16 | Vichinghi, vedetta, rematore |
| `small` | 20-28 x 24-36 | Torri, barchino |
| `flyer` | 24-32 x 12-24 | Corvo |
| `large` | 32-40 x 32-40 | Nave scudata |
| `large_flyer` | 42-58 x 20-40 | Drago di Hel |
| `segment` | 18-30 x 15-26 | Un pezzo del serpente, circa una casella |
| `boss` | 56-96 x 56-96 | Boss |

- ✓ Torri, nemici e vichinghi dichiarano `size_class` e devono starci dentro.
- ✓ **Una persona è alta uguale ovunque**, riva, torre o barca: testa 8x7, corpo 8x5, gambe 6x2, prese da `sprites/_people.toml`. Cappelli e armi si aggiungono sopra e non contano.
- Casella 24x24. Runa 13x13. Una torre ha la base dentro la casella e la parte alta copre quella dietro.

## Tavolozza

29 colori pieni più un'ombra, in `palette.toml`; `uv run pix palette` la mostra. Lo strumento rifiuta le lettere sconosciute. Ogni gruppo del file è un materiale.

| Gruppo | Uso | Regola |
|---|---|---|
| Acqua | Sfondo | Blu medio, poche onde larghe |
| Verde | Roccia edificabile, Berkano | Cima verde = si può costruire |
| Pietra | Scogliere, Menhir, metallo | Montagne scure e innevate = non si può costruire |
| Legno chiaro | Zattere, torri | È il colore della nostra parte |
| Rosso e legno scuro | Vele e scafi nemici | È il colore dei nemici galleggianti |
| Verde di Hel | Occhi dei nemici | Nessun alleato li ha |
| Oro | Monete, costi, selezione, bindrune | Attira l'occhio: usarlo poco |
| Blu acceso | Pulsanti | Si tocca |

## Luce, contorno, ombra

- Luce da sinistra: tono chiaro a sinistra o in alto, tono scuro a destra o in basso, con un confine netto.
- ✓ Contorno `ink` di 1 px, continuo intorno a ogni soggetto e tra le parti che si sovrappongono.
- Fuoco: bordo `red_2`, non `ink`. Schiuma, ghiaccio e scintille: nessun contorno scuro.
- Ombra piatta `shadow` sotto i piedi. Volanti e massi in volo hanno l'ombra staccata: è così che si riconosce la quota.
- Niente sfumature, antialiasing o sfocature. L'unica trasparenza è l'ombra.

## Leggibilità

- Ogni torre, nemico e vichingo si riconosce dalla **sagoma**. Prova: `--grey` e `--scale 1`.
- Informazione mai affidata al solo colore: forma del segno per le rune, angoli chiari per le caselle libere, ombra per la quota.
- Lo sfondo non compete: poche onde larghe, terreni a tinta piatta.
- Nessun testo nelle immagini degli sprite.

## Terreno

- `skerry`, `shore`, `scree` e `coast` usano una **griglia doppia**: caselle sfalsate di 12 px in entrambe le direzioni, scelte guardando le quattro celle intorno. Indice: 1 alto a sinistra, 2 alto a destra, 4 basso a sinistra, 8 basso a destra.
- `raft` sta sulla griglia normale. Indice: 1 su, 2 destra, 4 giù, 8 sinistra, se il pezzo continua da quella parte.
- **Montagne:** poche e grandi, ognuna con una sola macchia di neve. `mountain_3x2`, `mountain_2x2` e `mountain_2x1` coprono un blocco di celle, `cliff` una sola; il pivot è il centro del blocco. `Scene.mountains` in `pix/scene.py` è il riferimento per scegliere i blocchi. Si disegnano dall'alto in basso sopra `scree`.
- **Lastre di ghiaccio** (`tiles/floe`, scena `ice`): una per casella sulla griglia normale, contorno `ink` perché sono solide; il ghiaccio passeggero (`zone_frozen`) non ce l'ha. Tre forme, `<stato>_1..3`, scelte da riga e colonna e poi sempre la stessa: `whole`, `crack` (due avvisi), `melt`, `trace` (dove tornerà), `form`. Niente `coast` intorno.
- Ordine: `water`, `coast` intorno a tutto ciò che non è acqua, terreni, zattere, segni a terra, oggetti ordinati per y, effetti, interfaccia.

## Colpi a strati

`uv run pix scene shots` mostra le combinazioni. Tutti gli sprite in `projectiles` hanno stesso formato e stesso pivot, puntano a destra e si ruotano sulla griglia a bassa risoluzione.

Ordine dal fondo: `layer_laguz` (l'onda spinta davanti al colpo), `layer_kenaz`, `layer_isa`, `layer_thurisaz`, **corpo** (`arrow`, `boulder`, `ember`), `layer_hagalaz`. Berkano non è uno strato: sono tre colpi completi, aperti di 22 gradi. Kenaz + Berkano mostra quindi tre colpi infuocati senza disegni nuovi. La funzione `Scene.shot` in `pix/scene.py` è il riferimento.

**Fotogramma iniziale:** ogni colpo parte da un fotogramma scelto dal proprio identificativo, non dal tempo. Così due colpi vicini non mostrano mai scariche parallele uguali (D-006).

**Corno di guerra:** non lancia colpi. `effects/horn_wave` (160x160, scena `new_towers`) è bianca e si apre di 9 px a fotogramma, da 16 a 70 px di raggio: il gioco si ferma al fotogramma della portata e la tinge con la prima runa (Kenaz `i`, Isa `e`, Thurisaz `y`, Hagalaz `3`, Laguz `M`). Mai ingrandirla.

## Rune e bindrune (D-006)

- Una runa è un segno su pietra quadrata. Non si ruota, non si specchia e non si sovrappone mai a un'altra.
- Una bindrune è un **disegno fisso** su ottagono d'oro: una scena, non un intreccio di segni. Niente aste con rami, stelle a sei punte, croci uncinate o saette doppie.
- Laguz non si specchia mai: accanto alla sua copia specchiata ricrea Tiwaz.
- Hagalaz si mostra solo dritta: ruotata sembra una Z. Vale anche per animazioni e annunci.
- Vapore e fulmini: mai due fili affiancati, mai uno zigzag che possa sembrare una S.
- Ogni simbolo nuovo si controlla con `uv run pix symbols` e passa da QA prima di entrare nel gioco.

## Interfaccia

Minimale (D-021). Riferimento: le scene `battle`, `battle_compact`, `battle_rune`, `battle_rune_odin` e `battle_tower`.

- **Piani:** uno solo, scuro (`k`), sopra e sotto il campo. `ui/plane` è bianco e si tinge: `k` fondo, `1` scelta corrente e azioni secondarie, `j` azione principale. Mai bordi, mai un riquadro dentro un altro.
- **Sull'oro** testo e simboli sono piatti e scuri (`K`), senza contorno.
- **Oro** solo per l'azione che conta: prossima ondata, potenziamento, slot dove posare la runa scelta.
- **Zattere:** `ui/raft_<id>`, un quadretto per casella, mai ridimensionate.
- **Torri:** lo sprite del gioco in piedi sul pannello. Prezzo e `runes_small` sotto la torre. Se costa troppo si attenua tutto: opacità 35%.
- **Trascinamento:** chi si trascina resta attenuato al suo posto. L'anteprima sta due caselle sopra il dito, agganciata alla casella valida più vicina. Torre: `cell_mark` sulle caselle libere, `cell_ok` su quella scelta, cerchio della portata. Zattera: `cell_ok` su ogni quadretto, oppure `cell_no` (rosso con croce) solo sui quadretti che impediscono la posa e `cell_mark` sugli altri; se il pezzo chiuderebbe ogni passaggio, `cell_no` su tutti.
- **Torri da conquistare:** `ui/locked_<torre>` sui piedi della torre vera, `ui/lock` in basso a destra (+13, -5), sotto `ui/wave` e il numero dell'ondata del Guardiano.
- **Scelta del livello** (`levels`, `levels_compact`): carta nautica, `stops/paper` ripetuta. Una tappa aperta è a colori (`stops/<livello>`), una chiusa è uno schizzo (`_closed`) con `ui/lock` e "In arrivo". `stops/here` saltella sulla tappa scelta; sotto, una `ui/won` per difficoltà, tinta `o` se manca. Rotta: `stops/dot` tinta `o`.
- **Difficoltà:** `ui/level_easy|medium|hard`, una, due, tre fiammelle: si contano. Sul pulsante d'oro l'animazione `on_gold`, senza tinta. Oro solo sulla prossima da vincere.
- **Premi:** `ui/won` vittoria e `ui/feat` impresa, una riga ciascuno; se mancano sono al 35% con i rubini accanto, se ottenuti a colori e senza numero.
- **Fine livello** (`end_win`, `end_loss`): fascia con titolo `saga` a scala 2, la riva resta visibile con i vichinghi salvi in `cheer`. I `ui/ruby_large` arrivano uno alla volta (`shine`) accanto al loro motivo.
- **Annulla:** `ui/undo`, visibile solo quando c'è qualcosa da annullare.
- **Scelta della runa:** `runes_large` e, sotto le torri, `runes` con `ui/slot`. Il nome di una fusione compare solo se già scoperta, altrimenti "???".
- **Menù** (`menu`, `menu_compact`): logo sul fiordo, vichinghi a riva. Oro a tutta larghezza per `Livelli`, oppure `Continua` se c'è una partita sospesa; le altre scelte sono piani `1`. Accanto a Yggdrasil i rubini da spendere.
- **Enciclopedia** (`encyclopedia_towers`, `_monsters`, `_runes` e `_compact`): ogni famiglia nel suo ambiente, torri sulla terra, mostri in mare, rune sulla pietra. Una pagina per scheda, senza scorrere. Mai visto: sprite in tinta piatta (`1` sulla terra, `L` in mare) e "???" in `3`; per rune e bindrune una sagoma vuota `k` con "?", mai il segno. Schede in basso, vicino al pollice; in alto a destra i visti sul totale.
- **Voce** (`entry_tower`, `entry_monster`, `entry_rune` e `_compact`): sopra la cosa vera in azione, a grandezza naturale; frecce ai lati per la voce vicina già vista. Sotto: nome, numeri a destra, quote con simbolo e parola, descrizione, fino a tre righe `+` e `-`, riga ironica in `q`. Per una runa, le sue fusioni scoperte.
- **Quote:** `layer_water`, `layer_air`, `layer_deep`, larghe 9 px, una ogni 11.
- **Sacca** (`view45`, `view45_compact`): tra zattere e pulsante d'oro, tre pile da toccare; Annulla sta nell'angolo della scogliera.
- **Yggdrasil** (`yggdrasil`, `yggdrasil_compact`): `tree/yggdrasil` è un quadro fisso 270x352, i centri dei nodi sono in `sprites/tree/yggdrasil.toml` (`params.nodes`). Sopra si continua con `U`, sotto con `L`. Un nodo, dal fondo: `leaves_<regno>` se comprato (`grow` all'acquisto), `chosen` se scelto, `node` (`idle`, `owned`, `closed`), `node_<id>`, `ui/lock` in basso a destra (+10, +8) se chiuso. Prezzo 18 px sotto il centro, 24 se ci sono le foglie; spento se mancano rubini. Due puntini in alto per i nodi a 2 gradi.
- **Ratatoskr:** `tree/ratatoskr`, `talk` mentre appare il testo. Effetto in `6`, battuta in `q`.
- **Abitanti** (`yggdrasil_full`), quando tutti i nodi di un regno sono comprati: `tree/guest_eagle` in (240, 77), `guest_deer` in (15, 248), `guest_dragon` in (135, 352), coordinate del quadro.
- **Mano** (`hand`, `hand_compact`): le torri scelte stanno sulle zattere sotto `ui/enemy_<guardiano>` e l'ondata, le altre a riva. Si trascinano come in partita.
- **Caratteri:** `fonts/saga` per titoli e numeri (solo maiuscole: passare il testo in maiuscolo), `fonts/skald` per le frasi. Sempre a dimensione 12 o multipli interi. `_outline` ha già il contorno `ink`; la versione liscia serve sul bianco del fumetto.
- **Fumetto:** `ui/plane` senza tinta, `ui/tail` sotto, testo `skald` color `K`.
- Aree da toccare di almeno 31x31 px (base 270 px) anche quando il simbolo è più piccolo.
- I tre colpi di Berkano partono già aperti: 22 gradi e almeno 34 px dalla torre, così si contano.

### Gruppo S (D-042, in attesa del via)

Dove dice altro rispetto alle righe sopra, vale questo. Ogni scena ha la versione `_compact` a 480; le misure esatte sono nei file delle scene.

- **Campo:** niente in alto. Le scogliere continuano sopra la mappa, sotto la tacca. A 480 la riva è alta 26 px e il pannello 94; a 585 sono 64 e 131, con 6 px in più tra le righe.
- **Pannello** (`panel`), tre righe: vichinghi, oro, ondata, velocità, pausa e, sopra il pulsante d'oro, chi arriva (`enemy_*`, numero in basso a destra, runa dell'élite in basso a sinistra); zattere, sacca, prossima ondata; cinque torri larghe 54 px, prezzo e quote a destra dello sprite. Torre non estratta: piano `1` con "?" e l'ondata accanto. Zattere al 35% finché non c'è una torre.
- **Spiegazione** (`panel_tower`): prende il posto del pannello, mai del fiordo. **Pausa** (`panel_pause`): sale di più, perché il gioco è fermo; ogni simbolo ha la sua parola e lo stato è scritto (Sì, No).
- **Ciurma:** gruppi di 3, 1, 2, 1 e 3 su più file, mai alla stessa altezza. Pose `sit`, `back`, `sit_back` in `draft/crew_*`: di spalle si vede la nuca e l'arma passa a sinistra.
- **Storia** (`intro`): fumetto con il nome in `saga` color `L`, `talk` per chi parla, freccia per andare avanti.
- **Livelli** (`level_cards`, `level_cards_next`): schede larghe 230 px, distanti 8. La vicina spunta in ombra, un velo `~`; quella chiusa è in ombra tutta. Tre difficoltà, un solo numero di rubini ciascuna, oro sulla prossima da vincere.
- **Yggdrasil** (`tree_1`, `tree_2`, `tree_3`): fondo `K` con qualche stella. Linea piena `f` tra nodi comprati, punti `M` ogni 6 px verso quelli da comprare; gli altri non si vedono. Il nodo scelto non ripete il prezzo, che è sul pulsante. Ratatoskr sta dietro il bordo, `paws` davanti.
- **Edda** (`edda_index`, `edda_tower`, `edda_monster`, `edda_torn`): `page` a nove parti sopra due `page_under`, copertina `x`. Testo `K`, secondario `n`, titoli `x`, senza contorno. Mai visto: buco `p` con "?" nell'indice, `page_torn` al posto della pagina.
- **Pagina che gira** (`edda_turn_1`-`4`): `page_fold`, alta come il libro, corre da destra a sinistra larga 34, 58, 66, 40 px. A sinistra della sua metà resta la pagina vecchia, a destra c'è già la nuova.

## I dieci vichinghi

| ID | Nome | Si riconosce da |
|---|---|---|
| `viking_01` | Astrid Mezzelmo | Elmo che copre gli occhi, trecce, spada |
| `viking_02` | Bjarni il Puntuale | Elmo a punta, barba gialla, alabarda |
| `viking_03` | Dagny Dueasce | Capelli biondi, tunica blu, due asce |
| `viking_04` | Eskil il Silenzioso | Calvo, barba rossa, martello |
| `viking_05` | Frida Abbracciaorsi | Pelle d'orso con le orecchie, clava |
| `viking_06` | Gunnar il Modesto | Cresta rossa, due pugnali |
| `viking_07` | Helga Maldimare | Faccia verde, capelli rossi, lancia, scudo |
| `viking_08` | Ivar Toccavaame | Cappello verde con piuma, corno |
| `viking_09` | Ketil il Vecchio | Elmo con le corna, barba bianca, ascia |
| `viking_10` | Runa Ultimaparola | Chignon bianco, vestito viola, padella |

Animazioni comuni: `idle` (batte il piede), `talk` (dice una battuta: in ciclo finché c'è il fumetto), `cheer` (esulta), `charge` (corre), `leap` (salta sul nemico; senza ombra, la traiettoria la dà il gioco). Mentre urlano gli occhi restano staccati dalla bocca.

Il verde della faccia di Helga (`sick`) è spento e serve solo a lei; quello acceso (`hel`) è solo dei nemici.
