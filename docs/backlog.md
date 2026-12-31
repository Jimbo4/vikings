# Lista delle attività

**L'unico elenco di tutto ciò che resta da fare.** Si legge per primo quando si riprende il lavoro. Lo aggiorna GM:
- ogni richiesta dell'utente entra qui **subito**, con le sue parole, prima di essere assegnata;
- una voce si toglie solo quando è **online**: la storia resta in `decisions.md` e nella tabella di `m2.md`;
- chi del team scopre qualcosa da fare e non lo fa subito lo segnala a GM, che lo scrive qui.

Stati: `da fare`, `in corso`, `pronta` (su main, non ancora online), `da decidere`.

Online: **26.12.31 Scoiattolo** (f3ba54b). Storia in `versions.md`. Tutte le richieste dell'utente fino al 31/12/2026 sono online.

## 1. In corso
| N. | Attività | Chi | Stato |
|---|---|---|---|
| Z0 | Feedback dell'utente del 31/12/2026: "togli il fatto che devo per forza comprare una torre come prima cosa, posso comprare" (messaggio troncato; GM lo legge come "qualsiasi cosa per prima"). Zattere e lastre anche senza torri; esce da sola come "Lontra" | DEV, GM | in corso |
| Z1 | Spinte: più Raidho insieme a Laguz tolgono spinta (20 casi su 9 torri), contro G-05. Approvato (D-066): la spinta arrivata nella pausa aspetta. Poi QA rimisura Laguz | DEV, QA | da fare, dopo Z0 |
| Z2 | Altri oggetti del bazar, se le pozioni piacciono | GM | dopo il parere dell'utente |

## 1 bis. Feedback dell'utente su Procione, 31/12/2026
Testo: "Alcuni feedback su procione:
- togli il blocco che mi costringe a comprare una torre come prima cosa, posso comprare quello che voglio
- allo stesso modo, durante la battaglia si può comprare tutto e fare tutto
- i boss hanno una quantità di vita troppo alta: arrivo a un punto in cui distruggo facilmente qualsiasi nemico appena spawna ma ai boss non tolgo neanche metà vita. Rallentali un po' e riduci la vita tipo del 25%
- a fine livello, va fatto un recap dei rubini ottenuti, sulla base di quante vite sono rimaste (1 rubino ogni 5), quante ondate si ha completato (1 rubino ogni 5), quanti soldi si ha risparmiato (1 rubino ogni 10) e bonus primo completamento. Rivedi l'economia di yggdrasil in base a questi nuovi valori
- la schermata di yggrdasil dev'essere navigabile in tutte e 5 le direzioni e zoomabile
- il prezzo delle torri deve aumentare solo di 1 alla volta"

Scelte in D-067, piano in fondo a `m2.md` (gruppo AA).

| N. | Attività | Chi | Stato |
|---|---|---|---|
| AA1 | Prima mossa libera | DEV, GM | in uscita con Lontra |
| AA2 | Boss: vita -25% rispetto a Procione, più lenti; nemici comuni di fine partita un po' più robusti. Esce per primo, come "Bradipo" | DEV, QA | in corso |
| AA3 | In battaglia si compra e si fa tutto, zattere comprese | DEV | da fare |
| AA4 | Riepilogo dei rubini a fine livello e nuova economia di Yggdrasil | DEV, ART, QA | da fare |
| AA5 | Yggdrasil: si trascina in ogni direzione e si ingrandisce | DEV, ART | da fare |
| AA6 | Prezzo delle torri +1 alla volta: è già così da Scoiattolo (in Procione era fisso). Da chiarire con l'utente se intendeva i potenziamenti | GM | da decidere |

## 2. Già previste
| N. | Attività | Stato |
|---|---|---|
| D1 | Tutorial giocato (G-14) | da fare |
| D2 | Accessibilità: posa con due tocchi, testo regolabile, volumi separati, daltonismo (U-04, 05, 10, 12) | da fare |
| D4 | Codice delle scoperte dell'Edda da scambiare con gli amici | da fare |
| D5 | Prova su telefoni veri: velocità, tocco, leggibilità (T-04) | serve l'utente |
| D8 | Lastre del livello 2: farle convenire davvero (D-057), dopo il Gran Tricheco | da fare |
| D9 | "Senza fusioni" a difficile sotto il 10% nei livelli 2 e 3 | con D6 |
| D10 | Audio e gioco su Safari per iPhone: finora provato solo Chrome | serve l'utente |
| D6 | 400 partite per stile sui valori finali, prima di chiudere M2; guardare le zattere nel livello 1 a difficile (+9, ondate 14-15) | da fare |
| D7 | Riordino di fine milestone: codice, asset e file troppo grandi | da fare |
| E1 | Pubblicità a fine livello, acquisto da 2,99 €, consensi e privacy (B-01...B-08) | M3 |
| E2 | Xcode, SDK Android, account Apple, Google e AdMob, verifica "trader" | M3, serve l'utente |
| E3 | Ricerca del nome nei registri dei marchi | prima di M3 |
| E4 | Icona adattiva di Android | M3 |
| F1 | Altre rune (Fehu, Jera, Gebo, Perthro, Nauthiz) e le idee in "Dopo la prima versione" di `vision.md` | dopo |

## 3. Pareri attesi dall'utente
Musica e suoni (nessuno del team può ascoltarli), leggibilità e tocco sul telefono, difficoltà di facile e medio, gradimento delle lastre di ghiaccio.
