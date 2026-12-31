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

## Prova di ogni consegna giocabile (D-023)

Nessuna consegna si approva solo con test e schermate: aprono la battaglia direttamente e il difetto corretto in e6125af è passato così.

1. **Avvio normale**, dalla scena principale: nessuna scorciatoia alla battaglia.
2. **Tocchi veri**, che passano dal sistema di input: comprare e posare una zattera, costruire e migliorare una torre, scegliere e incidere una runa, chiamare un'ondata, pausa, velocità, fine partita e nuova partita.
3. **Versione web** (`game/tools/web.sh build`, poi `serve`): stessi passi in un browser con schermo da telefono e tocchi emulati, console senza errori.
4. **Telefono vero**, con l'utente. Finché manca, il rapporto dice "non provato su telefono".

I passi 1 e 2 si ripetono con `game/tests/qa/real_launch.gd` (telefono, 16:9 e tablet), il 3 con `qa/web_touch.py`. Le schermate vanno guardate. Si prova una copia esatta del commit, non la cartella in cui DEV sta lavorando.

Un comando che non risponde qui è di gravità bloccante, anche se tutti i test passano.

## Strumenti

| Comando | Cosa fa |
|---|---|
| `game/tests/run.sh qa` | Test di QA: partite ripetibili, oro, regola della somma fino a 2 rune |
| `qa/balance.py` | Gioca gli stili e confronta le soglie qui sotto. Gli stili `mono_`, `no_` e `main_` nascono dai dati, uno per torre; gli altri sono in `game/tests/qa/styles.json` |
| `qa/balance.py --set PERCORSO=VALORE` | Prova una modifica dei dati senza toccare i file |
| `qa/variants.py VARIANTI.json stile ...` | Confronta più modifiche dei dati fra loro. Con `--rafts` misura quanto valgono le zattere a parità di torri e posizioni (D-022) |
| `qa/balance.py --search 120` | Cerca strategie più forti; le giudica su semi mai visti durante la ricerca |
| `qa/balance.py --pairs` | Ogni coppia di rune su ogni torre |
| `game/tests/qa/rune_lab.gd` | Tutti gli insiemi fino a 3 rune, uno per grado, in laboratorio |
| `game/tests/qa/career.gd` | Con quanti rubini si arriva davvero a ogni difficoltà, sconfitte comprese? In quali ondate si perde la prima volta? Conviene risparmiare o ripetere un livello? Usa pagamenti e prezzi del gioco |
| `game/tests/qa/juggle_bot.gd` | Conviene posare e togliere zattere durante l'ondata per far tornare indietro le barche (D-067)? Bot per `play.gd --bot`, da confrontare con `style_bot.gd` sulle stesse partite, con Barba di Njord |
| `game/tests/qa/rune_worth.gd` | Quanto sposta le vittorie ogni runa e ogni élite da sola (G-17, G-18). Va usato dove `mixed` vince circa metà delle partite |
| `game/tests/qa/tower_lab.gd` | Forza di ogni torre contro ogni classe di nemici, a parità di oro (G-23) |

Per le prove lunghe si lavora su una copia di `game/` e `qa/`: il gioco cambia mentre si misura. `balance.py --difficulty easy|medium|hard` gioca una difficoltà e ne controlla i traguardi; senza, il livello com'è vale come medio. Con `--level fjord_02` gioca il livello 2, con `--loadout all` l'albero intero (controlla le soglie "Completo" di G-20), con `--loadout JSON` solo alcuni nodi.

## Il bot

| Stile | Domanda |
|---|---|
| `random` | Si vince a caso? Il gioco si rompe? |
| `example` | Vince chi è inesperto? È il bot di esempio di DEV |
| `mono_<torre>` | Basta un solo tipo di torre? |
| `mixed` | Una difesa varia è competitiva? |
| `random_cells` | Quanto conta dove si costruisce? Stesse scelte di `mixed`, caselle a caso tra quelle che vedono la rotta (G-01) |
| `no_<torre>` | Ogni torre è utile ma non obbligatoria? |
| `entrance` / `entrance_first` / `spread` | Conviene ammassare tutto dove entrano i nemici, o le prime 5 torri, contro torri distribuite sui tre terzi del percorso? (D-061) A difficile mai meglio di `mixed`, oltre il caso (D-062) |
| `raft_first` | Conviene comprare una zattera come prima mossa e poi ammassare le prime 5 torri all'ingresso? Stessa soglia. `early_rafts` è `mixed` libero di comprarla prima delle torri |
| `confluence` | Conviene ammassare tutto dove passano più strade insieme? Stessa soglia |
| `no_rafts` / `maze` / `detour` | Quanto valgono le zattere? Allungare sempre il percorso, o deviarlo prima di costruire, conviene troppo, o mai? |
| `no_runes` | Le rune contano davvero? |
| `no_fusions` | Contano le fusioni? Stesse scelte di `mixed`, che le cerca apposta, ma non ne completa mai una (D-048) |
| `no_upgrades` / `few_towers` | Costruire e potenziare convengono entrambi? Solo torri nuove, oppure 5 torri e poi solo potenziamenti |
| `--pairs` | Ognuna delle 10 coppie di M1 ha almeno una build che vince? |
| `--search` | Parte dalla partita migliore, la modifica e tiene ciò che migliora: cerca le strategie rotte che non abbiamo previsto |

**Misure per livello:** vittoria, vichinghi rimasti, durata, oro speso e avanzato, danno per torre e runa, reazioni avvenute, lunghezza del percorso, massimo di colpi attivi, tempo per passo.

**Torri estratte (D-042):** `balance.py` confronta le vittorie per coppia delle prime due torri e per ogni torre. Nessuna coppia può stare più di 15 punti sotto la media.

**Campione (D-027):** circa 40 partite per caso per decidere (errore fino a ±15 punti), 400 solo prima di chiudere la milestone (±5). **Stessi semi** per tutti gli stili. Un giro per gruppo di funzioni: si salta ciò che non cambierebbe una decisione e non si ripete ciò che ha già provato chi consegna. Un salto grande per una modifica piccola va spiegato guardando le mosse del bot, prima di riferirlo.

### Soglie di bilanciamento per M1

Livello 1, difficoltà media, albero vuoto (D-015). Da D-054 `mono` e `no_rafts` si misurano a difficile, in ogni livello: a medio l'esperto vince quasi sempre e i confronti non dicono nulla.

| Misura | Soglia | Se fallisce |
|---|---|---|
| Build diverse che vincono almeno il 60% | almeno 3, diverse per torre principale o bindrune | Blocca il passaggio a M2 |
| Vittorie di `random` | sotto il 10% | Livello troppo facile |
| Ogni `mono` (G-23, D-054), a difficile | mai meglio di `mixed`, salvo il caso | Strategia dominante |
| Quota di danno di una torre, media delle vittorie | sotto il 50% | Strategia dominante |
| Vittorie togliendo una torre qualsiasi | almeno la metà di prima | Torre obbligatoria |
| `no_runes` | almeno 30 punti sotto `mixed` | Le rune non contano |
| Ogni runa (G-17) | almeno una build che la usa vince almeno il 60% | Runa inutile |
| `mixed` contro `no_rafts` (G-29), a difficile | almeno 20 punti in più | Zattere inutili |
| `mixed` contro `random_cells` (G-01) | almeno 30 punti in più | La posizione non conta |
| Reazioni di M1 (elenco sotto) | tutte presenti in almeno il 20% delle partite `mixed` | Il mare non reagisce |
| Durata a velocità x1, pause escluse (G-27) | 10-14 minuti in almeno l'80% dei casi | Ritmo sbagliato |

### Difficoltà e Yggdrasil (G-20, da M2)

Bot sulle 9 combinazioni di livello e difficoltà. Con l'albero vuoto valgono i traguardi di D-048, che `balance.py` controlla su `example` (inesperto), `mixed` (esperto) e `no_fusions` (esperto senza fusioni); "quasi mai" vale al massimo il 5%. I vichinghi rimasti sono la media delle partite vinte.

| Difficoltà | `example` | Vichinghi rimasti a `example` | `mixed` | `no_fusions` |
|---|---|---|---|---|
| Facile | almeno 95% | almeno 6 | | |
| Medio | 75-90% | 2-4 | | |
| Difficile | al massimo 5% | | 40-60% | meno del 10% |

Con l'albero le soglie sono quelle di prima di D-048. Con i valori proposti nel gruppo T reggono (`qa/reports/m2-group-t.md`):

| Difficoltà | A metà, `mixed` | Completo |
|---|---|---|
| Facile | non misurata | `random` sotto il 50% |
| Medio | almeno 90% | `random` sotto il 50% |
| Difficile | 60-90% | `mixed` almeno 80% (D-047), `no_runes` sotto il 50% |

Il bot costruisce senza esitare e vince più di una persona: le percentuali vanno lette così.

Le soglie sulle strategie dominanti valgono in ogni casella. Ogni nodo si prova anche da solo: se da solo sposta le vittorie di oltre 25 punti, è obbligatorio e va diviso.

## Regola della somma (G-05)

Si prova ogni insieme in laboratorio, su ogni torre che attacca, con gli stessi semi e tre bersagli: un nemico solo, un gruppo fitto, una fila.

| Insieme | Quanti | Dove |
|---|---|---|
| 1 runa | 8 | verifica rapida |
| 2 rune, comprese le doppie | 36 | verifica rapida |
| 3 rune, massimo 2 copie uguali | 112 | verifica completa |

Una fusione è valida se (per tre o più rune il confronto è con le fusioni più piccole che contiene):

1. **Entrambi gli effetti ci sono.** Gli eventi della coppia contengono quelli di ciascuna runa. Esempio: `kenaz`+`berkano` produce tre colpi per lancio, e **ognuno** incendia.
2. **Si distingue.** In almeno un bersaglio cambia di almeno il 10% danno totale, bersagli colpiti, tempo di controllo o area rispetto a ciascuna runa singola.
3. **Non è mai peggiore.** Per ogni misura e ogni bersaglio, la coppia vale almeno il 95% della migliore delle due singole. Il 5% copre solo la casualità.
4. **L'ordine non conta.** Stesse rune in incavi diversi danno lo stesso effetto.
5. **Ha senso per una persona.** Nella prova di gioco si mostrano le due descrizioni e si chiede cosa succederà. Se la previsione non coincide con la fusione, il problema è della fusione o del testo, non del giocatore.

Bindrune da verificare anche per il tocco in più: `muspell_fan`, `surtr_rain`, `skadi_hail`, `loyly`, `aurora`. Le altre 5 coppie non hanno un nome, ma rispettano le stesse regole.

## Reazioni di M1 (G-07)

Ognuna si prova in laboratorio da **ogni** fonte e poi si conta nelle partite normali del bot.

| Reazione | Prova | Fallisce se |
|---|---|---|
| Catena del fulmine (D-048) | `thurisaz` su un nemico con altri vicini e lontani, della stessa quota e di altre | Colpisce insieme due nemici lontani tra loro, cambia quota o torna su chi ha già colpito |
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
| G-03 | 2.000 posizionamenti casuali; acquisto con oro appena sufficiente e appena insufficiente; mano dopo ogni acquisto | Nessun percorso valido, rifiuto senza spiegazione o che costa oro, tre forme uguali in mano |
| G-04 | Costruisci, migliora, vendi in ogni stato, compresi pausa e oro insufficiente | Oro negativo, duplicato o speso senza effetto |
| G-05 | Vedi "Regola della somma" | Una delle cinque condizioni non è rispettata |
| G-06 | Idolo e Totem su ogni nemico: rallentamento, salti, runa che si somma | Un nemico colpito senza effetto visibile, una runa che non cambia nulla |
| G-07 | Vedi "Reazioni di M1" | Una reazione errata, o che non avviene mai in partita |
| G-08 | Combinazioni peggiori con 80 nemici ravvicinati che non muoiono | Oltre 300 colpi, una quarta generazione, un nemico colpito due volte dallo stesso effetto nella stessa generazione di una catena (D-020), colpi ancora attivi 10 s dopo l'ultimo attacco, passo sempre più lento |
| G-09 | Stesso seme e stesse mosse a x1, x2 e con pause; ondata chiamata con nemici in campo o con il Guardiano in arrivo (D-045) | Risultato diverso, seconda ondata accettata |
| G-10 | Fuga di ogni tipo di nemico (i valori sono in `enemies.json`; per il Serpente dipende dai pezzi rimasti), anche con un solo vichingo rimasto; vittoria e sconfitta nello stesso passo | Vichinghi sulla riva diversi dal conteggio, numero negativo, due schermate insieme |
| G-11 | Prima e seconda scoperta di ogni bindrune | Annuncio assente o ripetuto |
| G-17 | Vedi "Soglie di bilanciamento" | Una soglia non è rispettata |
| G-18 | Rune delle ondate su 1.000 semi (`test_elites.gd` di DEV); ogni élite per tutta la partita (`rune_worth.gd`) | Stessa runa due volte di fila, prime tre non diverse, un'élite che sposta le vittorie di oltre 25 punti |
| G-19 | Posa con un nemico in campo, in pausa e nell'istante in cui ne entra uno; due zattere che si toccano per lo spigolo | Posa accettata, o barca che passa in diagonale |
| G-21 | Fughe ripetute dello stesso vichingo, più fughe insieme, l'ultimo rimasto | Fumetto assente, ripetuto prima del tempo, fuori schermo o che ferma il gioco |
| G-22 | Posa di zattere e torri, schermate comprese | Percorso mostrato, o un segnale che lo rivela |
| G-23 | Stili `mono_<torre>` (partono dai Lancieri finché la torre non si sblocca); resa di ogni torre contro ogni classe a parità di oro | Vittorie dal 30% in su con un solo tipo, una classe in cui nessuna torre supera le due di base |
| G-24 | Serpente su curve strette, zattera posata prima dell'ondata, morte di ogni pezzo in ogni ordine, due serpenti insieme, gelo su un solo pezzo | Pezzi staccati o sulla roccia, pezzo vivo dopo la morte della testa, ondata che non finisce, vichinghi persi diversi da quelli dei pezzi rimasti |
| G-25 | Laboratorio con ogni torre e runa; `pix scene shots` | Una runa che non cambia nulla, o che non si vede |
| U-01 | Schermate a 1080x1920, 1080x2340, 1080x2520, 1170x2532, 750x1334, 1640x2360 e 2048x2732 | Comandi tagliati, coperti dal notch o non raggiungibili |
| U-02 | Misura dei bersagli in punti su larghezze da 360, 375 e 390 | Comandi sotto 44 pt; caselle sotto 40 pt |
| U-06 | Fotogrammi registrati nella combinazione più rumorosa, con interruttore acceso e spento | Oltre 3 lampi in un secondo, o effetti che restano a interruttore spento |
| U-09 | Un livello intero con soli tocchi, dal telefono con la versione web | Un'azione che richiede il trascinamento |
| U-03 | Confronto tra descrizione ed effetto misurato in G-05 | Descrizione falsa, o fusione ignota rivelata |
| A-01 | Controllo automatico di tavolozza e dimensioni | Un colore fuori tavolozza |
| A-02 | Rigenero tutto due volte e confronto gli hash | File diversi |
| A-03 | Miniature in scala di grigi, senza etichette: riconosco torre, nemico e quota | Due elementi confusi |
| A-07 | Conteggio dei toni per materiale; ricerca di dettagli isolati da 1 px, esclusi gli occhi | Oltre 2 toni più il contorno, trama, dettagli sotto i 2 px |
| A-08 | Altezza in pixel delle persone in torri, barche e riva; classi di grandezza; nessuno sprite ingrandito o ruotato fuori griglia | Persone di altezza diversa, due densità di pixel sullo schermo |
| A-06 | Ogni file di terzi confrontato con `CREDITS.md`; confronto visivo con `../references/` | Origine ignota o ricalco |
| T-01 | 50 partite ripetute due volte in processi separati, hash a ogni ondata | Un hash diverso |
| T-02 | 100 livelli cronometrati | Oltre 90 secondi |
| T-03 | Dati rovinati: campo mancante, tipo errato, valore negativo, ID ignoto, file vuoto | Blocco, messaggio oscuro o dato accettato |

## Tentativi di aggirare il gioco

Da ripetere a ogni milestone: comprare e vendere a ripetizione, anche in pausa; migliorare e poi vendere; posare zattere nell'istante in cui entra un nemico; vendere tutto prima dell'ultima fuga; cambiare runa mentre i colpi sono in volo; toccare due comandi nello stesso istante; uscire e rientrare durante una scelta.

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
| Rubini e nodi modificati a mano, rubini negativi, premi della prima vittoria chiesti due volte, riassegnazione ripetuta | M2 |
| Salvataggi troncati, modificati, enormi, di versione futura, disco pieno | M2 |
| Azioni di GitHub: permessi minimi e versioni bloccate per hash | M2 |
| Traffico di rete prima e dopo il consenso, ID di prova, manifest privacy | M3 |
| Acquisto: riuscito, annullato, in sospeso, rimborsato, ripristinato, senza rete, con salvataggio manomesso | M3 |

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
