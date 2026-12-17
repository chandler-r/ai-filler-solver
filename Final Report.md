# You Always Getting Full: An AI Approach to Filler

Chandler Reyes (cr595), Rithya Sriram (ra596)

**Keywords:** game playing, <mark>adversarial search</mark>, minimax, <mark>alpha-beta pruning, iterative deepening</mark>

**Application setting:** <mark>AI game playing in the two-player strategy game Filler</mark>

**Other contributors:** William Bradley

## Project Description

For our project, we initially planned to focus on some form of game optimization. We started by evaluating various games, including a card game and the game Filler (originally through game pigeon). Ultimately, we selected Filler because the randomization aspect of a card game—such as shuffling and dealing the cards—would have been difficult to model and evaluate effectively. A quick overview of the game: it is a turn-based game played on a board of squares with a fixed set of colors. During board creation, the rule is that two matching colors cannot touch each other. When a player selects a color, the game checks the squares surrounding the territory that player owns to see if it touches any other squares of that color, and then applies that new color to all reachable squares from the player's corner, turning the entire connected region a different color. <mark>The game ends when one player controls more than half of the squares or the board is fully captured in a tie.</mark>

The objective of our project was to have different algorithms compete against each other to see how various decision-making approaches affect game performance and efficiency among AI players. Originally, part of this plan included creating a visual GUI interface so a user could step in, select an AI opponent, and play against it, though this user component was eventually scrapped due to time constraints and a reduction in team members able to work on the project. At the core of our AI approach was the minimax algorithm and its optimized variants. Traditionally, minimax builds a decision tree of all possible options and attempts to maximize your own score while simultaneously minimizing the opponent's score—meaning it considers not just how many squares you can capture, but also how to block your opponent from scoring.

The background for our project also came from looking at other similar projects and games that had been done before. While it was a unique concept, we noticed a gap where everything seemed to be built using JavaScript. Because of its strong support for recursion and our team members' skill sets, we wanted to try utilizing OCaml for the coding aspects of this project. We were very intentional not to look at anyone else's actual code implementations, instead focusing on making sure we had an overall understanding of the project. Additionally, one of the core aspects of AI that we tackled was iterative deepening. <mark>Our implementation runs alpha-beta searches at increasing depths from 1 to the chosen limit, trying the previous search's best root move first. Alpha-beta pruning can skip branches, so not every node at each depth is necessarily visited.</mark> We looked at various pseudocodes to implement this algorithm (GeeksforGeeks). Building on that, minimax is <mark>an adversarial search</mark> technique where a utility function evaluates the game state—in this case, based on the size or number of squares each player has under their control—<mark>at the depth limit or a terminal state. A terminal state is reached when one player controls more than half the board or the fully captured board is tied.</mark> You look at your state and the other player's state and try to maximize your own outcome. Because there are so many possible solutions, the decision tree becomes very complex, which leads us to alpha-beta pruning. Essentially, it is a way to stop searching early: when trying to determine the value of a node n by looking at its successors, you stop as soon as you know that n's value can at best equal the optimal value of n's parent. This saves significant computation and improves efficiency (UC Berkeley CS 188).

Our evaluation is centered around simulating thousands of games where one player uses one algorithm and the other uses another, compiling the results into a head-to-head win table. Overall, this covers the AI side of our project, including both the algorithms we use and our evaluation methodology. As for scope changes, we decided to scrap the neural network training approach (similar to what Stockfish uses for chess), as well as reinforcement learning, so we could keep the project focused on targeted optimizations.

Taking a step back, there were a few key aspects of the project that we wanted to test ourselves on. The first was our ability to construct and create the algorithms themselves—focusing on the algorithmic perspective, including the models and search logic. The second was learning how to build out the underlying structure and logic behind the board, the game rules, and the players, and getting all of that properly set up. The third was setting up simulations where multiple AI agents could play against each other. Finally, we wanted to use an external system to analyze computational changes and performance metrics. Together, those were our core learning objectives and what the project ultimately became.

## <mark>Evaluation</mark>

### <mark>Questions and Method</mark>

Moving into the assessment portion of the report, our focus is on answering the key question: how effective are min-max algorithms in the game of filler? To evaluate this, we look at two primary factors: their <mark>playing strength (win rate) against other algorithms, and their search effort and CPU time.</mark>

<mark>We compared five strategies: random, greedy, minimax, alpha-beta pruning, and iterative deepening. For minimax and its variants, we tested search depths of 3 and 4. At each depth, we generated 1,000 uniformly sampled valid starting boards and ran all 25 ordered strategy matchups on each board. Different strategies played in both player orders. We used the same starting boards at both depths, resulting in 25,000 games per depth, and recorded game outcomes, final scores, game lengths, and CPU time.</mark>

<mark>To compare search efficiency, we also ran minimax, alpha-beta, and iterative deepening on each starting board for both players. This produced 2,000 starting board and player combinations per depth. For each search, we recorded the returned score, positions visited, and CPU time. Iterative deepening's measurements include all searches from depth 1 through the selected limit.</mark>

### <mark>Playing Strength</mark>

<mark>Against the greedy strategy across both player orders, depth-3 minimax won 1,285 of 1,991 completed games, or 64.5%. At depth 4, it won 1,341 of 1,990 completed games, or 67.4%. These percentages include ties in the denominator but exclude games stopped because of cycles. In this experiment, depth-4 minimax therefore won a larger share of completed games against greedy than depth-3 minimax.</mark>

<mark>The results also depended on player order. At depth 4, minimax won 824 of 998 completed games when playing first against greedy, compared with 517 of 992 when playing second. This difference makes it important to consider both orders rather than drawing conclusions from a single matchup direction.</mark>

<mark>The other search methods also won a larger share of completed games against greedy at depth 4. Alpha-beta increased from 64.05% at depth 3 to 67.55% at depth 4, while iterative deepening increased from 64.85% to 70.40%. At depth 4, alpha-beta and minimax had similar win rates against greedy, even though their game outcomes could differ. One possible reason is that search methods can choose different moves when multiple moves have the same score. These observations describe performance against greedy on the sampled boards; they do not establish that the same differences will occur against every opponent or on every board.</mark>

<mark>Added figure</mark>

![Win rates against greedy at depths 3 and 4](results/depth-comparison/depth_vs_greedy.png)

<mark>Against the random strategy, all three search methods won nearly every game across both player orders. At depth 3, minimax and alpha-beta each won 1,999 of 2,000 games, while iterative deepening won 1,998. At depth 4, they won 1,996, 1,998, and 2,000 games, respectively. These results show a large advantage over this baseline, but the near-perfect win rates provide less separation between the search methods than the comparison against greedy.</mark>

<mark>We also compared minimax directly with alpha-beta. Across both player orders at depth 3, minimax won 899 games, alpha-beta won 863, and 177 ended in ties; another 61 cycled. At depth 4, the corresponding counts were 869 minimax wins, 797 alpha-beta wins, 215 ties, and 119 cycles. These matchups illustrate why preserving a search evaluation is different from producing the same game result: different move choices and player order can affect how a game proceeds. The cycles also mean that completed games do not represent every matchup played.</mark>

### <mark>Search Efficiency</mark>

<mark>For each tested starting board and player, all three search methods returned the same evaluation score at the same depth. This score is the search's assessment of a position, not the final score of a game. At depth 3, minimax visited an average of 85.0 positions per search, compared with 53.8 for alpha-beta, a reduction of approximately 36.7%. At depth 4, the averages were 341.0 and 159.8 positions, respectively, a reduction of approximately 53.2%. These results show that alpha-beta reduced the search effort on these positions while preserving the returned score. Iterative deepening visited an average of 67.9 positions at depth 3 and 205.3 at depth 4: fewer than minimax but more than alpha-beta. These totals include searches at depths 1 through 3 and 1 through 4, respectively.</mark>

<mark>The measured mean CPU time per starting-position search was approximately 85 microseconds for depth-3 minimax and 55 microseconds for depth-3 alpha-beta. At depth 4, the corresponding averages were 347 and 168 microseconds. Iterative deepening averaged 68 microseconds at depth 3 and 212 microseconds at depth 4, including every iteration. These are short measurements from a particular machine, so they should be treated as an indication of performance in this experiment rather than a universal timing guarantee.</mark>

<mark>These comparisons address our goal of improving minimax without changing its search evaluation. On the tested starting positions, alpha-beta achieved that goal: it returned the same scores while examining fewer positions. This matters because searching one move deeper increased the work substantially, making search cost a practical constraint on how far an AI player can look ahead. The playing-strength results showed higher win rates against greedy at depth 4, but the added search cost means that improvement must be weighed against the resources available. Iterative deepening fell between minimax and alpha-beta in both measured search cost and CPU time; its repeated searches add work, even though the previous best move can help order the next search.</mark>

<mark>Added figure</mark>

![Positions visited at depths 3 and 4](results/depth-comparison/depth_search_nodes.png)

<mark>Added figure</mark>

![CPU time per starting-position search at depths 3 and 4](results/depth-comparison/depth_search_cpu.png)

### <mark>Limitations</mark>

<mark>The same 1,000 boards were reused across matchups and depths, so the 50,000 games are not 50,000 independent board samples. Some deterministic games repeated a position and were recorded as cycles: 161 at depth 3 and 324 at depth 4. They were excluded from completed-game win rates rather than counted as ties. The searches compared above were performed on starting positions, not every position encountered during play.</mark>

<mark>Matching search scores do not guarantee identical game outcomes: equally scored moves can be chosen differently. CPU times also depend on the machine and measurement conditions; the runs used macOS 15.2 with x86-64 code translated under Rosetta. We captured a CPU sample, but unresolved runtime frames limit what it can establish about individual bottlenecks. We did not measure comparative memory use.</mark>

<mark>The evaluation used one seed, one board size, and search depths 3 and 4. Uniform sampling covers the valid-board distribution used by the benchmark, but that distribution may not reflect every setting in which Filler is played. We also tested only the selected automated strategies, not human opponents or every possible heuristic. Consequently, the results do not establish how the methods would perform at other depths or against a broader range of opponents.</mark>

<mark>Excluding cycles allows win rates to describe completed games, but it can also leave out difficult matchups and affect comparisons between strategies with different numbers of cycles. Games were stopped once a player controlled more than half the board or a full-board tie was reached, so recorded final scores need not represent a completely captured board. Finally, the score-agreement checks cover the sampled starting positions; they do not independently verify every position reached during play.</mark>

## <mark>References</mark>

## <mark>Relationship to Other Work</mark>
