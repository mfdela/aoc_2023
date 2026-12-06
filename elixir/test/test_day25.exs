defmodule Aoc2023Test.Day25 do
  use ExUnit.Case

  test "day25_part1_ex" do
    assert Aoc2023.Day25.part1(:ex1) == 54
  end

  test "day25_part1" do
    assert Aoc2023.Day25.part1(:input) == 525_264
  end

  # Part two is the calendar's free star, so there is no computation to assert.
end
