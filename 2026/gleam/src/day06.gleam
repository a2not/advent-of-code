import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

const day = "06"

const input_file = "day06_input.txt"

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> int.to_string(part1(input)))
  io.println(
    "day "
    <> day
    <> " part 2: "
    <> part2(
      input,
      dict.from_list([
        #(1, #(47, 30)),
        #(2, #(29, 59)),
        #(3, #(56, 35)),
      ]),
      2026,
    ),
  )
}

fn read_input() -> String {
  let input =
    input_file
    |> simplifile.read
    |> result.map(string.trim)

  case input {
    Error(reason) -> panic as simplifile.describe_error(reason)
    Ok(value) -> value
  }
}

// adjacency list
type Graph =
  dict.Dict(Int, List(Int))

fn parse_input(input: String) -> Graph {
  input
  |> string.split("\n")
  |> list.filter(fn(line) { line != "" })
  |> list.fold(dict.new(), fn(acc, line) {
    case line |> string.split_once("-") {
      Ok(#(from_str, to_str)) -> {
        let from = case int.parse(from_str) {
          Ok(num) -> num
          _ -> panic as "error on parsing from number string as int"
        }
        to_str
        |> string.split(",")
        |> list.filter_map(int.parse)
        |> list.fold(acc, fn(acc_inner, to) {
          acc_inner
          |> connect(from, to)
        })
      }
      _ -> panic as "error on parsing input into Graph"
    }
  })
}

// add bidirectional edges to graph
fn connect(graph: Graph, from: Int, to: Int) -> Graph {
  let cur_from_list =
    dict.get(graph, from)
    |> result.unwrap([])
  let cur_to_list =
    dict.get(graph, to)
    |> result.unwrap([])

  graph
  |> dict.insert(from, cur_from_list |> list.append([to]))
  |> dict.insert(to, cur_to_list |> list.append([from]))
}

pub fn part1(input: String) -> Int {
  let graph = parse_input(input)

  // start traversing from four corner, which only has two edges connected.
  let frontier =
    graph
    |> dict.filter(fn(_from, tos) { list.length(tos) == 2 })
    |> dict.map_values(fn(_key, _value) { Nil })
  assert frontier
    |> dict.keys
    |> list.length
    == 4

  explore(graph, frontier, frontier)
  |> dict.keys
  |> list.first
  |> result.unwrap(-999)
}

/// BFS with recursion. returns next frontier (layer).
fn explore(
  g: Graph,
  visited: dict.Dict(Int, Nil),
  frontier: dict.Dict(Int, Nil),
) -> dict.Dict(Int, Nil) {
  let next =
    frontier
    |> dict.fold(dict.new(), fn(acc, from, _value) {
      let tos = dict.get(g, from) |> result.unwrap([])
      acc
      |> dict.merge(
        tos
        |> list.map(fn(to) { #(to, Nil) })
        |> dict.from_list,
      )
    })
    |> dict.filter(fn(value, _) { !dict.has_key(visited, value) })

  case dict.is_empty(next) {
    // base case: no new node reached in this round.
    True -> frontier
    False -> explore(g, dict.merge(visited, next), next)
  }
}

pub fn part2(
  input: String,
  fixed_coordinates: dict.Dict(Int, #(Int, Int)),
  target: Int,
) -> String {
  let graph = parse_input(input)
  let corners = corner_ids(graph)
  let corner = case corners {
    [first, ..] -> first
    [] -> panic as "grid has no corner"
  }
  let from_corner = bfs_distances(graph, corner)
  let other_corners = corners |> list.filter(fn(c) { c != corner })
  let opposite_distance =
    other_corners
    |> list.map(fn(c) { dict.get(from_corner, c) |> result.unwrap(0) })
    |> list.fold(0, int.max)
  let adjacent = case
    other_corners
    |> list.find(fn(c) {
      let distance = dict.get(from_corner, c) |> result.unwrap(0)
      distance != opposite_distance
    })
  {
    Ok(c) -> c
    Error(_) ->
      case other_corners {
        [first, ..] -> first
        [] -> corner
      }
  }
  let from_adjacent = bfs_distances(graph, adjacent)
  let span = dict.get(from_corner, adjacent) |> result.unwrap(0)

  let coordinate = fn(node: Int) -> #(Int, Int) {
    let to_corner = dict.get(from_corner, node) |> result.unwrap(0)
    let to_adjacent = dict.get(from_adjacent, node) |> result.unwrap(0)
    let x_numerator = to_corner - to_adjacent + span
    let y_numerator = to_corner + to_adjacent - span
    #(x_numerator / 2, y_numerator / 2)
  }

  let fixed = dict.to_list(fixed_coordinates)
  case fixed {
    [] -> panic as "no fixed coordinates"
    [first, ..] -> {
      let #(first_id, first_target) = first
      let #(first_target_x, first_target_y) = first_target
      let solved =
        transforms()
        |> list.find_map(fn(transform) {
          let #(grid_x, grid_y) = transform(coordinate(first_id))
          let offset = #(first_target_x - grid_x, first_target_y - grid_y)
          let #(offset_x, offset_y) = offset
          let matches =
            fixed
            |> list.all(fn(entry) {
              let #(id, wanted) = entry
              let #(want_x, want_y) = wanted
              let #(x, y) = transform(coordinate(id))
              x + offset_x == want_x && y + offset_y == want_y
            })
          case matches {
            True -> Ok(#(transform, offset))
            False -> Error(Nil)
          }
        })

      case solved {
        Ok(#(transform, offset)) -> {
          let #(offset_x, offset_y) = offset
          let #(x, y) = transform(coordinate(target))
          int.to_string(x + offset_x) <> "," <> int.to_string(y + offset_y)
        }
        Error(_) -> panic as "no grid orientation matches the fixed coordinates"
      }
    }
  }
}

fn corner_ids(graph: Graph) -> List(Int) {
  graph
  |> dict.to_list
  |> list.filter(fn(entry) {
    let #(_id, tos) = entry
    list.length(tos) == 2
  })
  |> list.map(fn(entry) {
    let #(id, _tos) = entry
    id
  })
}

fn transforms() -> List(fn(#(Int, Int)) -> #(Int, Int)) {
  [
    fn(p) { p },
    fn(p) {
      let #(x, y) = p
      #(y, x)
    },
    fn(p) {
      let #(x, y) = p
      #(int.negate(x), y)
    },
    fn(p) {
      let #(x, y) = p
      #(x, int.negate(y))
    },
    fn(p) {
      let #(x, y) = p
      #(int.negate(x), int.negate(y))
    },
    fn(p) {
      let #(x, y) = p
      #(int.negate(y), x)
    },
    fn(p) {
      let #(x, y) = p
      #(y, int.negate(x))
    },
    fn(p) {
      let #(x, y) = p
      #(int.negate(y), int.negate(x))
    },
  ]
}

fn bfs_distances(graph: Graph, start: Int) -> dict.Dict(Int, Int) {
  bfs_distances_loop(graph, dict.from_list([#(start, 0)]), [start])
}

fn bfs_distances_loop(
  graph: Graph,
  distances: dict.Dict(Int, Int),
  frontier: List(Int),
) -> dict.Dict(Int, Int) {
  let depth =
    frontier
    |> list.first
    |> result.map(fn(node) { dict.get(distances, node) |> result.unwrap(0) })
    |> result.unwrap(0)

  let next =
    frontier
    |> list.flat_map(fn(from) { dict.get(graph, from) |> result.unwrap([]) })
    |> list.filter(fn(to) { !dict.has_key(distances, to) })
    |> list.unique

  case next {
    [] -> distances
    _ -> {
      let distances =
        list.fold(next, distances, fn(acc, node) {
          dict.insert(acc, node, depth + 1)
        })
      bfs_distances_loop(graph, distances, next)
    }
  }
}
