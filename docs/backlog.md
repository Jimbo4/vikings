# Lista delle attività

**L'unico elenco di tutto ciò che resta da fare.** Si legge per primo quando si riprende il lavoro. Lo aggiorna GM:
- ogni richiesta dell'utente entra qui **subito**, con le sue parole, prima di essere assegnata;
- una voce si toglie solo quando è **online**: la storia resta in `decisions.md` e nella tabella di `m2.md`;
- chi del team scopre qualcosa da fare e non lo fa subito lo segnala a GM, che lo scrive qui.

Stati: `da fare`, `in corso`, `pronta` (su main, non ancora online), `da decidere`.

Online: **26.12.31 Castoro** (6f1b7c9). Storia in `versions.md`.

## 1. In corso: gruppo X: feedback dell'utente del 31/12/2026, precede il gruppo W
"un primo feedback: bisogna far spawnare più mostri che stunnano le torrette, perchè altrimenti il gioco si svolge tutto all'inizio: se fai testare a QA la tattica di mettere una zattera all'inizio del percorso per colpire subito tutti i nemici, vedrà che è la più potente e va nerfata con nemici che stunnano e con mappe che hanno piu ingressi"

| N. | Attività | Chi | Stato |
|---|---|---|---|
| X1 | Misurare la tattica "tutto all'ingresso": zattera e torri ammassate all'inizio del percorso, contro torri distribuite | QA | fatto: l'utente ha ragione (`qa/reports/m2-entrance.md`) |
| X2 | Più nemici che stordiscono le torri: Lupetto dalle prime ondate, lupo in tutti i livelli. Con l'ultimo ululato (D-062) | DEV | pronta (14e50fe) |
| X3 | Mappe con più ingressi (piano in fondo a `m2.md`, D-061) | DEV, ART | pronta (b09305c) |
| X4 | Mappe 1 e 2 con rive non edificabili vicino agli ingressi: rimedio trovato da QA e approvato | DEV, ART | pronta (2dfb59e), ART aggiunge varianti di pini e montagne |
| X9 | Valori sulle mappe corrette (D-064) | QA, DEV | approvati, DEV li inserisce |
| X5 | Giro a schermo su mappe, ingressi e ululato | ART | fatto (2db80ef) |
| X6 | Il segno dell'ingresso deve comparire dopo la rottura del blocco (0,8 s) | DEV | pronta |
| X8 | Nel menù iniziale, dietro il logo, nascondere il segno del teschio e la bandierina con il numero. **Prima dell'uscita** | DEV | pronta (a28c0e8) |
| X10 | Un numero enorme in un salvataggio rovinato vale diverso su ARM e x86 (`progress.gd`): il test ha fermato la pubblicazione su GitHub (run 52878428696) | DEV | in corso |
| X7 | Pubblicazione come Procione: provata da GM (395ac18), da rilanciare dopo X10 | GM | in corso |

## 1 bis. Gruppo Y: il bazar, feedback dell'utente del 31/12/2026
"Alcuni feedback: aumenta la frequenza con cui escono zattere 1 quadretto (costo 2), quelle a 2 quadretti costano 3 e quelle a 3 quadretti costano 4. Fai che le zattere ogni round rerollano invece che quando comprate, quindi il giocatore deve scegliere se prenderle in quel round o cambiano. Oltre alle zattere in quei tre slot del "bazaar" possiamo introdurre anche altri oggetti: pozioni che danno bonus temporanei quando trascianti su una torre ad esempio. Metti il malus che ogni volta che acquisti una torre il suo costo aumenta di 1, per disincentivare lo spam delle torri più forti"

Piano in fondo a `m2.md`, scelte in D-063. Esce subito dopo il gruppo X, insieme all'albero (gruppo W), con un solo giro di QA.

| N. | Attività | Chi | Stato |
|---|---|---|---|
| Y1 | Zattere: prezzi 2 / 3 / 4 (e 5 per quattro quadretti), quelle da 1 più frequenti | DEV | pronta dietro `--next` (73a9a48) |
| Y2 | I tre posti cambiano a ogni round; ciò che si compra lascia il posto vuoto fino al round dopo | DEV | pronta dietro `--next` (73a9a48) |
| Y3 | Ogni torre costa 1 moneta in più per ogni torre dello stesso tipo in campo | DEV | pronta dietro `--next` (73a9a48) |
| Y4 | Pozioni da trascinare su una torre. Tavola di ART approvata (`sheet_y`), in esportazione | ART, DEV | pronta dietro `--next` (73a9a48) |
| Y6 | Giro unico di QA su W e Y; il bot deve saper comprare e usare le pozioni | QA | in corso |
| Y7 | Giro a schermo | ART | fatto (33b1514) |
| Y8 | Ritocchi alla bevuta: la freccia del potenziamento copre la bottiglia; la runa in bottiglia sparisce mentre si inclina | DEV | in corso |
| Y9 | Prova e pubblicazione con un animale nuovo | GM | da fare |
| Y5 | Altri oggetti del bazar, se le pozioni piacciono | GM | dopo il parere dell'utente |

## 2. Richieste dell'utente del 30/12/2026
Tra virgolette le parole dell'utente. Sotto, come le interpreta GM.

### Gruppo W: Yggdrasil e torri nuove
Piano in fondo a `m2.md`, scelte in D-058. Disegni approvati. Passo 1 (le due torri) su main e nascosto (684c99a); Il bianco copre tutto lo schermo (b850bf3). Passo 2 (l'albero) su main, nascosto dietro `--next` (27b75de); 'Colpi duri' +10% danni, un grado, 3 rubini. Giro a schermo di ART fatto. Passo 3 fatto (079017f): rubini 4/8/14 e differenza a chi ha già vinto, versata una volta sola. **Codice completo**, nascosto; manca il giro di QA, insieme al gruppo Y.

**W1. L'albero.** "la forma dei talenti di yggdrasil deve essere più come un albero: il primo talento è al centro, e tutti gli altri sono oscurati. Poi quando compro il primo una linea lunga va verso l'alto e una linea lunga va verso il basso (metaforicamente tronco dell'albero astratto) e entrambe si diramano in tre. Sotto i tre rami avranno come potenziamenti nuove torri da sbloccare, all'inizio ce ne sono 3 fra cui scegliere che poi si diramano sotto. Sopra la chioma è divisa in 3 sezioni di cui all'inizio si può scegliere una ciascuna: in alto a sinistra potenziamenti legati ai soldi, in alto al centro sblocca rune e potenziamenti relativi alle rune, in alto a destra potenziamenti generici delle torri (più range, più danno) e varie ed eventuali"
- Radici: torri. Chioma: soldi, rune, torri in generale. I 20 nodi di oggi si ridistribuiscono; manca un nodo per il danno. I rubini già spesi non si perdono. Stato: da fare.

| N. | Parole dell'utente | Note di GM | Stato |
|---|---|---|---|
| W2 | "idea per una nuova torre, ispirata all'arma zodiac di ratchet e clank 2: molto costosa, torre nera con tre artigli verso l'alto, carica molto a lungo ma poi fa un'onda d'urto gigante che fa diventare lo schermo tutto bianco e danneggia molto tutti i nemici" | Solo ispirazione: nome e disegno nostri, proposta "Ragnarök". La carica si vede sugli artigli. Il bianco è **una sola dissolvenza morbida**, mai un lampeggio (U-06), attenuabile dalle opzioni. In fondo a una radice | da fare |
| W3 | "idea per una nuova torre: una torre che si può mettere nell'acqua, come ad esempio un piccolo kraken viola" | Prima torre che sta in acqua senza zattera. Da decidere se blocca il passaggio: proposta sì, con la regola dell'ultima strada sempre aperta | da fare |

## 3. Già previste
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

## 4. Pareri attesi dall'utente
Musica e suoni (nessuno del team può ascoltarli), leggibilità e tocco sul telefono, difficoltà di facile e medio, gradimento delle lastre di ghiaccio.
