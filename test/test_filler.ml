open Filler

module Search = Minimax.Make (Board_with_cache)
module Board_ops = Board.Make (Board_with_cache)
module Matchups = Head2head.Make (Board_with_cache)

let search_test_board () =
  let squares =
    Array.make_matrix Constants.height Constants.width Color.Purple
  in
  squares.(0).(0) <- Color.Red;
  squares.(Constants.height - 1).(Constants.width - 1) <- Color.Blue;
  Board_with_cache.of_squares squares

let valid_sample_board () =
  let color_count = List.length Color.all in
  Array.init Constants.height (fun y ->
      Array.init Constants.width (fun x ->
          List.nth Color.all ((x + y) mod color_count)))
  |> Board_with_cache.of_squares

let score_move board player depth color =
  let next = Board_with_cache.move board color player in
  let us = Board_with_cache.region_size next Board.Us in
  let opp = Board_with_cache.region_size next Board.Opp in
  if depth = 1 || Board.is_done us opp then Minimax.heuristic us opp depth
  else
    snd
      (Search.minimax ~max_depth:(depth - 1)
         ~player:(Board.other_player player) next)

let test_minimax_alpha_beta_agree () =
  let pruning_observed = ref false in
  let check_board board =
    List.iter
      (fun depth ->
        List.iter
          (fun player ->
            let minimax_move, minimax_score, minimax_nodes =
              Search.minimax_with_stats ~max_depth:depth ~player board
            in
            let alpha_beta_move, alpha_beta_score, alpha_beta_nodes =
              Search.alpha_beta_with_stats ~max_depth:depth ~player board
            in
            let iterative_move, iterative_score, iterative_nodes =
              Search.iterative_deepening_with_stats ~max_depth:depth ~player board
            in
            assert (minimax_score = alpha_beta_score);
            assert (minimax_score = iterative_score);
            assert (List.mem minimax_move (Board_ops.valid_moves board));
            assert (List.mem alpha_beta_move (Board_ops.valid_moves board));
            assert (List.mem iterative_move (Board_ops.valid_moves board));
            assert (score_move board player depth alpha_beta_move = minimax_score);
            assert (score_move board player depth iterative_move = minimax_score);
            assert (minimax_nodes > 0);
            assert (alpha_beta_nodes > 0);
            assert (iterative_nodes > 0);
            if depth = 1 then assert (iterative_nodes = alpha_beta_nodes);
            assert (alpha_beta_nodes <= minimax_nodes);
            if alpha_beta_nodes < minimax_nodes then pruning_observed := true)
          [ Board.Us; Board.Opp ])
      [ 1; 2; 3; 4 ]
  in
  check_board (search_test_board ());
  check_board (valid_sample_board ());
  Random.init 12345;
  for _ = 1 to 25 do
    check_board (Board_with_cache.of_squares (IO.random_squares ()))
  done;
  assert !pruning_observed

let test_nonpositive_depth_is_rejected () =
  let board = search_test_board () in
  let rejected f =
    match f () with
    | exception Invalid_argument _ -> true
    | _ -> false
  in
  assert (rejected (fun () -> Search.minimax ~max_depth:0 board));
  assert (rejected (fun () -> Search.alpha_beta ~max_depth:0 board));
  assert (rejected (fun () -> Search.iterative_deepening ~max_depth:0 board))

let test_pilot_and_game_positions () =
  Random.init 4701;
  let boards = Array.init 20 (fun _ -> IO.random_squares ()) in
  let differing_pilot_moves = ref 0 in
  let check board player =
    let minimax_move, minimax_score = Search.minimax ~max_depth:3 ~player board in
    let alpha_move, alpha_score = Search.alpha_beta ~max_depth:3 ~player board in
    let iter_move, iter_score =
      Search.iterative_deepening ~max_depth:3 ~player board
    in
    assert (List.mem minimax_move (Board_ops.valid_moves board));
    assert (List.mem alpha_move (Board_ops.valid_moves board));
    assert (minimax_score = alpha_score);
    assert (minimax_score = iter_score);
    assert (score_move board player 3 minimax_move = minimax_score);
    assert (score_move board player 3 alpha_move = minimax_score);
    assert (score_move board player 3 iter_move = minimax_score);
    not (Color.equal minimax_move alpha_move)
  in
  Array.iter
    (fun squares ->
      let start = Board_with_cache.of_squares squares in
      List.iter
        (fun player ->
          if check start player then incr differing_pilot_moves)
        [ Board.Us; Board.Opp ];
      let rec play board player ply =
        if ply < 8 then (
          let us = Board_with_cache.region_size board Board.Us in
          let opp = Board_with_cache.region_size board Board.Opp in
          if not (Board.is_done us opp) then (
            ignore (check board player);
            let moves = Board_ops.valid_moves board in
            let color = List.nth moves (ply mod List.length moves) in
            play (Board_with_cache.move board color player)
              (Board.other_player player) (ply + 1)))
      in
      play start Board.Us 0)
    boards;
  assert (!differing_pilot_moves > 0);
  Printf.printf "Pilot move validation: %d differing choices verified\n"
    !differing_pilot_moves

let test_random_board_constraints () =
  Random.init 4701;
  let check squares =
    assert
      (not
         (Color.equal squares.(0).(0)
            squares.(Constants.height - 1).(Constants.width - 1)));
    for y = 0 to Constants.height - 1 do
      for x = 0 to Constants.width - 1 do
        if x + 1 < Constants.width then
          assert (not (Color.equal squares.(y).(x) squares.(y).(x + 1)));
        if y + 1 < Constants.height then
          assert (not (Color.equal squares.(y).(x) squares.(y + 1).(x)))
      done
    done
  in
  for _ = 1 to 25 do
    check (IO.random_squares ())
  done;
  for _ = 1 to 10 do
    check (IO.uniform_random_squares ())
  done

let test_game_move_limit () =
  let no_progress : Matchups.strategy =
    {
      name = "no-progress";
      f =
        (fun board _ ->
          Board_ops.valid_moves board
          |> List.find (fun color -> not (Color.equal color Color.Purple)));
      deterministic = true;
    }
  in
  let result =
    Matchups.run_round ~max_plies:10 no_progress no_progress (search_test_board ())
  in
  assert (not result.completed);
  assert (not result.cycled);
  assert (result.plies = 10);
  (match Matchups.winner result with
  | exception Invalid_argument _ -> ()
  | _ -> failwith "an incomplete game must not have a winner");
  let squares =
    Array.make_matrix Constants.height Constants.width Color.Red
  in
  squares.(Constants.height - 1).(Constants.width - 1) <- Color.Blue;
  let completed =
    Matchups.run_round ~max_plies:1 no_progress no_progress
      (Board_with_cache.of_squares squares)
  in
  assert completed.completed;
  assert (Matchups.winner completed = Some Board.Us);
  let cycle =
    Matchups.run_round ~max_plies:20 ~detect_cycles:true no_progress no_progress
      (search_test_board ())
  in
  assert (cycle.cycled && not cycle.completed && cycle.plies < 20);
  let potentially_random = { no_progress with deterministic = false } in
  let limited =
    Matchups.run_round ~max_plies:10 ~detect_cycles:true no_progress
      potentially_random (search_test_board ())
  in
  assert (not limited.cycled && not limited.completed && limited.plies = 10)

let test_incomplete_game_repeats () =
  Random.init 4702;
  let boards = Array.init 11 (fun _ -> IO.random_squares ()) in
  let start = Board_with_cache.of_squares boards.(10) in
  let minimax = Matchups.minimax 3 in
  let result = Matchups.run_round ~max_plies:500 Matchups.greedy minimax start in
  assert (not result.completed);
  let seen = Hashtbl.create 32 in
  let rec find_repeat board player ply =
    let squares = Board_with_cache.to_squares board in
    let colors =
      String.init Constants.total_squares (fun i ->
          Char.chr
            (Color.to_enum squares.(i / Constants.width).(i mod Constants.width)))
    in
    match Hashtbl.find_opt seen (colors, player) with
    | Some earlier -> (earlier, ply)
    | None ->
        assert (ply < 500);
        Hashtbl.add seen (colors, player) ply;
        let strategy = if player = Board.Us then Matchups.greedy else minimax in
        let color = strategy.f board player in
        find_repeat (Board_with_cache.move board color player)
          (Board.other_player player) (ply + 1)
  in
  let earlier, repeated = find_repeat start Board.Us 0 in
  Printf.printf "Incomplete trial 10: state at ply %d repeats at ply %d\n"
    earlier repeated

let () =
  test_minimax_alpha_beta_agree ();
  test_nonpositive_depth_is_rejected ();
  test_pilot_and_game_positions ();
  test_random_board_constraints ();
  test_game_move_limit ();
  test_incomplete_game_repeats ()
