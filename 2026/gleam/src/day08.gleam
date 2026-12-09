import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

const day = "08"

const input_file = "day08_input.txt"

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

type Input {
  Input(seed: String, password_start: Int, password_length: Int)
}

fn parse_input(input: String) -> Input {
  let lines = string.split(input, "\n") |> list.map(string.trim)
  let seed = case list.first(lines) {
    Ok(seed_raw) -> {
      case string.split_once(seed_raw, "Seed: ") {
        Ok(#(_empty, seed)) -> seed
        _ -> panic as "invalid format for seed"
      }
    }
    _ -> panic as "input too short"
  }

  let lines = list.drop(lines, 1)
  let password_start = case list.first(lines) {
    Ok(password_start_raw) -> {
      let ps_str = case
        string.split_once(password_start_raw, "Password start: ")
      {
        Ok(#(_empty, ps)) -> ps
        _ -> panic as "invalid format for password_start"
      }
      case int.parse(ps_str) {
        Ok(num) -> num
        _ -> panic as "password_start parse failed"
      }
    }
    _ -> panic as "input too short"
  }

  let lines = list.drop(lines, 1)
  let password_length = case list.first(lines) {
    Ok(password_length_raw) -> {
      let pl_str = case
        string.split_once(password_length_raw, "Password length: ")
      {
        Ok(#(_empty, pl)) -> pl
        _ -> panic as "invalid format for password_length"
      }
      case int.parse(pl_str) {
        Ok(num) -> num
        _ -> panic as "password_length parse failed"
      }
    }
    _ -> panic as "input too short"
  }
  Input(seed, password_start, password_length)
}

pub fn part1(input: String) -> String {
  let input = parse_input(input)

  solve(input)
}

pub fn part2(input: String) -> String {
  let Input(seed, pstart, plength) = parse_input(input)

  solve(Input(seed, pstart + 100_000_000_000_000, plength))
}

fn solve(input: Input) {
  let Input(seed, pstart, plength) = input

  list.range(0, plength - 1)
  |> list.map(fn(i) {
    let res = find_letter(seed, { pstart - 1 } + i)
    res
  })
  |> string.join("")
}

fn find_letter(seed: String, index: Int) -> String {
  let seed_len = string.length(seed)
  case index < seed_len {
    True -> {
      // base case: if index already inside seed, return it.
      string.slice(seed, index, 1)
    }
    False -> {
      // n-th round
      // find minimum n s.t.
      // (index+1) - seed_len <= n(n+1)/2
      let index_after_seed = { index + 1 } - seed_len
      let round_guess = case int.square_root(2 * index_after_seed) {
        Ok(f) -> int.max(1, float.truncate(f))
        _ -> panic as "sqrt failed"
      }
      let round = case
        list.range(-2, 5)
        |> list.map(fn(dn) { round_guess + dn })
        |> list.filter(fn(n) { n >= 0 })
        |> list.find(fn(n) { index_after_seed <= n * { n + 1 } / 2 })
      {
        Ok(n) -> n
        _ -> panic as { "cannot find round for index " <> int.to_string(index) }
      }
      // 0-based index in n-th round only.
      let position = index_after_seed - round * { round - 1 } / 2 - 1

      // now the letter at "index" is the same letter in "position"-th letter in "round"-th round
      // n-th round starts from sequence[n-1:2n-1] (n letters.) and reversed.
      find_letter(seed, round - 1 + { round - 1 - position })
    }
  }
}
