# Next Stop Valhalla: vision

> **Il mare è la tua arma.** Difendi il fiordo fondendo rune in armi assurde, mentre dieci vichinghi dietro di te non vedono l'ora di buttarsi nella mischia.

Il Ragnarök è ciclico: il mondo finisce, ricomincia, e qualcuno deve sempre difendere lo stesso fiordo. A riva aspettano dieci vichinghi armati fino ai denti, convinti che le torri siano un modo noioso di fare la guerra. Il tono è epico nelle immagini e ironico nei testi.

## Pilastri

Ogni idea deve rafforzarne almeno uno. In caso di conflitto vince quello più in alto.

1. **Le rune si fondono.** Il momento più bello è "aspetta, cosa succede se metto insieme queste due?". Ogni combinazione ha senso, si vede e può sorprendere.
2. **Il mare è un'arma.** L'acqua conduce i fulmini, si ghiaccia, brucia, spinge. Non è solo la strada dei nemici.
3. **Ogni casella conta.** Tanta terra dove costruire e poco oro: le posizioni sono molto diverse tra loro e il percorso si può modificare. Dove metti una torre conta quanto quale torre scegli.
4. **Si perde ridendo.** Livelli brevi, sconfitte comprensibili e spettacolari, voglia immediata di riprovare.

## Una partita

La prima versione ha **3 livelli**, ognuno giocabile a **facile, medio e difficile**. Un livello dura 4-6 minuti. Vincendo si ottengono **rubini**, da spendere nell'albero **Yggdrasil** per talenti, torri e potenziamenti permanenti.

1. **Prepara.** Guarda chi arriva nella prossima ondata, trascina torri e zattere sul fiordo. La pausa è sempre disponibile e si può costruire mentre è attiva.
2. **Difendi.** 10 ondate: la prima ha 1 o 2 nemici, l'ultima al massimo 14. Pochi nemici, ognuno riconoscibile e importante. Chi chiama l'ondata in anticipo riceve oro.
3. **Fondi e sblocca.** In ogni ondata c'è un nemico **d'élite** che lascia cadere una runa: la incidi su **una singola torre**. Alla fine delle ondate 2, 4, 6 e 8 arriva un **Guardiano**: battilo e sblocchi una torre nuova. Tutto vale per quel livello: ogni tentativo è una build nuova.
4. **Cresci.** A fine livello incassi i rubini, sblocchi qualcosa in Yggdrasil e riparti, con un livello nuovo o con una difficoltà più alta.

### I tre livelli

| Livello | Idea | Domanda | Finale |
|---|---|---|---|
| **1. Fiordo di casa** | Acque calme, due passaggi | Sai scegliere dove costruire? | Ondata mista |
| **2. Mare di ghiaccio** | Lastre che si sciolgono e si riformano, cambiando il percorso | Sai adattarti? | Flotta di Navi scudate |
| **3. Bocca del Kraken** | Acque profonde, nemici sommersi | Sai difendere tutte le quote? | Boss: il Kraken in ferie |

### Le tre difficoltà

Cambiano le regole, non solo la vita dei nemici.

| | Facile | Medio | Difficile |
|---|---|---|---|
| Per chi | Chi impara o vuole rilassarsi | L'esperienza di riferimento | Chi ha già una build in testa |
| Nemici | Meno numerosi, meno resistenti | Tutti i tipi del livello | Ondate con combinazioni nuove e nemici corazzati |
| Aiuti | Un po' d'oro in più | Nessuno | Zattere più care |

Facile è sempre aperto. Medio si apre vincendo facile, difficile vincendo medio. Ogni livello si apre vincendo il precedente a qualsiasi difficoltà.

### Il fiordo

- Griglia verticale di 11x15 caselle: acqua, roccia edificabile, scogliera non edificabile. **Tanta terra (D-038):** circa 70 caselle edificabili nel livello 1, coste irregolari e una penisola in mezzo al canale, come in Viking Defense. A limitare è l'oro, non lo spazio: la domanda è *quale* casella.
- I nemici entrano dall'alto e puntano alla riva in basso. Hanno tre quote: **galleggianti**, **sommersi**, **volanti**. I volanti vanno dritti.
- **Zattere:** si comprano con l'oro, **una moneta a quadretto**, sempre. In mano ci sono 3 forme, da 1 a 4 quadretti: quella comprata sparisce e se ne pesca un'altra a caso. Ospitano torri, a cui danno **+25% di portata** (D-040), e deviano le barche. Si posano solo quando non ci sono nemici in campo, non si rivendono e un pezzo che chiude ogni passaggio è rifiutato con una spiegazione.
- **Si compra trascinando:** torri e zattere si trascinano dal pannello al fiordo; rilasciando su una casella valida si paga e si posa, altrimenti l'oggetto torna al suo posto. Un tocco sulla zattera la ruota, un tocco sulla torre la descrive. L'ultima posa si può annullare finché non se ne fa un'altra o parte l'ondata.
- **Oro in numeri piccoli:** solo interi, da 1 a poche decine. Una torre costa meno di 10, un nemico comune vale 1.
- **Il percorso non è mai mostrato:** il giocatore legge il fiordo e immagina dove passeranno i nemici. Capire come una zattera cambierà la rotta è parte del divertimento.
- **Caselle speciali:** poche per mappa, con un effetto semplice (per esempio: portata maggiore, oppure "la prima runa vale doppio").

### I dieci vichinghi

I punti vita sono dieci guerrieri con nome, faccia e carattere, schierati sulla riva e impazienti di combattere. Quando un nemico supera le difese, uno di loro (o più, se il nemico è grosso) gli salta addosso gridando qualcosa di assurdo, lo porta via con sé e parte per il Valhalla. Per loro è una bella notizia; per te no, perché quando la riva resta vuota il fiordo cade.

- Finché aspettano, reagiscono: esultano, si annoiano, affilano le asce, litigano per chi va prima. **Se li tocchi, parlano:** ognuno ha dieci battute da toccato e dieci da salto, basate su carattere e passioni.
- **Il grido del salto:** appare in un fumetto, senza fermare il gioco. Le battute escono in ordine casuale e non si ripetono finché non sono finite. L'ultimo rimasto, chiunque sia, grida "Prossima fermata: Valhalla!". I nomi sono in `game/locale/strings.csv`, le battute in `game/locale/vikings.csv`.
- Ogni livello riparte da dieci.

| Vichingo | Carattere e passione |
|---|---|
| Astrid Mezzelmo | Non vede nulla e non lo ammette; vive per la zuppa |
| Bjarni il Puntuale | Orari, clessidre, ritardi altrui |
| Dagny Dueasce | Parla delle sue asce come di persone |
| Eskil il Silenzioso | Pesca e silenzio, finché non salta |
| Frida Abbracciaorsi | Abbracci per tutti, orso Biscotto compreso |
| Gunnar il Modesto | Saghe e statue, tutte su di sé |
| Helga Maldimare | Odia le barche, ama il suo orto |
| Ivar Toccavaame | File, turni e ingiustizie |
| Ketil il Vecchio | I suoi tempi, la schiena, il troll |
| Runa Ultimaparola | Non è d'accordo, e ha ancora qualcosa da dire |

## Torri

**Si comincia con due torri complementari:** il Lanciere colpisce solo sull'acqua, l'Arciere solo in aria. Nessuna torre di base copre tutto: guardare *chi* arriva decide *cosa* costruire. Altre 4 si vedono in ombra, con l'ondata in cui arrivano, e si sbloccano battendo i Guardiani. Le torri si costruiscono con l'oro del livello e hanno 3 gradi. Ogni copia dello stesso tipo costa un po' di più; non c'è un numero massimo.

Il punto di partenza sono le torri di Viking Defense, reinterpretate con nomi, aspetto e regole nostri. Ognuna ha una **forma d'attacco diversa**, riconoscibile guardando solo il movimento, e simboli chiari per le quote che colpisce.

| Torre | ID | Bersagli | Forma d'attacco | Ispirazione | Quando |
|---|---|---|---|---|---|
| **Lanciere** | `spearman` | galleggianti | Lancia rapida su un bersaglio, debole contro le armature | Watchtower | da subito |
| **Arciere** | `archer` | volanti | Frecce rapide verso l'alto | Sacred Oak | da subito |
| **Catapulta** | `catapult` | galleggianti, sommersi | Masso ad arco, colpisce un'area, manca i veloci | Catapult | Guardiano |
| **Idolo di pietra** | `stone_idol` | galleggianti, volanti | Sguardo che insegue e **rallenta**; poco danno | Stone Head | Guardiano |
| **Totem della tempesta** | `storm_totem` | galleggianti, volanti | **Scossa che si concatena** ai nemici vicini | Sparkling Pillar | Guardiano |
| **Picco dell'aquila** | `eagle_peak` | volanti, galleggianti | Montagna con un'aquila che piomba, artiglia (**sanguinamento**) e torna a girare | Falcon Cliff | Guardiano |
| **Braciere** | `brazier` | galleggianti | Portata corta, lascia acqua in fiamme, scioglie il ghiaccio | Greek Fire | dal livello 2 |
| **Quercia sacra** | `sacred_oak` | volanti | Tante foglie leggere che inseguono bersagli diversi | Sacred Oak | Yggdrasil |
| **Corno di guerra** | `war_horn` | galleggianti, sommersi | Onda sonora che colpisce e respinge **tutti** nel raggio | Bastion | Yggdrasil |
| **Arpione** | `harpoon` | galleggianti, sommersi | Trafigge in linea retta e trascina indietro | nostra | Yggdrasil, gruppo C |

Il Menhir è eliminato: una torre che non attacca non piace. Con più di 4 torri da sbloccare, prima di partire si sceglie quali affidare ai Guardiani.

**Rune e torri particolari:** la regola della somma vale per ogni forma d'attacco. Per esempio, sul Picco dell'aquila Kenaz dà un'aquila infuocata, Berkano tre aquile, Isa artigli che congelano; sul Totem Thurisaz allunga la catena.

## Rune

**Le rune si incidono sulla singola torre:** due Lancieri possono avere rune diverse. Ogni torre ha un incavo per grado, quindi da 1 a 3. Una runa modifica una fase del colpo (lancio, volo, impatto, uccisione), quindi le rune si combinano da sole.

### Come si ottengono: i nemici d'élite

In ogni ondata **un nemico è d'élite**: più grosso, con la runa che brilla addosso e un comportamento che anticipa cosa fa quella runa. La striscia della prossima ondata mostra quale runa porta, così ci si può preparare.

| Runa | L'élite che la porta |
|---|---|
| Kenaz | **Ardente:** immune al fuoco; sotto metà vita divampa e accelera |
| Isa | **Glaciale:** una crosta di ghiaccio assorbe i primi colpi; il fuoco la scioglie in fretta |
| Thurisaz | **Tonante:** ogni pochi secondi una scarica spegne per un istante la torre più vicina |
| Hagalaz | **Fragile:** quando muore si spezza in due nemici piccoli |
| Berkano | **Trigemino:** arriva in tre copie più deboli; la runa cade dall'ultima |
| Laguz | **Sommerso:** si immerge e riemerge di continuo |
| Raidho | **Sfuggente:** scarta di lato, e i colpi che non inseguono spesso lo mancano |
| Uruz | **Possente:** molta più vita e armatura, ma lento |

- La runa cade dove muore l'élite e vola da sola nella **sacca**, nel pannello. Da lì si trascina su una torre, in qualsiasi momento, anche durante l'ondata o in pausa.
- Se l'élite arriva a riva, chi gli salta addosso recupera la runa: la si ottiene lo stesso, ma è costata vichinghi.
- La runa di ogni ondata è estratta a caso tra quelle conosciute, senza ripetere la precedente; le prime tre sono sempre diverse tra loro, così una bindrune è possibile presto.
- Vendendo una torre le sue rune tornano nella sacca. Incidere sopra una runa già presente la sostituisce, e la vecchia va persa.

### Regola della somma

**Il risultato di due rune deve essere quello che il giocatore si aspetta leggendo le due descrizioni.** Se una incendia e l'altra triplica i colpi, escono tre colpi infuocati.

1. Entrambi gli effetti restano sempre presenti e visibili. Una fusione non ne cancella mai uno e non è mai peggiore delle rune singole.
2. L'effetto speciale di una bindrune è una **conseguenza logica** dei due effetti, non una sorpresa scollegata.
3. Prova pratica: chi conosce le due rune deve poter dire "certo, ha senso" vedendo la fusione, senza spiegazioni.

| Runa | Effetto | Milestone |
|---|---|---|
| Kenaz (fuoco) | Il colpo incendia | M1 |
| Isa (ghiaccio) | Il colpo raffredda, poi congela | M1 |
| Thurisaz (tuono) | Il colpo salta a un nemico vicino | M1 |
| Hagalaz (grandine) | All'impatto si divide in schegge | M1 |
| Berkano (betulla) | Tre colpi a ventaglio, ciascuno più debole | M1 |
| Laguz (acqua) | Il colpo bagna e spinge | M2 |
| Raidho (viaggio) | Il colpo insegue il bersaglio e, se muore, ne cerca un altro | subito |
| Uruz (forza) | Il colpo fa molto più danno e sente meno le armature | subito |
| Fehu, Jera, Ansuz, Gebo, Perthro, Nauthiz | Oro, crescita, eco, scambio, caso, disperazione | dopo |

### Reazioni

Regole generali, valide per qualunque fonte. Gli stati appartengono anche alle **caselle d'acqua**, non solo ai nemici.

- **Fulmine sull'acqua:** se colpisce un nemico in mare, la scarica si propaga sulle caselle d'acqua vicine.
- **Bagnato + gelo:** congelamento immediato; l'acqua ghiaccia per poco e rallenta chi segue. Quando si scioglie, lascia bagnato chi ci passa.
- **Congelato + colpo pesante:** il nemico va in frantumi e ferisce i vicini.
- **Fuoco + gelo:** vapore che rallenta e, da M2, fa emergere i sommersi. Si aggiunge ai due stati, non li cancella.
- **Fuoco sull'acqua:** chiazza in fiamme. Da M2 un'onda può spostarla.

### Bindrune

Nella tradizione norrena le *bindrune* fondono più rune in un solo segno. Qui sono le nostre sinergie: tutte le coppie funzionano grazie alla regola della somma, e alcune ottengono anche un nome, un simbolo e un tocco in più. Alla prima scoperta il gioco si ferma un istante, mostra il nuovo simbolo e lo scrive nell'**Enciclopedia**.

| Fusione | Nome | Somma dei due effetti | Tocco in più |
|---|---|---|---|
| Kenaz + Berkano | Ventaglio di Muspell | Tre colpi infuocati | Dove cadono vicini, le fiamme si uniscono in una chiazza grande |
| Kenaz + Hagalaz | Pioggia di Surtr | Schegge infuocate | Ogni scheggia lascia una piccola fiamma |
| Isa + Hagalaz | Grandine di Skadi | Schegge gelate | Chi muore congelato esplode in altre schegge |
| Kenaz + Isa | Löyly | Colpo che brucia e raffredda | Dove il ghiaccio incontra il fuoco nasce vapore bollente |
| Thurisaz + Isa | Aurora | Fulmine che salta e raffredda | Tra nemici congelati salta più lontano |
| Thurisaz + Laguz | Marea di Thor | Fulmine che bagna e spinge | La scarica corre più a lungo sull'acqua |
| Raidho + Uruz | Caccia selvaggia | Colpo potente che insegue | Se uccide, il danno in eccesso passa al bersaglio successivo |
| Raidho + Berkano | Stormo | Tre colpi che inseguono | Ognuno sceglie un bersaglio diverso |
| Laguz + Uruz | Onda lunga | Colpo potente che bagna e spinge | La spinta travolge anche chi sta subito dietro |

### Regole di calcolo

- Sulla stessa torre contano al massimo 2 copie della stessa runa. La seconda potenzia l'effetto e ne cambia l'aspetto; una terza è rifiutata con una spiegazione.
- Le bindrune nascono tra le rune della stessa torre.
- Gli effetti secondari (schegge, salti, nubi) colpiscono tutte le quote.
- Ogni colpo lanciato ha una propria catena di effetti, che si ferma alla terza generazione. Nella stessa catena un nemico è colpito al massimo una volta per generazione **e per tipo di effetto**: un salto di fulmine e una scheggia non si escludono. I tre colpi di Berkano sono tre catene distinte.

## Rubini e Yggdrasil

Yggdrasil, l'albero che nella mitologia norrena regge i nove mondi, è la schermata di crescita permanente. Cresce davvero: ogni nodo acceso fa spuntare foglie, luci e abitanti. Lo scoiattolo **Ratatoskr**, che nel mito porta insulti su e giù per il tronco, spiega i nodi e commenta le scelte.

### Rubini

| Difficoltà | Prima vittoria | Impresa: nessun vichingo perso | Vittorie successive |
|---|---|---|---|
| Facile | 3 | +1 | 1 |
| Medio | 5 | +2 | 1 |
| Difficile | 8 | +3 | 2 |

- Con tutte le prime vittorie e le imprese si ottengono 66 rubini. L'albero intero ne costa 60: si completa giocando bene, senza ripetere livelli per forza.
- Una sconfitta dopo metà livello dà 1 rubino, al massimo una volta per livello e difficoltà: chi è bloccato riceve una spinta.
- I rubini **non si comprano** e non si ottengono guardando pubblicità.
- Si possono riassegnare tutti in ogni momento, gratis: sperimentare non deve costare.

### I tre rami

Tre tipi di nodo: **torri** nuove, **talenti** che cambiano il modo di giocare, **potenziamenti** piccoli e permanenti. Costi e gruppi in `docs/m2.md`.

| Ramo | Nodi |
|---|---|
| **Midgard** (torri) | Quercia sacra, Corno di guerra, Arpione; Fondamenta: la prima torre costa 2 monete in meno; Mastro d'ascia: vendere tra le ondate rimborsa tutto; Mira: +5% di portata, 2 gradi; Clan numeroso: la seconda copia di ogni torre costa quanto la prima; Sguardo pesante: l'Idolo rallenta di più; Scintilla in più: la scossa del Totem raggiunge un nemico in più |
| **Asgard** (rune) | Laguz; Occhio di Odino: quando cade una runa ne scegli una tra due; Ripensamento: una volta per livello cambi la runa dell'élite in arrivo; Eredità: inizi con una runa a scelta; Runa errante: tra le ondate sposti una runa da una torre a un'altra; Preda ricca: ogni élite dà 2 monete in più |
| **Niflheim** (mare e vichinghi) | Occhio del falegname, Barba di Njörðr, Ultimo saluto, Acque inquiete, Tesoretto |

### Equilibrio

- Facile si vince in tutti i livelli **senza alcun nodo**. Medio è alla portata con pochi nodi, difficile con circa metà albero e una buona build.
- L'albero intero non deve rendere banale il difficile: aggiunge possibilità, non forza bruta.

## Nemici

I nemici si dividono in **classi**: grandezza e modo di muoversi dicono subito come affrontarli. Ogni livello mescola almeno tre classi.

| Classe | Nemico | Quota | Domanda alla difesa | Vichinghi persi | Milestone |
|---|---|---|---|---|---|
| Piccoli | Barchino | galleggiante | Hai abbastanza colpi? | 1 | M1 |
| Grandi | Nave scudata | galleggiante | Hai colpi pesanti? L'armatura toglie danno a ogni colpo | 2 | M1 |
| A pezzi | **Serpente del fiordo** | galleggiante | Sai colpire più punti insieme? | 1 o 2 | M1 |
| Volanti piccoli | Corvo di Hel | volante | Copri l'aria? Arrivano a stormi | 1 | M1 |
| Volanti grandi | **Drago di Hel** | volante | Hai danno contro l'aria, non solo copertura? | 2 | M1 |
| Piccoli | **Draugr nuotatore** | si immerge | Sai colpire sott'acqua, o aspettare che riemerga? | 1 | livello 1 |
| Grandi | Barca dello sciamano | galleggiante | Sai chi eliminare prima? Cura i vicini | 2 | M2 |
| Grandi | Nave incendiaria | galleggiante | Sai fermarla lontano dalle zattere? | 2 | M2 |
| **Boss** | Kraken in ferie | sommerso | Afferra le zattere e chiude passaggi | 5 | M2 |

### Chi si immerge

Un nemico immerso si vede come una sagoma scura con le bolle: lo colpiscono solo le torri che arrivano ai **sommersi** (Catapulta, Corno, Arpione). Il Draugr alterna pochi secondi sopra e sotto; il Serpente del fiordo si immerge tutto intero a tratti. Nessun nemico comune resta sott'acqua per sempre, quindi il Lanciere ha sempre un momento buono. Il vapore (fuoco + gelo) li fa emergere.

### I Guardiani

Chiudono le ondate 2, 4, 6 e 8. Sono versioni grandi e dorate di nemici che il giocatore sta per incontrare spesso, e portano a bordo, ben visibile, la torre che sbloccano.

| Ondata | Guardiano | ID | Sblocca |
|---|---|---|---|
| 2 | Barcone del contrabbandiere | `smuggler` | Catapulta |
| 4 | Ammiraglia scudata | `flagship` | Idolo di pietra |
| 6 | Capostormo di Hel | `raven_chief` | Totem della tempesta |
| 8 | Drago anziano | `elder_drake` | Picco dell'aquila |

- Arrivano per ultimi, da soli, con una breve presentazione che non ferma il gioco.
- La torre si sblocca appena il Guardiano cade. Se arriva alla riva servono **due vichinghi** per abbatterlo: la torre si sblocca lo stesso, ma è costata cara. Così un errore pesa senza rendere impossibile il resto del livello.

### Il Serpente del fiordo

- Testa, tre pezzi di corpo e coda, che seguono la stessa scia: occupa più caselle e curva insieme al canale.
- Ogni pezzo ha la propria vita e i propri stati. Quando un pezzo muore, il serpente si accorcia e **accelera**.
- Finché ha pezzi di corpo, la testa subisce metà danno. Se muore la testa, muore tutto.
- Più è corto quando arriva, meno vichinghi porta via.
- Fulmini, schegge e onde rendono al massimo contro di lui: è il nemico che fa brillare le fusioni.

## Dopo la prima versione

Idee conservate, da riprendere solo se la 1.0 piace. Non si progettano ora:

- **Saga:** una serie di livelli di fila in cui la build si conserva, con doni degli dei e Patti di Loki.
- Altri livelli e boss (Naglfar, Jörmungandr), torri (Idromeleria, Sauna, Drakkar) e rune (Fehu, Jera, Ansuz, Gebo, Perthro, Nauthiz).

## Prospettiva

**Una sola camera per tutto, come in King Crusher:** alta, frontale, a circa 45 gradi. Di ogni oggetto si vedono la **faccia superiore** e la **faccia davanti**, mai il profilo puro. Vale per terra, montagne, torri, barche, mostri, zattere e ghiaccio. La luce arriva dall'alto a sinistra, l'ombra cade sotto. Regole ed esempi in `art/STYLE.md`.

## Menù e Enciclopedia

Dopo il titolo, tre scelte: **Livelli** (la carta nautica), **Yggdrasil**, **Enciclopedia**. L'Enciclopedia raccoglie torri, mostri e rune con le bindrune: ciò che non si è ancora visto è una sagoma con "???". Ogni voce mostra il disegno animato, le quote, i punti forti e una riga ironica. Sostituisce il Codice.

## Interfaccia

**Minimale, moderna, con stile.** Il fiordo è il protagonista; l'interfaccia appare quando serve e poi si fa da parte.

- Niente riquadri dentro riquadri e niente doppi bordi. Si separa con lo spazio e con pochi piani di colore.
- Un solo colore d'accento, l'oro, per l'unica azione importante del momento.
- In alto solo simboli e numeri: vichinghi, oro, ondata. In basso una fila di torri e una di zattere.
- Un simbolo chiaro invece di una parola, quando non è ambiguo. I testi lunghi compaiono solo toccando.
- Schede che scorrono dal basso, risposte immediate al tocco, movimenti brevi (circa 0,15 secondi).
- Il carattere arriva dai dettagli: un solo font in pixel, le rune come decorazione, le facce dei vichinghi.

## Cosa non è

- Niente energia, valute a pagamento, casse premio, timer o notifiche insistenti.
- Niente vantaggi in vendita, nemmeno i rubini. L'unico acquisto toglie la pubblicità.
- Niente account, server o multiplayer nella versione 1.0.
