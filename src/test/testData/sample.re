/* Full ReasonML syntax sample.
 * Covers modules and module signatures, variants, records, polymorphic types,
 * pattern matching, recursion, exceptions, references, arrays, lists, strings,
 * numbers, comments and functions.
 */

module type Shape = {
  type t;
  let area: t => float;
  let describe: t => string;
};

module Shape: Shape = {
  type t =
    | Circle({radius: float})
    | Rectangle({width: float, height: float})
    | Point;

  let area = shape =>
    switch (shape) {
    | Circle({radius}) => Float.pi *. radius *. radius
    | Rectangle({width, height}) => width *. height
    | Point => 0.0
    };

  let describe = shape => Printf.sprintf("area=%.2f", area(shape));
};

type tree('a) =
  | Leaf
  | Node(tree('a), 'a, tree('a));

let rec insert = (compare, value, tree) =>
  switch (tree) {
  | Leaf => Node(Leaf, value, Leaf)
  | Node(left, current, right) =>
    let ordering = compare(value, current);
    if (ordering < 0) {
      Node(insert(compare, value, left), current, right);
    } else if (ordering > 0) {
      Node(left, current, insert(compare, value, right));
    } else {
      tree;
    };
  };

let rec fold_tree = (f, accumulator, tree) =>
  switch (tree) {
  | Leaf => accumulator
  | Node(left, value, right) =>
    fold_tree(f, f(value, fold_tree(f, accumulator, left)), right)
  };

exception Invalid_input(string);

let parse_int = text =>
  try (Ok(int_of_string(text))) {
  | Failure(message) => Error(Invalid_input(message))
  };

let classify = value =>
  switch (value) {
  | 0 => "zero"
  | n when n < 0 => "negative"
  | _ => "positive"
  };

let use_refs = () => {
  let counter = ref(0);
  incr(counter);
  counter^;
};

let arrays_and_lists = () => {
  let array = [|1, 2, 3|];
  let list = [1, 2, 3];
  Array.length(array) + List.length(list);
};

let strings = () => {
  let greeting = "hello";
  let formatted = Printf.sprintf("%s, %s!", greeting, "world");
  String.length(formatted);
};

let numbers = (42, 3.14159, 0xDEAD_BEEF, 0b1010, 1_000_000, 'λ');

module Sum = (M: {type t; let zero: t; let add: (t, t) => t;}) => {
  let total = values => List.fold_left(M.add, M.zero, values);
};

let () = {
  let shape = Shape.Circle({radius: 2.0});
  print_endline(Shape.describe(shape));
  print_endline(classify(-1));
  Printf.printf("%d %d\n", use_refs(), arrays_and_lists());
  print_endline(strings());
  switch (parse_int("42")) {
  | Ok(value) => Printf.printf("parsed %d\n", value)
  | Error(Invalid_input(message)) => prerr_endline(message)
  };
};
