import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/pair
import gleam/result
import gleam/string
import simplifile

const day = "02"

const input_file = "day02_input.txt"

const waypoints = "roygbv"

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> int.to_string(part1(input)))
  io.println("day " <> day <> " part 2: " <> int.to_string(part2(input)))
}

fn read_input() -> String {
  case
    input_file
    |> simplifile.read
  {
    Error(reason) -> panic as simplifile.describe_error(reason)
    Ok(value) -> value
  }
  |> string.trim
}

pub fn part1(input: String) -> Int {
  let n = string.length(waypoints)

  input
  |> string.to_graphemes
  |> list.fold(0, fn(acc, char) {
    // start from the next char
    let i =
      int.modulo(acc + 1, n)
      |> result.unwrap(0)
    // considering the case where we move b -> b (6 steps), having 2*waypoints is enough.
    let rest = string.slice(waypoints, i, n) <> waypoints
    let next = index_of(rest, char) |> result.unwrap(0)
    // echo #(acc, char, i, rest, next)
    acc + 1 + next
  })
}

pub fn part2(input: String) -> Int {
  let n = string.length(waypoints)

  let instructions =
    input
    |> string.to_graphemes
    |> list.fold(dict.new(), fn(counts, char) {
      dict.upsert(counts, char, fn(count) { option.unwrap(count, 0) + 1 })
    })

  { waypoints <> waypoints }
  |> string.slice(1, n)
  |> string.reverse
  |> string.to_graphemes
  |> list.index_fold(#(0, 0), fn(carry, char, index) {
    let #(acc, last_index) = carry
    case dict.get(instructions, char) {
      Ok(count) -> {
        let before_index = n - last_index
        let after_index = n - index
        let first_hop = case int.modulo({ after_index - before_index } + n, n) {
          // if we start off with "r" it would be 6 -> 6 which is 0, but in reality the distance is 6
          Ok(0) -> n
          Ok(x) -> x
          Error(Nil) -> 0
        }

        let next_acc = acc + first_hop + { count - 1 } * n
        // echo #(acc, next_acc, char, before_index, after_index, first_hop)
        #(next_acc, index)
      }
      Error(Nil) -> #(acc, last_index)
    }
  })
  |> pair.first
}

fn index_of(text: String, target: String) -> Result(Int, Nil) {
  string.split_once(text, target)
  |> result.map(fn(parts) { string.length(parts.0) })
}
