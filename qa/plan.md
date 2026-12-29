# Piano di prova

Come QA verifica Runefjord. I requisiti sono in `docs/requirements.md`; qui c'è **come** si provano e **quando** falliscono. Le soglie segnate con (*) sono proposte in `reports/m1-design-review.md` e valgono dopo l'approvazione di GM.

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
- lettura dello stato: oro, ondata, abitanti, torri, rune, nemici, zattere rimaste, percorso;
- elenco delle mosse valide, e una mossa non valida restituisce un motivo senza cambiare lo stato;
- mosse: costruisci, migliora, vendi, posa zattera, scegli runa, incidi, chiama ondata, avanza di N passi;
- eventi con la fonte: danno per torre e per runa, reazioni, bindrune, uccisioni, fughe, colpi attivi, colpi scartati dal limite;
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
| `fusion_<coppia>` | Ogni coppia ha almeno una build che vince? |
| `optimizer` | Parte dalla partita migliore, la modifica e tiene ciò che migliora: cerca le strategie rotte che non abbiamo previsto |

**Misure per livello:** vittoria, abitanti salvi, durata, oro speso e avanzato, danno per torre e runa, reazioni avvenute, lunghezza del percorso, massimo di colpi attivi, tempo per passo.

**Campione:** 100 livelli danno un errore fino a ±10 punti percentuali, 400 fino a ±5. Le decisioni di bilanciamento usano almeno 400 livelli, con gli **stessi semi** per tutti gli stili.

### Soglie di bilanciamento per M1

| Misura | Soglia | Se fallisce |
|---|---|---|
| Build diverse che vincono almeno il 60% (*) | almeno 3, diverse per torre principale o bindrune | Blocca il passaggio a M2 |
| Vittorie di `random` | sotto il 10% | Livello troppo facile |
| Miglior `mono` rispetto alla miglior build mista (*) | sotto il 60% delle sue vittorie | Strategia dominante |
| Quota di danno di una torre, media delle vittorie (*) | sotto il 50% | Strategia dominante |
| Vittorie togliendo una torre qualsiasi (*) | almeno la metà di prima | Torre obbligatoria |
| `no_runes` | almeno 30 punti sotto `mixed` | Le rune non contano |
| `rush` contro `patient` | differenza sotto 20 punti | Scelta finta |
| Reazioni della milestone | tutte presenti in almeno il 20% delle partite `mixed` | Il mare non reagisce |
| Durata a velocità x1, pause escluse | 3-4 minuti in almeno l'80% dei casi | Ritmo sbagliato |

## Requisiti M1: prove

| ID | Prova | Fallisce se |
|---|---|---|
| G-01 | Aggiungo un secondo livello solo con un file di dati | Serve toccare il codice |
| G-02 | Percorso confrontato con una ricerca indipendente su 200 mappe casuali | Una lunghezza diversa, o un volante che devia |
| G-03 | 2.000 posizionamenti casuali, anche con nemici in campo se il gioco lo permette | Un nemico senza percorso, anteprima diversa dal risultato, rifiuto senza spiegazione |
| G-04 | Costruisci, migliora, vendi in ogni stato, compresi pausa e oro insufficiente | Oro negativo, duplicato o speso senza effetto |
| G-05 | Tutti gli insiemi da 1 a 3 rune (34 con ripetizione) su ogni torre che attacca: danno, bersagli, controllo, area | Una coppia uguale a una runa singola, o peggiore di entrambe |
| G-06 | Menhir agli angoli, ai bordi, sulle zattere; due vicini alla stessa torre; vendita | Rune fuori dalle 8 caselle, somma non prevista, effetto che resta dopo la vendita |
| G-07 | Ogni reazione da ogni fonte possibile, più conteggio nelle partite del bot | Una reazione che non avviene mai in partita |
| G-08 | Combinazioni peggiori con 80 nemici ravvicinati che non muoiono | Oltre 300 colpi, colpi ancora attivi 10 s dopo l'ultimo attacco, passo sempre più lento |
| G-09 | Stesso seme e stesse mosse a x1, x2 e con pause | Risultato diverso |
| G-10 | Fuga di un nemico per tipo; vittoria e sconfitta nello stesso passo | Conteggio errato, due schermate insieme |
| G-11 | Prima e seconda scoperta di ogni bindrune | Annuncio assente o ripetuto |
| U-01 | Schermate a 1080x1920, 1080x2340, 1080x2520, 1170x2532, 750x1334, 1640x2360 e 2048x2732 | Comandi tagliati, coperti dal notch o non raggiungibili |
| U-02 | Misura dei bersagli in punti su larghezze da 360, 375 e 390 | Comandi sotto 44 pt; caselle sotto 40 pt (*) |
| U-03 | Confronto tra descrizione ed effetto misurato in G-05 | Descrizione falsa, o fusione ignota rivelata |
| A-01 | Controllo automatico di tavolozza e dimensioni | Un colore fuori tavolozza |
| A-02 | Rigenero tutto due volte e confronto gli hash | File diversi |
| A-03 | Miniature in scala di grigi, senza etichette: riconosco torre, nemico e quota | Due elementi confusi |
| A-06 | Ogni file di terzi confrontato con `CREDITS.md`; confronto visivo con `../references/` | Origine ignota o ricalco |
| T-01 | 50 partite ripetute due volte in processi separati, hash a ogni ondata | Un hash diverso |
| T-02 | 100 livelli cronometrati | Oltre 90 secondi |
| T-03 | Dati rovinati: campo mancante, tipo errato, valore negativo, ID ignoto, file vuoto | Blocco, messaggio oscuro o dato accettato |

## Tentativi di aggirare il gioco

Da ripetere a ogni milestone: comprare e vendere a ripetizione, anche in pausa; migliorare e poi vendere; posare zattere sotto i nemici o dietro di loro; chiamare tutte le ondate insieme; vendere tutto prima dell'ultima fuga; cambiare runa mentre i colpi sono in volo; toccare due comandi nello stesso istante; uscire e rientrare durante una scelta.

## Accessibilità

- **Da M1:** non più di 3 lampi al secondo, misurati sui fotogrammi registrati nella combinazione più rumorosa; interruttore per scosse e lampi (*); gioco completo con solo tocchi (*); gioco completo in pausa.
- **Da M2:** simulazione di protanopia, deuteranopia e tritanopia; contrasto almeno 4,5:1; testo ingrandito senza tagli in italiano e inglese; partita completa senza audio.
- **Su telefono:** una mano sola, destra e sinistra, contando i tocchi sbagliati su 30 posizionamenti. Oltre 3 errori è un problema alto.

## Sicurezza e contenuti

| Controllo | Da |
|---|---|
| Segreti in file e cronologia: `gitleaks git` | M1 |
| Hook attivo dopo un clone pulito | M1 |
| Dati personali in testi, metadati dei PNG, autori dei commit | M1 |
| Nessun caricamento di risorse o oggetti da file esterni: ricerca di `str_to_var`, `bytes_to_var_with_objects`, `load` su `user://` | M1 |
| Dipendenze bloccate, con licenza e voce in `docs/decisions.md` | M1 |
| Simboli: ogni runa e bindrune dritta, specchiata e ruotata, confrontata con le forme escluse; effetti con saette doppie | M1 |
| Salvataggi troncati, modificati, enormi, di versione futura, disco pieno | M2 |
| Azioni di GitHub: permessi minimi e versioni bloccate per hash | M2 |
| Traffico di rete prima e dopo il consenso, ID di prova, manifest privacy | M4 |
| Acquisto: riuscito, annullato, in sospeso, rimborsato, ripristinato, senza rete, con salvataggio manomesso | M4 |

## Prova di gioco con l'utente (fine M1)

Si guarda senza aiutare, per almeno 2 partite. Si annota dove esita, cosa ignora, cosa lo fa ridere e quando smette. Poi, senza suggerire risposte:

1. Racconta l'ultima partita. (Nomina rune, mare o zattere senza che glielo chiediamo?)
2. Perché hai vinto, o perso?
3. Cosa vorresti provare la prossima volta?
4. Quando ti sei annoiato?
5. Cosa non hai capito?

**Segnale positivo:** ricomincia da solo, sa spiegare la sconfitta e vuole provare una combinazione precisa. Se D-003 resta aperta, si prova una partita con le rune sul tipo e una sulla singola torre, senza dire quale preferiamo.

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
| M1-Q1 | subito | Revisione e questo piano |
| M1-Q2 | DEV pubblica l'interfaccia per il bot | Bot in `game/tests/qa/`, rapporto di bilanciamento |
| M1-Q3 | D3 e A3 consegnati | Verifica completa, parere sul passaggio a M2 |
