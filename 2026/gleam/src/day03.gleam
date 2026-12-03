import gleam/bool
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

const day = "03"

const input_file = "day03_input.txt"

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

type Trees {
  Trees(dict: dict.Dict(#(Int, Int), Bool), num_row: Int, num_col: Int)
}

/// parse input of map into list of indices of trees
fn parse_input(input: String) -> Trees {
  let map =
    input
    |> string.split("\n")

  let dict =
    map
    |> list.index_map(fn(row, i) -> List(#(Int, Int)) {
      row
      |> string.to_graphemes
      |> list.index_fold([], fn(acc, char, j) {
        case char {
          "#" -> [#(i, j)]
          _ -> []
        }
        |> list.append(acc)
      })
    })
    |> list.flatten
    |> list.map(fn(tree) { #(tree, True) })
    |> dict.from_list

  let num_row =
    map
    |> list.length
  let num_col =
    map
    |> list.first
    |> result.unwrap("")
    |> string.length

  Trees(dict, num_row, num_col)
}

pub fn part1(input: String) -> Int {
  let trees = parse_input(input)

  trees.dict
  |> dict.fold(0, fn(acc, key, _value_bool) -> Int {
    let #(i, j) = key
    acc + count_squares(trees, i, j, 1)
  })
}

// recursively count and return the occurrence of squares of size geq to `size`
fn count_squares(trees: Trees, i: Int, j: Int, size: Int) -> Int {
  let ni = i + size
  let nj = j + size
  use <- bool.guard(ni >= trees.num_row, 0)
  use <- bool.guard(nj >= trees.num_col, 0)

  let is_square =
    [
      #(i, j),
      #(ni, j),
      #(i, nj),
      #(ni, nj),
    ]
    |> list.all(fn(index) -> Bool {
      trees.dict
      |> dict.get(index)
      |> result.unwrap(False)
    })

  case is_square {
    True -> 1
    _ -> 0
  }
  |> int.add(count_squares(trees, i, j, size + 1))
}

pub fn part2(input: String) -> Int {
  let trees = parse_input(input)

  trees.dict
  |> dict.fold(0, fn(acc, key, _value_bool) -> Int {
    let #(i, j) = key

    trees.dict
    |> dict.fold(0, fn(acc_inner, key_inner, _value_bool) -> Int {
      let #(ii, jj) = key_inner

      // check pointing to the same tree
      use <- bool.guard(i == ii && j == jj, acc_inner + 0)

      let di = ii - i
      let dj = jj - j
      let is_square =
        [
          #(i, j),
          #(i + di, j + dj),
          #(i + dj, j - di),
          #(i + dj + di, j + dj - di),
        ]
        |> list.all(fn(index) -> Bool {
          trees.dict
          |> dict.get(index)
          |> result.unwrap(False)
        })

      case is_square {
        True -> 1
        _ -> 0
      }
      |> int.add(acc_inner)
    })
    |> int.add(acc)
  })
  |> int.divide(4)
  |> result.unwrap(-999)
}
