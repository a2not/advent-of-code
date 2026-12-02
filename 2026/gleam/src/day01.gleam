import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/order
import gleam/result
import gleam/string
import simplifile

const day = "01"

const input_file = "day01_input.txt"

pub fn main() -> Nil {
  let input = read_input()
  io.println("day " <> day <> " part 1: " <> int.to_string(part1(input)))
  io.println("day " <> day <> " part 2: " <> int.to_string(part2(input)))
}

// The input is read at runtime. A missing file yields an empty input so the
// program still runs before the puzzle input has been saved.
fn read_input() -> String {
  input_file
  |> simplifile.read
  |> result.unwrap("")
}

// part1 multiplies the three IDs that appear most often.
pub fn part1(input: String) -> Int {
  product_of_common(input, 3, Most)
}

// part2 multiplies the three IDs that appear least often.
pub fn part2(input: String) -> Int {
  product_of_common(input, 3, Least)
}

type Common {
  Most
  Least
}

// product_of_common counts how often each ID appears and multiplies the IDs
// with the n highest (or lowest) counts.
fn product_of_common(input: String, n: Int, common: Common) -> Int {
  let entries = count_ids(input)

  case list.length(entries) < n {
    True -> 0
    False -> {
      let sorted = case common {
        Most -> list.sort(entries, by_most_common)
        Least -> list.sort(entries, by_least_common)
      }

      sorted
      |> list.take(n)
      |> list.map(fn(entry) {
        let #(id, _count) = entry
        id
      })
      |> int.product
    }
  }
}

// count_ids builds one entry per distinct ID. Ties are broken by ID so the
// result does not depend on map iteration order.
fn count_ids(input: String) -> List(#(Int, Int)) {
  input
  |> parse_ids
  |> list.fold(dict.new(), fn(counts, id) {
    dict.upsert(counts, id, fn(count) { option.unwrap(count, 0) + 1 })
  })
  |> dict.to_list
}

fn parse_ids(input: String) -> List(Int) {
  input
  |> string.split("\n")
  |> list.filter_map(fn(line) { line |> string.trim |> int.parse })
}

fn by_most_common(a: #(Int, Int), b: #(Int, Int)) -> order.Order {
  let #(a_id, a_count) = a
  let #(b_id, b_count) = b

  case int.compare(b_count, a_count) {
    order.Eq -> int.compare(a_id, b_id)
    other -> other
  }
}

fn by_least_common(a: #(Int, Int), b: #(Int, Int)) -> order.Order {
  let #(a_id, a_count) = a
  let #(b_id, b_count) = b

  case int.compare(a_count, b_count) {
    order.Eq -> int.compare(a_id, b_id)
    other -> other
  }
}
