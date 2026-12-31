# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. Approvati anche nello stile semplificato (0188598).
- M1-Q2, strumenti: bot `game/tests/qa/style_bot.gd` con stili in `styles.json`, `qa/balance.py`, laboratorio `rune_lab.gd`. Uso in `qa/plan.md`, sezione "Strumenti".
- M1-Q2, prima misura: `qa/reports/m1-balance.md`. C1 è una proposta sospesa (D-019).

- Bot pronto per zattere a pagamento e Picco dell'aquila (9a90b8d): una zattera è un acquisto valutato come gli altri, gli stili per torre si ricavano dai dati, il conteggio di `test_rune_sum.gd` anche.

- Interfaccia approvata a 9a48210: `qa/reports/m1-interface.md`. Prove di D-023: `game/tests/qa/real_launch.gd` (una finestra alla volta) e `qa/web_touch.py`.
- G-24: `game/tests/qa/test_serpent_chaos.gd`, 40 partite casuali, tutto regolare.
- Simboli, rune grandi e piccole, ali del logo: `qa/reports/m1-symbols.md`.

- Terzo giro (G-23, G-27, G-28, G-29) misurato su d8d5197: `qa/reports/m1-balance.md`. Proposta unica: 5 rocce invece di 8, dopo la prova degli amici.

- M2 gruppo A, punto 1: il bot rispetta il limite per tipo (`tower_limit`), `balance.py --difficulty` controlla i traguardi di `docs/m2.md` e gioca anche il bot di esempio (`example`). Tolti gli stili `blind_`: G-23 è ridefinito.
- M2 gruppo A, punto 2: `qa/reports/m2-balance.md`. Il limite 4 non ferma la Vedetta; proposta: limite 3 e armatura 12 alla Nave scudata.
- M2 gruppo A, punto 3: `qa/reports/m2-group-a.md`. Nuovi: `test_save_chaos.gd`, `tower_lab.gd`; `real_launch.gd` passa dalla mappa.
- M2 gruppo A approvato (088a6d7), difetti corretti (e65d6c1).
- M2 gruppo B, punto 1: il bot gioca il livello 2 (valuta la rotta con entrambi i gruppi di lastre, sa che il Braciere scioglie), usa nodi, offerte di 1-3 rune e cambio d'offerta. `rune_measure.gd` prova Laguz, spinte e torri che colpiscono solo i volanti.
- M2 gruppo R, punto 1: il tocco su Medio perso dopo la vittoria è un difetto della prova, non del gioco. Se il mouse vero si muove sulla finestra tra pressione e rilascio, Godot annulla il tocco (riprodotto sempre, anche in e65d6c1). `real_launch.gd` ora ignora il puntatore vero.
- M2 gruppo R, punto 2: `qa/reports/m2-group-r.md`, su 6b5c9ce. Bot adeguato (rune sulla singola torre, élite, immersione, Idolo e Totem), stili `random_cells` e `detour`, nuovo `rune_worth.gd`. Proposta accettata (D-040). `real_launch.gd` adeguato a menù, sacca e sostituzione delle rune.
- Misura breve sui valori di D-040 fatta: stesso rapporto, ultima sezione.
- M2 gruppo S, giro unico: `qa/reports/m2-group-s.md`, su 1e2797f e dde94d0. Il bot valuta ogni rotta e ogni linea di volo per conto suo, `balance.py` confronta le torri estratte e usa un inesperto che si difende dai volanti. `real_launch.gd` adeguato a schede, storia ed élite a sorpresa.
- M2 gruppo G: `qa/reports/m2-group-g.md`. Simboli e riconoscibilità approvati, Yggdrasil misurato con le regole nuove. Il bot gioca una ondata alla volta (D-045), tolto lo stile `rush`.
- M2 gruppo C, grafica: `qa/reports/m2-group-c.md`. Tre icone approvate; il tentacolo resta coperto dalla torre davanti, segnalato ad ART e DEV.
- M2 gruppo C, misure interrotte da D-048: il livello 3 a medio si perdeva per la mappa, non per il Kraken (inesperto 5%; con la mappa del livello 2, 38%). L'Arpione sembrava debole nel sorteggio (-18 punti su 66 partite), da rimisurare con le regole nuove.
- M2 gruppo T: `qa/reports/m2-group-t.md`, giro unico sui tre livelli e proposta di valori. Il bot conosce le lastre che si riformano (D-052) e il trascinamento dell'Arpione. `together.gd` evita il crash di Godot con codice nuovo eseguito da più thread.

- `real_launch.gd` adeguato e verde (0 errori): scelta del livello con le frecce, scheda della torre con tre incavi dal primo grado, potenziamenti al prezzo esatto fino al quarto.

- "Dopo T1", forma della partita a medio: `qa/reports/m2-medium-shape.md`, proposta unica con tre guardiani nel finale.

- Forma di medio approvata (D-054). Bot pronto ai boss: vita propria (`hp_factor` del guardiano), separata da quella dei nemici comuni dello stesso tipo. Il danno parziale valeva già. In `balance.py`, `mono_` e `no_rafts` si giudicano a difficile.

- Gruppo U: `qa/reports/m2-group-u.md`, proposta unica per medio, difficile e Kraken con i tre cuori. Il bot ora stima giuste le Aquile (`SWOOP`); `tower_lab.gd` riparato.

- Proposta del gruppo U approvata (D-057). Bot pronto al gruppo V: `boss_walk.gd` prevede dove Castoro e Tricheco si fermano (provato contro le regole vere, `test_boss_walk.gd`), così il bot compra zattere come esca o ostacolo; conta il tempo che il lupo ruba alle torri e dà più valore a Isa. Prepara la contraerea per la fenice solo dall'ondata che la annuncia (`_visitor()` in `tower_value.gd`).

- Giro del gruppo V: `qa/reports/m2-group-v.md`, proposta unica per Castoro, Tricheco, lupo e difficile del livello 2. `rune_measure.gd` conosce le torri che caricano (Ragnarok).

- X1, tattica "tutto all'ingresso": `qa/reports/m2-entrance.md`. Stili nuovi `entrance`, `entrance_first`, `spread`.

- Gruppo X: `qa/reports/m2-group-x.md`, mappe 1 e 2 corrette e valori nuovi. Il bot conosce gli ingressi; stile nuovo `confluence`.
- Gruppi W e Y: `qa/reports/m2-group-wy.md`. Il bot compra pozioni e conosce Ragnarok e il Piccolo kraken. `balance.py` controlla le soglie di D-062; `real_launch.gd` funziona anche con `--headless`, senza immagini.
- Gruppo AA, punto 1: `qa/reports/m2-group-aa.md`. Boss di Bradipo, medio (D-069), difficile (D-068) e Laguz misurati; valori approvati.

## In corso
Niente.

## Prossimo passo
- [ ] Gruppo AA, punti 2-4 in un giro solo, quando GM avvisa: riepilogo dei rubini, prezzi dell'albero (quanti rubini si hanno davvero a ogni difficoltà), battaglia libera, e di nuovo il difficile, anche con i rubini che ha davvero chi ci arriva la prima volta: dire in quali ondate si perde e alleggerire quelle tra le prime 10 (GM: senza talenti, livello 1, il bot d'esempio perde alle ondate 5 e 11 con i semi 4 e 5). Prima: il bot deve comprare zattere anche con i nemici in campo (codice `enemy_in_the_way`); provare se conviene far girare le barche avanti e indietro posando e togliendo zattere.
- [ ] Traguardi in `qa/balance.py` da aggiornare a D-068 e D-069: difficile con 25 rubini, inesperto 20-35%, esperto 80-95%.
- [ ] Prima di chiudere la milestone: 400 partite per stile sui valori finali, compresi `no_fusions` e `mono_` a difficile, l'inesperto a difficile nel livello 2 e Yggdrasil con la forma nuova.

## Da sapere
- Una scelta tra più valori sulle stesse partite è ottimista: confermarla sempre con partite nuove (livello 2 a difficile: 25% misurato, 17% vero).
- Il bot esperto gioca molto meglio di una persona (D-068): il difficile si giudica con l'inesperto. Prima di abbassare la vita di tutto, guardare in quali ondate si perde.
- Le prove lunghe si fanno su una copia di `game/` e `qa/`, e si avvisa DEV: falsano le sue misure di prestazioni.
- Il bot valuta le zattere anche come posto per una torre. La torre iniziale è sempre ammessa finché non se ne sblocca una dello stile: `mono_catapult` comincia con i Lancieri.
- Il bot può crollare per un cambio di apertura: un salto grande va controllato con le mosse (`--history`) prima di crederci.
- Da rivedere in Q3: ombra del masso e barra della vita; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
- Dove `mixed` vince il 100% i confronti tra stili non dicono nulla: si alza `hp_factor` finché vince circa metà.
- Una differenza di 15 punti tra due stili non si vede con 40 partite: ne servono almeno 160 per stile, su due gruppi di semi (con 80 un +14 è sparito sui semi nuovi).
- Le prove in coda si aspettano con `wait` o con un file di fine, mai con `pgrep`: il 31/12/2026 un'attesa sbagliata è costata cinque ore. Dopo il lancio si controlla che le partite girino davvero.
- Con lo schermo del computer spento una finestra di Godot non disegna mai: niente schermate, solo `--headless`.
- GDScript prepara alcune operazioni alla prima esecuzione: più thread insieme fanno cadere Godot 4.8 (24 volte su 25 in una prova apposta, 0 su 25 se il codice è già stato eseguito). Nelle prove in parallelo si usa sempre `together.gd`.
