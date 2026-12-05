import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

const day = "05"

const input_file = "day05_input.txt"

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> int.to_string(part1(input)))
  io.println("day " <> day <> " part 2: " <> int.to_string(part2(input)))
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

type Button {
  Append(String)
  Multiply(Int)
  Divide(Int)
  Replace(String, String)
  Octal
  Backspace
}

pub fn part1(input: String) -> Int {
  input
  |> parse_buttons
  |> reachable(3)
  |> dict.keys
  |> int.sum
}

pub fn part2(input: String) -> Int {
  input
  |> parse_buttons
  |> reachable_within_screen
  |> dict.keys
  |> int.sum
}

fn parse_buttons(input: String) -> List(Button) {
  input
  |> string.replace("\n", " ")
  |> string.split(" ")
  |> list.filter(fn(token) { token != "" })
  |> list.map(fn(token) {
    token
    |> string.replace("[", "")
    |> string.replace("]", "")
    |> parse_button
  })
}

fn parse_button(label: String) -> Button {
  case string.split(label, "->") {
    [from, to] -> Replace(from, to)
    _ ->
      case string.split(label, "*") {
        ["", factor] -> Multiply(parse_int(factor))
        _ ->
          case string.split(label, "/") {
            ["", divisor] -> Divide(parse_int(divisor))
            _ ->
              case label {
                "oct" -> Octal
                "bksp" -> Backspace
                digits -> Append(digits)
              }
          }
      }
  }
}

fn parse_int(value: String) -> Int {
  value
  |> int.parse
  |> result.unwrap(0)
}

fn press(button: Button, value: Int) -> Int {
  case button {
    Append(digits) ->
      case int.to_string(value) {
        "0" -> parse_int(digits)
        current -> parse_int(current <> digits)
      }
    Multiply(factor) -> value * factor
    Divide(divisor) -> int.floor_divide(value, divisor) |> result.unwrap(0)
    Replace(from, to) ->
      value
      |> int.to_string
      |> string.replace(from, to)
      |> parse_int
    Octal ->
      value
      |> int.to_base_string(8)
      |> result.unwrap("0")
      |> parse_int
    Backspace ->
      value
      |> int.to_string
      |> string.drop_end(1)
      |> parse_int
  }
}

fn reachable(buttons: List(Button), presses: Int) -> dict.Dict(Int, Nil) {
  let initial = dict.from_list([#(0, Nil)])

  // all has every value seen so far.
  // frontier has values reachable in exactly the current number of presses.
  let #(all, _frontier) =
    list.range(1, presses)
    |> list.fold(#(initial, initial), fn(state, _) {
      let #(all, frontier) = state
      let next = press_all(frontier, buttons)
      #(dict.merge(all, next), next)
    })

  all
}

fn reachable_within_screen(buttons: List(Button)) -> dict.Dict(Int, Nil) {
  let initial = dict.from_list([#(0, Nil)])
  explore(buttons, initial, initial)
}

/// BFS with recursion.
fn explore(
  buttons: List(Button),
  all: dict.Dict(Int, Nil),
  frontier: dict.Dict(Int, Nil),
) -> dict.Dict(Int, Nil) {
  let next =
    frontier
    |> press_all(buttons)
    |> dict.filter(fn(value, _) { value <= 9999 && !dict.has_key(all, value) })

  case dict.is_empty(next) {
    // base case: no new node reached in this round.
    True -> all
    False -> explore(buttons, dict.merge(all, next), next)
  }
}

/// from all node in frontier, examine all possible button presses to get
/// all of the reachable nodes for the next layer.
fn press_all(
  frontier: dict.Dict(Int, Nil),
  buttons: List(Button),
) -> dict.Dict(Int, Nil) {
  buttons
  |> list.fold(dict.new(), fn(acc, button) {
    frontier
    |> dict.fold(acc, fn(acc, value, _) {
      let next = press(button, value)
      dict.insert(acc, next, Nil)
    })
  })
}
