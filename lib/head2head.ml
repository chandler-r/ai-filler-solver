module Make (M : Board.S) = struct
  module BoardM = Board.Make (M)
  module MinimaxM = Minimax.Make (M)
  module IOM = IO.Make (M)
  open M
  open Board

  (** Set [deterministic] only when the move depends solely on board and player.
      Cycle detection relies on this guarantee. *)
  type strategy = {
    name : string;
    f : M.t -> player -> Color.t;
    deterministic : bool;
  }
  (** Type of board AIs that select a move, one at a time *)
  (* TODO think about whether f should always take player *)

  type result = {
    us : strategy;
    opp : strategy;
    us_score : int;
    opp_score : int;
    start_board : M.t;
    end_board : M.t;
    plies : int;
    completed : bool;
    cycled : bool;
  }

  let scores_inv { us_score; opp_score } =
    us_score >= 0 && opp_score >= 0
    && us_score + opp_score <= Constants.total_squares

  let turns_inv { plies } = plies >= 0

  let check_result_inv r =
    assert (scores_inv r);
    assert (turns_inv r);
    r

  let winner { us_score; opp_score; completed } =
    if not completed then invalid_arg "winner: game did not finish";
    if us_score > opp_score then Some Us
    else if us_score < opp_score then Some Opp
    else None

  let winner_string r =
    match winner r with
    | Some Us -> r.us.name
    | Some Opp -> r.opp.name
    | None -> "<tie>"

  (** [minimax max_depth] *)
  let minimax max_depth =
    {
      name = "minimax-" ^ string_of_int max_depth;
      f = (fun b player -> fst (MinimaxM.minimax ~max_depth ~player b));
      deterministic = true;
    }

  let alpha_beta max_depth =
    {
      name = "alpha-beta-" ^ string_of_int max_depth;
      f = (fun b player -> fst (MinimaxM.alpha_beta ~max_depth ~player b));
      deterministic = true;
    }

  let iterative_deepening max_depth =
    {
      name = "iterative-deepening-" ^ string_of_int max_depth;
      f =
        (fun b player ->
          fst (MinimaxM.iterative_deepening ~max_depth ~player b));
      deterministic = true;
    }

  (** Pick a random valid move *)
  let random =
    {
      name = "random";
      f =
        (fun b _ ->
          let i = Random.int 4 in
          List.nth (BoardM.valid_moves b) i);
      deterministic = false;
    }

  let greedy_of_fn ?(deterministic = false) name (eval : M.t -> float) =
    {
      name = "greedy-" ^ name;
      f =
        (fun b player ->
          let moves = BoardM.valid_moves b in
          let moves_and_scores =
            List.map (fun c -> (c, eval (move b c player))) moves
          in
          let le (_, score1) (_, score2) = (score1 : float) <= score2 in
          let best, _ =
            match player with
            | Us -> Minimax.max_of_list ~le moves_and_scores
            | Opp -> Minimax.min_of_list ~le moves_and_scores
          in
          best);
      deterministic;
    }

  let greedy =
    greedy_of_fn ~deterministic:true "minimax-heuristic" (fun b ->
        let us = region_size b Us in
        let opp = region_size b Opp in
        Minimax.heuristic us opp 1)

  (** [run_round us opp board] simulates a game between the two strategies [us]
      and [opp] on initial board [board]. [us] goes first. When [max_plies] is
      reached before the game ends, the result is marked incomplete. If
      [detect_cycles] is set, repeated positions are reported only when both
      strategies are deterministic. *)
  let run_round ?max_plies ?(detect_cycles = false) us opp start_board =
    (match max_plies with
    | Some limit when limit <= 0 -> invalid_arg "max_plies must be positive"
    | _ -> ());
    let open M in
    let seen = Hashtbl.create 32 in
    let cycle_detection = detect_cycles && us.deterministic && opp.deterministic in
    let repeated b player =
      if not cycle_detection then false
      else
        let squares = to_squares b in
        let colors =
          String.init Constants.total_squares (fun i ->
              Char.chr
                (Color.to_enum
                   squares.(i / Constants.width).(i mod Constants.width)))
        in
        let key = (colors, player) in
        if Hashtbl.mem seen key then true
        else (Hashtbl.add seen key (); false)
    in
    let rec go b player plies =
      let us_score = region_size b Us in
      let opp_score = region_size b Opp in
      (* Printf.printf "%d-%d (%d, %s turn)\n" us_score opp_score plies
      (match player with Us -> "our" | Opp -> "opponent's");
    Board.print b;
    print_newline ();
    flush stdout; *)
      (* TODO we could have them run full games instead of terminating when there's a winner *)
      if is_done us_score opp_score then
        check_result_inv
          {
            us; opp; us_score; opp_score; start_board; end_board = b; plies;
            completed = true; cycled = false;
          }
      else if repeated b player then
        check_result_inv
          {
            us; opp; us_score; opp_score; start_board; end_board = b; plies;
            completed = false; cycled = true;
          }
      else if Option.fold ~none:false ~some:(fun limit -> plies >= limit) max_plies then
        check_result_inv
          {
            us; opp; us_score; opp_score; start_board; end_board = b; plies;
            completed = false; cycled = false;
          }
      else
        let strat = match player with Us -> us | Opp -> opp in
        let c = strat.f b player in
        assert (BoardM.is_valid_move b c);
        let board' = move b c player in
        go board' (other_player player) (plies + 1)
    in

    go start_board Us 0

  (** Like [Seq.product] but in a specified order *)
  let cartesian_product s1 s2 =
    Seq.concat_map (fun e -> Seq.map (Pair.make e) s2) s1

  let head_to_head ?(trials = 5) ?(boards = fun _ -> IO.random_squares ())
      strategies =
    let strategies = List.to_seq strategies in
    Seq.concat_map
      (fun (us, opp) ->
        Seq.init trials
          (* TODO: have these happen over multiple threads *) (fun i ->
            Printf.eprintf "%s vs. %s trial %d\n" us.name opp.name i;
            flush stderr;
            run_round us opp (of_squares (boards i))))
      (cartesian_product strategies strategies)

  let print_results =
    Seq.iter
      (fun { us; opp; us_score; opp_score; start_board; end_board; plies; completed; cycled } ->
        Printf.printf "%s (%d) vs. %s (%d) in %d plies:\n" us.name us_score
          opp.name opp_score plies;
        if not completed then
          Printf.printf "%s\n" (if cycled then "Game cycle" else "Game incomplete");
        IOM.print start_board;
        Printf.printf "->\n";
        IOM.print end_board;
        Printf.printf "\n\n")
end
