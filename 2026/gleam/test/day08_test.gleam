import day08

const input = "Seed: abcde
Password start: 60
Password length: 8
"

pub fn part1_example_test() {
  assert day08.part1(input) == "dceacbed"
}

pub fn part2_example_test() {
  assert day08.part2(input) == "edebcaac"
}
