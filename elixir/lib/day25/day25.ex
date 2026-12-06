defmodule Aoc2023.Day25 do
  @moduledoc """
  Day 25: Snowverload.

  The wiring diagram is one connected component that three wires hold together,
  so the puzzle is a global minimum cut known in advance to be of size 3.

  Rather than guess at edges, this finds the cut by max-flow / min-cut: give
  every wire unit capacity in both directions and push flow from one component
  to another. Edmonds-Karp finds at most 3 augmenting paths exactly when the two
  components sit on opposite sides of the cut, and once the flow saturates, the
  nodes still reachable through residual capacity *are* one side of the cut.
  A sink on the same side needs 4 or more paths, so searching stops early and
  moves on. Candidates are tried farthest-first, since the far side of a
  3-wire bottleneck is where the distant nodes live.
  """

  # The puzzle states the answer is reached by cutting exactly three wires.
  @cut_size 3

  def part1(part \\ :ex1) do
    Aoc2023.day_from_module(__MODULE__)
    |> Aoc2023.read_input(part)
    |> process()
    |> split_product()
  end

  @doc """
  Day 25 part two is the free star: it is awarded for holding every other star
  in the calendar and has no puzzle of its own, so there is nothing to compute.
  """
  def part2(part \\ :ex2), do: part

  @doc """
  Builds an undirected adjacency map. Wires appear once in the input but a
  component can be named on either side of a colon, so each wire is recorded
  from both ends.
  """
  def process(lines) do
    for line <- lines, reduce: %{} do
      graph ->
        [component | peers] = String.split(line, [":", " "], trim: true)

        Enum.reduce(peers, graph, fn peer, acc ->
          acc
          |> Map.update(component, MapSet.new([peer]), &MapSet.put(&1, peer))
          |> Map.update(peer, MapSet.new([component]), &MapSet.put(&1, component))
        end)
    end
  end

  def split_product(graph) do
    source = graph |> Map.keys() |> Enum.min()
    side = cut_side(graph, source, candidates(graph, source))
    MapSet.size(side) * (map_size(graph) - MapSet.size(side))
  end

  # Try sinks until one is only @cut_size away in flow terms: that proves it
  # lies across the three wires.
  defp cut_side(graph, source, [sink | rest]) do
    case max_flow(graph, source, sink) do
      {@cut_size, flow} -> reachable(graph, flow, source)
      _ -> cut_side(graph, source, rest)
    end
  end

  defp max_flow(graph, source, sink, sent \\ 0, flow \\ %{})

  # More than three paths means the sink is on our own side of the cut.
  defp max_flow(_graph, _source, _sink, sent, _flow) when sent > @cut_size, do: :same_side

  defp max_flow(graph, source, sink, sent, flow) do
    case augmenting_path(graph, flow, source, sink) do
      nil -> {sent, flow}
      path -> max_flow(graph, source, sink, sent + 1, push(flow, path))
    end
  end

  # Breadth-first search over arcs that still have residual capacity.
  defp augmenting_path(graph, flow, source, sink) do
    walk(graph, flow, sink, :queue.in(source, :queue.new()), %{source => nil})
  end

  defp walk(graph, flow, sink, queue, seen) do
    case :queue.out(queue) do
      {:empty, _} ->
        nil

      {{:value, ^sink}, _} ->
        trace(seen, sink, [])

      {{:value, component}, rest} ->
        {queue, seen} =
          graph
          |> Map.fetch!(component)
          |> Enum.reduce({rest, seen}, fn peer, {queue, seen} ->
            if Map.has_key?(seen, peer) or residual(flow, component, peer) == 0 do
              {queue, seen}
            else
              {:queue.in(peer, queue), Map.put(seen, peer, component)}
            end
          end)

        walk(graph, flow, sink, queue, seen)
    end
  end

  defp trace(seen, component, path) do
    case Map.fetch!(seen, component) do
      nil -> [component | path]
      previous -> trace(seen, previous, [component | path])
    end
  end

  # Unit capacity each way, so an arc is open unless flow already runs along it.
  # Flow is kept antisymmetric, which is what lets a later path cancel an
  # earlier one and makes Edmonds-Karp correct rather than merely greedy.
  defp residual(flow, from, to), do: 1 - Map.get(flow, {from, to}, 0)

  defp push(flow, path) do
    path
    |> Enum.zip(tl(path))
    |> Enum.reduce(flow, fn {from, to}, acc ->
      acc
      |> Map.update({from, to}, 1, &(&1 + 1))
      |> Map.update({to, from}, -1, &(&1 - 1))
    end)
  end

  defp reachable(graph, flow, source) do
    sweep(graph, flow, [source], MapSet.new([source]))
  end

  defp sweep(_graph, _flow, [], side), do: side

  defp sweep(graph, flow, frontier, side) do
    next =
      frontier
      |> Enum.flat_map(fn component ->
        graph
        |> Map.fetch!(component)
        |> Enum.filter(&(residual(flow, component, &1) > 0))
      end)
      |> Enum.uniq()
      |> Enum.reject(&MapSet.member?(side, &1))

    sweep(graph, flow, next, Enum.reduce(next, side, &MapSet.put(&2, &1)))
  end

  # Farthest-first: the opposite side of the cut is usually several hops away,
  # so this normally succeeds on the first sink tried.
  defp candidates(graph, source) do
    distances = distances(graph, [source], %{source => 0}, 1)

    distances
    |> Map.delete(source)
    |> Enum.sort_by(fn {_component, distance} -> -distance end)
    |> Enum.map(fn {component, _distance} -> component end)
  end

  defp distances(_graph, [], distances, _depth), do: distances

  defp distances(graph, frontier, distances, depth) do
    next =
      frontier
      |> Enum.flat_map(&MapSet.to_list(Map.fetch!(graph, &1)))
      |> Enum.uniq()
      |> Enum.reject(&Map.has_key?(distances, &1))

    distances(graph, next, Enum.reduce(next, distances, &Map.put(&2, &1, depth)), depth + 1)
  end
end
