open Constants
open Board

let random_squares () =
  let ret = Array.make_matrix height width Color.Red in
  for y = 0 to height - 1 do
    for x = 0 to width - 1 do
      let forbidden =
        (if y > 0 then [ ret.(y - 1).(x) ] else [])
        @ (if x > 0 then [ ret.(y).(x - 1) ] else [])
        @
        if (y, x) = player_to_corner Opp then [ ret.(0).(0) ] else []
      in
      let allowed =
        List.filter
          (fun color -> not (List.exists (Color.equal color) forbidden))
          Color.all
      in
      ret.(y).(x) <- List.nth allowed (Random.int (List.length allowed))
    done
  done;
  ret

let uniform_random_squares () =
  (* Every full candidate has probability (1/6) * (1/5)^55. Rejecting
     candidates that violate an additional constraint preserves uniformity. *)
  let board = Array.make_matrix height width Color.Red in
  let accepted = ref false in
  while not !accepted do
    board.(0).(0) <- Color.random ();
    let index = ref 1 in
    let valid = ref true in
    while !valid && !index < total_squares do
      let y = !index / width in
      let x = !index mod width in
      let previous =
        if x > 0 then board.(y).(x - 1) else board.(y - 1).(x)
      in
      let color = Color.random_excluding previous in
      if (x > 0 && y > 0 && Color.equal color board.(y - 1).(x))
         || ((y, x) = player_to_corner Opp && Color.equal color board.(0).(0))
      then valid := false
      else (
        board.(y).(x) <- color;
        incr index)
    done;
    accepted := !valid
  done;
  board

let print_squares board =
  for i = height - 1 downto 0 do
    Array.iter (fun c -> print_string (Color.to_square c)) board.(i);
    print_newline ()
  done

let uchar_to_string u =
  let buf = Buffer.create 4 in
  Buffer.add_utf_8_uchar buf u;
  Buffer.contents buf

let parse_line line : Color.t array =
  let len = String.length line in

  let rec go i acc =
    if i >= len then List.rev acc
    else
      let decoded = String.get_utf_8_uchar line i in
      if Uchar.utf_decode_is_valid decoded then
        let i' = i + Uchar.utf_decode_length decoded in
        let s = decoded |> Uchar.utf_decode_uchar |> uchar_to_string in
        if String.trim s = "" then go i' acc
        else
          let c = Color.from_string s in
          go i' (c :: acc)
      else raise (Invalid_argument ("Failed to parse line: " ^ line))
  in
  Array.of_list (go 0 [])

let parse_to_squares str =
  String.split_all ~sep:"\n" str
  |> List.filter (fun s -> not (String.trim s = ""))
  |> List.rev |> List.map parse_line |> Array.of_list

module Make (M : Board.S) = struct
  let random () = M.of_squares (random_squares ())
  let print board = print_squares (M.to_squares board)
  let parse s = M.of_squares (parse_to_squares s)
end
