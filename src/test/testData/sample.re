/* Full ReasonML syntax sample.
 * Covers modules and signatures, functors, variants, GADTs, polymorphic and
 * extensible variants, records, private types, labelled/default arguments,
 * pattern matching, recursion, exceptions, references, arrays, lists, strings,
 * numbers, objects, loops, collections, lazy values and higher-order functions.
 */

open Printf;

module String_map = Map.Make(String);
module Int_set = Set.Make(Int);

module type Show = {
  type t;
  let show: t => string;
};

module type Shape = {
  type t;
  let area: t => float;
  let describe: t => string;
};

type point = {mutable x: float, y: float};
type tree('a) = Leaf | Node(tree('a), 'a, tree('a));

type expr('a) =
  | Int(int): expr(int)
  | Bool(bool): expr(bool)
  | Add(expr(int), expr(int)): expr(int);

type color = [ | #Red | #Green | #Blue(int) ];
type error = ..;
type error += Invalid_input(string);
type private_point = private {px: int, py: int};

exception Parse_error(string);

let parse_int = text =>
  try (Ok(int_of_string(text))) {
  | Failure(message) => Error(Parse_error(message))
  };

let add = (left, right) => left + right;

[@inline]
let increment = value => value + 1;

let rec map_tree = (f, tree) =>
  switch (tree) {
  | Leaf => Leaf
  | Node(left, value, right) =>
    Node(map_tree(f, left), f(value), map_tree(f, right))
  }
and map_option = (f, option) =>
  switch (option) {
  | None => None
  | Some(value) => Some(f(value))
  };

let describe_point = ({x, y}) => Printf.sprintf("(%g, %g)", x, y);

let move = (point, dx, dy) => {
  ...point,
  x: point.x +. dx,
  y: point.y +. dy,
};

let classify = value =>
  switch (value) {
  | n when n < 0 => "negative"
  | 0 => "zero"
  | 1 | 2 | 3 => "small"
  | _ => "large"
  };

let color_to_string = color =>
  switch (color) {
  | #Red => "red"
  | #Green => "green"
  | #Blue(value) => Printf.sprintf("blue(%d)", value)
  };

let show_color = (color: [< color]) => color_to_string(color);

let optional = (~prefix="value", ~suffix="", value) =>
  switch (suffix) {
  | "" => Printf.sprintf("%s: %d", prefix, value)
  | suffix => Printf.sprintf("%s: %d (%s)", prefix, value, suffix)
  };

let summarize = (~separator=", ", ~show=string_of_int, values) =>
  values |> List.map(show) |> String.concat(separator);

let use_refs = () => {
  let counter = ref(0);
  incr(counter);
  counter := counter^ + 2;
  decr(counter);
  counter^;
};

let use_loops = limit => {
  let total = ref(0);
  for (index in 0 to limit) {
    total := total^ + index;
  };
  for (index in limit downto 0) {
    total := total^ + index;
  };
  let index = ref(0);
  while (index^ < limit) {
    incr(index);
  };
  total^;
};

let use_collections = () => {
  let list = [1, 2, 3];
  let array = [|1, 2, 3|];
  let sequence = List.to_seq(list);
  let map =
    List.fold_left(
      (map, key) => String_map.add(key, key, map),
      String_map.empty,
      ["a", "b"],
    );
  let set = Int_set.of_list([1, 2, 2, 3]);
  let table = Hashtbl.create(8);
  Hashtbl.add(table, "key", 42);
  let buffer = Buffer.create(16);
  Buffer.add_string(buffer, "hello");
  let bytes = Bytes.of_string("world");
  (
    Array.length(array),
    List.length(List.of_seq(sequence)),
    String_map.cardinal(map),
    Int_set.cardinal(set),
    Hashtbl.find_opt(table, "key"),
    Buffer.contents(buffer),
    Bytes.to_string(bytes),
  );
};

let use_literals = () =>
  (
    42,
    0xDEAD_BEEF,
    0o755,
    0b1010_1010,
    1_000_000,
    3.14159,
    6.022e23,
    1.5e-9,
    'A',
    '\n',
  );

let use_strings = () => {
  let escaped = "quote: \" backslash: \\ newline: \n unicode: \u{03B4}";
  let quoted = {|raw "quoted" \n string|};
  let formatted = Printf.sprintf("%s / %s", escaped, quoted);
  String.length(formatted);
};

let use_lazy_and_assertions = () => {
  let value = lazy(1 + 2);
  assert(Lazy.force(value) == 3);
  (
    value,
    Option.map(value => value + 1, Some(41)),
    Result.map(value => value * 2, Ok(21)),
  );
};

let use_higher_order = () => {
  let double = value => value * 2;
  [1, 2, 3]
  |> List.map(double)
  |> List.filter(value => value > 2)
  |> List.fold_left((+), 0);
};

module Shape_impl: Shape = {
  type t = {width: float, height: float};
  let area = ({width, height}) => width *. height;
  let describe = shape => Printf.sprintf("%.2f", area(shape));
};

module Make_show = (M: Show) => {
  let print = value => print_endline(M.show(value));
};

let use_first_class_module = (module M: Show, value) => M.show(value);

let object_value = {"name": "Alabaster", "version": 1};
let object_name = object_value["name"];

let use_exceptions = () => {
  try (raise(Parse_error("bad"))) {
  | Parse_error(message) => message
  };
};

external identity: 'a => 'a = "%identity";

let () = {
  let values = [1, 2, 3, 4];
  let point = {x: 1.0, y: 2.0};
  Printf.printf("%s\n", classify(0));
  Printf.printf("%s\n", color_to_string(#Blue(3)));
  Printf.printf("%s\n", show_color(#Red));
  Printf.printf("%s\n", summarize(values));
  Printf.printf("%s\n", describe_point(point));
  Printf.printf("%d\n", use_refs());
  Printf.printf("%d\n", use_loops(4));
  Printf.printf("%d\n", use_higher_order());
  Printf.printf("%s\n", use_exceptions());
  switch (parse_int("42")) {
  | Ok(value) => Printf.printf("parsed %d\n", value)
  | Error(Parse_error(message)) => prerr_endline(message)
  };
};
