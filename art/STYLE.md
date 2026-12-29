# Stile grafico

Schermata di riferimento: `uv run pix scene battle` (sorgente `scenes/battle.toml`). È composta solo con gli sprite veri, disegnati come dovrà fare il gioco.

**In una frase:** mare blu e calmo, soggetti tozzi, saturi e ben contornati, umorismo nelle facce.

## Tavolozza

42 colori pieni più un'ombra, in `palette.toml`; `uv run pix palette` la mostra. Nessun altro colore è ammesso: lo strumento rifiuta le lettere sconosciute.

| Gruppo | Uso | Regola |
|---|---|---|
| Acqua | Sfondo | Blu medio, poco contrasto. Niente soggetti dello stesso blu senza contorno |
| Verde | Roccia edificabile, Berkano | Cima verde = si può costruire |
| Pietra e neve | Scogliere, Menhir, metallo | Massi scuri e innevati = non si può costruire |
| Legno chiaro | Zattere, torri, oggetti nostri | È il colore della nostra parte |
| Rosso cupo e legno scuro | Vele e scafi nemici | È il colore dei nemici galleggianti |
| Verde di Hel | Occhi dei nemici | Tutti i nemici hanno occhi verdi luminosi; nessun alleato li ha |
| Oro | Monete, costi, selezione, bindrune | Attira l'occhio: usarlo poco |
| Blu acceso | Pulsanti | Si tocca |

Rampe di 2-6 toni con tinta che cambia: ombre verso il viola, luci verso il giallo. Mai ombre in grigio o nero.

## Luce, contorno, ombra

- Luce dall'alto a sinistra. Due o tre toni per materiale, più un filo di luce sul bordo alto o sinistro.
- Contorno `ink` di 1 px, blu notte, continuo intorno a ogni soggetto e tra le parti che si sovrappongono.
- Fuoco: bordo `red_2`, non `ink`. Schiuma, ghiaccio e scintille: nessun contorno scuro.
- Ombra piatta `shadow` sotto i piedi, spostata di 1-2 px a destra. I volanti hanno l'ombra staccata, circa 15 px sotto il corpo: è così che si riconosce la quota.
- Niente sfumature, antialiasing o sfocature. L'unica trasparenza è l'ombra.

## Proporzioni

| Soggetto | Ingombro visibile | Note |
|---|---|---|
| Casella | 24x24 | Vista dall'alto con la faccia verso il giocatore |
| Torre | base entro 24, altezza 32-36 | Il pivot sta a terra; la parte alta copre la casella dietro |
| Barchino | circa 26x26 | |
| Nave scudata | circa 34x37 | La stazza dice la resistenza |
| Corvo | circa 38 di apertura | |
| Vichingo | circa 19x21 con l'arma | Testa grande quanto il corpo, occhi di 1x2 px |
| Runa | 13x13, quadrata | Segno di 9 px |
| Bindrune | 21x21, ottagono d'oro | |

## Leggibilità

- Ogni torre, nemico e vichingo si riconosce dalla **sagoma**. Prova: `--grey` e `--scale 1`.
- Informazione mai affidata al solo colore: forma del segno per le rune, angoli chiari per le caselle libere, ombra per la quota.
- Lo sfondo non compete: onde brevi e rade, dettagli raccolti ai bordi.
- Nessun testo nelle immagini degli sprite.

## Terreno

- `skerry`, `shore`, `scree` e `coast` usano una **griglia doppia**: caselle sfalsate di 12 px in entrambe le direzioni, scelte guardando le quattro celle intorno. Indice: 1 alto a sinistra, 2 alto a destra, 4 basso a sinistra, 8 basso a destra.
- `raft` sta sulla griglia normale. Indice: 1 su, 2 destra, 4 giù, 8 sinistra, se il pezzo continua da quella parte.
- Ordine: `water`, `coast` intorno a tutto ciò che non è acqua, terreni, zattere, segni a terra, oggetti ordinati per y, effetti, interfaccia.
- `cliff` si disegna una volta per cella, dall'alto in basso, sopra `scree`.

## Colpi a strati

`uv run pix scene shots` mostra le combinazioni. Tutti gli sprite in `projectiles` hanno stesso formato e stesso pivot, puntano a destra e si ruotano sulla griglia a bassa risoluzione.

Ordine dal fondo: `layer_kenaz`, `layer_isa`, `layer_thurisaz`, **corpo** (`arrow`, `boulder`, `ember`), `layer_hagalaz`. Berkano non è uno strato: sono tre colpi completi, aperti di 22 gradi. Kenaz + Berkano mostra quindi tre colpi infuocati senza disegni nuovi. La funzione `Scene.shot` in `pix/scene.py` è il riferimento.

**Fotogramma iniziale:** ogni colpo parte da un fotogramma scelto dal proprio identificativo, non dal tempo. Così due colpi vicini non mostrano mai scariche parallele uguali (D-006).

## Rune e bindrune (D-006)

- Una runa è un segno su pietra quadrata. Non si ruota, non si specchia e non si sovrappone mai a un'altra.
- Una bindrune è un **disegno fisso** su ottagono d'oro: una scena, non un intreccio di segni. Niente aste con rami, stelle a sei punte, croci uncinate o saette doppie.
- Hagalaz si mostra solo dritta: ruotata sembra una Z. Vale anche per animazioni e annunci.
- Vapore e fulmini: mai due fili affiancati, mai uno zigzag che possa sembrare una S.
- Ogni simbolo nuovo si controlla con `uv run pix symbols` e passa da QA prima di entrare nel gioco.

## Interfaccia

- Lastra blu notte, trave di legno intagliata, pannelli con filo d'oro. Pulsanti blu, oro per l'azione che conta.
- Pulsanti almeno 26x26 px, cioè circa 47 pt su un telefono largo 390 pt.
- Primi 31 px liberi per notch e barra di stato, ultimi 19 per la barra di sistema.
- Testo con contorno `ink`, alto almeno 7 px.

## I dieci vichinghi

| ID | Chi è | Si riconosce da |
|---|---|---|
| `viking_01` | Il capo | Corna, barba bianca, ascia |
| `viking_02` | La guerriera | Trecce bionde, lancia, scudo blu |
| `viking_03` | Il fabbro | Testa calva, barba rossa, martello |
| `viking_04` | Il berserker | Pelle d'orso, petto nudo, due asce |
| `viking_05` | Il piccoletto | Elmo troppo grande, spada troppo lunga |
| `viking_06` | Il razziatore | Cresta rossa, pittura blu, due pugnali |
| `viking_07` | La nonna | Chioma bianca, vestito viola, padella |
| `viking_08` | La guardia | Elmo a punta, alabarda, scudo giallo |
| `viking_09` | Il bevitore | Barba nera intrecciata, clava, boccale |
| `viking_10` | Lo scaldo | Cappello con piuma, baffi, corno |

Animazioni comuni: `idle` (batte il piede), `cheer` (salta urlando), `charge` (parte per la battaglia).
