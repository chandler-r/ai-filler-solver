# Final Reduced-Scope Task Plan

## Scope decision

The final project will focus on:

- Random
- Greedy
- Core minimax
- Alpha-beta pruning as the targeted optimization of minimax
- Iterative deepening with previous-best root-move ordering
- Different minimax search depths, if practical
- Win-rate comparison
- Runtime/resource comparison
- Search-performance comparison between minimax and alpha-beta pruning
- Profiling or flamegraph analysis where useful
- Randomly generated game boards

The project will **not** implement:

- Reinforcement learning
- Neural networks

The random, greedy, minimax, alpha-beta, and iterative-deepening strategies are implemented. The simulator supports seeded uniform valid-board generation and detects cycles when both strategies are deterministic. Games involving a random strategy retain a 500-ply safety limit. Cycles and games reaching the limit are recorded separately from wins, losses, and ties.

The original one-board benchmark has been replaced by evaluations at depths 3 and 4, using the same 1,000 seeded boards. Each depth has 25 ordered matchups with 1,000 games each. The 25,000 games per depth include 161 cycles at depth 3 and 324 cycles at depth 4; all other games reached a win or tie. Search values matched across the three search methods on 2,000 starting board/player combinations per depth.

## Progress snapshot

The original Dev 1 / Dev 2 labels below preserve the planned work split; one developer is currently carrying out both tracks. **Complete** means the stated evidence exists, **Partial** means some work remains, and **Not started** means completion has not been verified.

| Task | Status | Evidence or remaining work |
|---|---|---|
| 1.1 Random and greedy | Partial | Strategies ran in the experiments; focused independent verification of every decision is not complete. |
| 1.2 Minimax and alpha-beta | Complete for tested positions | Both depths are implemented; score and selected-move optimality checks pass on tested boards. Different equally scored moves and game outcomes are possible. |
| 2.1 Result format | Complete | CSV records strategies, board trial ID, outcome, scores, plies, and CPU time. |
| 2.2 Matchup process | Complete | Seeded runner supports both depths, uniform boards, iterative deepening, and cycle detection. |
| 2.3 Pilot | Complete | Pilot and regression checks were run before the larger evaluations. |
| 3.1–3.2 Experiments | Complete | All 25 ordered matchups ran for 1,000 boards at each depth; cycles are classified separately. |
| 3.3 Dataset verification | Partial | Counts, final-score averages, search values, and cross-depth metrics were checked; final selection for submission remains. |
| 4.1 Runtime and game length | Partial | Per-game CPU time, per-search CPU time, and game length were measured. Per-strategy game time, per-move time, and comparative memory use were not measured. Record the machine and measurement settings. |
| 4.2 Profiling | Partial | A CPU sample was captured on the current depth-3 workload, but translated-runtime frames limit attribution; no comparative per-strategy memory profile exists. |
| 5.1 Playing strength | Partial | Matchup wins, losses, ties, cycles, game length, and completed-game average final scores are tabulated. The team's interpretation remains. |
| 5.2 Efficiency | Partial | Search-node and CPU-time comparisons exist; interpret the results and their timing limitations. |
| 5.3 Tables and graphs | Complete for current data | Matchup tables and graphs, search-node charts, cross-depth tables, runtime and depth-versus-greedy charts are generated and their values checked against raw data. |
| 6.1–6.3 Written materials and presentation | Partial / unverified | A draft report exists, but final methods, results, conclusions, references, individual report, and recorded presentation have not been verified complete. |

Evidence: the raw depth-3 and depth-4 CSVs, matchup summaries, charts, cross-depth tables, and CPU sample are preserved in [results/](./results/). Commands and run settings are in [README.md](./README.md).

**Important limitations:** Search comparisons are on initial boards for each player, not every in-game position. The same 1,000 boards are reused across matchups and depths, so games are not independent board samples. CPU timings are short and depend on the machine and workload; game CPU times combine both players. Cycles are excluded from completed-game win-rate denominators, not called ties. Iterative deepening currently has no time limit.

**Status-report source:** This plan follows the corrected status-report text supplied in the conversation, which makes alpha-beta the targeted optimization and excludes reinforcement learning and neural networks. The repository's [Status Report.md](./Status%20Report.md) contains an older conflicting alpha-beta statement and has not been overwritten.

**Original-proposal items not fully carried through:** A deliberately worst-move
baseline and additional hand-crafted evaluation heuristics were proposed but
are not implemented. Previous-best move ordering is implemented at the root of
iterative deepening, not as a general move-ordering system throughout the tree.
The evaluation uses 1,000 trials per ordered matchup: two distinct strategies
play 2,000 games across both orders at each depth, while a self-match has 1,000.
These are limitations or optional follow-up work, not claims of completion.

## Priority and deferred work

The following are required to support the project's current claims: implement and validate alpha-beta pruning; evaluate the existing and optimized strategies on randomly generated boards; report win rate, game length, runtime, and search performance; and run a profiler or flamegraph on at least one representative workload.

The following are deferred, not removed from consideration. Attempt them only after the required work and submission materials are complete:

- Additional minimax and alpha-beta search depths beyond the matched comparison needed for evaluation
- A larger matchup matrix or more trials than can be completed and analyzed in time
- Memory-use measurements beyond what the selected profiling tools make straightforward
- More extensive profiling and optimization
- A user-facing GUI

Reinforcement learning and neural networks are explicitly out of the reduced project scope. Do not spend deadline-critical time implementing them.

---

# Workstream 1: Prepare the selected models

## Task 1.1 — Finalize random and greedy configurations

**Owner: Dev 1**

**Status: Partial** — exercised in the experiments; focused independent verification of all decisions is still outstanding.

### What to do

1. Confirm that the random player chooses only legal moves.
2. Confirm that the greedy player chooses the best immediate move according to the existing evaluation logic.
3. Decide how these models will be named in the results.
4. Run a few example games using:
   - random versus random
   - greedy versus random
   - greedy versus greedy
5. Record whether the games complete successfully.
6. Write down any problems found while running the models.
7. Fix only issues needed for the selected models to run reliably.

### Complete when

The random and greedy models can complete games and have final names/configurations for the experiments.

---

## Task 1.2 — Implement and finalize alpha-beta configurations

**Owner: Dev 2**

**Status: Complete for tested positions** — minimax, alpha-beta, and iterative deepening are implemented at depths 3 and 4 and tested for matching values and legal optimal moves.

### What to do

1. Confirm that the existing core minimax player can complete games.
2. Select the minimax depths to compare.
3. Use clear names such as:
   - `minimax-depth-1`
   - `minimax-depth-3`
   - `minimax-depth-5`
4. Implement alpha-beta pruning using the same game tree and evaluation behavior as minimax.
5. Create alpha-beta configurations using the same selected depths.
6. Run minimax and alpha-beta on the same boards and with the same depths.
7. Verify matching scores and that each selected move is optimal; different tied moves can produce different game outcomes.
8. Record how long each version takes.
9. Write down any depth that is too slow to use for the full experiment.
10. Fix only issues needed for the selected minimax and alpha-beta configurations to run reliably.

### What minimax depth means

Minimax looks ahead at possible future moves. Alpha-beta pruning searches the same possible moves but skips branches that cannot change the final decision.

- A smaller depth is faster but sees fewer future turns.
- A larger depth may make better decisions but takes longer.
- Alpha-beta should produce equivalent results while potentially exploring fewer positions or taking less time.

### Complete when

The selected minimax and alpha-beta depths can complete games, have final names/configurations, and have been compared on identical boards.

---

# Workstream 2: Prepare the experiment process

## Task 2.1 — Define the result format

**Owner: Dev 1**

**Status: Complete** — structured CSV output is available.

### What to do

Create a consistent format for recording every game. Each result should include:

- First model used
- Second model used
- Trial number
- Starting board or board identifier
- Winner
- Final score for each player
- Number of turns or plies
- Runtime, if available

### What these terms mean

- A **matchup** is one model playing against another.
- A **trial** is one individual game.
- A **ply** is one move by one player.
- A **tie** must be recorded separately from wins and losses.

### Complete when

Both developers agree on the exact information that every experiment must record.

---

## Task 2.2 — Prepare the matchup process

**Owner: Dev 2**

**Status: Complete** — the benchmark runner and instructions are available.

### What to do

1. List every matchup involving the finalized models.
2. Include both directions when player order may matter.
3. Decide how many trials each matchup receives.
4. Use many uniformly randomly generated boards for the revised evaluation.
5. Include minimax-versus-alpha-beta comparisons at matching depths.
6. Include the search-performance information needed to compare explored positions, if available.
7. Make sure the experiment process can run multiple games without manually starting each game.
8. Make sure its output follows the format from Task 2.1.
9. Document how another person can start the experiment.

### Complete when

The full experiment can be started using one documented process.

---

## Task 2.3 — Run a small pilot experiment

**Owner: Shared**

**Status: Complete** — pilots and targeted checks were performed.

### What to do

1. Run a small number of games for every matchup.
2. Check that every model appears in the results.
3. Check that winners and scores are recorded correctly.
4. Check that ties are recorded correctly.
5. Check that the generated boards are valid.
6. Check that minimax and alpha-beta produce matching search scores on the same pilot boards; different tied moves can lead to different outcomes.
7. Fix any issues before running the final experiment.

### Complete when

Both developers agree that the experiment process produces usable results.

---

# Workstream 3: Run the final experiments

## Task 3.1 — Run the first half of the matchups

**Owner: Dev 1**

**Status: Complete** — included in the 1,000-board run at each depth.

### What to do

1. Take half of the finalized matchup list.
2. Run the required number of trials for each assigned matchup.
3. Save the raw results without manually changing them.
4. Track which matchup/trial combinations are complete.
5. Rerun only failed or incomplete games.
6. Give the completed data to Dev 2.

### Complete when

Dev 1’s assigned matchups have the required number of usable trials.

---

## Task 3.2 — Run the second half of the matchups

**Owner: Dev 2**

**Status: Complete** — included in the 1,000-board run at each depth.

### What to do

1. Take the other half of the finalized matchup list.
2. Run the required number of trials for each assigned matchup.
3. Save the raw results using the same format as Dev 1.
4. Track which matchup/trial combinations are complete.
5. Rerun only failed or incomplete games.
6. Combine the results with Dev 1’s data.

### Complete when

All selected matchups have the required number of usable trials.

---

## Task 3.3 — Verify the final dataset

**Owner: Shared**

**Status: Partial** — raw results were checked; preserve the chosen data and figures for submission.

### What to do

1. Confirm that every selected matchup is included.
2. Confirm that every matchup has the same number of trials.
3. Check for missing winners, scores, or runtimes.
4. Check for duplicated results.
5. Confirm that the model names are consistent.
6. Save one final version of the dataset.

### Complete when

The dataset is complete and no more games need to be collected.

---

# Workstream 4: Measure resource use

## Task 4.1 — Measure runtime and game length

**Owner: Dev 1**

**Status: Partial** — per-search and per-game CPU times and plies are recorded; per-strategy game time and comparative memory use are not.

### What to do

1. Calculate the average runtime for each model.
2. Calculate the average number of turns per game.
3. Compare runtime between minimax and alpha-beta at matching depths.
4. Identify whether alpha-beta explores fewer positions, if position counts are available.
5. Identify models that are much slower than the others.
6. Record the machine and settings used for measurements.
7. Organize the measurements next to the win-rate data.

### Complete when

The project has a clear summary of runtime and game-length results.

---

## Task 4.2 — Profile important performance differences

**Owner: Dev 2**

**Status: Partial** — a current CPU sample exists, but unresolved translated-runtime frames prevent a reliable single-bottleneck conclusion.

### What to do

1. Identify the slowest model, minimax depth, or alpha-beta depth.
2. Run the profiler or flamegraph tool on the relevant experiment.
3. Look for the functions that use the most runtime.
4. Compare the search behavior of minimax and alpha-beta.
5. Record the main bottlenecks.
6. Decide whether the bottleneck affects the project’s conclusions.
7. Include the profiling result only if it provides useful evidence.

### Complete when

At least one workload has been profiled and the observations and attribution limits are recorded. The current sample is not a comparative per-strategy profile. More extensive profiling is deferred if time is limited.

---

# Workstream 5: Analyze the results

## Task 5.1 — Analyze playing strength

**Owner: Dev 1**

**Status: Partial** — matchup data and completed-game average final scores are available; interpretation remains.

### What to do

For each model, calculate:

- Number of wins
- Number of losses
- Number of ties
- Win rate
- Average final score
- Average game length

Then answer:

- Which model won most often?
- Did deeper minimax searches perform better?
- Did alpha-beta produce equivalent scores to minimax, and how did tied move choices affect game outcomes?
- Did random or greedy play perform as expected?
- Were any matchups especially close?

### Complete when

There is a clear written summary of the win-rate and game-result data.

---

## Task 5.2 — Analyze efficiency

**Owner: Dev 2**

**Status: Partial** — search-node and CPU-time tables exist; interpreting them and their limitations remains.

### What to do

Compare:

- Win rate versus runtime
- Minimax depth versus runtime
- Minimax versus alpha-beta at the same depth
- Average runtime per game
- Average runtime per move, if available
- Number of positions explored, if available
- Game length versus resource use
- Profiling results, if available

Then answer:

- Was the strongest model also the slowest?
- Was a deeper minimax search worth the extra runtime?
- Did alpha-beta run faster or explore fewer positions than minimax?
- Did alpha-beta preserve the same scores as minimax, despite potentially different tied moves and outcomes?
- Did any model have a good balance between strength and efficiency?

### Complete when

There is a clear written summary of the resource-use data.

---

## Task 5.3 — Create final tables and graphs

**Owner: Shared**

**Status: Complete for current data** — matchup, node-count, runtime, and depth-versus-greedy figures and tables are available and checked against the raw data.

### What to do

Create:

- A win-rate table
- A matchup-results table
- A graph comparing model win rates
- A graph comparing runtime
- A graph comparing minimax depth with performance
- A comparison of minimax and alpha-beta at matching depths
- A summary of profiling results, if useful

Both developers should verify that every table and graph matches the final dataset.

### Complete when

The tables and graphs are ready to use in the report and presentation.

---

# Workstream 6: Complete the written deliverables

## Task 6.1 — Prepare the methods material

**Owner: Dev 1**

**Status: Partial / unverified** — draft exists; final student-written material remains.

### What to include

- Description of the Filler game.
- Description of the random player.
- Description of the greedy player.
- Description of the minimax player.
- Explanation of minimax depth.
- Description of random board generation.
- Number of games and matchups.
- Explanation that alpha-beta pruning is the targeted optimization after the project scope was reduced.
- Explanation that minimax and alpha-beta operate on the same game tree.
- Explanation that alpha-beta preserves the search score while potentially reducing search effort; different tied moves can lead to different outcomes.
- Statement that reinforcement learning and neural networks were not pursued.

### Complete when

The methods material describes only the approaches actually used.

---

## Task 6.2 — Prepare the results material

**Owner: Dev 2**

**Status: Partial / unverified** — measurements and figures exist; final student-written interpretation remains.

### What to include

- Win-rate tables.
- Final-score results.
- Runtime results.
- Game-length results.
- Profiling results, if useful.
- Graphs.
- Number of trials.
- Main performance comparisons.

### Complete when

The results material is supported by the final dataset and figures.

---

## Task 6.3 — Finish conclusions and presentation

**Owner: Shared**

**Status: Partial / unverified** — final report, individual report, recorded presentation, and submission have not been verified complete.

### What to do

1. Combine the methods and results material.
2. Agree on the main conclusions.
3. Explain the reduced scope honestly.
4. Discuss limitations.
5. Describe reinforcement learning and neural networks as out-of-scope work that was not pursued.
6. Finish the group report.
7. Finish the individual reports.
8. Prepare the final presentation.
9. Practice explaining the models and results clearly.

### Complete when

The report and presentation accurately describe the completed project and reduced scope.

---

# Balanced responsibility summary

| Area | Dev 1 | Dev 2 |
|---|---|---|
| Model preparation | Random and greedy | Minimax configurations |
| Experiment planning | Result format | Matchup process |
| Data collection | Half of matchups | Half of matchups |
| Resource evaluation | Runtime and game length | Profiling and bottlenecks |
| Analysis | Win rate and playing strength | Runtime and efficiency |
| Writing | Methods | Results |
| Shared work | Scope, pilot, dataset review, graphs, conclusions, report, presentation | Scope, pilot, dataset review, graphs, conclusions, report, presentation |

This keeps the workload balanced: both developers prepare part of the project, run experiments, analyze results, and write part of the final materials.

The labels are retained as a historical task split. One developer is currently doing both tracks.

## Remaining submission checklist

- [x] Preserve the current raw data, tables, figures, and CPU sample outside the session.
- [x] Calculate average final scores and create runtime and depth-versus-performance graphs.
- [ ] Record the machine and run settings; interpret CPU timings and the limited profile without claiming unmeasured memory results.
- [ ] Review the final results and limitations, including cycles, board reuse, and tied-move differences.
- [ ] Reconcile the report's game-ending wording with the simulator, which stops on more than half the squares or a fully captured tie.
- [ ] Acknowledge the proposed worst-move baseline and additional heuristics were not implemented.
- [ ] Finish the group report and references in the team's own words. The course permits AI for programming and spelling/grammar, not for writing the report.
- [ ] Confirm title-page information, including the application setting, contributors, NetIDs, and contributor roles as applicable.
- [ ] Record and review the 15-minute oral presentation.
- [ ] Complete and submit the separate individual report.
- [ ] When ready, create and verify the code ZIP, then submit it with the report and presentation according to the assignment instructions.
