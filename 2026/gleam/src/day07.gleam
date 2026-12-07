import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import simplifile

const day = "07"

const input_file = "day07_input.txt"

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> part1(input))
}

fn read_input() -> String {
  let input =
    input_file
    |> simplifile.read
  case input {
    Error(reason) -> panic as simplifile.describe_error(reason)
    Ok(value) -> value
  }
}

pub fn part1(input: String) -> String {
  let instructions = parse_input(input)

  let #(answer_x, answer_y) = traverse(instructions, "SHOVEL")
  int.to_string(answer_x) <> "," <> int.to_string(answer_y)
}

type Instructions =
  dict.Dict(String, Instruction)

type Instruction {
  Coordinate(x: Int, y: Int)
  Relative(dx: Int, dy: Int, from: String)
  Between(a: String, b: String)
}

fn parse_input(input: String) -> Instructions {
  input
  |> string.split("\n")
  |> list.filter(fn(line) { line != "" })
  |> list.fold(dict.new(), fn(acc, line) {
    let #(subject, instruction_raw) = must_split_once(line, " is ")

    let parsed_instruction = {
      // parse as Coordinate
      case string.split_once(instruction_raw, "at ") {
        Ok(#(_empty, coorinate_raw)) -> {
          let #(x, y) = must_split_once(coorinate_raw, ",")
          Coordinate(must_parse_int(x), must_parse_int(y))
        }
        // parse as Relative
        _ -> {
          case string.split_once(instruction_raw, " from ") {
            Ok(#(dxdy_raw, target)) -> {
              let #(dx, dy) = must_split_once(dxdy_raw, ",")
              Relative(must_parse_int(dx), must_parse_int(dy), target)
            }
            // parse as Between
            _ -> {
              case string.split_once(instruction_raw, "between ") {
                Ok(#(_empty, two_nodes_raw)) -> {
                  let #(a, b) = must_split_once(two_nodes_raw, " and ")
                  Between(a, b)
                }
                _ -> panic as { "instruction cannot be parsed: " <> line }
              }
            }
          }
        }
      }
    }

    acc |> dict.insert(subject, parsed_instruction)
  })
}

fn must_split_once(str: String, by: String) -> #(String, String) {
  case string.split_once(str, by) {
    Ok(result) -> result
    _ ->
      panic as { "must_split_once failed on '" <> str <> "' by '" <> by <> "'" }
  }
}

fn must_parse_int(str: String) -> Int {
  case int.parse(str) {
    Ok(x) -> x
    _ -> panic as { "must_parse_int failed on '" <> str <> "'" }
  }
}

fn traverse(instructions: Instructions, node: String) -> #(Int, Int) {
  case dict.get(instructions, node) {
    Ok(Coordinate(x, y)) -> #(x, y)
    Ok(Relative(dx, dy, from)) -> {
      let #(from_x, from_y) = traverse(instructions, from)
      #(from_x + dx, from_y + dy)
    }
    Ok(Between(a, b)) -> {
      let #(ax, ay) = traverse(instructions, a)
      let #(bx, by) = traverse(instructions, b)
      #({ ax + bx } / 2, { ay + by } / 2)
    }
    _ -> panic as { "traverse panic at node '" <> node <> "'" }
  }
}
