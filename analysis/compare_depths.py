#!/usr/bin/env python3
"""Compare matched benchmark trials from two search depths."""

import argparse
import csv
from collections import Counter
from pathlib import Path
from statistics import mean

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


def read_benchmark(path):
    with path.open(newline="", encoding="utf-8") as source:
        rows = list(csv.DictReader(source))
    seeds = {row["seed"] for row in rows}
    depths = {row["depth"] for row in rows}
    if len(seeds) != 1 or len(depths) != 1:
        raise ValueError(f"{path}: expected one seed and one depth")
    return rows, seeds.pop(), int(depths.pop())


def write_table(path, columns, rows):
    with path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=columns)
        writer.writeheader()
        writer.writerows(rows)


def plot_depth_comparison(output_dir, rows, depths, algorithms, field, scale,
                          ylabel, title, filename, label_format):
    fig, ax = plt.subplots(figsize=(8, 5), constrained_layout=True)
    positions = list(range(len(algorithms)))
    width = 0.35
    for offset, depth in enumerate(depths):
        matching = {row["algorithm"]: row for row in rows if row["depth"] == depth}
        values = [
            float(matching[algorithm][field]) * scale
            if matching[algorithm][field] != "" else float("nan")
            for algorithm in algorithms
        ]
        bars = ax.bar(
            [x + (offset - 0.5) * width for x in positions],
            values, width, label=f"Depth {depth}",
        )
        ax.bar_label(bars, fmt=label_format, padding=3)
    ax.set_xticks(positions, algorithms)
    ax.set_ylabel(ylabel)
    ax.set_title(title)
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.13), ncol=2)
    ax.margins(y=0.2)
    fig.savefig(output_dir / filename, dpi=160)
    plt.close(fig)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("first_csv", type=Path)
    parser.add_argument("second_csv", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()

    left, left_seed, left_depth = read_benchmark(args.first_csv)
    right, right_seed, right_depth = read_benchmark(args.second_csv)
    if left_seed != right_seed or left_depth == right_depth:
        raise ValueError("Inputs must share a seed and use different depths")
    trials = [
        {row["trial"] for row in rows if row["kind"] == "search"}
        for rows in (left, right)
    ]
    common = trials[0] & trials[1]
    if not common:
        raise ValueError("No matching trial IDs")
    algorithms = ("minimax", "alpha-beta", "iterative-deepening")
    search_summary = []
    game_summary = []

    for rows, depth in ((left, left_depth), (right, right_depth)):
        for algorithm in algorithms:
            searches = [
                row for row in rows
                if row["kind"] == "search"
                and row["trial"] in common
                and row["first_strategy"] == algorithm
            ]
            keys = {(r["trial"], r["player"]) for r in searches}
            expected = {(trial, player) for trial in common for player in ("us", "opp")}
            if len(searches) != len(expected) or keys != expected:
                raise ValueError(f"Missing or duplicated searches for {algorithm}, depth {depth}")
            search_summary.append(
                {
                    "depth": depth,
                    "algorithm": algorithm,
                    "boards": len(common),
                    "search_positions": len(searches),
                    "mean_nodes": f"{mean(int(r['nodes']) for r in searches):.3f}",
                    "total_nodes": sum(int(r["nodes"]) for r in searches),
                    "mean_cpu_seconds": f"{mean(float(r['cpu_seconds']) for r in searches):.6f}",
                }
            )
            strategy = f"{algorithm}-{depth}"
            greedy = "greedy-minimax-heuristic"
            games = [
                row for row in rows
                if row["kind"] == "game"
                and row["trial"] in common
                and {row["first_strategy"], row["second_strategy"]} == {strategy, greedy}
            ]
            keys = {(r["trial"], r["first_strategy"]) for r in games}
            expected = {(trial, first) for trial in common for first in (strategy, greedy)}
            if len(games) != len(expected) or keys != expected:
                raise ValueError(f"Missing or duplicated greedy games for {strategy}")
            outcomes = Counter()
            for game in games:
                winner = game["winner"]
                if winner == "first":
                    winner = game["first_strategy"]
                elif winner == "second":
                    winner = game["second_strategy"]
                if winner not in {strategy, greedy, "tie", "cycle", "incomplete"}:
                    raise ValueError(f"Unexpected game outcome: {winner}")
                outcomes[winner] += 1
            completed = outcomes[strategy] + outcomes[greedy] + outcomes["tie"]
            game_summary.append(
                {
                    "depth": depth,
                    "algorithm": algorithm,
                    "boards": len(common),
                    "games": len(games),
                    "wins": outcomes[strategy],
                    "losses": outcomes[greedy],
                    "ties": outcomes["tie"],
                    "cycles": outcomes["cycle"],
                    "incomplete": outcomes["incomplete"],
                    "win_rate_completed": (
                        f"{outcomes[strategy] / completed:.6f}" if completed else ""
                    ),
                }
            )

    args.output_dir.mkdir(parents=True, exist_ok=True)
    write_table(
        args.output_dir / "depth_search_comparison.csv",
        ["depth", "algorithm", "boards", "search_positions", "mean_nodes",
         "total_nodes", "mean_cpu_seconds"],
        search_summary,
    )
    write_table(
        args.output_dir / "depth_vs_greedy.csv",
        ["depth", "algorithm", "boards", "games", "wins", "losses", "ties",
         "cycles", "incomplete", "win_rate_completed"],
        game_summary,
    )
    depths = sorted((left_depth, right_depth))
    plot_depth_comparison(
        args.output_dir, game_summary, depths, algorithms,
        "win_rate_completed", 100, "Win rate (%)",
        f"Win rate vs greedy: {len(common)} shared boards, both player orders\n"
        "(completed games; ties included, unfinished games excluded)",
        "depth_vs_greedy.png", "%.1f%%",
    )
    plot_depth_comparison(
        args.output_dir, search_summary, depths, algorithms,
        "mean_cpu_seconds", 1_000_000, "Mean CPU time per search (microseconds)",
        f"Search CPU time: {len(common)} shared boards, both players\n"
        "(initial positions; short measurements)",
        "depth_search_cpu.png", "%.0f",
    )
    plot_depth_comparison(
        args.output_dir, search_summary, depths, algorithms,
        "mean_nodes", 1, "Mean positions visited per search",
        f"Search positions: {len(common)} shared boards, both players\n"
        "(initial positions; iterative totals include all iterations)",
        "depth_search_nodes.png", "%.1f",
    )
    print(f"Compared depths {left_depth} and {right_depth} on {len(common)} shared trial IDs.")
    print("Matching seed and trial IDs require identical board-generation options.")


if __name__ == "__main__":
    main()
