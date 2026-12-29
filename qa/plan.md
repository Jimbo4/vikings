# Piano di prova

Come QA verifica Vikings. I requisiti sono in `docs/requirements.md`; qui c'è **come** si provano e **quando** falliscono. Le soglie sono approvate da GM (D-011).

## Principi

1. Si prova il gioco in esecuzione, non il codice letto.
2. Ogni problema ha un modo per riprodurlo: comando, seme, mosse, atteso, ottenuto.
3. Il bot misura equilibrio e guasti. **Non misura il divertimento**: per quello serve una persona.
4. Una prova ripetuta due volte diventa un test o uno strumento in `qa/` o `game/tests/qa/`.
5. Un test verde che imposta lo stato a mano non dimostra che la cosa accada in partita.

## Livelli di prova

| Livello | Quando | Durata | Contenuto |
|---|---|---|---|
| Rapido | a ogni consegna | circa 1 minuto | Test di DEV, dati validi, ripetibilità, 100 livelli del bot |
| Completo | a ogni rapporto | fino a 15 minuti | Tutte le combinazioni di rune, 400 livelli per stile, zattere casuali |
| Manuale | a fine milestone | una sessione | Schermate, accessibilità, sicurezza, prova di gioco |

## Cosa serve da DEV per M1-Q2

Da descrivere in `game/README.md`. Senza queste voci Q2 non può partire:

- avvio senza finestra con livello, seme e opzioni; codice di uscita diverso da 0 in caso di errore;
- lettura dello stato: oro, ondata, vichinghi rimasti, torri, rune, nemici, caselle d'acqua con il loro stato, zattere rimaste, percorso;
- elenco delle mosse valide, e una mossa non valida restituisce un motivo senza cambiare lo stato;
- mosse: costruisci, migliora, vendi, posa zattera, scegli runa, incidi, chiama ondata, avanza di N passi;
- eventi con la fonte: danno per torre e per runa, reazioni, bindrune, uccisioni, fughe con i vichinghi partiti, colpi attivi, generazione dei colpi, colpi scartati dal limite;
- scenario di laboratorio: torre, rune e nemici scelti da me, senza ondate né oro, per misurare le combinazioni;
- opzione "runa sul tipo" oppure "runa sulla torre" (D-003);
- impronta (hash) dello stato, per confrontare due esecuzioni;
- dati sostituibili all'avvio, per provare costi e valori senza modificare i file del gioco.

## Il bot

| Stile | Domanda |
|---|---|
| `random` | Si vince a caso? Il gioco si rompe? |
| `mono_<torre>` | Basta una sola torre? |
| `mixed` | Una difesa varia è competitiva? |
| `menhir_hub` | Il Menhir è obbligatorio? |
| `maze` / `no_rafts` | Quanto valgono le zattere? |
| `rush` / `patient` | Chiamare subito le ondate è sempre meglio, o mai? |
| `no_runes` | Le rune contano davvero? |
| `fusion_<coppia>` | Ognuna delle 10 coppie di M1 ha almeno una build che vince? |
| `optimizer` | Parte dalla partita migliore, la modifica e tiene ciò che migliora: cerca le strategie rotte che non abbiamo previsto |

**Misure per livello:** vittoria, vichinghi rimasti, durata, oro speso e avanzato, danno per torre e runa, reazioni avvenute, lunghezza del percorso, massimo di colpi attivi, tempo per passo.

**Campione:** 100 livelli danno un errore fino a ±10 punti percentuali, 400 fino a ±5. Le decisioni di bilanciamento usano almeno 400 livelli, con gli **stessi semi** per tutti gli stili.

### Soglie di bilanciamento per M1

| Misura | Soglia | Se fallisce |
|---|---|---|
| Build diverse che vincono almeno il 60% | almeno 3, diverse per torre principale o bindrune | Blocca il passaggio a M2 |
| Vittorie di `random` | sotto il 10% | Livello troppo facile |
| Miglior `mono` rispetto alla miglior build mista | sotto il 60% delle sue vittorie | Strategia dominante |
| Quota di danno di una torre, media delle vittorie | sotto il 50% | Strategia dominante |
| Vittorie togliendo una torre qualsiasi | almeno la metà di prima | Torre obbligatoria |
| `no_runes` | almeno 30 punti sotto `mixed` | Le rune non contano |
| Ogni runa (G-17) | almeno una build che la usa vince almeno il 60% | Runa inutile |
| `rush` contro `patient` | differenza sotto 20 punti | Scelta finta |
| Reazioni di M1 (elenco sotto) | tutte presenti in almeno il 20% delle partite `mixed` | Il mare non reagisce |
| Durata a velocità x1, pause escluse | 3-4 minuti in almeno l'80% dei casi | Ritmo sbagliato |

## Regola della somma (G-05)

Rune di M1: `kenaz`, `isa`, `thurisaz`, `hagalaz`, `berkano`. Si prova ogni insieme in laboratorio, su ogni torre che attacca, con gli stessi semi e tre bersagli: un nemico solo, un gruppo fitto, una fila.

| Insieme | Quanti | Dove |
|---|---|---|
| 1 runa | 5 | verifica rapida |
| 2 rune, comprese le doppie | 15 | verifica rapida |
| 3 rune, massimo 2 copie uguali | 30 | verifica completa |
| Torre più Menhir, da 4 a 6 rune, massimo 2 copie uguali | 141 | verifica completa |

Una fusione è valida se (per tre o più rune il confronto è con le fusioni più piccole che contiene):

1. **Entrambi gli effetti ci sono.** Gli eventi della coppia contengono quelli di ciascuna runa. Esempio: `kenaz`+`berkano` produce tre colpi per lancio, e **ognuno** incendia.
2. **Si distingue.** In almeno un bersaglio cambia di almeno il 10% danno totale, bersagli colpiti, tempo di controllo o area rispetto a ciascuna runa singola.
3. **Non è mai peggiore.** Per ogni misura e ogni bersaglio, la coppia vale almeno il 95% della migliore delle due singole. Il 5% copre solo la casualità.
4. **L'ordine non conta.** Stesse rune in incavi diversi, o ricevute dal Menhir, danno lo stesso effetto.
5. **Ha senso per una persona.** Nella prova di gioco si mostrano le due descrizioni e si chiede cosa succederà. Se la previsione non coincide con la fusione, il problema è della fusione o del testo, non del giocatore.

Bindrune da verificare anche per il tocco in più: `muspell_fan`, `surtr_rain`, `skadi_hail`, `loyly`, `aurora`. Le altre 5 coppie non hanno un nome, ma rispettano le stesse regole.

## Reazioni di M1 (G-07)

Ognuna si prova in laboratorio da **ogni** fonte e poi si conta nelle partite normali del bot.

| Reazione | Prova | Fallisce se |
|---|---|---|
| Fulmine sull'acqua | `thurisaz` su un galleggiante con altri vicini; ripetuta su un volante | La scarica non si propaga, oppure parte dall'acqua colpendo solo un volante |
| Bagnato + gelo | `isa` su nemico bagnato e su casella bagnata; poi attendo lo scioglimento | Nessun congelamento immediato, chi segue non rallenta, l'acqua sciolta non bagna |
| Congelato + colpo pesante | Catapulta su un nemico congelato con vicini | Nessuna ferita ai vicini, o reazione con un colpo leggero |
| Fuoco + gelo | Le due rune sulla stessa torre, poi su torri diverse, in entrambi gli ordini | Niente vapore, o uno dei due stati sparisce |
| Fuoco sull'acqua | Braciere e `kenaz` su una casella d'acqua | Nessuna chiazza, durata infinita, fiamme su roccia |

Da M2: vapore che fa emergere i sommersi, onda che sposta le fiamme.

## Requisiti M1: prove

| ID | Prova | Fallisce se |
|---|---|---|
| G-01 | Aggiungo un secondo livello solo con un file di dati | Serve toccare il codice |
| G-02 | Percorso confrontato con una ricerca indipendente su 200 mappe casuali | Una lunghezza diversa, o un volante che devia |
| G-03 | 2.000 posizionamenti casuali | Nessun percorso valido, anteprima diversa dal risultato, rifiuto senza spiegazione |
| G-04 | Costruisci, migliora, vendi in ogni stato, compresi pausa e oro insufficiente | Oro negativo, duplicato o speso senza effetto |
| G-05 | Vedi "Regola della somma" | Una delle cinque condizioni non è rispettata |
| G-06 | Menhir di grado 1, 2 e 3, agli angoli, ai bordi, sulle zattere; due vicini alla stessa torre o tra loro; vendita | Rune diverse da una per grado, fuori dalle 8 caselle, somma tra due Menhir, effetto che resta dopo la vendita |
| G-07 | Vedi "Reazioni di M1" | Una reazione errata, o che non avviene mai in partita |
| G-08 | Combinazioni peggiori con 80 nemici ravvicinati che non muoiono | Oltre 300 colpi, una quarta generazione, un nemico colpito due volte dalla stessa generazione di una catena, colpi ancora attivi 10 s dopo l'ultimo attacco, passo sempre più lento |
| G-09 | Stesso seme e stesse mosse a x1, x2 e con pause; ondata anticipata subito e all'ultimo istante | Risultato diverso, premio oltre il 15% o non proporzionale all'attesa, terza ondata in campo |
| G-10 | Fuga di ogni tipo di nemico (Barchino 1, Corvo 1, Nave scudata 2), anche con un solo vichingo rimasto; vittoria e sconfitta nello stesso passo | Vichinghi sulla riva diversi dal conteggio, numero negativo, due schermate insieme |
| G-11 | Prima e seconda scoperta di ogni bindrune | Annuncio assente o ripetuto |
| G-17 | Vedi "Soglie di bilanciamento" | Una soglia non è rispettata |
| G-18 | Offerte su 1.000 semi, per ogni prima runa scelta | Meno di due rune diverse, o seconda offerta senza una bindrune con la prima |
| G-19 | Posa con un nemico in campo, in pausa e nell'istante in cui ne entra uno; due zattere che si toccano per lo spigolo | Posa accettata, o barca che passa in diagonale |
| U-01 | Schermate a 1080x1920, 1080x2340, 1080x2520, 1170x2532, 750x1334, 1640x2360 e 2048x2732 | Comandi tagliati, coperti dal notch o non raggiungibili |
| U-02 | Misura dei bersagli in punti su larghezze da 360, 375 e 390 | Comandi sotto 44 pt; caselle sotto 40 pt |
| U-06 | Fotogrammi registrati nella combinazione più rumorosa, con interruttore acceso e spento | Oltre 3 lampi in un secondo, o effetti che restano a interruttore spento |
| U-09 | Un livello intero con soli tocchi, dal telefono con la versione web | Un'azione che richiede il trascinamento |
| U-03 | Confronto tra descrizione ed effetto misurato in G-05 | Descrizione falsa, o fusione ignota rivelata |
| A-01 | Controllo automatico di tavolozza e dimensioni | Un colore fuori tavolozza |
| A-02 | Rigenero tutto due volte e confronto gli hash | File diversi |
| A-03 | Miniature in scala di grigi, senza etichette: riconosco torre, nemico e quota | Due elementi confusi |
| A-06 | Ogni file di terzi confrontato con `CREDITS.md`; confronto visivo con `../references/` | Origine ignota o ricalco |
| T-01 | 50 partite ripetute due volte in processi separati, hash a ogni ondata | Un hash diverso |
| T-02 | 100 livelli cronometrati | Oltre 90 secondi |
| T-03 | Dati rovinati: campo mancante, tipo errato, valore negativo, ID ignoto, file vuoto | Blocco, messaggio oscuro o dato accettato |

## Tentativi di aggirare il gioco

Da ripetere a ogni milestone: comprare e vendere a ripetizione, anche in pausa; migliorare e poi vendere; posare zattere nell'istante in cui entra un nemico; chiamare tutte le ondate insieme; vendere tutto prima dell'ultima fuga; cambiare runa mentre i colpi sono in volo; toccare due comandi nello stesso istante; uscire e rientrare durante una scelta.

## Accessibilità

- **Da M1:** lampi e interruttore (U-06), soli tocchi (U-09), costruzione possibile in pausa.
- **Da M2:** simulazione di protanopia, deuteranopia e tritanopia; contrasto almeno 4,5:1; testo ingrandito senza tagli in italiano e inglese; partita completa senza audio.
- **Su telefono, da M1 con la versione web:** una mano sola, destra e sinistra, contando i tocchi sbagliati su 30 posizionamenti. Oltre 3 errori è un problema alto.

## Sicurezza e contenuti

| Controllo | Da |
|---|---|
| Segreti in file e cronologia: `gitleaks git` | M1 |
| Hook attivo dopo un clone pulito | M1 |
| Dati personali in testi, metadati dei PNG, percorsi con il nome dell'utente, autori e messaggi dei commit: il repository è pubblico | M1, a ogni rapporto |
| Nessun caricamento di risorse o oggetti da file esterni: ricerca di `str_to_var`, `bytes_to_var_with_objects`, `load` su `user://` | M1 |
| Dipendenze bloccate, con licenza e voce in `docs/decisions.md` | M1 |
| Simboli: ogni runa e bindrune dritta, specchiata e ruotata, confrontata con le forme escluse; effetti con saette doppie | M1, prima della produzione |
| Salvataggi troncati, modificati, enormi, di versione futura, disco pieno | M2 |
| Azioni di GitHub: permessi minimi e versioni bloccate per hash | M2 |
| Traffico di rete prima e dopo il consenso, ID di prova, manifest privacy | M4 |
| Acquisto: riuscito, annullato, in sospeso, rimborsato, ripristinato, senza rete, con salvataggio manomesso | M4 |

## Prova di gioco con l'utente (fine M1)

Dal telefono con la versione web, se funziona. Si guarda senza aiutare, per almeno 2 partite. Si annota dove esita, cosa ignora, cosa lo fa ridere e quando smette. Poi, senza suggerire risposte:

1. Racconta l'ultima partita. (Nomina rune, mare o zattere senza che glielo chiediamo?)
2. Perché hai vinto, o perso?
3. Cosa vorresti provare la prossima volta?
4. Quando ti sei annoiato?
5. Cosa non hai capito?

**Segnale positivo:** ricomincia da solo, sa spiegare la sconfitta e vuole provare una combinazione precisa. Per decidere D-003 si prova una partita con le rune sul tipo e una sulla singola torre, senza dire quale preferiamo.

## Gravità

| Gravità | Significato | Effetto |
|---|---|---|
| Critica | Blocco, dati persi, segreto esposto, simbolo vietato, rischio per la salute | Si ferma tutto finché non è risolta |
| Alta | Requisito della milestone non rispettato, strategia dominante | La milestone non si chiude |
| Media | Fastidio evidente, con un modo per evitarlo | Si pianifica |
| Bassa | Rifinitura | Si raccoglie |

## Rapporti

Un file per prova in `qa/reports/<milestone>-<argomento>.md`: esito in una riga, commit provato, comandi, risultati, problemi per gravità, **cosa non è stato provato**. I dati grezzi non entrano nel repository; il comando per rigenerarli sì.

## Calendario

| Fase | Parte quando | Consegna |
|---|---|---|
| M1-Q1 | concluso | Revisione e questo piano |
| M1-Q2 | DEV pubblica l'interfaccia per il bot | Bot in `game/tests/qa/`: a) completa un livello, b) stili di gioco, c) combinazioni di rune, d) rapporto |
| M1-Q3 | D3 e A3 consegnati | a) codice e sicurezza, b) accessibilità, c) divertimento e bilanciamento, d) parere sul passaggio a M2 |
