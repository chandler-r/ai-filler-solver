#!/usr/bin/env python3
"""Summarize a Filler benchmark CSV without treating incomplete games as ties."""

import argparse
import csv
from collections import defaultdict
from pathlib import Path
from statistics import mean

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


def write_csv(path, columns, rows):
    with path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=columns)
        writer.writeheader()
        writer.writerows(rows)


def summarize(input_path, output_dir):
    with input_path.open(newline="", encoding="utf-8") as source:
        rows = list(csv.DictReader(source))
    if not rows:
        raise ValueError("The benchmark CSV is empty")
    if {r["kind"] for r in rows} != {"game", "search"}:
        raise ValueError("Expected both game and search rows")
    if len({(r["seed"], r["depth"]) for r in rows}) != 1:
        raise ValueError("Expected results from one seed and one search depth")

    games = defaultdict(list)
    searches = defaultdict(list)
    pairs = defaultdict(dict)
    game_keys = set()
    for row in rows:
        if row["kind"] == "game":
            key = (row["trial"], row["first_strategy"], row["second_strategy"])
            if key in game_keys:
                raise ValueError(f"Duplicate game: {key}")
            game_keys.add(key)
            if row["winner"] not in {"first", "second", "tie", "incomplete", "cycle"}:
                raise ValueError(f"Invalid game outcome: {row['winner']}")
            games[key[1:]].append(row)
        else:
            name = row["first_strategy"]
            if name not in {"minimax", "alpha-beta", "iterative-deepening"}:
                raise ValueError(f"Unexpected search algorithm: {name}")
            key = (row["trial"], row["player"])
            if name in pairs[key]:
                raise ValueError(f"Duplicate search: {key}, {name}")
            pairs[key][name] = row
            searches[name].append(row)

    if not games or not pairs:
        raise ValueError("Expected game records and paired searches")
    algorithms = set(searches)
    if not {"minimax", "alpha-beta"}.issubset(algorithms) or any(
        set(pair) != algorithms for pair in pairs.values()
    ):
        raise ValueError("Each position must have all included search algorithms")

    output_dir.mkdir(parents=True, exist_ok=True)
    matchup_rows = []
    for (first, second), results in sorted(games.items()):
        finished = [r for r in results if r["winner"] in {"first", "second", "tie"}]
        counts = {
            outcome: sum(r["winner"] == outcome for r in results)
            for outcome in ("first", "second", "tie", "incomplete", "cycle")
        }
        matchup_rows.append(
            {
                "first_strategy": first,
                "second_strategy": second,
                "trials": len(results),
                "first_wins": counts["first"],
                "second_wins": counts["second"],
                "ties": counts["tie"],
                "incomplete": counts["incomplete"],
                "cycles": counts["cycle"],
                "completed": len(finished),
                "first_win_rate_completed": (
                    f"{counts['first'] / len(finished):.6f}" if finished else ""
                ),
                "mean_first_score_completed": (
                    f"{mean(int(r['us_score']) for r in finished):.2f}"
                    if finished else ""
                ),
                "mean_second_score_completed": (
                    f"{mean(int(r['opp_score']) for r in finished):.2f}"
                    if finished else ""
                ),
                "mean_plies_completed": (
                    f"{mean(int(r['plies']) for r in finished):.2f}"
                    if finished
                    else ""
                ),
                "mean_game_cpu_seconds_completed": (
                    f"{mean(float(r['cpu_seconds']) for r in finished):.6f}"
                    if finished
                    else ""
                ),
            }
        )

    write_csv(
        output_dir / "matchup_summary.csv",
        [
            "first_strategy",
            "second_strategy",
            "trials",
            "first_wins",
            "second_wins",
            "ties",
            "incomplete",
            "cycles",
            "completed",
            "first_win_rate_completed",
            "mean_first_score_completed",
            "mean_second_score_completed",
            "mean_plies_completed",
            "mean_game_cpu_seconds_completed",
        ],
        matchup_rows,
    )

    disagreements = {
        algorithm: sum(
            float(pair["minimax"]["score"]) != float(pair[algorithm]["score"])
            for pair in pairs.values()
        )
        for algorithm in algorithms
    }
    search_rows = [
        {
            "algorithm": algorithm,
            "positions": len(results),
            "mean_nodes": f"{mean(int(r['nodes']) for r in results):.3f}",
            "total_nodes": sum(int(r["nodes"]) for r in results),
            "mean_cpu_seconds": f"{mean(float(r['cpu_seconds']) for r in results):.6f}",
            "score_disagreements": disagreements[algorithm],
        }
        for algorithm, results in sorted(searches.items())
    ]
    write_csv(
        output_dir / "search_summary.csv",
        [
            "algorithm",
            "positions",
            "mean_nodes",
            "total_nodes",
            "mean_cpu_seconds",
            "score_disagreements",
        ],
        search_rows,
    )

    strategies = sorted({r["first_strategy"] for r in matchup_rows})
    if set(strategies) != {r["second_strategy"] for r in matchup_rows}:
        raise ValueError("Expected the same strategies in both player positions")
    matchups = {(r["first_strategy"], r["second_strategy"]): r for r in matchup_rows}
    if len(matchups) != len(strategies) ** 2:
        raise ValueError("Expected every ordered strategy matchup")
    matrix = [
        [
            float(matchups[(first, second)]["first_win_rate_completed"]) * 100
            if matchups[(first, second)]["completed"]
            else float("nan")
            for second in strategies
        ]
        for first in strategies
    ]

    fig, ax = plt.subplots(figsize=(9, 7), constrained_layout=True)
    image = ax.imshow(matrix, cmap="Blues", vmin=0, vmax=100)
    ax.set_xticks(range(len(strategies)), strategies, rotation=30, ha="right")
    ax.set_yticks(range(len(strategies)), strategies)
    ax.set_xlabel("Second player")
    ax.set_ylabel("First player")
    ax.set_title("First-player win rate (% of completed games)")
    for y, first in enumerate(strategies):
        for x, second in enumerate(strategies):
            entry = matchups[(first, second)]
            text = (
                f"{matrix[y][x]:.1f}%\n({entry['first_wins']}/{entry['completed']})"
                if entry["completed"]
                else "No completed games"
            )
            ax.text(x, y, text, ha="center", va="center",
                    color="white" if matrix[y][x] > 55 else "black")
    fig.colorbar(image, ax=ax, label="First-player win rate (%)")
    fig.savefig(output_dir / "matchup_win_rates.png", dpi=160)
    plt.close(fig)

    fig, ax = plt.subplots(figsize=(7, 5), constrained_layout=True)
    algorithms = [
        name for name in ("minimax", "alpha-beta", "iterative-deepening")
        if name in searches
    ]
    values = [mean(int(r["nodes"]) for r in searches[a]) for a in algorithms]
    bars = ax.bar(algorithms, values, color=["#4169a1", "#57a773", "#d18b35"])
    ax.bar_label(bars, fmt="%.1f", padding=3)
    ax.set_ylim(0, max(values) * 1.2)
    ax.set_ylabel("Mean positions visited")
    ax.set_title(f"Search cost on {len(pairs)} paired starting positions")
    fig.savefig(output_dir / "search_nodes.png", dpi=160)
    plt.close(fig)

    print(f"Summarized {len(game_keys)} games and {len(pairs)} paired searches.")
    print(f"Score disagreements versus minimax: {disagreements}")
    print(f"Output directory: {output_dir}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input_csv", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    summarize(args.input_csv, args.output_dir)


if __name__ == "__main__":
    main()
