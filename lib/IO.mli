open Board

val random_squares : unit -> squares
(** Return a random board with distinct corner colors and no equal orthogonal
    neighbors. Colors are chosen uniformly from the locally valid options. *)

val uniform_random_squares : unit -> squares
(** Sample uniformly from all boards with distinct corner colors and no equal
    orthogonal neighbors, using rejection sampling. This is slower than
    [random_squares]. *)

val print_squares : squares -> unit
(** Pretty-print board to stdout *)

val parse_to_squares : string -> squares

module Make (M : Board.S) : sig
  val random : unit -> M.t
  val print : M.t -> unit
  val parse : string -> M.t
end
