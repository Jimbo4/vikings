# Versioni pubblicate

Registro di ciò che è uscito su https://jimbo4.github.io/vikings/ (D-059). Lo tiene GM. La versione si legge in alto a sinistra nel titolo.

- **Nome:** data, un animale mai usato prima e un colore, per esempio "Elefante Rosa" (D-075). Fino a Talpa c'era solo l'animale. È il nome che si usa con l'utente.
- **Quando:** appena `main` è abbastanza stabile: test verdi e una prova di GM dall'avvio vero. I valori di bilanciamento possono essere provvisori, purché lo si dica.
- **Prima:** DEV lancia la serie su x86 sul commit candidato, `gh workflow run test.yml --ref main`. Sul Mac (ARM) un errore di conversione dei numeri non si vedeva.
- **Novità:** prima di pubblicare GM aggiunge la versione in cima a `game/changelog.json`, che si legge nel gioco toccando il nome della versione.
- **Come:** il nome si passa alla pubblicazione, `gh workflow run pages.yml --ref main -f name="Elefante Rosa"`. Poi si controlla il sito e si aggiunge una riga qui.

| Versione | Commit | Novità |
|---|---|---|
| 26.12.30-4b24fac (senza animale) | 4b24fac | Boss a tacche, cuori, anguilla, ali corrette, mappe con stretti |
| **26.12.31 Castoro** | 6f1b7c9 | Re Castoro, Gran Tricheco, Mamma Balena, lupo mannaro, balena, fenice; musica e volumi separati; versioni con il nome di un animale |
| **26.12.31 Procione** | e64c984 | Tre mappe nuove con più ingressi e due approdi, Lupetto, lupo mannaro in tutti i livelli, valori ritarati |
| **26.12.31 Scoiattolo** | f3ba54b | Bazar con posti che cambiano a ogni round e quattro pozioni, torri uguali sempre più care, Yggdrasil a forma d'albero, Ragnarok, piccolo kraken, difficile ritarato sui talenti |
| **26.12.31 Lontra** | 4f611ae | La prima mossa è libera: zattere e lastre anche senza torri |
| **26.12.31 Bradipo** | 0d956a2 | Boss con il 25% di vita in meno rispetto a Procione e 20% più lenti; le spinte non si perdono più |
| **26.12.31 Volpe** | 98adb3d | Difficile molto più abbordabile, nemici comuni del medio più robusti a fine partita, in battaglia si compra e si fa tutto, novità toccando il nome della versione |
| **26.12.31 Gufo** | c49c71a | Riepilogo dei rubini a fine livello, Yggdrasil che si trascina e si ingrandisce, nuovi prezzi dei talenti, difficile più morbido all'ondata 11 e nel livello 2 |
| **26.12.31 Riccio** | 8271b3f | Tutorial giocato nella prima partita, che suggerisce e non obbliga |
| **26.12.31 Talpa** | dbf12b3 | Tutorial: mano intera sugli schermi bassi, icona propria nella pausa |
| **26.12.31 Elefante Rosa** | cfe4aea | Posa con due tocchi; corretto il bazar che cambiava con una zattera in mano |
| **26.12.31 Koala Blu** | 178601d | Testo grande dalla pausa, segni che non dipendono dal colore, colpi forti con il punto esclamativo |
