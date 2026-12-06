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

pub fn part2(
  _input: String,
  _fixed_coordinates: dict.Dict(Int, #(Int, Int)),
  _target: Int,
) -> String {
  "0,0"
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
