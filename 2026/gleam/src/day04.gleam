import gleam/bool
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

const day = "04"

const input_file = "day04_input.txt"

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

fn parse_input(input: String) -> List(String) {
  input
  |> string.split("\n")
}

pub fn part1(input: String) -> Int {
  let barcodes = parse_input(input)

  barcodes
  |> list.fold(0, fn(acc, barcode) { acc + solve_for(barcode) })
}

pub fn part2(input: String) -> Int {
  let barcode = input |> string.replace("\n", "")
  solve_for(barcode)
}

// red (r), orange (o), yellow (y), green (g), blue (b), and violet (v).
type Color {
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
  // unknown represented by "?"
  Unknown
}

fn color(char: String) -> Color {
  case char {
    "r" -> Red
    "o" -> Orange
    "y" -> Yellow
    "g" -> Green
    "b" -> Blue
    "v" -> Violet
    "?" -> Unknown
    _ -> Unknown
  }
}

fn solve_for(barcode: String) -> Int {
  let sequence = barcode |> string.to_graphemes |> list.map(color)
  minimum_valid_instruction_length(sequence, list.length(sequence), 1)
}

fn minimum_valid_instruction_length(
  barcode: List(Color),
  n: Int,
  length: Int,
) -> Int {
  // the maximum possible answer for minimum valid length is at most N.
  use <- bool.guard(length >= n, n)

  let #(_memo, is_valid) =
    barcode
    |> list.index_fold(#(dict.new(), True), fn(acc, current_color, i) {
      let #(memo, is_valid) = acc
      // skip if it's already known to be invalid
      use <- bool.guard(is_valid |> bool.negate, acc)

      let j = case int.modulo(i, length) {
        Ok(n) -> n
        _ -> panic as "modulo failed"
      }

      let fixed_color =
        memo
        |> dict.get(j)
        |> result.unwrap(Unknown)

      let resolved_color = case fixed_color, current_color {
        fc, Unknown -> Ok(fc)
        Unknown, cc -> Ok(cc)
        fc, cc if fc == cc -> Ok(fc)
        _, _ -> Error(Nil)
      }

      case resolved_color {
        Ok(rc) -> {
          let new_memo = memo |> dict.insert(j, rc)
          #(new_memo, is_valid)
        }
        Error(Nil) -> {
          #(memo, False)
        }
      }
    })

  use <- bool.guard(is_valid, length)

  minimum_valid_instruction_length(barcode, n, length + 1)
}
