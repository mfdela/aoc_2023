defmodule Aoc2023.Day5 do
  @moduledoc """
  Day 5: If You Give A Seed A Fertilizer.

  Both parts walk seed numbers through the seven almanac maps and report the
  lowest location reached. Part 2 turns ten seeds into ten *ranges* spanning
  about two billion values, so nothing is enumerated: a range is carried
  through each map as a whole and only split where it straddles the edge of a
  mapping rule. Part 1 is the same algorithm fed single-value ranges.
  """

  def part1(part \\ :ex1) do
    Aoc2023.day_from_module(__MODULE__)
    |> Aoc2023.read_input(part)
    |> process()
    |> lowest_location(&singletons/1)
  end

  def part2(part \\ :ex2) do
    Aoc2023.day_from_module(__MODULE__)
    |> Aoc2023.read_input(part)
    |> process()
    |> lowest_location(&pairs/1)
  end

  @doc """
  Splits the almanac into the seed numbers and the ordered list of maps.

  Each rule becomes `{source_lo, source_hi, delta}` - inclusive bounds plus the
  shift to apply - which is cheaper to test and to apply than the puzzle's
  `destination source length` triples.
  """
  def process([seeds | rest]) do
    {numbers(seeds), maps(rest)}
  end

  defp maps(lines) do
    lines
    |> Enum.reduce([], fn line, acc ->
      if String.contains?(line, "map:") do
        [[] | acc]
      else
        [current | done] = acc
        [[rule(line) | current] | done]
      end
    end)
    |> Enum.reverse()
  end

  defp rule(line) do
    [destination, source, length] = numbers(line)
    {source, source + length - 1, destination - source}
  end

  defp numbers(line) do
    Regex.scan(~r/\d+/, line) |> Enum.map(fn [n] -> String.to_integer(n) end)
  end

  # Part 1 reads the seed line as individual values.
  defp singletons(seeds), do: Enum.map(seeds, &{&1, &1})

  # Part 2 reads it as `start length` pairs.
  defp pairs(seeds) do
    seeds
    |> Enum.chunk_every(2)
    |> Enum.map(fn [start, length] -> {start, start + length - 1} end)
  end

  defp lowest_location({seeds, maps}, as_ranges) do
    maps
    |> Enum.reduce(as_ranges.(seeds), &convert(&2, &1))
    |> Enum.map(fn {lo, _hi} -> lo end)
    |> Enum.min()
  end

  defp convert(ranges, rules), do: Enum.flat_map(ranges, &convert_range(&1, rules))

  # A range meets at most one rule at its lower edge; the overlap is shifted and
  # the leftovers on either side are re-tested against every rule, so a range
  # spanning several rules is split as many times as it needs. Anything no rule
  # covers maps to itself.
  defp convert_range({lo, hi}, rules) do
    case Enum.find(rules, fn {source_lo, source_hi, _} -> lo <= source_hi and source_lo <= hi end) do
      nil ->
        [{lo, hi}]

      {source_lo, source_hi, delta} ->
        overlap_lo = max(lo, source_lo)
        overlap_hi = min(hi, source_hi)

        [{overlap_lo + delta, overlap_hi + delta}] ++
          leftover({lo, overlap_lo - 1}, rules) ++
          leftover({overlap_hi + 1, hi}, rules)
    end
  end

  defp leftover({lo, hi}, _rules) when lo > hi, do: []
  defp leftover(range, rules), do: convert_range(range, rules)
end
