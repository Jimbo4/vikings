# Ricerca sulle ispirazioni

Per ogni gioco: cosa abbiamo trovato, cosa prendiamo, cosa evitiamo. Le meccaniche si possono reinterpretare; nomi, testi, grafica e suoni devono essere nostri.

## Viking Defense (IriySoft, Flash, dicembre 2008): ispirazione principale

**Come funziona**
- Le ondate scendono lungo un corso d'acqua dall'alto verso il basso, dove c'è un villaggio di 10 abitanti. Chi passa uccide un abitante.
- I nemici sono galleggianti, sommersi o volanti. I volanti ignorano il percorso. Ogni torre colpisce solo certi tipi.
- Le torri sono divise in combattimento, sacre ed edifici. I templi sbloccano rune e abilità, come il martello di Thor o le piattaforme sull'acqua.
- Una sola runa per torre al posto dei potenziamenti: conta la combinazione, non l'accumulo.
- Le torri si sbloccano con piccole imprese ("distruggi 10 barche").
- Le piattaforme sull'acqua ospitano torri e deviano le barche.

**Le dieci torri originali** (dagli screenshot in `../references/` e dalle recensioni; i valori in oro si leggono nel pannello del gioco)

| Torre | Costo | Colpisce | Come |
|---|---|---|---|
| Watchtower | 100 | galleggianti | Non manca mai |
| Catapult | 200 | galleggianti, sommersi | Danno ad area, non insegue |
| Falcon Cliff | 500 | volanti, galleggianti | Il falco attacca i nemici nel raggio |
| Bastion | 650 | galleggianti, sommersi | Colpisce tutti nel raggio |
| Greek Fire | ? | galleggianti | Fuoco continuo |
| Sacred Oak | 120 | volanti | Insegue |
| Stone Head | 180 | volanti, galleggianti | Insegue e rallenta |
| Sparkling Pillar | 400 | volanti | Non manca mai |
| Quarry of Rage | 650 | galleggianti | Insegue, esplode in frammenti |
| Sanctum of Tempest | ? | volanti, per i giocatori | Rapidissima, ogni quinto colpo è più forte |

Secondo i giocatori il Falcon Cliff colpiva più volte di seguito, quindi era il migliore per applicare fuoco e gelo. Il Sanctum of Tempest era così forte da rendere inutile il resto. Il danno nel tempo dell'aquila viene dal ricordo dell'utente: non l'abbiamo trovato nelle fonti, ma ci piace e lo adottiamo.

**Cosa dicevano i giocatori**

| Osservazione | Conseguenza per noi |
|---|---|
| Aspettare la ricarica delle piattaforme era noioso | Le zattere sono pezzi in mano, non una ricarica. Chiamare prima l'ondata dà oro |
| Troppo facile e monotono quando la difesa è pronta | Livelli brevi e ondate che mettono in crisi la difesa |
| Riempire la mappa con una sola torre vinceva sempre | Costo crescente per copie della stessa torre e controllo automatico delle strategie dominanti |
| Rifare gli stessi sblocchi a ogni mappa stancava | La build resta per tutta la partita e cambia a ogni partita |
| Nemici di rango superiore identici agli altri | Ogni variante si riconosce da forma, colore e simbolo |
| Non si capiva come applicare le rune | Trascinamento con anteprima dell'effetto |
| Percorsi a zigzag bloccavano le navi grandi | Percorsi verificati per ogni dimensione di nemico |
| Fuoco con runa del ghiaccio e catapulte a ricerca erano le combinazioni più amate | Le combinazioni diventano il centro del gioco |

## Emberward (ReficGames, 2025): gameplay

**Come funziona**
- Si costruisce un labirinto con tetramini pescati a caso; le torri si appoggiano sui blocchi e hanno dimensioni diverse.
- Mappa a bivi in stile Slay the Spire, ricompense a scelta, reliquie, boss con regole proprie.
- Alcune caselle danno bonus alle torri.

**Cosa prendiamo:** percorso modellato dal giocatore con pezzi di forma varia, scelta tra tre ricompense, caselle speciali, boss che cambiano le regole.

**Cosa evitiamo:** una recensione segnala che le torri 1x1 erano così forti da rendere superflue le altre, e che chi non conosce Tetris fatica a imparare i labirinti. Noi usiamo pochi pezzi per livello (3-5) e mostriamo sempre il nuovo percorso prima di confermare.

## The Binding of Isaac (Edmund McMillen, 2011): sinergie

**Come funziona**
- Quasi tutti gli oggetti si sommano e modificano lo stesso elemento, le lacrime. Le sinergie nascono da regole generali, non solo da coppie scritte a mano.
- Ogni oggetto cambia l'aspetto del personaggio e dei colpi: la build si vede.
- Ogni livello dà almeno un oggetto, e i nuovi sbloccati entrano nel mazzo delle partite successive.

**Lezioni dall'autore**
- Nel postmortem racconta che gli oggetti si sommavano in così tante varianti che nessun test poteva coprirle, e che il lancio soffrì di molti bug. Noi separiamo la simulazione dalla grafica e proviamo le combinazioni in automatico dal primo prototipo.
- In seguito ha indicato come difetto maggiore il non spiegare gli oggetti nell'interfaccia. Noi spieghiamo sempre l'effetto della singola runa e lasciamo da scoprire le fusioni.

## King Crusher (Ankama): direzione artistica

Osservato negli screenshot in `../references/`:
- formato verticale, campo di gioco a griglia grande e leggibile;
- personaggi piccoli e tozzi, testa grande, contorno blu notte invece che nero;
- colori pieni e accesi, fondali chiari e semplici, dettagli raccolti ai bordi;
- ombre piatte sotto i personaggi, effetti luminosi senza contorno;
- boss enormi rispetto agli eroi, con una sagoma immediata;
- pannelli grigi con doppio bordo bianco e blu, accenti gialli, titoli in gotico.

**Cosa prendiamo:** leggibilità, contrasto tra fondale semplice e soggetti saturi, scala dei boss, umorismo.

**Cosa evitiamo:** il gotico nei testi piccoli, poco leggibile su telefono.

## Rune e simboli: attenzione

Alcune rune sono usate anche da movimenti neonazisti e possono creare problemi legali o di approvazione negli store. Non usiamo Othala, Sowilo, Tiwaz, Algiz ed Eihwaz, né la svastica o il sole nero, neppure come decorazione. QA verifica i simboli prima di ogni rilascio.

## Fonti

- [Jay is Games, recensione e commenti su Viking Defense](https://jayisgames.com/review/viking-defense.php)
- [Soft4Everyone, Viking Defense](http://www.soft4everyone.com/blog/2009/01/viking-defense-tower-defense-game.html)
- [Exploring The Games, recensione di Emberward](https://exploringthegames.substack.com/p/emberward-review)
- [Rogueliker, Emberward 1.0](https://rogueliker.com/emberward-review-impressions/)
- [Game Developer, postmortem di The Binding of Isaac](https://www.gamedeveloper.com/business/postmortem-mcmillen-and-himsl-s-i-the-binding-of-isaac-i-)
- [GamesRadar, McMillen sui difetti di Isaac](https://www.gamesradar.com/the-creator-of-one-of-the-most-popular-roguelikes-of-all-time-is-using-his-new-project-to-right-11-year-old-wrongs) (letto solo nell'estratto della ricerca)
- [Pocket Gamer, recensione di King Crusher](https://www.pocketgamer.com/king-crusher/review/)
- [Google Play, requisiti di test per i nuovi account personali](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
