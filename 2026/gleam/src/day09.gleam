import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/order
import gleam/result
import gleam/string
import simplifile

const day = "09"

const input_file = "day09_input.txt"

const shapes = ["|", "-", "F", "7", "L", "J"]

type Grid =
  dict.Dict(#(Int, Int), String)

// Candidate shapes for each non-obstruction tile. Damaged tiles start with
// every shape; known tiles start with the one shape they are drawn as.
type Domains =
  dict.Dict(#(Int, Int), List(String))

// The static skeleton of a puzzle: the tiles that propagation pinned to a
// single shape never change again, so they are collapsed into components that
// take part in the search as single nodes. Everything left over is a tile the
// search still has to decide, and those are the only tiles it looks at.
type Puzzle {
  Puzzle(
    grid: Grid,
    free: List(#(Int, Int)),
    free_node_of: dict.Dict(#(Int, Int), Int),
    free_of: dict.Dict(Int, #(Int, Int)),
    // Free tile -> components it can reach, with the direction to connect in.
    free_ports: dict.Dict(#(Int, Int), List(#(Dir, Int))),
    // Component -> free tiles that can reach it, with their direction.
    part_ports: dict.Dict(Int, List(#(Dir, #(Int, Int)))),
    parts: Int,
    nodes: Int,
  )
}

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> part1(input))
  io.println("day " <> day <> " part 2: " <> part2(input))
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

fn parse_input(input: String) -> Grid {
  input
  |> string.split("\n")
  |> list.filter(fn(line) { string.length(line) > 0 })
  |> list.index_map(fn(line, r) {
    line
    |> string.to_graphemes
    |> list.index_map(fn(tile, c) { #(#(r, c), tile) })
  })
  |> list.flatten
  |> dict.from_list
}

type Dir {
  Up
  Down
  Left
  Right
}

fn all_dirs() -> List(Dir) {
  [Up, Down, Left, Right]
}

fn opposite(dir: Dir) -> Dir {
  case dir {
    Up -> Down
    Down -> Up
    Left -> Right
    Right -> Left
  }
}

fn delta(dir: Dir) -> #(Int, Int) {
  case dir {
    Up -> #(-1, 0)
    Down -> #(1, 0)
    Left -> #(0, -1)
    Right -> #(0, 1)
  }
}

fn shape_dirs(shape: String) -> List(Dir) {
  case shape {
    "|" -> [Up, Down]
    "-" -> [Left, Right]
    "F" -> [Down, Right]
    "7" -> [Down, Left]
    "L" -> [Up, Right]
    "J" -> [Up, Left]
    _ -> []
  }
}

fn shape_connects(shape: String, dir: Dir) -> Bool {
  shape_dirs(shape) |> list.contains(dir)
}

fn base_time(shape: String) -> Int {
  case shape {
    "|" -> 2
    "-" -> 3
    "F" -> 5
    "7" -> 7
    "L" -> 11
    "J" -> 13
    _ -> 0
  }
}

fn position_factor(r: Int, c: Int) -> Int {
  1 + r + 1000 * c
}

fn compare_pos(a: #(Int, Int), b: #(Int, Int)) -> order.Order {
  case int.compare(a.0, b.0) {
    order.Eq -> int.compare(a.1, b.1)
    other -> other
  }
}

fn neighbour(g: Grid, pos: #(Int, Int), dir: Dir) -> Result(#(Int, Int), Nil) {
  let #(r, c) = pos
  let #(dr, dc) = delta(dir)
  let other = #(r + dr, c + dc)
  case dict.get(g, other) {
    Ok("#") | Error(_) -> Error(Nil)
    Ok(_) -> Ok(other)
  }
}

fn cells_around(g: Grid, pos: #(Int, Int)) -> List(#(Int, Int)) {
  all_dirs()
  |> list.filter_map(fn(dir) { neighbour(g, pos, dir) })
}

fn candidates(domains: Domains, pos: #(Int, Int)) -> List(String) {
  domains
  |> dict.get(pos)
  |> result.unwrap([])
}

// Can this tile still be drawn so that it connects towards `dir`?
fn can_connect(domains: Domains, pos: #(Int, Int), dir: Dir) -> Bool {
  candidates(domains, pos)
  |> list.any(fn(shape) { shape_connects(shape, dir) })
}

// Is every remaining shape of this tile connecting towards `dir`?
fn must_connect(domains: Domains, pos: #(Int, Int), dir: Dir) -> Bool {
  candidates(domains, pos)
  |> list.all(fn(shape) { shape_connects(shape, dir) })
}

// A trace connects in exactly two directions and never towards an
// obstruction, off the board, or a neighbour that does not connect back.
fn shape_allowed(
  g: Grid,
  domains: Domains,
  pos: #(Int, Int),
  shape: String,
) -> Bool {
  all_dirs()
  |> list.all(fn(dir) {
    let connects = shape_connects(shape, dir)
    case neighbour(g, pos, dir) {
      Error(_) -> !connects
      Ok(other) ->
        case connects {
          True -> can_connect(domains, other, opposite(dir))
          False -> !must_connect(domains, other, opposite(dir))
        }
    }
  })
}

fn initial_domains(g: Grid) -> Domains {
  g
  |> dict.fold(dict.new(), fn(domains, pos, tile) {
    case tile {
      "#" -> domains
      "." -> dict.insert(domains, pos, shapes)
      _ -> dict.insert(domains, pos, [tile])
    }
  })
}

// Arc consistency: drop shapes that contradict a neighbour until nothing
// changes. Each change makes the tile's neighbours worth another look.
fn settle(
  g: Grid,
  domains: Domains,
  queue: List(#(Int, Int)),
) -> Result(Domains, Nil) {
  case queue {
    [] -> Ok(domains)
    [pos, ..rest] -> {
      let current = candidates(domains, pos)
      let kept =
        current
        |> list.filter(fn(shape) { shape_allowed(g, domains, pos, shape) })
      case kept {
        [] -> Error(Nil)
        _ ->
          case list.length(kept) == list.length(current) {
            True -> settle(g, domains, rest)
            False ->
              settle(
                g,
                dict.insert(domains, pos, kept),
                list.append(cells_around(g, pos), rest),
              )
          }
      }
    }
  }
}

fn free_tiles(domains: Domains) -> List(#(Int, Int)) {
  domains
  |> dict.to_list
  |> list.filter_map(fn(entry) {
    let #(pos, choices) = entry
    case list.length(choices) > 1 {
      True -> Ok(pos)
      False -> Error(Nil)
    }
  })
  |> list.sort(by: compare_pos)
}

// Tiles pinned to one shape are linked together into components. Only the
// pins themselves are fixed, so these components never merge later on.
fn fixed_parts(g: Grid, domains: Domains) -> #(dict.Dict(#(Int, Int), Int), Int) {
  assign_parts(g, domains, dict.keys(domains), dict.new(), 0)
}

fn assign_parts(
  g: Grid,
  domains: Domains,
  remaining: List(#(Int, Int)),
  part_of: dict.Dict(#(Int, Int), Int),
  next_id: Int,
) -> #(dict.Dict(#(Int, Int), Int), Int) {
  case remaining {
    [] -> #(part_of, next_id)
    [pos, ..rest] ->
      case
        dict.has_key(part_of, pos) || list.length(candidates(domains, pos)) > 1
      {
        True -> assign_parts(g, domains, rest, part_of, next_id)
        False -> {
          let part_of =
            flood_part(
              g,
              domains,
              [pos],
              dict.insert(part_of, pos, next_id),
              next_id,
            )
          assign_parts(g, domains, rest, part_of, next_id + 1)
        }
      }
  }
}

fn flood_part(
  g: Grid,
  domains: Domains,
  frontier: List(#(Int, Int)),
  part_of: dict.Dict(#(Int, Int), Int),
  id: Int,
) -> dict.Dict(#(Int, Int), Int) {
  case frontier {
    [] -> part_of
    [pos, ..rest] -> {
      let next =
        all_dirs()
        |> list.filter_map(fn(dir) {
          case neighbour(g, pos, dir) {
            Error(_) -> Error(Nil)
            Ok(other) ->
              case candidates(domains, other) {
                [shape] ->
                  case
                    shape_connects(shape, opposite(dir))
                    && must_connect(domains, pos, dir)
                  {
                    True -> Ok(other)
                    False -> Error(Nil)
                  }
                _ -> Error(Nil)
              }
          }
        })
        |> list.filter(fn(other) { !dict.has_key(part_of, other) })
      let part_of =
        list.fold(next, part_of, fn(acc, other) { dict.insert(acc, other, id) })
      flood_part(g, domains, list.append(rest, next), part_of, id)
    }
  }
}

fn push_port(
  ports: dict.Dict(a, List(b)),
  key: a,
  item: b,
) -> dict.Dict(a, List(b)) {
  let current =
    ports
    |> dict.get(key)
    |> result.unwrap([])
  dict.insert(ports, key, [item, ..current])
}

fn build_ports(
  g: Grid,
  domains: Domains,
  free: List(#(Int, Int)),
  part_of: dict.Dict(#(Int, Int), Int),
) -> #(
  dict.Dict(#(Int, Int), List(#(Dir, Int))),
  dict.Dict(Int, List(#(Dir, #(Int, Int)))),
) {
  list.fold(free, #(dict.new(), dict.new()), fn(ports, pos) {
    list.fold(all_dirs(), ports, fn(inner, dir) {
      let #(free_ports, part_ports) = inner
      case neighbour(g, pos, dir) {
        Error(_) -> inner
        Ok(other) ->
          case dict.get(part_of, other) {
            // A free neighbour is handled at run time, both ways.
            Error(_) -> inner
            Ok(part) ->
              case must_connect(domains, other, opposite(dir)) {
                False -> inner
                True -> #(
                  push_port(free_ports, pos, #(dir, part)),
                  push_port(part_ports, part, #(dir, pos)),
                )
              }
          }
      }
    })
  })
}

fn build_puzzle(g: Grid, domains: Domains) -> Puzzle {
  let free = free_tiles(domains)
  let #(part_of, parts) = fixed_parts(g, domains)
  let #(free_ports, part_ports) = build_ports(g, domains, free, part_of)
  let free_node_of =
    free
    |> list.index_map(fn(pos, index) { #(pos, index + parts) })
    |> dict.from_list
  let free_of =
    free
    |> list.index_map(fn(pos, index) { #(index + parts, pos) })
    |> dict.from_list
  Puzzle(
    grid: g,
    free: free,
    free_node_of: free_node_of,
    free_of: free_of,
    free_ports: free_ports,
    part_ports: part_ports,
    parts: parts,
    nodes: parts + list.length(free),
  )
}

fn node_links(puzzle: Puzzle, domains: Domains, node: Int) -> List(Int) {
  case node < puzzle.parts {
    True ->
      puzzle.part_ports
      |> dict.get(node)
      |> result.unwrap([])
      |> list.filter_map(fn(port) {
        let #(dir, pos) = port
        case can_connect(domains, pos, dir) {
          True -> dict.get(puzzle.free_node_of, pos)
          False -> Error(Nil)
        }
      })
    False ->
      case dict.get(puzzle.free_of, node) {
        Error(_) -> []
        Ok(pos) -> {
          let to_parts =
            puzzle.free_ports
            |> dict.get(pos)
            |> result.unwrap([])
            |> list.filter_map(fn(port) {
              let #(dir, part) = port
              case can_connect(domains, pos, dir) {
                True -> Ok(part)
                False -> Error(Nil)
              }
            })
          let to_free =
            all_dirs()
            |> list.filter_map(fn(dir) {
              case neighbour(puzzle.grid, pos, dir) {
                Error(_) -> Error(Nil)
                Ok(other) ->
                  case dict.get(puzzle.free_node_of, other) {
                    Error(_) -> Error(Nil)
                    Ok(target) ->
                      case
                        can_connect(domains, pos, dir)
                        && can_connect(domains, other, opposite(dir))
                      {
                        True -> Ok(target)
                        False -> Error(Nil)
                      }
                  }
              }
            })
          list.append(to_parts, to_free)
        }
      }
  }
}

fn flood_nodes(
  puzzle: Puzzle,
  domains: Domains,
  frontier: List(Int),
  seen: dict.Dict(Int, Nil),
) -> dict.Dict(Int, Nil) {
  case frontier {
    [] -> seen
    [node, ..rest] -> {
      let next =
        node_links(puzzle, domains, node)
        |> list.filter(fn(other) { !dict.has_key(seen, other) })
      let seen =
        list.fold(next, seen, fn(acc, other) { dict.insert(acc, other, Nil) })
      flood_nodes(puzzle, domains, list.append(rest, next), seen)
    }
  }
}

// A single circuit has to touch every tile, so a board whose possible
// connections fall apart can never be repaired into one.
fn connected(puzzle: Puzzle, domains: Domains) -> Bool {
  case puzzle.nodes {
    0 -> True
    _ ->
      flood_nodes(puzzle, domains, [0], dict.from_list([#(0, Nil)]))
      |> dict.size
      == puzzle.nodes
  }
}

fn most_constrained(
  puzzle: Puzzle,
  domains: Domains,
) -> Result(#(Int, Int), Nil) {
  list.fold(puzzle.free, Error(Nil), fn(best, pos) {
    let size = list.length(candidates(domains, pos))
    case best {
      Ok(#(_, best_size)) ->
        case size > 1 && size < best_size {
          True -> Ok(#(pos, size))
          False -> best
        }
      Error(_) ->
        case size > 1 {
          True -> Ok(#(pos, size))
          False -> Error(Nil)
        }
    }
  })
  |> result.map(fn(found) {
    let #(pos, _) = found
    pos
  })
}

fn search(
  puzzle: Puzzle,
  domains: Domains,
  queue: List(#(Int, Int)),
) -> Result(Domains, Nil) {
  use domains <- result.try(settle(puzzle.grid, domains, queue))
  case connected(puzzle, domains) {
    False -> Error(Nil)
    True ->
      case most_constrained(puzzle, domains) {
        Error(_) -> Ok(domains)
        Ok(pos) ->
          candidates(domains, pos)
          |> list.find_map(fn(shape) {
            search(
              puzzle,
              dict.insert(domains, pos, [shape]),
              cells_around(puzzle.grid, pos),
            )
          })
      }
  }
}

fn print_time(domains: Domains) -> Int {
  domains
  |> dict.fold(0, fn(total, pos, choices) {
    let #(r, c) = pos
    case choices {
      [shape] -> total + base_time(shape) * position_factor(r, c)
      _ -> total
    }
  })
}

pub fn part1(input: String) -> String {
  let g = parse_input(input)
  let domains = initial_domains(g)
  case settle(g, domains, dict.keys(domains)) {
    Error(_) -> panic as "input has no valid trace layout"
    Ok(domains) -> print_time(domains) |> int.to_string
  }
}

pub fn part2(input: String) -> String {
  let g = parse_input(input)
  let domains = initial_domains(g)
  case settle(g, domains, dict.keys(domains)) {
    Error(_) -> panic as "input has no valid trace layout"
    Ok(domains) -> {
      let puzzle = build_puzzle(g, domains)
      case search(puzzle, domains, []) {
        Error(_) -> panic as "input has no single-circuit repair"
        Ok(domains) -> print_time(domains) |> int.to_string
      }
    }
  }
}
