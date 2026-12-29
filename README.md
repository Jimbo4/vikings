# Vikings

Tower defense roguelike in pixel art per iOS e Android. Difendi il fiordo fondendo rune in armi assurde, con dieci vichinghi alle spalle che non vedono l'ora di buttarsi nella mischia.

**Stato:** M1, prototipo. "Vikings" è il nome di lavoro: quello commerciale è da scegliere.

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

L'avvio funziona da quando DEV consegna M1-D1 ([piano di M1](docs/m1.md)).

Chi contribuisce, persona o agente, parte da [AGENTS.md](AGENTS.md).

Il codice è visibile ma non open source: tutti i diritti riservati.
