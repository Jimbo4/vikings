# M2, gruppi W e Y: bazar, pozioni, albero e due torri nuove

**Esito:** il bazar fa variare le torri senza rompere medio né le soglie di D-062. Le pozioni valgono la spesa solo se comprate al momento giusto. L'albero rendeva banale il difficile: corretto con nodi più deboli e vita più alta. A difficile, con circa 25 rubini spesi, l'esperto vince il 50 / 52 / 52%.

Misurato tra 8693d02 e f3ba54b. Difficile con l'esperto (`mixed`), medio con l'inesperto (`example`).

## Bazar

| | Prima | Con il bazar |
|---|---|---|
| Lancieri su circa 13 torri, livello 1, difficile | 9,9 | 3,0 |
| Tipi di torre usati | 2,8 | 5,0 |
| Medio, inesperto (16 partite per caso) | 81 / 94 / 88% | 81 / 75 / 81% |

- Prezzi di torri e zattere: invariati, vanno bene.
- **D-062 regge** (24 partite per caso, vita 2.3 / 2.2 / 2.0): prime 5 torri all'ingresso 25 / 29 / 38%, stile migliore 42 / 46 / 54%.
- **Zattere:** senza, si vince il 4 / 4 / 17%. Quelle da una casella non chiudono troppo facilmente: se ne comprano quante prima.

## Pozioni

Difficile, 72 partite per caso sui tre livelli.

| Prova | Vittorie | Senza pozioni |
|---|---|---|
| Un'ondata, prezzi 3 / 3 / 2 / 4 | 57% | 60% |
| Un'ondata, regalate (circa 7 a partita) | 64% | 60% |
| Un'ondata, prezzi 2 / 2 / 1 / 2, effetti doppi | 47% | 42% |
| Due ondate, 2 / 2 / 1 / 2, effetti doppi | 54% | 42% |
| Le stesse, comprate sempre | 39% | 42% |
| **Due ondate, 2 / 2 / 1 / 2, effetti di partenza** | **47%** | 42% |

Scelta l'ultima riga: +5 punti, il minimo del traguardo (+5-10). La differenza è dentro l'errore di una prova sola; la confermano le prove più forti, che vanno nella stessa direzione.

## Torri nuove

- **Ragnarok:** alla pari con le altre (40 / 50% contro 42 / 42% senza). Invariato.
- **Piccolo kraken:** danni da 13/25/47/84 a **18/34/64/114**. Anche così il bot lo usa solo se gli si dice di preferirlo: 40 / 40%, alla pari.

## Albero

Con l'albero di prima: pieno 100% con 7-9 vichinghi, circa 25 rubini 95-100%.

Un nodo alla volta, difficile, livelli 1 e 2, 48 partite per nodo; senza albero 42%:

| Nodo | Vittorie | | Nodo | Vittorie |
|---|---|---|---|---|
| Eredità | 77% | | Occhio di Odino | 58% |
| Colpi duri (10%) | 65% | | Clan numeroso | 56% |
| Preda ricca (2) | 62% | | Corno, Arpione, Quercia | 52 / 48 / 44% |
| Mira (2 gradi) | 60% | | Ripensamenti | 42%, il bot non lo usa |
| Tesoretto, Fondamenta | 58% | | | |

**Valori:** Mira un grado, +5%, costo 3. Colpi duri +6%. Fondamenta sconto 1. Preda ricca 1 moneta. Clan: 3 monete in meno solo sull'ultimo potenziamento. Eredità: la runa arriva alla fine dell'ondata 5. Albero da 76 a 75 rubini. **Vita a difficile 2.9 / 2.95 / 2.45.**

Provato e scartato perché contrario alle richieste dell'utente: Mira solo sulle zattere, Colpi duri solo sui boss, 10 monete iniziali ovunque.

## Risultato finale a difficile, esperto

| | Livello 1 | Livello 2 | Livello 3 | Traguardo |
|---|---|---|---|---|
| Albero vuoto (20 partite) | 10% | 5% | 10% | 10-20% |
| Circa 25 rubini (40 partite) | 50%, 5,0 vichinghi | 52%, 3,8 | 52%, 3,7 | 45-55% |
| Lo stesso sul codice finale (20 partite) | 55% | 55% | 60% | 40-60% |
| Albero pieno (20 partite) | 70%, 4,6 | 75%, 4,9 | 65%, 4,2 | 65-75%, al massimo 5-6 |

I 25 rubini sono spesi in Tesoretto, Fondamenta, Ripensamenti, Occhio di Odino, Mira, Colpi duri, Corno e Arpione (24 in tutto). Un secondo modo, senza torri nuove, dava risultati simili con la vita più bassa (95 / 100 / 65% contro 100 / 95 / 70%); non rimisurato con quella finale.

Medio, inesperto, con 11 rubini, sul codice finale (24 partite): 92 / 96 / 83%, con 5,1-5,8 vichinghi.

## Prova dal vivo

Partita intera con i tocchi su f3ba54b: 42 controlli, 0 errori, 20 ondate. **Senza immagini:** lo schermo del computer era spento, quindi l'aspetto di bottiglie, albero e bianco di Ragnarok non è stato guardato da QA.

## Da sistemare, non blocca

- **Laguz con due Raidho sul Piccolo kraken** viola la regola della somma (G-05): il secondo Raidho aggiunge il 15% di danni ma toglie il 27% della spinta, perché i colpi arrivano più fitti della pausa di 1 secondo tra due spinte. Si riproduce con `rune_lab.gd`: "control in scene stream falls to 73%".
- **Livello 1 a medio con 11 rubini:** nel primo terzo muore il 55% dei nemici. La soglia del 50% di D-062 è per l'albero vuoto, dove si resta al 49%.

## Limiti

Ogni caso ha un errore di circa 15 punti (22 con 20 partite). Restano per la chiusura della milestone: 400 partite per stile, `no_fusions`, `mono_*`, `spread`.
