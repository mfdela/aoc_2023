defmodule Aoc2023Test.Day5 do
  use ExUnit.Case

  test "day5_part1_ex" do
    assert Aoc2023.Day5.part1(:ex1) == 35
  end

  test "day5_part1" do
    assert Aoc2023.Day5.part1(:input) == 486_613_012
  end

  test "day5_part2_ex" do
    assert Aoc2023.Day5.part2(:ex2) == 46
  end

  test "day5_part2" do
    assert Aoc2023.Day5.part2(:input) == 56_931_769
  end
end
