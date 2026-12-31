# Requisiti

Ogni requisito ha un ID, la milestone in cui serve e un modo per verificarlo. In caso di contrasto con `vision.md` decide GM. I numeri di gioco sono punti di partenza da correggere con le prove.

## Milestone

| | Obiettivo | Si passa avanti se |
|---|---|---|
| **M0** | Fondamenta: ruoli, ricerca, requisiti, progetto | Documenti coerenti, progetto che si avvia |
| **M1** | Prototipo: capire se è divertente. Livello 1 a difficoltà media, 5 torri, 5 rune, 5 classi di nemici, zattere a pagamento | L'utente lo gioca e vuole rigiocarlo; almeno 3 build diverse per torre principale o bindrune vincono almeno il 60% delle partite del bot |
| **M2** | Prima versione completa: 3 livelli x 3 difficoltà, rubini, Yggdrasil, 10 torri, 8 rune, 9 bindrune, 8 nemici e un boss, grafica e audio definitivi | Dal primo avvio all'albero completo senza bug bloccanti, provato su un telefono vero |
| **M3** | Pubblicità, acquisto, privacy, rifinitura, build per gli store | Percorsi di prova completi su iOS e Android; bilanciamento e accessibilità approvati da QA |
| **M4** | Beta chiusa e pubblicazione | Nessun problema grave aperto |

## Gioco

| ID | M | Requisito | Verifica |
|---|---|---|---|
| G-01 | M2 | Griglia 11x15 (dimensione letta dalla mappa) con acqua, terra edificabile e montagna; circa 50 caselle di terra nel livello 1, al massimo 3 nelle prime cinque righe (D-042) | Un livello si aggiunge senza toccare il codice; controllo sui dati |
| G-02 | M2 | Ogni nemico sceglie a caso una rotta tra quelle aperte, volanti compresi; nessuna rotta è assurdamente lunga (al massimo 1,5 volte la più breve) | Test: ogni passaggio intorno a un'isola è usato da almeno il 25% dei nemici; stesso seme, stesse rotte; una rotta chiusa non si usa |
| G-03 | M1 | Le zattere si comprano: 3 posti, che cambiano a ogni round; quello comprato resta vuoto fino al round dopo. Costano 2, 3, 4 e 5 monete per 1, 2, 3 e 4 quadretti (D-063). Un pezzo che chiude ogni passaggio è rifiutato con una spiegazione | Test con posizionamenti casuali: esiste sempre un percorso; nessun oro speso se la posa è rifiutata |
| G-22 | M1 | Il percorso dei nemici non è mai indicato, nemmeno posando una zattera | Prova manuale |
| G-23 | M2 | Classi e quote chiedono risposte diverse: il Lanciere colpisce solo i galleggianti, l'Arciere solo i volanti. Nessun limite di copie | Bot: con un solo tipo di torre non vince mai a medio; ogni classe ha una torre migliore delle due di base |
| G-24 | M1 | Nemici a pezzi: ogni pezzo segue la scia, ha vita e stati propri; regole in `vision.md` | Test su curve, morte di ogni pezzo e della testa |
| G-25 | M1 | Ogni torre ha una forma d'attacco propria, e ogni runa vi si somma in modo visibile | Laboratorio su ogni torre e runa; revisione di GM |
| G-26 | M1 | Oro solo in numeri interi: nemici comuni 1, torri da 5 a 9, mai prezzi oltre le decine. All'inizio basta per una sola torre, a ogni difficoltà | Controllo sui dati |
| G-27 | M2 | 20 ondate: 1-2 nemici nella prima, crescita graduale, massimo 16 nell'ultima; livello di 10-14 minuti a velocità normale | Controllo sui dati; durata misurata con il bot |
| G-28 | M2 | Si parte con il solo Lanciere; alle ondate 4, 8, 12 e 16 si aggiunge una torre estratta a caso, la prima contro i volanti, la seconda contro i sommersi; volanti dall'ondata 4, immersioni dall'8 | Test su 1000 semi; torre bloccata non acquistabile |
| G-29 | M2 | Una zattera usata bene fa vincere di più per la posizione e i passaggi che chiude; nessun premio di portata (D-048) | Bot |
| G-30 | M2 | Alcuni nemici si immergono: visibili come sagoma, colpiti solo da chi arriva ai sommersi | Test su ogni torre; nessun nemico comune resta immerso per sempre |
| G-31 | M2 | Dopo il titolo, menù con Livelli, Yggdrasil, Edda perduta. Livelli come rettangoli a tutto schermo che scorrono | Prova dall'avvio vero |
| G-32 | M2 | Un tocco su una torre del pannello, una runa o un posto bloccato ne apre la spiegazione: una riga sola e i numeri essenziali. Un tocco su una torre posata mostra anche cosa fa ogni runa che porta, gli incavi vuoti e il potenziamento | Prova con tocchi veri |
| G-33 | M2 | Ogni livello si apre con uno della ciurma che racconta la storia in una frase; tre nel primo, con obiettivo, comandi e zattere. Ogni vichingo ha un nome, visibile quando parla o salta | Prova manuale |
| G-04 | M2 | Si costruisce, si potenzia (tre volte, toccando la torre) e si vende, anche in pausa; il prezzo di una torre è sempre lo stesso | Prova manuale e test |
| G-05 | M2 | Le rune si incidono sulla singola torre, tre incavi fin dall'inizio, i vuoti visibili; modificano lancio, volo, impatto e uccisione | Due torri uguali con rune diverse; ogni coppia mostra entrambi gli effetti e non è mai peggiore di una singola; ogni terna funziona |
| G-06 | M2 | Idolo che rallenta; Totem con fulmine a catena: dal primo nemico a un vicino della stessa quota, uno alla volta, mai ad area | Test: due nemici lontani tra loro non sono mai colpiti insieme |
| G-07 | M1 | Reazioni definite come regole generali, indipendenti dalla fonte | Test per ogni reazione, e ognuna avviene in partite normali del bot |
| G-08 | M1 | Le catene di effetti hanno un limite: tre generazioni per colpo e 300 colpi attivi, scartando prima le generazioni più alte | Test con le combinazioni peggiori: nessun colpo attivo 10 s dopo l'ultimo attacco |
| G-09 | M2 | Le ondate partono solo su comando del giocatore, senza conto alla rovescia, e solo quando non ci sono più nemici in campo; nessun premio per l'anticipo (D-045). Velocità normale pari al 75% di quella di bf7aeb3, veloce il doppio, pausa | Test: il comando è rifiutato finché resta un nemico, Guardiano compreso |
| G-10 | M1 | 10 vichinghi visibili sulla riva come punti vita; chi supera le difese ne fa partire 1 o 2 secondo il nemico (mai più di 2, boss escluso); il nemico resta visibile finché il salto non lo colpisce (D-034); schermate di vittoria e sconfitta | Prova manuale |
| G-11 | M1 | Bindrune con nome, simbolo e annuncio alla prima scoperta (almeno 3) | Prova manuale |
| G-12 | M2 | 3 livelli, ognuno a facile, medio e difficile, definiti nei dati; sblocco progressivo; salvataggio a ogni inizio ondata | Chiudere e riaprire non annulla le perdite e non cambia le rune offerte |
| G-13 | M2 | Rubini a fine livello con riepilogo: 1 ogni 5 vichinghi, 1 ogni 5 ondate, 1 ogni 10 monete (al massimo 3, D-073), più il bonus di prima vittoria (D-067); mai acquistabili | Test: premio di prima vittoria dato una sola volta |
| G-14 | M2 | Tutorial giocato, senza pagine di testo: si impara a costruire, posare una zattera e fondere due rune entro il primo livello | Una persona che non conosce il gioco ci riesce senza aiuto |
| G-15 | M2 | Edda perduta: pagine da sfogliare con torri, mostri, rune e fusioni; numeri letti dai dati, nessuna battuta; le voci mai viste sono pagine strappate | Test: i numeri mostrati coincidono con i dati |
| G-16 | M2 | Yggdrasil: all'inizio un solo nodo; ogni acquisto scopre i vicini. Prima si tocca un nodo e si legge cosa fa, poi si preme "Compra"; nulla è già selezionato e dopo un acquisto non si seleziona altro | Test: nessun acquisto senza aver scelto il nodo |
| G-17 | M1 | Nessuna strategia dominante | Soglie di bilanciamento in `qa/plan.md`; ogni runa ha almeno una build vincente |
| G-18 | M2 | Élite a caso, dalla seconda ondata, con garanzia dopo due ondate senza: almeno 6 rune in 20 ondate; comportamento coerente con la runa, che va nella sacca e si trascina su una torre | Test su 1000 semi: mai meno di 6; runa ottenuta anche se arriva a riva |
| G-20 | M2 | Facile: l'inesperto vince quasi sempre (almeno 95%) con almeno 6 vichinghi in media. Medio: l'inesperto vince spesso (75-90%) con 2-4 vichinghi in media. Difficile: l'esperto 40-60%, l'esperto senza fusioni meno del 10%, l'inesperto quasi mai | Bot, vittorie **e vichinghi rimasti**, con albero vuoto |
| G-21 | M1 | Un vichingo dice una battuta in un fumetto quando salta e quando viene toccato, senza fermare il gioco: 10 e 10 a testa, in `vikings.csv` | Prova manuale; nessuna ripetizione finché non sono finite; il salto ha la precedenza sul tocco |
| G-19 | M2 | Durante l'ondata si compra e si fa tutto, zattere comprese; mai su un nemico e mai lasciandolo senza strada; movimento in 4 direzioni (D-067) | Test con posizionamenti casuali durante le ondate |

## Interfaccia e accessibilità

| ID | M | Requisito | Verifica |
|---|---|---|---|
| U-01 | M1 | Verticale, giocabile con una mano, da 16:9 a 21:9 e su tablet, rispettando notch e barre di sistema. La scala considera anche l'altezza minima di 480 px (base 270 px di larghezza), con bande laterali sui tablet | Schermate a diverse risoluzioni |
| U-11 | M2 | Interfaccia minimale secondo `vision.md`: tutte le informazioni e i comandi nel pannello in basso, nessun riquadro annidato, un solo colore d'accento | Revisione di GM sulle schermate finte e nel gioco |
| U-02 | M1 | Pulsanti di almeno 44x44 pt. Le caselle possono essere più piccole (circa 35 pt): aggancio alla casella valida più vicina e anteprima sopra il dito | Misura sulle schermate |
| U-03 | M1 | Ogni runa mostra una descrizione chiara dell'effetto; le fusioni ignote appaiono come "???" | Prova manuale |
| U-04 | M2 | Nessuna informazione affidata solo al colore: anche forma o simbolo | Prova con simulazione di daltonismo |
| U-05 | M2 | Contrasto del testo almeno 4,5:1; dimensione del testo regolabile | Misura |
| U-06 | M1 | Mai più di 3 lampi al secondo; interruttore per scosse e lampi | Misura sui fotogrammi |
| U-10 | M2 | Volumi separati, vibrazione disattivabile | Prova manuale |
| U-07 | M2 | Tutto giocabile senza audio | Prova manuale |
| U-08 | M2 | Italiano e inglese completi; il resto pronto per altre lingue | Test sulle chiavi mancanti |
| U-09 | M1 | Torri e zattere si comprano trascinandole sul fiordo; il pezzo segue il dito dal pannello al rilascio, senza mai sparire (D-032); rilascio non valido = nessuna spesa; annullamento dell'ultima posa | Prova con tocchi veri, dall'avvio normale e nel browser |
| U-12 | M2 | In alternativa al trascinamento, un'opzione per posare con due tocchi | Prova manuale |

## Grafica e audio

| ID | M | Requisito | Verifica |
|---|---|---|---|
| A-01 | M2 | Campo di gioco: caselle da 32x32 px; interfaccia, ciurma e riva alla base di 270x585 (minimo 270x480). Il campo si mostra a 3/4 della scala dell'interfaccia; tavolozza unica e limitata, contorno blu notte | Controllo automatico dei colori |
| G-34 | M2 | Un boss che arriva a riva porta via tanti vichinghi quante sono le tacche ancora intere; la barra lo mostra per tutta la lotta | Test su ogni numero di tacche; prova dall'avvio vero |
| A-10 | M2 | Ogni livello ha un mondo proprio, secondo `vision.md`; torri e nemici si leggono su tutti e tre | Miniature affiancate e in grigio |
| A-02 | M1 | Strumento riutilizzabile per creare, animare, controllare ed esportare gli sprite | Tutti gli asset si rigenerano con un comando, con risultato identico |
| A-03 | M1 | Torri, nemici e quote si distinguono a grandezza reale | QA li riconosce in miniatura e in scala di grigi |
| A-07 | M1 | Stile essenziale: al massimo 2 toni per materiale più il contorno, niente trama, dettagli di almeno 2 px salvo gli occhi | Controllo automatico dei toni e revisione di GM |
| A-08 | M2 | Una densità di pixel per il campo e una per interfaccia e riva; torri entro 28x32 px, nemici comuni entro 28, grandi entro 36; Guardiani e boss liberi | Controllo automatico delle dimensioni per classe |
| A-09 | M2 | Una sola prospettiva per ogni asset: faccia superiore e davanti visibili, mai il profilo puro | Scena con tutti gli asset affiancati, revisione di GM e dell'utente |
| A-04 | M2 | Ogni runa cambia l'aspetto della torre e dei colpi, anche in combinazione | Schermate delle combinazioni |
| A-05 | M2 | Musica per menu, preparazione, battaglia e boss, che cresce con la tensione; suoni per ogni azione | Ascolto; cicli senza stacchi |
| A-06 | M1 | Tutto originale, oppure CC0/OFL e indicato in `CREDITS.md` | Controllo a ogni milestone |

## Tecnica

| ID | M | Requisito | Verifica |
|---|---|---|---|
| T-01 | M1 | Simulazione separata dalla grafica, a passo fisso e con seme casuale: stesso seme e stesse mosse danno lo stesso risultato | Test di ripetizione |
| T-02 | M1 | Partite eseguibili senza grafica, giocate da un bot, per misurare il bilanciamento | Almeno 100 livelli in circa un minuto, su più processi |
| T-03 | M1 | Contenuti in file di dati, validati all'avvio e nei test | Un dato errato produce un messaggio chiaro |
| T-04 | M2 | 60 fps su iPhone 11 e su un Android di fascia media, con 80 nemici e 300 colpi | Misura su dispositivo |
| T-05 | M2 | Salvataggi con versione, controllo di integrità e scrittura atomica; se il file è rovinato il gioco riparte senza bloccarsi | Test con file corrotti |
| T-06 | M2 | Verifiche automatiche su GitHub: test, segreti, avvio del progetto. Permessi minimi e azioni bloccate per hash | Esecuzione verde |
| T-07 | M3 | App sotto i 150 MB, avvio sotto i 4 secondi | Misura |
| T-08 | M2 | Funziona senza connessione | Prova in modalità aereo |

## Pubblicità, acquisto e privacy

| ID | M | Requisito | Verifica |
|---|---|---|---|
| B-01 | M3 | Annuncio a schermo intero solo a fine livello, dopo la schermata del risultato e prima della scelta successiva. Mai durante il gioco, all'avvio o dopo "Riprova" | Prova manuale |
| B-02 | M3 | Nessun annuncio nei primi due livelli dopo l'installazione | Test |
| B-03 | M3 | Se l'annuncio non è pronto o manca la rete, si prosegue subito | Prova in modalità aereo |
| B-04 | M3 | Acquisto unico "Togli la pubblicità per sempre" a 2,99 €, non consumabile, con ripristino. Il prezzo e lo stato dell'acquisto arrivano dallo store, con copia locale per l'uso senza rete, mai dal salvataggio. Gestisce conferma e pagamenti in sospeso | Acquisto, rimborso e reinstallazione in ambiente di prova |
| B-05 | M3 | Consenso GDPR prima di caricare annunci e, su iOS, richiesta di tracciamento. Il rifiuto non limita il gioco e la scelta si può cambiare dalle opzioni | Prova su entrambe le piattaforme |
| B-06 | M3 | Informativa privacy, dichiarazioni degli store e manifest privacy coerenti con i dati raccolti davvero | Controllo QA |
| B-07 | M3 | Nessuna statistica raccolta da noi nella 1.0 | Controllo del traffico di rete |
| B-08 | M3 | Pubblico dichiarato dai 13 anni in su | Schede degli store |

## Cosa servirà dall'utente

| Quando | Cosa | Perché |
|---|---|---|
| Fine M1 | Giocare e dire cosa diverte e cosa annoia | Decide se proseguire o cambiare |
| M2 | Xcode (gratuito, dall'App Store) e SDK Android; un telefono per le prove | Creare le app |
| Prima di M3 | Verificare se sei un "trader" per il Digital Services Act; in quel caso preparare recapiti dedicati | Apple pubblica indirizzo, telefono ed email di chi vende nell'UE |
| M3 | Account Apple Developer (99 $ l'anno), Google Play Console (25 $ una tantum) e AdMob | Pubblicare, vendere e mostrare annunci |
| M4 | Almeno 12 persone con Android per 14 giorni consecutivi | Google lo richiede agli account personali creati dopo il 13 novembre 2023 |
