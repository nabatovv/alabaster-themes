(* Full OCaml syntax sample.
 * Covers comments, attributes, literals, functions (including labelled and
 * optional arguments), pattern matching, modules/signatures/functors,
 * first-class modules, records, variants, GADTs, polymorphic and extensible
 * variants, private types, classes/objects, exceptions, loops, references,
 * collections, lazy values, result/option and OCaml 5 domains/atomics.
 *)

[@@@ocaml.warning "-27"]

open Printf
open! String

module String_map = Map.Make (String)
module Int_set = Set.Make (Int)

(** A module signature used by the examples below. *)
module type Show = sig
  type t

  val show : t -> string
end

module type Shape = sig
  type t

  val area : t -> float
  val describe : t -> string
end

module type Comparable = sig
  type t

  val compare : t -> t -> int
end

type point = { mutable x : float; y : float }
type 'a tree = Leaf | Node of 'a tree * 'a * 'a tree

type _ expr =
  | Int : int -> int expr
  | Bool : bool -> bool expr
  | Add : int expr * int expr -> int expr

type color = [ `Red | `Green | `Blue of int ]
type error = ..
type error += Invalid_input of string
type private_point = private { px : int; py : int }
type 'a constrained = 'a list constraint 'a = int
type +'a covariant = 'a list
type -'a contravariant = 'a -> unit

exception Parse_error of string

let parse_int text =
  try Ok (int_of_string text)
  with Failure message -> Error (Parse_error message)

let add left right = left + right
let[@inline] increment value = value + 1

let rec map_tree f = function
  | Leaf -> Leaf
  | Node (left, value, right) ->
    Node (map_tree f left, f value, map_tree f right)
and map_option f = function
  | None -> None
  | Some value -> Some (f value)

let describe_point { x; y } = sprintf "(%g, %g)" x y

let move point dx dy =
  { point with x = point.x +. dx; y = point.y +. dy }

let classify = function
  | value when value < 0 -> "negative"
  | 0 -> "zero"
  | 1 | 2 | 3 -> "small"
  | _ -> "large"

let color_to_string = function
  | `Red -> "red"
  | `Green -> "green"
  | `Blue value -> sprintf "blue(%d)" value

let show_color (color : [< color ]) = color_to_string color

let optional ?(prefix = "value") ?suffix value =
  match suffix with
  | None -> sprintf "%s: %d" prefix value
  | Some suffix -> sprintf "%s: %d (%s)" prefix value suffix

let summarize ?(show = fun value -> string_of_int value) ?(separator = ", ") values =
  values |> List.map show |> String.concat separator

let use_refs () =
  let counter = ref 0 in
  incr counter;
  counter := !counter + 2;
  decr counter;
  !counter

let use_loops limit =
  let total = ref 0 in
  for index = 0 to limit do
    total := !total + index
  done;
  for index = limit downto 0 do
    total := !total + index
  done;
  let index = ref 0 in
  while !index < limit do
    incr index
  done;
  !total

let use_collections () =
  let list = [ 1; 2; 3 ] in
  let array = [| 1; 2; 3 |] in
  let sequence = List.to_seq list in
  let map =
    List.fold_left
      (fun map key -> String_map.add key key map)
      String_map.empty
      [ "a"; "b" ]
  in
  let set = Int_set.of_list [ 1; 2; 2; 3 ] in
  let table = Hashtbl.create 8 in
  Hashtbl.add table "key" 42;
  let buffer = Buffer.create 16 in
  Buffer.add_string buffer "hello";
  let bytes = Bytes.of_string "world" in
  ( Array.length array,
    List.length (List.of_seq sequence),
    String_map.cardinal map,
    Int_set.cardinal set,
    Hashtbl.find_opt table "key",
    Buffer.contents buffer,
    Bytes.to_string bytes )

let use_numeric_literals () =
  (42, 0xDEAD_BEEF, 0o755, 0b1010_1010, 1_000_000, 3.14159, 6.022e23, 1.5e-9, 'A', '\n')

let use_strings () =
  let escaped = "quote: \" backslash: \\ newline: \n unicode: \u{03B4}" in
  let quoted = {|raw "quoted" \n string|} in
  let identified = {id|raw {quoted} string|id} in
  let formatted = sprintf "%s / %s / %s" escaped quoted identified in
  String.length formatted

let use_lazy_and_assertions () =
  let value = lazy (1 + 2) in
  assert (Lazy.force value = 3);
  (value, Option.map (( + ) 1) (Some 41), Result.map (( * ) 2) (Ok 21))

let use_higher_order () =
  let double = fun value -> value * 2 in
  [ 1; 2; 3 ]
  |> List.map double
  |> List.filter (fun value -> value > 2)
  |> List.fold_left ( + ) 0

let use_binding_operators () =
  let ( let* ) = Result.bind in
  let add_results left right =
    let* left = left in
    let* right = right in
    Ok (left + right)
  in
  add_results (Ok 1) (Ok 2)

module Shape_impl : Shape = struct
  type t = { width : float; height : float }

  let area { width; height } = width *. height
  let describe shape = sprintf "%.2f" (area shape)
end

module Make_show (M : Show) = struct
  let print value = print_endline (M.show value)
end

module Make_set (M : Comparable) = struct
  module Set = Set.Make (struct
    type t = M.t

    let compare = M.compare
  end)

  let empty = Set.empty
end

module rec Even : sig
  val test : int -> bool
end = struct
  let rec test value = value = 0 || Odd.test (value - 1)
end
and Odd : sig
  val test : int -> bool
end = struct
  let rec test value = value <> 0 && Even.test (value - 1)
end

let use_first_class_module (module M : Show) value = M.show value
let packed = (module Shape_impl : Shape)

class type shape = object
  method area : float
  method describe : string
end

class circle radius = object (self)
  val mutable radius = radius

  method area = Float.pi *. radius *. radius
  method radius = radius
  method set_radius value = radius <- value
  method describe = sprintf "circle(%.2f)" (self#area)

  initializer print_endline "circle created"
end

class virtual base = object (self)
  method virtual name : string
  method describe = "base: " ^ self#name
end

class named name = object
  inherit base

  method name = name
end

let use_objects () =
  let shape = new circle 2.0 in
  shape#set_radius 3.0;
  let base : shape = (shape :> shape) in
  (shape#area, shape#describe, base#describe, (new named "alabaster")#describe)

let use_domains () =
  let counter = Atomic.make 0 in
  let domain = Domain.spawn (fun () -> Atomic.set counter 42) in
  Domain.join domain;
  Atomic.get counter

let () =
  let values = [ 1; 2; 3; 4 ] in
  let point = { x = 1.0; y = 2.0 } in
  printf "%s\n" (classify 0);
  printf "%s\n" (color_to_string (`Blue 3));
  printf "%s\n" (show_color `Red);
  printf "%s\n" (summarize values);
  printf "%s\n" (describe_point point);
  printf "%d\n" (use_refs ());
  printf "%d\n" (use_loops 4);
  printf "%d\n" (use_higher_order ());
  printf "%d\n" (use_binding_operators ());
  printf "%d\n" (use_domains ());
  match parse_int "42" with
  | Ok value -> printf "parsed %d\n" value
  | Error (Parse_error message) -> prerr_endline message
