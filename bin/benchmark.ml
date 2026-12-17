open Filler

module Board_impl = Board_with_cache
module Search = Minimax.Make (Board_impl)
module Matchups = Head2head.Make (Board_impl)

let int_arg index default =
  if Array.length Sys.argv > index then int_of_string Sys.argv.(index)
  else default

let () =
  let trials = int_arg 1 10 in
  let depth = int_arg 2 3 in
  let seed = int_arg 3 4701 in
  let max_plies = int_arg 4 500 in
  let include_iterative = ref false in
  let uniform_boards = ref false in
  let detect_cycles = ref false in
  for i = 5 to Array.length Sys.argv - 1 do
    match Sys.argv.(i) with
    | "--iterative" -> include_iterative := true
    | "--uniform" -> uniform_boards := true
    | "--detect-cycles" -> detect_cycles := true
    | option -> invalid_arg ("unknown option: " ^ option)
  done;
  if trials <= 0 then invalid_arg "trials must be positive";
  if depth <= 0 then invalid_arg "depth must be positive";
  if max_plies <= 0 then invalid_arg "max_plies must be positive";

  Random.init seed;
  let boards =
    Array.init trials (fun _ ->
        if !uniform_boards then IO.uniform_random_squares ()
        else IO.random_squares ())
  in
  Printf.printf
    "kind,seed,trial,first_strategy,second_strategy,player,depth,winner,us_score,opp_score,plies,move,score,nodes,cpu_seconds\n";

  Array.iteri
    (fun trial squares ->
      let board = Board_impl.of_squares squares in
      List.iter
        (fun (player, player_name) ->
          let run search =
            let started = Sys.time () in
            let result = search board in
            (result, Sys.time () -. started)
          in
          let (minimax_move, minimax_score, minimax_nodes), minimax_time =
            run (Search.minimax_with_stats ~max_depth:depth ~player)
          in
          let (alpha_move, alpha_score, alpha_nodes), alpha_time =
            run (Search.alpha_beta_with_stats ~max_depth:depth ~player)
          in
          if minimax_score <> alpha_score then
            failwith
              (Printf.sprintf
                 "minimax and alpha-beta disagree on trial %d for %s" trial
                 player_name);
          Printf.printf
            "search,%d,%d,minimax,,%s,%d,,,,,%s,%.6f,%d,%.6f\n"
            seed trial player_name depth (Color.show minimax_move)
            minimax_score minimax_nodes minimax_time;
          Printf.printf
            "search,%d,%d,alpha-beta,,%s,%d,,,,,%s,%.6f,%d,%.6f\n"
            seed trial player_name depth (Color.show alpha_move)
            alpha_score alpha_nodes alpha_time;
          if !include_iterative then (
            let (move, score, nodes), elapsed =
              run (Search.iterative_deepening_with_stats ~max_depth:depth ~player)
            in
            if score <> minimax_score then
              failwith
                (Printf.sprintf
                   "iterative deepening and minimax disagree on trial %d for %s"
                   trial player_name);
            Printf.printf
              "search,%d,%d,iterative-deepening,,%s,%d,,,,,%s,%.6f,%d,%.6f\n"
              seed trial player_name depth (Color.show move) score nodes elapsed))
        [ (Board.Us, "us"); (Board.Opp, "opp") ])
    boards;

  let strategies =
    [
      Matchups.random;
      Matchups.greedy;
      Matchups.minimax depth;
      Matchups.alpha_beta depth;
    ]
    @ if !include_iterative then [ Matchups.iterative_deepening depth ] else []
  in
  Random.init seed;
  List.iter
    (fun us ->
      List.iter
        (fun opp ->
          Array.iteri
            (fun trial squares ->
              let started = Sys.time () in
              let result =
                Matchups.run_round ~max_plies ~detect_cycles:!detect_cycles us opp
                  (Board_impl.of_squares squares)
              in
              let elapsed = Sys.time () -. started in
              let winner =
                if result.cycled then "cycle"
                else if not result.completed then "incomplete"
                else
                  match Matchups.winner result with
                  | Some Board.Us -> "first"
                  | Some Board.Opp -> "second"
                  | None -> "tie"
              in
              Printf.printf
                "game,%d,%d,%s,%s,,%d,%s,%d,%d,%d,,,,%.6f\n"
                seed trial us.name opp.name depth winner result.us_score
                result.opp_score result.plies elapsed)
            boards)
        strategies)
    strategies
