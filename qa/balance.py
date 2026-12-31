#!/usr/bin/env python3
"""Plays the QA bot styles and checks the balance thresholds of qa/plan.md.

  qa/balance.py                          all the styles, 400 matches each
  qa/balance.py --seeds 100 mixed maze   only some styles, quicker
  qa/balance.py --pairs                  every rune pair on every attacking tower
  qa/balance.py --search 150             looks for stronger styles by mutation
  qa/balance.py --set towers.spearman.cost=6   tries a change of the data
  qa/balance.py --difficulty hard example mixed   one difficulty, with its targets
  qa/balance.py --level fjord_02 --loadout all mixed   a level, with the whole tree
  qa/balance.py --difficulty hard --loadout arrival example mixed   with the nodes that a
                                         player has the first time there (career.gd)
  qa/balance.py --loadout '{"nodes": {"aim": 2}}' mixed         or with some nodes

Without --difficulty the level is played as it is and judged as medium.
mono_, no_ and main_ styles exist for each tower that needs no node. example is the
inexperienced player of tools/example_bot.gd, the others are in styles.json. Every style
plays the same seeds. The seed draws the towers of the guardians: a table compares the
draws, on all the matches played. Needs Python 3.9 and Godot, nothing else."""
import argparse
import itertools
import json
import math
import random
import subprocess
import sys
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent / "game"
TOWERS = json.loads((GAME / "data/towers.json").read_text())
NODES = json.loads((GAME / "data/yggdrasil.json").read_text())
GIVEN = {node[node["effect"]] for node in NODES.values() if node["effect"] in ("tower", "rune")}
RUNES = [r for r in json.loads((GAME / "data/runes.json").read_text()) if r not in GIVEN]
ALL_ATTACKERS = [t for t, data in TOWERS.items() if "attack" in data]
ATTACKERS = [t for t in ALL_ATTACKERS if t not in GIVEN]
WHOLE_TREE = {"nodes": {id: len(node["costs"]) for id, node in NODES.items()}}
# About the rubies earned on the way: 31 at medium, 74 at hard, with the levels won in turn.
ARRIVAL = {"easy": {}, "medium": {"nodes": {"nest_egg": 2, "foundations": 1, "aim": 1, "hard_hitting": 1, "laguz": 1}}}
ARRIVAL["hard"] = {"nodes": {**ARRIVAL["medium"]["nodes"], "second_thoughts": 1, "heritage": 1, "rich_prey": 1, "war_horn": 1, "harpoon": 1}}
# What a beginner buys, in turn, among the towers unlocked: one in three strikes who flies,
# as the game announces them. Without that, half of the draws lose to the first ravens.
BEGINNER = ["spearman", "archer", "eagle_peak", "spearman", "archer", "eagle_peak", "stone_idol", "catapult", "storm_totem", "brazier"]
STYLES = {**json.loads((GAME / "tests/qa/styles.json").read_text()),
          **{f"mono_{t}": {"weights": {t: 1}, "main": t} for t in ATTACKERS},
          **{f"no_{t}": {"weights": {"*": 1, t: 0}} for t in TOWERS if t not in GIVEN},
          **{f"main_{t}": {"main": t} for t in ATTACKERS},
          "example": {"towers": BEGINNER}}
BOT = "res://tests/qa/style_bot.gd"
EXAMPLE_BOT = "res://tools/example_bot.gd"
# Lowest and highest win rate of each style without Yggdrasil (G-20, D-048). Hard is made
# for who arrives there with half of the tree: see ARRIVAL_TARGETS.
TARGETS = {"easy": {"example": (0.95, 1.0)},
           "medium": {"example": (0.75, 0.9)},
           "hard": {}}
# The first time at a difficulty: a person plays like `example`, not like `mixed` (D-068).
ARRIVAL_TARGETS = {"easy": {"example": (0.95, 1.0)}, "medium": {"example": (0.8, 1.0)}, "hard": {"example": (0.2, 0.4), "mixed": (0.8, 1.0)}}
# Vikings left on average in the matches that `example` wins, without Yggdrasil.
VIKINGS = {"easy": (6, 12), "medium": (3, 6)}
# Win rates with the whole tree (qa/plan.md).
TREE_TARGETS = {"easy": {"random": (0.0, 0.5)}, "medium": {"random": (0.0, 0.5)},
                "hard": {"mixed": (0.8, 1.0), "no_runes": (0.0, 0.5)}}
# Matches of one process do not fill all the cores: a few processes together do.
PROCESSES = 4


def play_all(styles, seeds, setup=(), first=1):
    with ThreadPoolExecutor(PROCESSES) as pool:
        return list(pool.map(lambda style: play(style, seeds, setup, first), styles))


def play(style, seeds, setup=(), first=1):
    """One dictionary per match, as written by play.gd."""
    bot = EXAMPLE_BOT if "towers" in style else BOT
    with tempfile.TemporaryDirectory() as folder:
        out = Path(folder) / "out.jsonl"
        command = ["godot", "--headless", "--no-header", "--path", str(GAME), "--script", "res://tools/play.gd", "--",
                   f"--bot={bot}", f"--bot-args={json.dumps(style)}", f"--seeds={first}-{first + seeds - 1}", f"--out={out}", "--history"]
        command += setup
        done = subprocess.run(command, capture_output=True, text=True)
        if "handle_crash" in done.stderr + done.stdout:
            # Seen once in hundreds of runs, inside the engine. Matches are repeatable, so a second run is safe.
            print(f"warning: Godot crashed, playing again {json.dumps(style)}", file=sys.stderr)
            done = subprocess.run(command, capture_output=True, text=True)
        if done.returncode or not out.exists() or "ERROR" in done.stderr:
            sys.exit(f"play.gd failed:\n{done.stdout}{done.stderr}")
        return [json.loads(line) for line in out.read_text().splitlines()]


def share(part, whole):
    return part / whole if whole else 0.0


def mean(values):
    values = list(values)
    return share(sum(values), len(values))


def win_rate(matches):
    return mean(m["won"] for m in matches)


def raft_share(match):
    """Towers built on rafts: the others stand on the rock of the map."""
    rows = json.loads((GAME / f"data/levels/{match['level']}.json").read_text())["map"]
    built = [entry["command"]["cell"] for entry in match["history"] if entry["command"]["type"] == "build"]
    return mean(rows[y][x] != "R" for x, y in built)


def damage_share(match, tower):
    damage = match["stats"]["damage_by_tower"]
    return share(damage.get(tower, 0.0), sum(damage.values()))


def main_tower(match):
    damage = match["stats"]["damage_by_tower"]
    return max(damage, key=damage.get) if damage else "-"


def margin(rate, count):
    """Half width of the 95% interval."""
    return 1.96 * math.sqrt(max(rate * (1 - rate), 0.25 / count) / count)


def table(header, rows):
    print("\n| " + " | ".join(header) + " |\n|" + "---|" * len(header))
    for row in rows:
        print("| " + " | ".join(str(cell) for cell in row) + " |")


def percent(value):
    return f"{100 * value:.0f}%"


def describe(name, matches):
    won = [m for m in matches if m["won"]]
    pool = won or matches
    rate = win_rate(matches)
    return [name, f"{percent(rate)} ±{100 * margin(rate, len(matches)):.0f}", f"{mean(m['vikings_left'] for m in won):.1f}",
            f"{mean(m['waves_started'] for m in matches):.1f}", f"{mean(m['seconds'] for m in pool):.0f}"] \
        + [percent(mean(damage_share(m, t) for m in pool)) for t in ALL_ATTACKERS] \
        + [f"{mean(m['rafts_bought'] for m in pool):.1f}", percent(mean(raft_share(m) for m in pool)), lost_waves(matches), leaks(matches)]


def lost_waves(matches):
    """Wave of each defeat and how many, for example 4:12 6:3."""
    count = Counter(m["waves_started"] for m in matches if not m["won"])
    return " ".join(f"{wave}:{number}" for wave, number in sorted(count.items())) or "-"


def first_third(matches):
    """Share of the defeated enemies that fall in the first third of the way."""
    thirds = [kills for m in matches for kills in m["stats"]["kills_by_third"].values()]
    return share(sum(kills[0] for kills in thirds), sum(map(sum, thirds)))


def leaks(matches):
    """Enemies that reached the shore, on average for each match."""
    total = Counter()
    for m in matches:
        total.update(m["stats"]["leaks_by_enemy"])
    return ", ".join(f"{enemy} {count / len(matches):.1f}" for enemy, count in total.most_common(3)) or "-"


HEADER = ["Style", "Wins", "Vikings left", "Waves", "Seconds"] + [f"{t} dmg" for t in ALL_ATTACKERS] + ["Rafts", "On rafts", "Lost at wave", "Leaks per match"]


def checks(results, difficulty, loadout):
    """Rows of the thresholds that the played styles allow to judge. Those of the
    difficulty are for the empty and for the whole tree."""
    rates = {name: win_rate(matches) for name, matches in results.items()}
    rows = []

    def add(names, text, value, passed):
        if all(name in rates for name in names):
            rows.append([text, value(), "ok" if passed() else "**FAIL**"])

    mixes = [n for n in rates if n in ("mixed", "maze") or n.startswith("main_")]
    targets = {} if loadout else TARGETS[difficulty]
    if loadout == WHOLE_TREE:
        targets = TREE_TARGETS[difficulty]
    elif loadout == ARRIVAL[difficulty]:
        targets = ARRIVAL_TARGETS[difficulty]
    for name, (low, high) in targets.items():
        add([name], f"`{name}` at {difficulty}: wins from {percent(low)} to {percent(high)}",
            lambda: percent(rates[name]), lambda: low <= rates[name] <= high)
    if difficulty in VIKINGS and not loadout and any(m["won"] for m in results.get("example", [])):
        low, high = VIKINGS[difficulty]
        left = mean(m["vikings_left"] for m in results["example"] if m["won"])
        rows.append([f"`example` at {difficulty}: from {low} to {high} vikings left when it wins", f"{left:.1f}",
                     "ok" if low <= left <= high else "**FAIL**"])
    if difficulty == "medium" and not loadout:
        add(["mixed", "random_cells"], "`mixed` at least 30 points over `random_cells` (G-01)",
            lambda: f"{percent(rates['mixed'])} against {percent(rates['random_cells'])}",
            lambda: rates["mixed"] - rates["random_cells"] >= 0.3)
    if difficulty == "medium" and not loadout and "example" in results:
        value = first_third(results["example"])
        rows.append(["`example` at medium: at most 50% of the enemies fall in the first third of the way (D-062)", percent(value),
                     "ok" if value <= 0.5 else "**FAIL**"])
    # At medium the expert wins almost always: only here the styles can be compared (D-054).
    if difficulty == "hard" and not loadout:
        massed = [n for n in rates if n in ("entrance", "entrance_first", "raft_first", "confluence")]
        for name in [n for n in rates if n.startswith("mono_")] + massed:
            chance = len(results[name]) ** -0.5
            add([name, "mixed"], f"`{name}` not better than `mixed`, beyond the {percent(chance)} of chance",
                lambda: f"{percent(rates[name])} against {percent(rates['mixed'])}", lambda: rates[name] <= rates["mixed"] + chance)
        add(["mixed", "no_rafts"], "`mixed` at least 20 points over `no_rafts` (G-29)",
            lambda: f"{percent(rates['mixed'])} against {percent(rates['no_rafts'])}",
            lambda: rates["mixed"] - rates["no_rafts"] >= 0.2)
    builds = Counter()
    played = Counter()
    for name in rates:
        if name in ("random", "example"):
            continue
        for m in results[name]:
            for bindrune in m["bindrunes"] or ["-"]:
                build = (main_tower(m), bindrune)
                played[build] += 1
                builds[build] += m["won"]
    strong = sorted((b for b in played if played[b] >= 50 and share(builds[b], played[b]) >= 0.6),
                    key=lambda b: -share(builds[b], played[b]))
    rows.append(["Builds (main tower + bindrune) winning 60%: at least 3",
                 "; ".join(f"{b[0]}+{b[1]} {percent(share(builds[b], played[b]))}" for b in strong[:6]) or "none",
                 "ok" if len(strong) >= 3 else "**FAIL**"])
    if not loadout:
        add(["random"], "`random` wins less than 10%", lambda: percent(rates["random"]), lambda: rates["random"] < 0.1)
    for tower in ATTACKERS:
        won = [m for n in mixes for m in results[n] if m["won"]]
        value = mean(damage_share(m, tower) for m in won)
        rows.append([f"{tower} deals less than 50% of the damage in won mixes", percent(value), "ok" if value < 0.5 else "**FAIL**"])
    for tower in TOWERS:
        name = f"no_{tower}"
        add([name, "mixed"], f"Without {tower}: at least half the wins of `mixed`",
            lambda: f"{percent(rates[name])} against {percent(rates['mixed'])}", lambda: rates[name] >= 0.5 * rates["mixed"])
    add(["no_runes", "mixed"], "`no_runes` at least 30 points under `mixed`",
        lambda: f"{percent(rates['no_runes'])} against {percent(rates['mixed'])}", lambda: rates["mixed"] - rates["no_runes"] >= 0.3)
    if "mixed" in results:
        seen = Counter(r for m in results["mixed"] for r in m["stats"]["reactions"])
        groups = {"wet + cold": ["flash_freeze", "sea_freeze"], "frozen + heavy": ["shatter"],
                  "fire + cold": ["steam_quench", "steam_melt", "sea_quench", "sea_melt"], "fire on water": ["sea_fire"]}
        rates_seen = {g: max(share(seen[i], len(results["mixed"])) for i in ids) for g, ids in groups.items()}
        rows.append(["Each reaction in 20% of the `mixed` matches", "; ".join(f"{g} {percent(v)}" for g, v in rates_seen.items()),
                     "ok" if min(rates_seen.values()) >= 0.2 else "**FAIL**"])
    for name in ("example", "mixed"):
        won = [m["seconds"] for m in results.get(name, []) if m["won"]]
        if won:
            inside = mean(600 <= seconds <= 840 for seconds in won)
            rows.append([f"Won `{name}` matches lasting 10-14 minutes: at least 80%", f"{percent(inside)}, mean {mean(won):.0f} s",
                         "ok" if inside >= 0.8 else "**FAIL**"])
    return rows


def draws(matches):
    """How the draw moves the wins: each pair of the first two towers, then each tower."""
    groups = {}
    for m in matches:
        for name in (" + ".join(m["hand"][1:3]), *m["hand"][1:]):
            groups.setdefault(name, []).append(m)
    whole = win_rate(matches)
    return [[name, len(group), percent(win_rate(group)), f"{100 * (win_rate(group) - whole):+.0f}", f"{mean(m['waves_started'] for m in group):.1f}"]
            for name, group in sorted(groups.items(), key=lambda item: ("+" not in item[0], item[0]))]


def run_styles(names, seeds, setup, difficulty, loadout):
    results = {}
    results.update(zip(names, play_all([STYLES[name] for name in names], seeds, setup)))
    table(HEADER, [describe(name, matches) for name, matches in results.items()])
    table(["Towers drawn", "Matches", "Wins", "Against the mean", "Waves"], draws([m for name in results for m in results[name]]))
    table(["Threshold", "Measured", "Outcome"], checks(results, difficulty, loadout))


def run_pairs(seeds, setup):
    """Win rate of the matches where the pair really ended up on a tower of that type."""
    pairs = list(itertools.combinations(RUNES, 2))
    played = iter(play_all([{"main": t, "runes": list(pair)} for pair in pairs for t in ATTACKERS], seeds, setup))
    rows = []
    for pair in pairs:
        row = ["+".join(pair)]
        for tower in ATTACKERS:
            matches = next(played)
            got = [m for m in matches if any(t["type"] == tower and set(pair) <= set(t["runes"]) for t in m["towers"])]
            row.append(f"{percent(win_rate(got))} ({len(got)})")
        rows.append(row)
    table(["Pair"] + [f"on {t}: wins (matches)" for t in ATTACKERS], rows)


def quality(matches):
    """Wins first, then how far the match went, so that the search has a slope."""
    return mean(m["won"] + 0.03 * m["vikings_left"] + 0.03 * m["waves_started"] for m in matches)


def mutate(style, rng):
    new = json.loads(json.dumps(style))
    kind = rng.choice(["weight", "weight", "main", "runes", "max_towers", "save"])
    if kind == "weight":
        tower = rng.choice(list(TOWERS))
        new["weights"][tower] = rng.choice([0, 0.3, 0.6, 1, 1.6, 2.5, 4])
        if not any(new["weights"][t] for t in ATTACKERS):
            new["weights"][rng.choice(ATTACKERS)] = 1
    elif kind == "main":
        new[kind] = rng.choice(["", *TOWERS])
    elif kind == "runes":
        new["runes"] = rng.sample(RUNES, rng.randint(0, 3))
    elif kind == "max_towers":
        new["max_towers"] = rng.randint(2, 18)
    else:
        new["save"] = rng.choice([1.0, 1.3, 1.8, 2.5, 4.0])
    return new


def run_search(steps, setup, search_seed):
    """Hill climbing from different starts. The winners are judged on seeds that
    the search never saw, otherwise they would look stronger than they are."""
    starts = 4

    def climb(start):
        rng = random.Random(search_seed * 100 + start)
        style = {"weights": {t: 1 for t in TOWERS}}
        for _ in range(5 * start):
            style = mutate(style, rng)
        best = quality(play(style, 40, setup, 10001))
        for _ in range(steps // starts):
            candidate = mutate(style, rng)
            value = quality(play(candidate, 40, setup, 10001))
            if value >= best:
                style, best = candidate, value
        return style

    with ThreadPoolExecutor(PROCESSES) as pool:
        found = list(pool.map(climb, range(starts)))
    for number, style in enumerate(found, 1):
        print(f"search {number}: {json.dumps(style)}")
    table(HEADER, [describe(f"search {i}", m) for i, m in enumerate(play_all(found, 400, setup), 1)])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("styles", nargs="*", metavar="style", help="names from styles.json, example, or mono_, no_, main_ and a tower")
    parser.add_argument("--seeds", type=int, default=400, help="matches for each style (default 400)")
    parser.add_argument("--set", action="append", default=[], metavar="PATH=JSON", help="passed to play.gd, repeatable")
    parser.add_argument("--difficulty", choices=TARGETS, help="passed to play.gd")
    parser.add_argument("--level", help="passed to play.gd")
    parser.add_argument("--loadout", default="{}", help="nodes of Yggdrasil as JSON, see play.gd, \"all\" or \"arrival\"")
    parser.add_argument("--pairs", action="store_true")
    parser.add_argument("--search", type=int, default=0, metavar="STEPS")
    parser.add_argument("--search-seed", type=int, default=1)
    options = parser.parse_args()
    unknown = [name for name in options.styles if name not in STYLES]
    if unknown:
        parser.error(f"unknown styles: {', '.join(unknown)}")
    setup = [f"--set={change}" for change in options.set]
    setup += [f"--{name}={getattr(options, name)}" for name in ("level", "difficulty") if getattr(options, name)]
    loadout = {"all": WHOLE_TREE, "arrival": ARRIVAL[options.difficulty or "medium"]}.get(options.loadout)
    if loadout is None:
        loadout = json.loads(options.loadout)
    if loadout:
        setup.append(f"--loadout={json.dumps(loadout)}")
    if options.pairs:
        run_pairs(options.seeds, setup)
    elif options.search:
        run_search(options.search, setup, options.search_seed)
    else:
        names = options.styles or list(STYLES)
        run_styles(names, options.seeds, setup, options.difficulty or "medium", loadout)


if __name__ == "__main__":
    main()
