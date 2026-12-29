# M1-Q1: revisione di vision e requisiti

Data: 29/12/2026. Documenti esaminati: `vision.md`, `requirements.md`, `decisions.md`, `research.md`, `m1.md` (commit 86932d8). Non esiste ancora codice: i punti sul bilanciamento sono previsioni che M1-Q2 dovrà confermare o smentire.

**Giudizio:** l'idea regge, ma M1 così com'è può dare un falso positivo. Prova un ritmo di rune che il gioco finale non ha (punto 1), con una torre che da sola risponde a tutti i nemici (punto 2) e senza il mare che reagisce (punto 3). Questi tre punti vanno decisi prima che DEV chiuda M1-D1.

| # | Gravità | Problema | Quando serve | Chi |
|---|---|---|---|---|
| 1 | Critica | M1 dà 4 rune in un livello, la saga circa una ogni 3 livelli | ora | GM |
| 2 | Critica | Vedetta + tutte le rune su un tipo + Menhir: strategia dominante | ora | GM, DEV |
| 3 | Critica | In M1 nulla bagna i nemici: il pilastro 2 non si prova | ora | GM, DEV |
| 4 | Alta | Le fusioni possono disegnare simboli vietati da D-006 | prima di A3 | ART, QA |
| 5 | Alta | Regole mancanti su catene, somme e quote | ora | GM, DEV |
| 6 | Alta | Zattere: nemici intrappolati e percorso manipolabile | ora | DEV |
| 7 | Alta | Vite, salvataggio e oro si possono aggirare | regola 7a ora, il resto M2 | GM |
| 8 | Alta | Bersagli da 44 pt impossibili; lampi e tocco rimandati troppo | ora | GM, DEV |
| 9 | Media | Lacune su annunci, acquisto, consenso e dati pubblici dell'utente | prima di M4 | GM |
| 10 | Media | Criteri di passaggio non misurabili o irraggiungibili | prima di Q2 | GM, QA |

## 1. M1 prova un gioco diverso da quello che faremo

- In M1 il giocatore riceve 4 rune in 3-4 minuti. Nella saga la ricompensa arriva solo a fine livello ed è una runa, una torre **o** un dono: 11 ricompense utili in 12 livelli, quindi circa 4 rune in tutta la saga se i tre tipi escono in parti uguali. È un ritmo circa 12 volte più lento.
- M2 ha 4 livelli, cioè 3 ricompense utili: con 8 bindrune in catalogo, molti giocatori non ne vedrebbero nessuna.
- G-14 chiede di fondere due rune **entro il primo livello**, ma secondo la vision la prima runa arriva **dopo** il primo livello.
- `m1.md` dice che si prova "almeno una fusione in ogni partita". Non è garantito: 4 rune su 4 tipi di torre danno zero fusioni, e 2 coppie su 6 (kenaz+thurisaz, thurisaz+hagalaz) non hanno nome né annuncio.

**Proposta:** le rune arrivano **durante** i livelli anche nel gioco finale (per esempio 2 per livello, dopo le ondate 2 e 4), mentre torri e doni restano a fine livello. Con 15 incavi (5 tipi x 3) la build si riempie verso il livello 8: da lì si sostituiscono. M1 usa lo stesso ritmo oppure dichiara di comprimere un intero atto. In M1 la seconda offerta contiene sempre una runa che forma una bindrune con la prima, e l'interfaccia lo suggerisce con "???".

## 2. Strategia dominante: una torre, tutte le rune, un Menhir

- In M1 i nemici sono galleggianti o volanti. La Vedetta colpisce entrambi ed è **l'unica** che colpisce i volanti: è obbligatoria e sufficiente.
- Con D-003 una runa vale tanto quante sono le copie della torre: conviene sempre concentrare rune e oro su un tipo solo. È proprio il difetto di Viking Defense annotato in `research.md`.
- "Ogni copia costa un po' di più" non basta. Per 8 copie il costo medio sale di 1,35 volte con +10% lineare e di 2,48 volte con +25% composto, mentre l'effetto della runa si moltiplica per 8.
- Il Menhir peggiora il quadro: porta una torre da 3 a 6 rune e serve fino a 8 vicini di qualunque tipo.

**Proposta:**
1. Nave scudata con **armatura fissa per colpo** (per esempio -3 danni): i colpi piccoli e rapidi rendono poco, Catapulta e Braciere servono.
2. Costo delle copie +25% composto, come dato modificabile.
3. Menhir: trasmette solo la **prima** runa incisa (la seconda al grado 2, la terza al grado 3) e più Menhir non si sommano sulla stessa torre.
4. Una seconda risposta ai volanti già in M1, per esempio la nube di vapore o le schegge (vedi punto 5).

## 3. In M1 il mare non reagisce

- L'obiettivo di M1 è "mare che reagisce", ma lo stato `wet` non ha alcuna fonte: Laguz arriva in M2 e nessun documento dice se le barche sono bagnate di natura.
- Restano quindi mute bagnato+fulmine e bagnato+gelo. Il vapore non può far emergere sommersi, che arrivano in M2, e "un'onda può spostare" il fuoco, ma nessuna onda esiste. Delle 5 reazioni ne funzionano per intero solo 1-2.
- G-07 passerebbe comunque, con test che impongono lo stato a mano: verde, ma il giocatore non vedrebbe nulla.

**Proposta:** lo stato appartiene alle **caselle**, non solo ai nemici. Il fulmine che colpisce un galleggiante si propaga sull'acqua entro 1-2 caselle; il ghiaccio che si scioglie o il vapore che si dirada lascia `wet`. Criterio da aggiungere a G-07: "ogni reazione della milestone avviene in una partita normale", misurato dal bot. Le reazioni senza fonte vanno spostate a M2.

## 4. Fusioni e simboli: D-006 controlla le rune, non le loro combinazioni

Fondere segni può ricreare proprio le forme escluse:

- **Isa + Kenaz** (Löyly, in M1): un'asta con due bracci simmetrici verso l'alto è Algiz, la "Life Rune" catalogata dall'ADL.
- **Laguz + Laguz** specchiata, in M2: diventa la freccia di Tiwaz.
- **Isa + Gebo**, in M3: asta e X danno la stella a sei punte della runa Hagal di epoca nazista (nozione generale: la ricerca di oggi non ha trovato una scheda ADL).
- **Runa doppia del tuono**: due saette affiancate richiamano le "SS bolts". Vale anche per icone, colpi ed effetti.
- **Hagalaz**: va usata solo la forma `ᚺ`, mai `ᚼ`. Isa + Hagalaz va confrontata con il Wolfsangel.

Il rischio è il rifiuto negli store e, in Germania, un problema legale.

**Proposta:** le bindrune sono **disegni fissi approvati uno per uno**, mai generati sovrapponendo i segni. ART aggiunge a `STYLE.md` una tavola con ogni simbolo dritto, specchiato, ruotato e in miniatura, e QA la controlla prima della produzione. Mai due saette parallele: la runa doppia si indica con cornice o puntini.

## 5. Regole mancanti su cui DEV dovrà improvvisare

- **Terminazione:** G-08 limita i colpi *attivi* a 300, ma un ciclo che ne crea quanti ne distrugge resta sotto 300 e non finisce mai. Candidati in M1: Hagalaz (l'impatto crea schegge, e l'impatto di una scheggia è a sua volta un impatto) e Aurora (salti senza limite di distanza, avanti e indietro tra due nemici congelati). Non è detto nemmeno quali colpi si scartano al limite.
- **Quote:** schegge, salti del fulmine e nubi rispettano i bersagli della torre o colpiscono tutto?
- **Somme:** cosa succede con tre rune uguali, o con la stessa runa sulla torre e sul Menhir? Le bindrune nascono anche tra una runa propria e una trasmessa? Un Menhir trasmette a un altro Menhir?
- **Fuoco e gelo:** se il vapore consuma entrambi gli stati, Kenaz+Isa può essere *peggiore* di Isa da sola, contro il pilastro 1.
- **Permanenza:** una runa incisa si può togliere o sostituire?

**Proposta:** ogni attacco ha un'origine e una **generazione**. Gli effetti si fermano alla generazione 3, un nemico è colpito al massimo una volta per generazione e il limite di 300 scarta prima le generazioni più alte, in ordine fisso. Gli effetti secondari colpiscono tutte le quote. Contano al massimo 2 copie della stessa runa. Le bindrune valgono anche con il Menhir, che non trasmette ad altri Menhir. Una runa si sostituisce perdendo la vecchia. Il vapore si somma agli stati invece di cancellarli.

## 6. Zattere: nemici intrappolati e percorso manipolabile

- G-03 garantisce un percorso dall'ingresso. Se si posa **durante** l'ondata, una barca già in campo può restare chiusa in una sacca: livello bloccato, perché l'ondata non finisce.
- Non è scritto cosa succede posando una zattera sotto un nemico, né se una zattera si può togliere. Se si può, spostarla avanti e indietro fa girare le barche all'infinito.
- Mancano il movimento diagonale (due zattere che si toccano per lo spigolo chiudono il passaggio?) e le dimensioni dei nemici, citate da G-02 ma mai definite.
- Il labirinto rende molto. Una mia ricerca euristica su acqua libera, con pezzi da 4 caselle scelti senza vincoli e movimento in 4 direzioni, porta il percorso da 12 a 25-28 caselle con 5 pezzi (16-20 con 3). Sono valori minimi: il massimo reale può essere più alto. Il tempo sotto tiro raddoppia, gratis.

**Proposta:** le zattere si posano **solo tra un'ondata e l'altra** e restano fino a fine livello; torri e potenziamenti sono liberi sempre. Movimento in 4 direzioni. In M1 ogni nemico occupa una casella; in M2 il controllo usa il nemico più largo del livello. I livelli dichiarano la lunghezza massima raggiungibile, calcolata da uno strumento, e l'oro e la vita dei nemici ne tengono conto.

## 7. Vite, salvataggio e oro si possono aggirare

- **7a. Danno al villaggio:** ogni nemico che passa costa un abitante, quindi un boss vale quanto un Barchino. Conviene lasciar passare quelli grossi. **Proposta:** Barchino e Corvo 1, Nave scudata 2, boss sconfitta immediata o 5.
- **7b. Salvataggio:** secondo G-12 chiudere l'app perde il livello in corso, cioè **annulla** anche le perdite. Chiudere prima della sconfitta diventa la mossa migliore, e una telefonata al minuto 3 punisce chi è onesto. **Proposta:** salvataggio a ogni inizio ondata come seme più elenco delle mosse (T-01 lo rende economico); offerte di ricompensa fissate dal seme.
- **7c. Durata:** una saga dura almeno 36-48 minuti di sole ondate e i 10 abitanti non si recuperano mai. Chi ne perde 8 nel primo atto gioca mezz'ora già sconfitto, contro il pilastro 4. **Proposta:** 2 abitanti tornano dopo ogni boss, e i livelli perfetti danno un premio.
- **7d. Oro:** l'ondata anticipata dà oro, che dà torri, che permettono di anticipare ancora: chi è avanti accelera. **Proposta:** premio proporzionale all'attesa saltata, massimo 15% dell'oro dell'ondata, al massimo 2 ondate in campo.
- **7e. Capra di Thor:** se la torre venduta "torna gratis" e la vendita rimborsa, l'oro si duplica a ogni livello. Inoltre nessun nemico descritto distrugge le torri. **Proposta:** o il rimborso o la torre, mai entrambi, e solo al grado 1.

## 8. Tocco e accessibilità: un requisito impossibile e tre rimandati

- **U-02 contraddice D-004.** Nove colonne da 44 pt richiedono 396 pt. Le caselle misurano 43,3 pt su 390, 41,7 su 375 e 40 su un Android da 360. L'"area un po' più grande della casella" non esiste tra caselle vicine: si sovrappongono.
- **Tablet 4:3 (U-01):** 216 px di larghezza diventano 288 px di altezza, esattamente il campo. All'interfaccia resta **zero**.
- **16:9:** 96 px sono circa 167 pt su 375x667, per risorse, 5 torri, 3-5 zattere, velocità, pausa e ondata. Ci stanno al massimo tre file da 44 pt, senza contare le barre di sistema.
- **Lampi (U-06) in M2**, ma M1-D3 aggiunge scosse, lampi e fermi immagine e a M1 gioca l'utente: il rischio di crisi fotosensibili esiste già lì.
- **Tocca e tocca (U-09) in M3** è tardi: trascinare fino in cima con una mano sola è la parte più difficile di U-01, e cambiarlo dopo costa di più.
- **Il tocco non si prova in M1:** l'utente giocherebbe col mouse, che non copre lo schermo e non sbaglia casella.

**Proposta:** riscrivere U-02: "comandi almeno 44x44 pt; caselle almeno 40 pt, con aggancio alla casella **valida** più vicina, anteprima sopra il dito e conferma". Scala calcolata su larghezza **e** altezza minima di 384 px, con bande laterali sui tablet. Portare a M1 il limite di 3 lampi al secondo, l'interruttore per scosse e lampi, e U-09, che costa meno del trascinamento e può essere il controllo principale. Valutare in M1 un'esportazione web di Godot aperta dal telefono sulla rete locale: niente Xcode né account. È una deroga all'elenco "fuori da M1": decide GM.

## 9. Store, acquisto e privacy: cosa manca nei requisiti

- **Annunci:** Google vieta quelli a inizio livello o contenuto. B-01 dice "dopo la schermata del risultato": se l'annuncio appare dopo aver toccato "Riprova" o "Avanti", sembra di inizio livello. Senza un limite sono fino a 12 a saga, anche dopo ogni sconfitta. **Proposta:** annuncio prima della scelta successiva, mai dopo "Riprova", almeno 6 minuti tra due annunci, chiudibile entro 15 secondi.
- **Acquisto:** su Google Play un acquisto non confermato entro 3 giorni viene rimborsato e revocato. **Proposta:** B-04 aggiunge conferma, pagamenti in sospeso e nuovo controllo a ogni avvio. Lo stato "senza pubblicità" viene dallo store, con copia locale per l'uso offline, e **mai** dal salvataggio, che è modificabile.
- **Consenso:** B-05 non prevede di cambiare idea. **Proposta:** voce "Privacy" nelle opzioni quando il modulo di Google la richiede, aggiornamento a ogni avvio e nessuna chiamata pubblicitaria prima dell'esito.
- **Dati dell'utente:** chi vende nell'UE è probabilmente un "trader" per il DSA. Apple pubblica indirizzo o casella postale, telefono ed email nella scheda dell'app. **Proposta:** aggiungerlo a "Cosa servirà dall'utente" **prima** dell'apertura degli account, valutando recapiti dedicati. La qualifica va verificata dall'utente, non da noi.
- **Età:** dichiarare 13+ non basta: Google valuta anche immagini e testi, e una grafica tenera può sembrare rivolta ai bambini. Idromeleria (torri ubriache) e scommesse di Loki vanno dichiarate nei questionari. **Proposta:** revisione di scheda, icona e testi prima di M4.

## 10. Criteri che non si possono misurare

- **G-17:** "nessuna torre in oltre il 70% delle vittorie" boccia anche un gioco equilibrato. In M2 ci sono 6 torri e una mano da 5: chi ne usa 4-5 porta la presenza **media** al 67-83%. In M1, con 4 torri, la Vedetta sta per forza al 100%.
- **Passaggio di M1:** "3 strategie vincenti diverse" non dice cosa le rende diverse, né quanto devono vincere.
- **T-02:** "partita" è un livello o una saga? 100 livelli da 210 s a 60 passi al secondo sono 1,26 milioni di passi, cioè 48 µs l'uno su un solo processo. Un ciclo GDScript minimo (movimento e collisioni ingenue, su questo Mac) ne impiega 186 con 80 nemici e 60 colpi, e 917 con 300 colpi.
- **G-05:** "effetto diverso" non dice in cosa.
- **D-003:** "se è più divertente si cambia", ma nessun compito prevede il confronto.

**Proposta:**
- G-17: per ogni torre, quota di **danno** sotto il 50% nella media delle vittorie; togliendola dal gioco il bot vince ancora almeno la metà di prima; nessuna build mono-torre supera il 60% delle vittorie della migliore build mista.
- M1: 3 build che vincono almeno il 60% delle partite e differiscono per torre principale o per bindrune.
- T-02: 100 **livelli** al minuto su più processi, simulazione a 20-30 passi al secondo con grafica interpolata, griglia per cercare i vicini.
- G-05: cambia almeno una misura tra danno totale, bersagli colpiti, tempo di controllo e area, oltre una soglia fissata.
- D-003: un'opzione nei dati per incidere tipo o singola torre, da far provare all'utente in M1.

## Cosa funziona e va difeso

Simulazione separata dalla grafica, rune spiegate e fusioni da scoprire, nessun vantaggio in vendita, sblocchi di varietà e non di potenza, pausa libera (utile anche per l'accessibilità).

## Limiti di questa revisione

- Percorsi e tempi vengono da script usa e getta, non inclusi nel repository. Sono ordini di grandezza, non misure del gioco.
- Le regole degli store vengono da estratti di ricerca, non dalla lettura integrale delle pagine: vanno ricontrollate in M4.
- Le forme dei simboli sono state valutate a parole: serve il controllo sui disegni veri.

## Fonti

- [Google Play, annunci invasivi](https://support.google.com/googleplay/android-developer/answer/12271244) e [norme sugli annunci](https://support.google.com/googleplay/android-developer/answer/9857753)
- [Google Play Billing, acquisti una tantum](https://developer.android.com/google/play/billing/lifecycle/one-time)
- [Google Play, contenuti e norme per famiglie](https://support.google.com/googleplay/android-developer/answer/9893335) e [pubblico di destinazione](https://support.google.com/googleplay/android-developer/answer/9867159)
- [Apple, informazioni per il Digital Services Act](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-compliance-information)
- [AdMob, consenso con UMP su iOS](https://developers.google.com/admob/ios/privacy)
- ADL: [Life Rune](https://www.adl.org/resources/hate-symbol/life-rune), [Tyr Rune](https://www.adl.org/education/references/hate-symbols/tyr-rune), [Wolfsangel](https://www.adl.org/education/references/hate-symbols/wolfsangel); [guida del Connecticut con le SS bolts](https://Portal.Ct.gov/-/media/sde/digest/2021-22/rmve_symbols_guide.pdf)
