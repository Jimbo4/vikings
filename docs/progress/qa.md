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

## In corso
Niente.

## Prossimo passo
- [ ] Gruppo T (D-048): bot e traguardi pronti. Aspettare l'avviso di DEV a fine passo 3, che comprende la mappa nuova del livello 3 (passo 7). Poi, prima di misurare:
  - tarare `FUSION` in `style_bot.gd` (ora 1): quanto l'esperto preferisce una fusione a una torre più forte. Provare 1, 2 e 4 a difficile e tenere il migliore, altrimenti il confronto con `no_fusions` non dice nulla;
  - lastre di D-051: il bot conta già il prezzo di ricomprarle (`_rent` in `tower_value.gd`, campo del livello `raft_waves`, nome da confermare con DEV). Manca: valere meno una casella su una lastra che sta per sciogliersi, preferire Isa per la torre su una lastra, un test che la lastra sciolta si rimette;
  - `real_launch.gd`: potenziamenti e incavi della scheda nuova.
- [ ] Giro unico sui tre livelli, vichinghi rimasti compresi, e una sola proposta di valori (elenco in `docs/m2.md`, gruppo T).
- [ ] Nello stesso giro: durata (3, 4, 5 ondate) e prezzo delle lastre, contro `no_rafts` nel livello 2; Braciere nel sorteggio, ora che non scioglie il ghiaccio (D-051).
- [ ] Prima di chiudere una milestone: 400 partite per stile sui valori finali.

## Da sapere
- Le prove lunghe si fanno su una copia di `game/` e `qa/`, e si avvisa DEV: falsano le sue misure di prestazioni.
- Il bot valuta le zattere anche come posto per una torre. La torre iniziale è sempre ammessa finché non se ne sblocca una dello stile: `mono_catapult` comincia con i Lancieri.
- Il bot può crollare per un cambio di apertura: un salto grande va controllato con le mosse (`--history`) prima di crederci.
- Da rivedere in Q3: ombra del masso e barra della vita; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
- Dove `mixed` vince il 100% i confronti tra stili non dicono nulla: si alza `hp_factor` finché vince circa metà.
- Una differenza di 15 punti tra due stili non si vede con 40 partite: ne servono almeno 160 per stile, su due gruppi di semi (con 80 un +14 è sparito sui semi nuovi).
