#!/usr/bin/env python3
"""Compares changes to the game data without writing them.

  qa/variants.py VARIANTS.json --seeds 40 mixed main_lookout mono_lookout
  qa/variants.py VARIANTS.json --seeds 60 --rafts

VARIANTS.json: {"ravens 14": {"enemies.hel_raven.hp": 14}, ...}. The data as they are come first.

--rafts measures what rafts are worth (D-022, G-29): the same builds never buy them ("none"), pay
the price ("paid") or get them for nothing ("free")."""
import argparse
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import balance

FIRST_SEED = 20001  # not the seeds of balance.py, so values are not fitted to the matches that check them
FREE = ["rules.raft_cell_cost=0"]
RAFT_CASES = {"none": ("none", []), "paid": ("best", []), "free": ("best", FREE)}


def play_jobs(jobs, seeds):
    """jobs: {key: (styles, settings)}. The seeds are shared between the styles of a job."""
    def run(job):
        styles, settings = job
        setup = [f"--set={setting}" for setting in settings]
        return [match for style in styles for match in balance.play(style, max(1, seeds // len(styles)), setup, FIRST_SEED)]
    with ThreadPoolExecutor(balance.PROCESSES) as pool:
        return dict(zip(jobs, pool.map(run, jobs.values())))


def outcome(matches):
    return f"{balance.percent(balance.win_rate(matches))} {balance.mean(match['vikings_left'] for match in matches):.1f}"


def compare_styles(variants, names, seeds):
    results = play_jobs({(variant, name): (balance.with_mains(balance.STYLES[name]), settings)
                         for variant, settings in variants.items() for name in names}, seeds)
    rows = [[variant] + [outcome(results[variant, name]) for name in names] for variant in variants]
    print("Wins and mean vikings left, defeats included")
    balance.table(["Variant"] + names, rows)


def compare_rafts(variants, seeds):
    towers = balance.ATTACKERS
    builds = {"all towers": towers}
    builds.update({f"without {out}": [t for t in towers if t != out] for out in towers})
    jobs = {}
    for variant, settings in variants.items():
        for build, used in builds.items():
            for case, (rafts, extra) in RAFT_CASES.items():
                styles = [{"weights": {t: 1 for t in used}, "main": main, "rafts": rafts} for main in used]
                jobs[variant, build, case] = (styles, settings + extra)
    results = play_jobs(jobs, seeds)
    rows = []
    for variant in variants:
        for build in builds:
            cells = [results[variant, build, case] for case in RAFT_CASES]
            rows.append([variant, build] + [balance.percent(balance.win_rate(matches)) for matches in cells]
                        + ["%.1f" % balance.mean(match["rafts_bought"] for match in cells[1]),
                           balance.percent(balance.mean(balance.raft_share(match) for match in cells[1] if match["won"]))])
    balance.table(["Variant", "Build"] + list(RAFT_CASES) + ["Rafts paid per match", "Towers on rafts, won"], rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("variants", type=Path)
    parser.add_argument("styles", nargs="*", default=["mixed"])
    parser.add_argument("--seeds", type=int, default=40, help="matches for each cell of the table (default 40)")
    parser.add_argument("--rafts", action="store_true")
    options = parser.parse_intermixed_args()
    variants = {"now": []}
    for name, changes in json.loads(options.variants.read_text()).items():
        variants[name] = [f"{path}={json.dumps(value)}" for path, value in changes.items()]
    if options.rafts:
        compare_rafts(variants, options.seeds)
    else:
        compare_styles(variants, options.styles, options.seeds)


if __name__ == "__main__":
    main()
