import day02
import gleam/list

pub fn part1_example_test() {
  let programs = ["obbvb", "roygbv", "vbgyor", "vvvvvv"]
  let answers = [16, 11, 30, 35]

  list.map2(programs, answers, fn(program, answer) {
    assert day02.part1(program) == answer
  })
}

pub fn part2_example_test() {
  let programs = ["rybryb", "vrvbvg", "groovyyoyo", "roygbvroygbvroygbv"]
  let answers = [32, 33, 55, 103]

  list.map2(programs, answers, fn(program, answer) {
    assert day02.part2(program) == answer
  })
}
