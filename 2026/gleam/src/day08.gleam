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
  // io.println("day " <> day <> " part 2: " <> part2(input))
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
  let Input(seed, pstart, plength) = parse_input(input)

  list.range(0, plength - 1)
  |> list.map(fn(i) {
    let res = find_letter(seed, { pstart - 1 } + i)
    res
  })
  |> string.join("")
}

fn find_letter(seed: String, index: Int) -> String {
  let seed_len = string.length(seed)
  // base case: if index already inside seed, return it.
  case index < seed_len {
    True -> {
      string.slice(seed, index, 1)
    }
    False -> {
      // n-th round
      // find minimum n s.t.
      // (index+1) - seed_len <= n(n+1)/2
      let #(round, position) =
        list.range(0, index)
        |> list.fold_until(#(0, 0), fn(acc, n) {
          let index_after_seed = { index + 1 } - seed_len
          let length_after_seed_on_round_n = n * { n + 1 } / 2
          case index_after_seed > length_after_seed_on_round_n {
            True ->
              list.Continue(#(
                n + 1,
                index_after_seed - length_after_seed_on_round_n - 1,
              ))
            False -> list.Stop(acc)
          }
        })

      // n-th round starts from sequence[n-1:n+n-1] (n letters.)
      find_letter(seed, round - 1 + { round - 1 - position })
    }
  }
}
