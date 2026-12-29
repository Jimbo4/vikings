# Avanzamento: ART

**Fatto:** A1 e A2 (approvati, D-014).

**In corso:** A3, un commit per passo, con esportazione in `game/assets/`:
- [ ] a) caselle, cartello della fermata
- [ ] b) torri: gradi 1-3, attesa e attacco
- [ ] c) nemici: `down`, `side`, `up`
- [ ] d) vichinghi
- [ ] f) colpi ed effetti: zone, stati, impatti, reazioni
- [ ] schermate finte 216x468 e 216x384 sulla mappa vera `fjord_01`
- [ ] g) interfaccia, font con minuscole e accenti, logo
- [ ] e) rune e bindrune: esportare solo dopo l'esito di QA (D-006)
- [ ] h) riordino

**Prossimo passo:** `cd art && uv run pix check && uv run pix build`, poi il primo passo non spuntato.

**Da sapere:**
- Regole per DEV in `art/STYLE.md`: griglia doppia del terreno, strati dei colpi, disposizione dello schermo.
- Hagalaz ruotata somiglia a una Z e Thurisaz + Berkano mostra tre scariche: in attesa di QA.
