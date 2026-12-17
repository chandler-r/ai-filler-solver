# Filler solver

Build and run the tests:

```sh
dune build
dune test
```

Run the benchmark with the number of boards, search depth, and random seed:

```sh
dune exec --profile release ./bin/benchmark.exe -- 20 3 4701 > results.csv
```

An optional fourth argument sets the maximum number of plies per game; it
defaults to 500. Games that reach this limit before ending are marked
`incomplete`, not counted as ties or wins.

To also benchmark iterative deepening, pass `--iterative` as the fifth argument:

```sh
dune exec --profile release ./bin/benchmark.exe -- 20 3 4701 500 --iterative > iterative-results.csv
```

Iterative deepening runs alpha-beta at each depth from 1 to the requested depth,
trying the preceding iteration's best root move first. Its node count and CPU
time include all iterations; it does not currently enforce a time limit.

Two additional optional flags can follow the four numeric arguments:

- `--uniform`: sample uniformly from complete valid boards using rejection
  sampling. This is slower than the default generator.
- `--detect-cycles`: stop when the same board and player-to-move recur **and**
  both strategies are deterministic and stateless. Such games are marked
  `cycle`, not wins or ties. Random-player games still use the ply limit.

For example:

```sh
dune exec --profile release ./bin/benchmark.exe -- 20 3 4701 500 --iterative --uniform --detect-cycles > results.csv
```

Different generator choices produce different boards for the same seed. To
reproduce a dataset, retain the seed and all options used.

The CSV contains `search` rows comparing minimax and alpha-beta on the same
starting boards for each player, and `game` rows for every ordered pairing of
random, greedy, minimax, and alpha-beta (plus iterative deepening when selected).
The trial number identifies the same
starting board across matchups. Search rows identify the algorithm in
`first_strategy`; game outcomes are `first`, `second`, `tie`, `cycle`, or
`incomplete`. `first` and `second` refer to the two strategy columns. CPU time
is measured in seconds, per search or per game, not per strategy for an entire
game.

The seed makes the boards and game outcomes repeatable for the same benchmark
configuration; timings will vary. Without `--uniform`, initial board colors
are chosen uniformly from locally valid options; this does **not** make
complete valid boards uniformly distributed. With `--uniform`, each valid
board is sampled with equal probability. Both generators enforce different
adjacent colors and distinct corner colors.

Generate matchup and search-summary CSVs and PNG charts (requires Python 3 and
Matplotlib):

```sh
python3 analysis/summarize_results.py results.csv analysis-results
```

The matchup chart reports the first player's win rate among completed games;
ties remain in the denominator, while cycles and incomplete games are listed
separately in the CSV. The matchup summary also reports the average score for
each player among completed games. Games stop once a winner is known, so final
scores do not necessarily sum to the full board. Search-node counts compare
algorithms on the same initial boards and player positions.

To compare two depths on matching boards, run both benchmarks with the same
seed, the same board-generation flags, and `--iterative`. Then run:

```sh
python3 analysis/compare_depths.py depth3.csv depth4.csv depth-comparison
```

The comparison uses shared trial IDs. `depth_vs_greedy.csv` combines both
player orders and reports wins among completed games; cycles and other
incomplete games are separate. It also creates charts for win rate against
greedy, search CPU time, and positions visited by depth. Search timings use
short measurements and should be interpreted cautiously. The script verifies
matching seeds, but cannot verify that the two runs used the same
board-generation flags or code version.

## Current evaluation

The current raw data and CPU sample are in `results/raw/`, with generated
tables and figures in `results/depth3/`, `results/depth4/`, and
`results/depth-comparison/`. Each depth used the same 1,000 boards, seed 4702,
500-ply cap, release profile, and the `--iterative --uniform --detect-cycles`
flags. The CPU sample was captured over five seconds during the depth-3
workload on macOS 15.2, with x86-64 code running under Rosetta. It does not
provide a comparative per-strategy memory measurement.

For example, reproduce the depth-3 run with:

```sh
dune exec --profile release ./bin/benchmark.exe -- 1000 3 4702 500 --iterative --uniform --detect-cycles > depth3.csv
```

Use depth `4` in place of `3` for the other run. Timing measurements will
vary. The shared boards mean the games across matchups and depths are not
independent board samples.
