open Constants

let win_score = 10000.0

(** [heuristic us_score opp_score fuel] evaluates how good/bad a game state with
    [us_score] many tiles controlled by [Us] and [opp_score] many controlled by
    [Opp] is. Additionally, for states where one player has already won, we use
    [fuel] (1 + plies remaining) as a bonus, to incentivize winning early. +
    means good for [Us], - means good for [Opp]. This function is used when we
    don't want to go deeper into the search tree, either because we're out of
    [fuel] or because we're in a terminal state (see [Board.is_done]). *)
let heuristic us opp fuel =
  assert (us > 0);
  assert (opp > 0);
  assert (us + opp <= total_squares);

  match Board.end_state us opp with
  | Win -> win_score +. float_of_int fuel
  | Loss -> -.win_score -. float_of_int fuel
  | Tie -> 0.0
  | Not_done -> (* this is biased by whose turn it is *) float_of_int (us - opp)

(** [max_of_list ~le lst] computes the maximum element of [lst], where
    comparison [<=] is done by the [le] function ([le x y] returns [true] iff
    [x <= y]). Tiebreaking order is unspecified. Raises for an empty list. *)
let max_of_list ~le = function
  | [] -> raise (Invalid_argument "max_of_list got passed an empty list")
  | h :: t -> List.fold_left (fun acc x -> if le acc x then x else acc) h t

(** [min_of_list ~le lst] is like [max_of_list] but returns the minimum element
    according to [le]. *)
let min_of_list ~le = max_of_list ~le:(Fun.flip le)

module Make (M : Board.S) = struct
  open Board.Make (M)

  let check_depth max_depth =
    if max_depth <= 0 then
      raise
        (Invalid_argument
           (Printf.sprintf "Expected max_depth > 0, got %d instead" max_depth))

  (** Returns the minimax move, score, and number of evaluated positions. *)
  let minimax_with_stats ?(max_depth = 10) ?(player = Board.Us) board =
    check_depth max_depth;
    let nodes = ref 0 in
    (* Returns the best [(color, score)] for player [p] to make, with [fuel] search depth remaining *)
    let rec go fuel b p : Color.t * float =
      incr nodes;
      assert (fuel >= 1);
      (* 4 available moves *)
      let moves = valid_moves b in

      (* what we use to evaluate moves *)
      let score_fn b =
        let us_size = region_size b Us in
        let opp_size = region_size b Opp in

        if fuel = 1 || Board.is_done us_size opp_size then
          (* we're at a leaf node or the game is done, so use the heuristic *)
          (incr nodes; heuristic us_size opp_size fuel)
        else
          let _, us_score = go (fuel - 1) b (Board.other_player p) in
          us_score
      in

      (* Below, we get the move that scores the highest (helps [Us]) if it's our turn, 
      otherwise the move that scores the lowest (helps [Opp])  *)
      let moves_and_scores =
        List.map (fun c -> (c, score_fn (move b c p))) moves
      in
      let le (_, score1) (_, score2) = (score1 : float) <= score2 in

      match p with
      | Us -> max_of_list ~le moves_and_scores
      | Opp -> min_of_list ~le moves_and_scores
    in

    let move, score = go max_depth board player in
    (move, score, !nodes)

  (** The core minimax algorithm. See e.g.
      https://wikipedia.org/wiki/Minimax#Minimax_algorithm_with_alternate_moves.

      Returns [(best_move, best_score)] for [player] (default: [Us]), searching
      at most [max_depth] (default: [10]) moves deep. [max_depth] must therefore
      be positive, since we always have to search for at least one move to
      return the best move. *)
  let minimax ?(max_depth = 10) ?(player = Board.Us) board =
    let move, score, _ = minimax_with_stats ~max_depth ~player board in
    (move, score)

  let alpha_beta_search ~max_depth ~player ~preferred_move board =
    check_depth max_depth;
    let nodes = ref 0 in
    let rec go fuel b p alpha beta : Color.t * float =
      incr nodes;
      assert (fuel >= 1);
      let score_fn b alpha beta =
        let us_size = region_size b Us in
        let opp_size = region_size b Opp in
        if fuel = 1 || Board.is_done us_size opp_size then (
          incr nodes;
          heuristic us_size opp_size fuel)
        else
          let _, score =
            go (fuel - 1) b (Board.other_player p) alpha beta
          in
          score
      in
      let moves = valid_moves b in
      let moves =
        match preferred_move with
        | Some preferred when fuel = max_depth && List.mem preferred moves ->
            preferred :: List.filter (fun color -> color <> preferred) moves
        | _ -> moves
      in
      match moves with
      | [] ->
          raise
            (Invalid_argument
               "alpha_beta received a board with no valid moves")
      | first :: rest ->
          let first_score = score_fn (move b first p) alpha beta in
          let rec explore best_move best_score alpha beta = function
            | [] -> (best_move, best_score)
            | color :: remaining ->
                let score = score_fn (move b color p) alpha beta in
                let best_move, best_score =
                  match p with
                  | Us when score > best_score -> (color, score)
                  | Opp when score < best_score -> (color, score)
                  | _ -> (best_move, best_score)
                in
                let alpha = if p = Us then max alpha best_score else alpha in
                let beta = if p = Opp then min beta best_score else beta in
                if alpha >= beta then (best_move, best_score)
                else explore best_move best_score alpha beta remaining
          in
          let alpha = if p = Us then max alpha first_score else alpha in
          let beta = if p = Opp then min beta first_score else beta in
          explore first first_score alpha beta rest
    in
    let move, score =
      go max_depth board player Float.neg_infinity Float.infinity
    in
    (move, score, !nodes)

  (** Like [minimax_with_stats], but prunes branches that cannot change the
      final score. The returned node count includes evaluated leaf positions. *)
  let alpha_beta_with_stats ?(max_depth = 10) ?(player = Board.Us) board =
    alpha_beta_search ~max_depth ~player ~preferred_move:None board

  let alpha_beta ?(max_depth = 10) ?(player = Board.Us) board =
    let move, score, _ = alpha_beta_with_stats ~max_depth ~player board in
    (move, score)

  (** Search depths 1 through [max_depth], trying the previous iteration's
      best root move first. Node counts include every iteration. *)
  let iterative_deepening_with_stats ?(max_depth = 10) ?(player = Board.Us)
      board =
    check_depth max_depth;
    let rec search depth preferred_move total_nodes =
      let move, score, nodes =
        alpha_beta_search ~max_depth:depth ~player ~preferred_move board
      in
      let total_nodes = total_nodes + nodes in
      if depth = max_depth then (move, score, total_nodes)
      else search (depth + 1) (Some move) total_nodes
    in
    search 1 None 0

  let iterative_deepening ?(max_depth = 10) ?(player = Board.Us) board =
    let move, score, _ =
      iterative_deepening_with_stats ~max_depth ~player board
    in
    (move, score)
end
