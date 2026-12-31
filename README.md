# Next Stop Valhalla

Tower defense roguelike in pixel art per iOS e Android. Difendi il fiordo fondendo rune in armi assurde, con dieci vichinghi alle spalle che non vedono l'ora di buttarsi nella mischia.

## ▶ [Gioca nel browser](https://jimbo4.github.io/vikings/)

Funziona da telefono e da computer, senza installare niente. È un prototipo: se trovi un problema, indica il nome della versione, scritto in alto a sinistra nel titolo: una data, un animale e un colore. Le novità di ognuna sono in [docs/versions.md](docs/versions.md).

**Stato:** M1, prototipo. `vikings` è il nome del progetto.

## Struttura

| Cartella | Contenuto |
|---|---|
| `docs/` | Vision, requisiti, ricerca, decisioni |
| `game/` | Progetto Godot 4.8 |
| `art/` | Sorgenti e strumenti per grafica e audio |
| `qa/` | Piani di prova e rapporti |

## Preparazione

Servono [Godot 4.8](https://godotengine.org/) e [gitleaks](https://github.com/gitleaks/gitleaks).

```sh
brew install --cask godot
brew install gitleaks
git config core.hooksPath .githooks
```

Per avviare il gioco:

```sh
godot --path game
```

Il piano in corso è in [docs/m2.md](docs/m2.md), le attività aperte in [docs/backlog.md](docs/backlog.md).

Per pubblicare una nuova versione di prova, dopo averla provata (decisioni D-028 e D-059), con un animale mai usato prima e un colore:

```sh
gh workflow run pages.yml --ref main -f animal="Elefante Rosa"
```

Chi contribuisce, persona o agente, parte da [AGENTS.md](AGENTS.md).

Il codice è visibile ma non open source: tutti i diritti riservati.
