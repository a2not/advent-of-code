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
  io.println("day " <> day <> " part 2: " <> part2(input))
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

pub fn part2(input: String) -> String {
  let instructions = parse_all_instructions(input)
  let smt = to_smt_lib(instructions)
  let path = z3_temp_path()

  let assert Ok(Nil) = simplifile.write(to: path, contents: smt)
  let output = os_cmd("z3 " <> path <> " 2>&1")
  let _ = simplifile.delete_file(at: path)

  let #(answer_x, answer_y) = parse_z3_model(output)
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
  |> parse_all_instructions
  |> dict.from_list
}

fn parse_all_instructions(input: String) -> List(#(String, Instruction)) {
  input
  |> string.split("\n")
  |> list.filter(fn(line) { line != "" })
  |> list.map(fn(line) {
    let #(subject, instruction_raw) = must_split_once(line, " is ")
    #(subject, parse_instruction(instruction_raw, line))
  })
}

fn parse_instruction(instruction_raw: String, line: String) -> Instruction {
  // parse as Coordinate
  case string.split_once(instruction_raw, "at ") {
    Ok(#(_empty, coordinate_raw)) -> {
      let #(x, y) = must_split_once(coordinate_raw, ",")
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

fn to_smt_lib(instructions: List(#(String, Instruction))) -> String {
  let names =
    instructions
    |> list.fold(dict.new(), fn(acc, pair) {
      let #(subject, instruction) = pair
      let acc = acc |> dict.insert(subject, Nil)
      case instruction {
        Coordinate(_, _) -> acc
        Relative(_, _, from) -> acc |> dict.insert(from, Nil)
        Between(a, b) -> acc |> dict.insert(a, Nil) |> dict.insert(b, Nil)
      }
    })
    |> dict.keys
    |> list.sort(string.compare)

  let declarations =
    names
    |> list.flat_map(fn(name) {
      [
        "(declare-const " <> name <> "_x Real)",
        "(declare-const " <> name <> "_y Real)",
      ]
    })

  let assertions =
    instructions
    |> list.flat_map(fn(pair) {
      let #(subject, instruction) = pair
      case instruction {
        Coordinate(x, y) -> [
          "(assert (= " <> subject <> "_x " <> int.to_string(x) <> "))",
          "(assert (= " <> subject <> "_y " <> int.to_string(y) <> "))",
        ]
        Relative(dx, dy, from) -> [
          "(assert (= "
            <> subject
            <> "_x (+ "
            <> from
            <> "_x "
            <> int.to_string(dx)
            <> ")))",
          "(assert (= "
            <> subject
            <> "_y (+ "
            <> from
            <> "_y "
            <> int.to_string(dy)
            <> ")))",
        ]
        Between(a, b) -> [
          "(assert (= (* 2 "
            <> subject
            <> "_x) (+ "
            <> a
            <> "_x "
            <> b
            <> "_x)))",
          "(assert (= (* 2 "
            <> subject
            <> "_y) (+ "
            <> a
            <> "_y "
            <> b
            <> "_y)))",
        ]
      }
    })

  declarations
  |> list.append(assertions)
  |> list.append(["(check-sat)", "(get-value (X_x X_y))"])
  |> string.join("\n")
}

fn parse_z3_model(output: String) -> #(Int, Int) {
  let status =
    output
    |> string.split("\n")
    |> list.map(string.trim)
    |> list.find(fn(line) { line != "" })

  case status {
    Ok("sat") -> Nil
    Ok(other) -> panic as { "z3 failed with '" <> other <> "':\n" <> output }
    Error(_) -> panic as "z3 produced no output"
  }

  #(
    z3_value(output, "X_x") |> parse_z3_int,
    z3_value(output, "X_y") |> parse_z3_int,
  )
}

fn z3_value(output: String, name: String) -> String {
  case string.split_once(output, name <> " ") {
    Ok(#(_before, after)) ->
      case list.first(string.split(after, ")")) {
        Ok(value) -> string.trim(value)
        Error(_) -> panic as { "z3 value missing for " <> name }
      }
    Error(_) -> panic as { "z3 value missing for " <> name <> ":\n" <> output }
  }
}

fn parse_z3_int(raw: String) -> Int {
  let raw = string.trim(raw)
  case string.starts_with(raw, "(- ") {
    True ->
      raw
      |> string.drop_start(3)
      |> strip_decimal
      |> must_parse_int
      |> int.negate
    False -> raw |> strip_decimal |> must_parse_int
  }
}

fn strip_decimal(raw: String) -> String {
  case string.split_once(raw, ".") {
    Ok(#(whole, _fraction)) -> whole
    Error(_) -> raw
  }
}

fn z3_temp_path() -> String {
  let pid = getpid() |> list_to_binary
  let unique = unique_integer() |> int.to_string
  "/tmp/day07_" <> pid <> "_" <> unique <> ".smt2"
}

fn os_cmd(command: String) -> String {
  command
  |> binary_to_list
  |> os_cmd_chars
  |> list_to_binary
}

@external(erlang, "os", "cmd")
fn os_cmd_chars(command: List(Int)) -> List(Int)

@external(erlang, "erlang", "binary_to_list")
fn binary_to_list(string: String) -> List(Int)

@external(erlang, "erlang", "list_to_binary")
fn list_to_binary(chars: List(Int)) -> String

@external(erlang, "os", "getpid")
fn getpid() -> List(Int)

@external(erlang, "erlang", "unique_integer")
fn unique_integer() -> Int
