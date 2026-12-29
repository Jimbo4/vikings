# Avanzamento: ART

**Fatto:**
- A1a e A1b: strumento `pix` in `art/` (sprite in TOML con griglie di testo, parti, contorno automatico, controlli, esportazione, anteprime, scene).
- Tavolozza `art/palette.toml`; primi sprite di caselle, 4 torri, 3 nemici, rune, interfaccia.

**In corso:**
- A1c: `art/README.md` e test in `art/tests/`.
- A2: dieci vichinghi sulla riva (attesa, esultanza, partenza) al posto del villaggio, runa `berkano`, colpi a strati, `art/STYLE.md`, schermata `art/scenes/battle.toml`.
- Tavola dei simboli dritti, specchiati e ruotati (D-006), prima di A3.

**Prossimo passo:** `cd art && uv run pix scene battle`, poi guardare `art/build/scene_battle@5x.png`.

**Da sapere:**
- Niente è ancora esportato in `game/assets/`: la produzione in serie (A3) parte dopo l'approvazione di GM.
- Terreno a griglia doppia: le caselle di terra sono sfalsate di mezza casella, 16 per tipo.
