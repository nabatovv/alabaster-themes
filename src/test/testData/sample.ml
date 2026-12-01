(* Full OCaml syntax sample.
 * Covers modules and signatures, functors, variants, records, polymorphic
 * types, pattern matching, recursion, exceptions, references, arrays, lists,
 * strings, numbers, comments and the module system.
 *)

module type SHAPE = sig
  type t
  val area : t -> float
  val describe : t -> string
end

module Shape : SHAPE = struct
  type t =
    | Circle of { radius : float }
    | Rectangle of { width : float; height : float }
    | Point

  let area = function
    | Circle { radius } -> Float.pi *. radius *. radius
    | Rectangle { width; height } -> width *. height
    | Point -> 0.0

  let describe shape = Printf.sprintf "area=%.2f" (area shape)
end

type 'a tree =
  | Leaf
  | Node of 'a tree * 'a * 'a tree

let rec insert compare value = function
  | Leaf -> Node (Leaf, value, Leaf)
  | Node (left, current, right) ->
    let ordering = compare value current in
    if ordering < 0 then
      Node (insert compare value left, current, right)
    else if ordering > 0 then
      Node (left, current, insert compare value right)
    else
      Node (left, current, right)

let rec fold_tree f accumulator = function
  | Leaf -> accumulator
  | Node (left, value, right) ->
    fold_tree f (f value (fold_tree f accumulator left)) right

exception Invalid_input of string

let parse_int text =
  try Ok (int_of_string text)
  with Failure message -> Error (Invalid_input message)

let classify = function
  | 0 -> "zero"
  | n when n < 0 -> "negative"
  | _ -> "positive"

let use_refs () =
  let counter = ref 0 in
  incr counter;
  !counter

let arrays_and_lists () =
  let array = [| 1; 2; 3 |] in
  let list = [ 1; 2; 3 ] in
  Array.length array + List.length list

let strings () =
  let greeting = "hello" in
  let formatted = Printf.sprintf "%s, %s!" greeting "world" in
  String.length formatted

let numbers = (42, 3.14159, 0xDEAD_BEEF, 0b1010, 1_000_000, 'λ')

module Sum (M : sig
  type t
  val zero : t
  val add : t -> t -> t
end) = struct
  let total values = List.fold_left M.add M.zero values
end

let () =
  let shape = Shape.Circle { radius = 2.0 } in
  print_endline (Shape.describe shape);
  print_endline (classify (-1));
  Printf.printf "%d %d\n" (use_refs ()) (arrays_and_lists ());
  print_endline (strings ());
  match parse_int "42" with
  | Ok value -> Printf.printf "parsed %d\n" value
  | Error (Invalid_input message) -> prerr_endline message
