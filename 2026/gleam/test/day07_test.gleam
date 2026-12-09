import day07

const input = "A is at 10606,13707
B is +17,-161 from A
C is -91,+60 from D
E is at 10379,13888
G is +0,-0 from H
SHOVEL is between F and C
F is at 9960,13817
D is between E and B
"

pub fn part1_example_test() {
  assert day07.part1(input) == "10185,13797"
}

const input_with_x = input <> "X is between F and C\n"

pub fn part2_example_test() {
  assert day07.part2(input_with_x) == "10185,13797"
}
