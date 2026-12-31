# Stile grafico

Schermate di riferimento: `uv run pix scene world_spring`, `world_winter`, `world_volcano` (i tre livelli) e `battle` (élite, runa che cade, colpi). Sono composte solo con gli sprite veri, disegnati come deve fare il gioco.

**In una frase:** forme grandi e piatte, pochi colori, contorno netto, umorismo nelle facce.

## Prospettiva (D-043)

**Una sola camera: alta, frontale, a 45 gradi.** Esempi: `uv run pix scene world_spring` e `world_winter`.

- **Ogni cosa è un solido con due facce.** Prima si disegna la faccia superiore vista dall'alto, poi la stessa sagoma scesa di N px: la parte che spunta sotto è il davanti. Mai un profilo, mai una punta: anche la roccia più alta ha una cima piana.
- **Chiaro sopra, scuro davanti.** Sopra il tono chiaro del materiale, davanti quello scuro. Le sfaccettature rivolte a destra sono ancora più scure.
- Il terreno non si accorcia: una casella resta quadrata, 32x32. Gli oggetti sì: un cerchio diventa un'ellisse alta circa 0,6 volte la larghezza.
- **Ombra** piatta sotto l'oggetto, centrata, 2-3 px più larga e più bassa della base. Chi vola l'ha staccata. In acqua, al suo posto, un'ellisse di schiuma.

| Famiglia | Faccia superiore | Davanti |
|---|---|---|
| Lastra di ghiaccio | tutta la casella | 6 px |
| Zattera | tutta la casella | 6 px |
| Terra | tutta la casella, a tinta piatta | 12-14 px |
| Riva | sabbia, con 4 px bagnati verso il mare | nessuno: scende in acqua, senza contorno |
| Massiccio | cima piana, almeno metà dell'altezza | 12-20 px |
| Torre | piano largo 20-24 e profondo 12-14; chi combatte ci sta **sopra**, piedi compresi | 9-16 px, qui si vedono le rune incise |
| Gradi delle torri | 1 materiale semplice, 2 pietra e bandiera blu, 3 bordo viola e bandiera a punta, 4 bordo d'oro | come sopra |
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

**Una sola densità di pixel:** un pixel di sprite è un pixel dello schermo base, sempre; nel campo un pixel vale 3/4 di quelli dell'interfaccia, per tutto allo stesso modo. Mai ingrandire o ridurre uno sprite, nemmeno nelle carte o nelle icone: se serve più piccolo si ridisegna. L'unica trasformazione ammessa è ruotare i colpi sulla griglia a bassa risoluzione.

Le classi sono in `sizes.toml`. Le misure comprendono il contorno ma non ombra, scia e oggetti sottili.

| Classe | Largo x alto (px) | Chi |
|---|---|---|
| `person` | 10-14 x 16 | Vichinghi, vedetta, rematore |
| `small` | 20-28 x 24-32 | Torri |
| `boat` | 20-28 x 24-32 | Barchino |
| `swimmer` | 16-28 x 13-22 | Draugr |
| `flyer` | 18-28 x 12-28 | Corvo |
| `ship` | 26-36 x 28-48 | Nave scudata, barca dello sciamano, brulotto |
| `large_flyer` | 26-36 x 16-44 | Drago di Hel |
| `segment` | 16-32 x 13-34 | Un pezzo del serpente, circa una casella |
| `guardian` | 44-94 x 34-84 | Guardiani |
| `boss` | 60-100 x 50-90 | Kraken |

- ✓ Torri, nemici e vichinghi dichiarano `size_class` e devono starci dentro.
- ✓ **Una persona è alta uguale ovunque**, riva, torre o barca: testa 8x7, corpo 8x5, gambe 6x2, prese da `sprites/_people.toml`. Cappelli e armi si aggiungono sopra e non contano.
- Casella 32x32 (A-08). Runa 13x13. Una torre ha la base dentro la casella e la parte alta copre quella dietro.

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
- **Ali:** bordo liscio e chiaro davanti, nel verso del volo; piume o membrana frastagliate dietro, dalla parte della coda, in ogni direzione. Verso chi guarda si riusa l'ala di `up` con `"upend"`.
- Niente sfumature, antialiasing o sfocature. L'unica trasparenza è l'ombra.

## Leggibilità

- Ogni torre, nemico e vichingo si riconosce dalla **sagoma**. Prova: `--grey` e `--scale 1`.
- Informazione mai affidata al solo colore: forma del segno per le rune, angoli chiari per le caselle libere, ombra per la quota.
- Lo sfondo non compete: poche onde larghe, terreni a tinta piatta.
- Nessun testo nelle immagini degli sprite.

## Terreno e mondi (D-048)

Un mondo per livello: `spring`, `winter`, `volcano`, con gli stessi nomi di file. Scene: `world_spring`, `world_winter`, `world_volcano` (solo campo, a grandezza piena). Codice: `pix/world.py`, `pix/gen/{worlds,heights,slabs,shores}.py`.

- Caselle da 32 px, mostrate a 3/4 della scala dell'interfaccia: sullo schermo occupano quanto prima. La terra si disegna 6 px più in basso delle sue caselle (`DROP`): il davanti sporge sull'acqua e la casella resta libera.
- `coast`, `cliff`, `bank_1..3` e `deep` usano una **griglia doppia**: caselle sfalsate di mezza casella in entrambe le direzioni, scelte guardando le quattro celle intorno. Indice: 1 alto a sinistra, 2 alto a destra, 4 basso a sinistra, 8 basso a destra; altri 16 per la seconda variante.
- `raft` e `slab` stanno sulla griglia normale. Indice: 1 su, 2 destra, 4 giù, 8 sinistra, se il pezzo continua da quella parte.
- **Sponde:** tre per mondo, con la stessa linea di costa: stanno tutte accanto a tutte e un masso copre il cambio. I dettagli vivono su sponde, scogliere e acqua vicina alla terra, mai dentro una casella dove si costruisce.
- **Scogliere:** `block_LxA`, perno al centro del blocco. Niente sale sopra una casella dove si può costruire, acqua compresa: lì il blocco è `low` e non fuma; altrove è `tall`. `World.covered` sceglie i blocchi.
- **Lastre** (`winter/slab`, D-051): un pezzo solo in ogni forma, turchese e trasparente, con il contorno perché è solido; il ghiaccio passeggero (`zone_frozen`) non ce l'ha. Stati: `whole`, `crack`, `melt_0..3`, `trace`; senza `coast` intorno quando è `trace`.
- Dove si costruisce il colore non è mai quello delle scogliere: prato, neve, cenere chiara e calda. Le rocce del vulcano restano nere.
- Le torri devono staccare anche in grigio: il terreno dista almeno 20 punti (su 255) dal loro valore medio.
- Ordine: `sea`, `deep`, `coast`, `cliff`, sponde, massi, detriti, zattere o lastre, segni a terra, oggetti ordinati per y, effetti, riva, interfaccia.
- **Ingressi (D-061):** le caselle d'acqua sul bordo aprono già il fiordo fino al margine dello schermo, anche di lato. Un ingresso chiuso è un solo oggetto per mondo (`<mondo>/gate`), più largo della casella per appoggiarsi alle due rive, fatto con la materia del posto. Non deve sembrare una zattera né una roccia su cui costruire. Gli ingressi in uso hanno il teschio delle navi e una freccia verso il fiordo (`effects/mouth_mark`).

## Colpi a strati

`uv run pix scene shots` mostra le combinazioni. Tutti gli sprite in `projectiles` hanno stesso formato e stesso pivot, puntano a destra e si ruotano sulla griglia a bassa risoluzione.

Ordine dal fondo: `layer_ansuz` (due scie bianche lunghe), `layer_laguz` (l'onda spinta davanti al colpo), `layer_raidho` (due ali corte), `layer_kenaz`, `layer_isa`, `layer_thurisaz`, **corpo** (`spear` del Lanciere, `arrow`, `boulder`, `ember`), `layer_hagalaz`, `layer_uruz` (corna attorno alla punta). Berkano non è uno strato: sono tre colpi completi, aperti di 22 gradi. Kenaz + Berkano mostra quindi tre colpi infuocati senza disegni nuovi. La funzione `Scene.shot` in `pix/scene.py` è il riferimento.

**Fotogramma iniziale:** ogni colpo parte da un fotogramma scelto dal proprio identificativo, non dal tempo. Così due colpi vicini non mostrano mai scariche parallele uguali (D-006).

**Corno di guerra:** non lancia colpi. `effects/horn_wave` (160x160) è bianca e si apre di 9 px a fotogramma, da 16 a 70 px di raggio: il gioco si ferma al fotogramma della portata e la tinge con la prima runa (Kenaz `i`, Isa `e`, Thurisaz `y`, Hagalaz `3`, Laguz `M`). Mai ingrandirla.

## Élite

Il gioco le tinge con il colore della loro runa (`runes.json`, D-050; linea e alone di Isa e Laguz più chiari, `<runa>_aura`, perché il mare ha lo stesso colore): velo sullo sprite, contorno e alone che respira, tutti ricavati dalla sagoma. Non servono disegni dedicati: basta che lo sprite abbia un bordo pulito, perché il contorno lo segue. La runa resta sopra la testa. Alla morte `effects/rune_drop` una volta sotto la runa, poi `effects/rune_trail` lungo il volo verso la sacca.

## Rune e bindrune (D-006)

- Una runa è un segno su pietra quadrata. Non si ruota, non si specchia e non si sovrappone mai a un'altra.
- Una bindrune è un **disegno fisso** su ottagono d'oro: una scena, non un intreccio di segni. Niente aste con rami, stelle a sei punte, croci uncinate o saette doppie.
- Laguz non si specchia mai: accanto alla sua copia specchiata ricrea Tiwaz.
- Hagalaz si mostra solo dritta: ruotata sembra una Z. Vale anche per animazioni e annunci.
- Vapore e fulmini: mai due fili affiancati, mai uno zigzag che possa sembrare una S.
- Ogni simbolo nuovo si controlla con `uv run pix symbols` e passa da QA prima di entrare nel gioco.

## Interfaccia

Minimale (D-021). Riferimento: le scene `panel`, `panel_tower` e `panel_pause`, con le `_compact`.

- **Piani:** uno solo, scuro (`k`), sopra e sotto il campo. `ui/plane` è bianco e si tinge: `k` fondo, `1` scelta corrente e azioni secondarie, `j` azione principale. Mai bordi, mai un riquadro dentro un altro.
- **Sull'oro** testo e simboli sono piatti e scuri (`K`), senza contorno.
- **Oro** solo per l'azione che conta: prossima ondata, potenziamento, slot dove posare la runa scelta.
- **Zattere:** `ui/raft_<id>`, un quadretto per casella, mai ridimensionate.
- **Torri:** lo sprite del gioco in piedi sul pannello. Prezzo e `runes_small` sotto la torre. Se costa troppo si attenua tutto: opacità 35%.
- **Trascinamento:** chi si trascina resta attenuato al suo posto. L'anteprima sta due caselle sopra il dito, agganciata alla casella valida più vicina. Torre: `cell_mark` sulle caselle libere, `cell_ok` su quella scelta, cerchio della portata. Zattera: `cell_ok` su ogni quadretto, oppure `cell_no` (rosso con croce) solo sui quadretti che impediscono la posa e `cell_mark` sugli altri; se il pezzo chiuderebbe ogni passaggio, `cell_no` su tutti.
- **Difficoltà:** `ui/level_easy|medium|hard`, una, due, tre fiammelle: si contano. Sul pulsante d'oro l'animazione `on_gold`, senza tinta. Oro solo sulla prossima da vincere.
- **Premi:** `ui/won` e accanto i rubini della vittoria, un solo numero per difficoltà.
- **Fine livello** (`end_win`, `end_loss`, `_compact`; D-067): fascia con titolo `saga` a scala 2, la riva resta visibile con i vichinghi salvi in `cheer`. Una riga per motivo: icona, numero, "1 ogni N", rubini. Una voce a zero resta, spenta: insegna da dove vengono i rubini. Il totale d'oro sale sopra i pulsanti, una riga ogni 0,4 s.
- **Annulla:** `ui/undo`, visibile solo quando c'è qualcosa da annullare.
- **Scelta della runa:** `runes_large` e, sotto le torri, `runes` con `ui/slot`. Il nome di una fusione compare solo se già scoperta, altrimenti "???".
- **Menù** (`menu`, `menu_compact`): logo sul fiordo, vichinghi a riva. Oro a tutta larghezza per `Livelli`, oppure `Continua` se c'è una partita sospesa; le altre scelte sono piani `1`. Accanto a Yggdrasil i rubini da spendere.
- **Quote:** `layer_water`, `layer_air`, `layer_deep`, larghe 9 px, una ogni 11.
- **Ratatoskr:** `tree/ratatoskr`, `talk` mentre appare il testo. Effetto in `6`, battuta in `q`.
- **Caratteri:** `fonts/saga` per titoli e numeri (solo maiuscole: passare il testo in maiuscolo), `fonts/skald` per le frasi. Sempre a dimensione 12 o multipli interi. `_outline` ha già il contorno `ink`; la versione liscia serve sul bianco del fumetto.
- **Carta scelta con un tocco** (U-12): `ui/card_chosen` (nove parti, margini 4) su tutta la carta, sopra il resto; `ui/turn` con il centro a 8 px dal bordo destro e a y 25, solo se il pezzo si gira. Le torri che possono ricevere runa o pozione hanno `ui/tower_mark`, sopra le torri.
- **Testo grande** (U-05): `skald_large`, dimensione 16, maiuscole di 10 px e aste da 2 px. Vale per ogni paragrafo: vignette, avvisi, descrizioni, riepilogo. Titoli, numeri in `saga`, pulsanti, tabelle dell'Edda e righe della torre costruita restano com'erano. Misure a 270x480, provate in italiano e inglese:
  - riga di 16 px al posto di 12, stessi rientri e stesse larghezze;
  - vignetta: larghezza massima x1,25, mai oltre i bordi (con la freccia 14 px in meno);
  - pannello delle carte: se il testo non ci sta sale sulla riva, come quello della torre (al massimo 34 px), insieme alla X; i numeri delle rune vanno a capo in 196 px;
  - fusione scoperta: la finestra cresce di quanto cresce il testo;
  - riepilogo: icona a x 34, quantità a 48, regola a 90 e 2 px più su; righe sempre ogni 18 px;
  - Edda: righe delle tabelle ogni 14 px (17), "La vita cresce" 16 (20); la scena si abbassa di quanto manca, al massimo 64 px (Gran Tricheco).
- **Mai solo il colore** (U-04): `uv run pix sight` prima di approvare un segno nuovo. Vietato = croce bianca, scelto = cornice, forte = "!", bollente = fiammelle.
- **Fumetto:** `ui/plane` senza tinta, `ui/tail` sotto, testo `skald` color `K`.
- Aree da toccare di almeno 31x31 px (base 270 px) anche quando il simbolo è più piccolo.
- I tre colpi di Berkano partono già aperti: 22 gradi e almeno 34 px dalla torre, così si contano.

### Gruppo S (D-042)

Dove dice altro rispetto alle righe sopra, vale questo. Ogni scena ha la versione `_compact` a 480; le misure esatte sono nei file delle scene.

- **Campo:** niente in alto. Le scogliere continuano sopra la mappa, sotto la tacca. A 480 la riva è alta 26 px e il pannello 94; a 585 sono 64 e 131, con 6 px in più tra le righe.
- **Pannello** (`panel`), tre righe: vichinghi, oro, ondata, velocità, pausa e, sopra il pulsante d'oro, chi arriva (`enemy_*`, numero in basso a destra, runa dell'élite in basso a sinistra); zattere, sacca, prossima ondata; cinque torri larghe 54 px, prezzo e quote a destra dello sprite. Torre non estratta: piano `1` con "?" e l'ondata accanto. Zattere al 35% finché non c'è una torre.
- **Tutorial** (`ui/hand`, `ui/hint_corner`): una mano mostra il gesto, Ketil dice perché in una riga (al massimo 196 px). Il pezzo sta una casella sopra il dito, come in un trascinamento vero, così la mano non copre mai la casella; la mano passa dietro la vignetta. La casella suggerita ha solo angoli d'oro che respirano, attorno alla forma intera, dentro niente. Niente riquadri in più, niente schermo scurito.
- **Bazar** (`bazaar`, `bazaar_empty`; D-063): tre posti ogni 36 px, al centro l'oggetto e a destra il prezzo; nessun oggetto più largo di 18 px, le zattere 25. La pozione sta nel terzo posto e si riconosce da sagoma e colore. Comprato: piano `1` con "?" e bandierina, come le torri non estratte. Sulla torre che ha bevuto il segno sta di lato o alla spalla, mai sopra la testa, dove ci sono freccia e stelline. Nell'ultima ondata il segno sfuma al 50% e torna (1 s pieno, 0,3 giù, 0,3 su), tutti insieme: più in basso, a misura di telefono, sembra già finito.
- **Spiegazione** (`panel_tower`): prende il posto del pannello, mai del fiordo. **Pausa** (`panel_pause`): sale di più, perché il gioco è fermo; ogni simbolo ha la sua parola e lo stato è scritto (Sì, No).
- **Ciurma:** gruppi di 3, 1, 2, 1 e 3 su più file, mai alla stessa altezza. Pose `sit` (seduto), `back` (in piedi, guarda il mare), `sit_back` (seduto, guarda il mare): di spalle si vede la nuca e l'arma passa a sinistra. Eskil non si gira mai: le sue `back` e `sit_back` sono di fronte, il gioco non deve fare eccezioni.
- **Storia** (`intro`): fumetto con il nome in `saga` color `L`, `talk` per chi parla, freccia per andare avanti.
- **Livelli** (`level_choice_1`, `_2`, `_3`, `_locked`, `_tablet`): illustrazione a tutto schermo, nome grande, pallini sotto il nome, frecce su targhetta 35x45 ai lati, tre difficoltà sempre visibili. Oro solo su quella consigliata. La riga 466 dell'illustrazione coincide con il bordo superiore dei pannelli.
- **Yggdrasil** (`yggdrasil_1`, `_2`, `_3`; D-058, D-067): fondo `K` con qualche stella, un albero vero. Tesoretto al centro, chioma sopra (Monete, Rune, Potenza), radici sotto (Torri nuove). Nodi da 33 px. Si trascina in ogni direzione, anche a vista intera, fino a 48 px oltre l'albero, e si ingrandisce da 0,75 a 2 a passi di 0,25, così i pixel restano nitidi. Tre pulsanti in basso a destra (`ui/zoom_out`, `zoom_in`, `zoom_whole`), spenti quando non servono; niente frecce.
  - **Chiuso:** disco `closed` senza icona né prezzo, ramo `k` di 2 px. **Da comprare:** `idle`, punti `M` ogni 6 px. **Comprato:** `owned`, ramo pieno, `p` in alto e `o` in basso, 4 px dal tronco e 3 più in là; nella chioma `leaves` dietro il nodo. Tronco di 6 px con l'ombra `n` a destra.
  - I rami sono curve quadratiche. **Mai tre bracci dallo stesso punto** (D-006, Algiz): lasciano il tronco a 24, 30 e 40 px dal centro, curvi, e i lati stanno più vicini al tronco del centro.
  - Regole di QA (`qa/reports/m2-symbols.md`): le ombre dei nodi chiusi restano sempre visibili, anche mentre i rami crescono dopo il primo acquisto; altezze, curve e lati restano disuguali anche se i nodi si spostano; mai il solo tronco con tre rami come icona, pulsante o premio: serve la chioma.
  - Il prezzo sta sotto il nodo, su un piano `K` che copre il ramo; a destra per Tesoretto e Ragnarok; il nodo scelto non lo ripete, perché è sul pulsante. `ratatoskr` dietro il bordo del pannello, `paws` davanti. Un nodo, dal fondo: `leaves`, `chosen` se scelto, `node`, `node_<id>`; due puntini in alto per i nodi a 2 gradi.
- **Edda** (`edda_index`, `edda_tower`, `edda_monster`, `edda_torn`): `page` a nove parti sopra due `page_under`, copertina `x`, icona `ui/book`. Sotto la vita dei mostri, in `n`, "La vita cresce con le ondate e la difficoltà." Testo `K`, secondario `n`, titoli `x`, senza contorno. Mai visto: buco `p` con "?" nell'indice, `page_torn` al posto della pagina.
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
