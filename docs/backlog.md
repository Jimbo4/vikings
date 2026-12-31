# Lista delle attività

**L'unico elenco di tutto ciò che resta da fare.** Si legge per primo quando si riprende il lavoro. Lo aggiorna GM:
- ogni richiesta dell'utente entra qui **subito**, con le sue parole, prima di essere assegnata;
- una voce si toglie solo quando è **online**: la storia resta in `decisions.md` e nella tabella di `m2.md`;
- chi del team scopre qualcosa da fare e non lo fa subito lo segnala a GM, che lo scrive qui.

Stati: `da fare`, `in corso`, `pronta` (su main, non ancora online), `da decidere`.

## 1. In corso: gruppo V
Online: gruppo U, versione `26.12.30-4b24fac` (boss a tacche, cuori, anguilla, ali, stretti).

| Attività | Chi | Stato |
|---|---|---|
| Passo 4: ondate, Edda, annunci, piuma della fenice; musica collegata | DEV | pronta |
| Giro a schermo sui nemici nuovi | ART | fatto, nessuna correzione ai disegni |
| Ritocchi che non bloccano: freccia sopra le stelle, spruzzo sopra la punta dello stendardo, monete a tre cifre contro la bandierina | DEV | pronta (29c468f) |
| Giro unico sui valori | QA | fatto, approvato (D-060) |
| Schermata di Yggdrasil di oggi: usa già i nodi nuovi da 33 px nella disposizione vecchia, controllare che nulla si tocchi | ART | fatto, si legge bene |
| Valori di QA e nome dell'animale nella versione | DEV | in corso |
| Prova e pubblicazione della versione "Castoro" | GM | da fare |

**Richiesta dell'utente del 31/12/2026 (D-059):** "ricordati quando hai delle versioni sufficientemente stabili di pubblicarle, in modo che io le possa testare. Dai un nome più semplice per un essere umano alle versioni, ad esempio mettici sempre un nome di animale diverso dopo, così mi ricordo più facilmente quella a cui ho giocato". Registro in `versions.md`. Stato: in corso (DEV, nome nel titolo).

## 1 bis. Gruppo X: feedback dell'utente del 31/12/2026, precede il gruppo W
"un primo feedback: bisogna far spawnare più mostri che stunnano le torrette, perchè altrimenti il gioco si svolge tutto all'inizio: se fai testare a QA la tattica di mettere una zattera all'inizio del percorso per colpire subito tutti i nemici, vedrà che è la più potente e va nerfata con nemici che stunnano e con mappe che hanno piu ingressi"

| N. | Attività | Chi | Stato |
|---|---|---|---|
| X1 | Misurare la tattica "tutto all'ingresso": zattera e torri ammassate all'inizio del percorso, contro torri distribuite | QA | in corso |
| X2 | Più nemici che stordiscono le torri: Lupetto dalle prime ondate, lupo in tutti i livelli | ART, DEV | in corso |
| X3 | Mappe con più ingressi (piano in fondo a `m2.md`, D-061) | DEV, ART | in corso |

## 2. Richieste dell'utente del 30/12/2026
Tra virgolette le parole dell'utente. Sotto, come le interpreta GM.

### Gruppo V: nemici e boss finali
Piano in fondo a `m2.md`.

| N. | Parole dell'utente | Note di GM | Stato |
|---|---|---|---|
| V1 | "ogni fine livello, come 20esima ondata, arriva il boss finale: ogni livello ne ha uno diverso, tematico, caratterizzato da una meccanica o gimmick unica, con molta vita" | A **ogni difficoltà**. Livello 3: Kraken (tentacoli). Livello 1: Re Castoro. Livello 2: Gran Tricheco (D-056); sostituiscono il Drago anziano dell'ondata 20. Barra a tacche | in corso |
| V2 | "fare nemico avanzato (lupo mannaro body builder con occhiali da sole che nuota) che ogni tot secondi fa un'onda d'urto che disabilita le torrette vicine" | Grande, 3 cuori. L'onda si annuncia con una posa da culturista: si capisce e si può prevenire. Le torri si riaccendono da sole | in corso |
| V3 | "aggiungi la balena come nemico grande subacqueo" | Grande, 3 cuori, si immerge. Deve sempre riemergere a tratti | in corso |
| V4 | "aggiungere nemico raro che è una fenice con drop coda di fenice, che fa risorgere una vita" | Volante, rara, passa e se ne va: premio se la abbatti, nessun danno se scappa. La coda riporta sulla spiaggia un vichingo caduto; con la ciurma completa dà oro | in corso |

### Gruppo W: Yggdrasil e torri nuove
Piano in fondo a `m2.md`, scelte in D-058. Disegni approvati. Passo 1 (le due torri) su main e nascosto (684c99a); resta il bianco anche sul pannello (D-060). Poi i passi 2 e 3.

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
| D3 | Musica per menu, preparazione, battaglia e boss (A-05); nessuno del team può ascoltarla, la giudica l'utente nel gioco | brani pronti (af5a139), DEV li collega con il gruppo V |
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
Suoni (nessuno del team può ascoltarli), leggibilità e tocco sul telefono, difficoltà di facile e medio, gradimento delle lastre di ghiaccio.
