defmodule JobOrchestrator.TopologicalSort do
  @moduledoc """
  Provides topological sorting functionality for tasks with dependencies.
  Uses Kahn's algorithm to detect cycles and produce a valid execution order.
  """

  alias JobOrchestrator.Task
  require Logger

  @type task_name :: String.t()
  @type dependency_graph :: %{task_name() => [task_name()]}
  @type in_degree_map :: %{task_name() => non_neg_integer()}

  @doc """
  Sorts a list of tasks based on their dependencies using topological sort.

  Returns `{:ok, sorted_tasks}` if the tasks can be sorted without cycles,
  or `{:error, reason}` if there are cycles or missing dependencies.

  ## Examples

      iex> tasks = [
      ...>   %Task{name: "task-1", command: "echo 1", requires: []},
      ...>   %Task{name: "task-2", command: "echo 2", requires: ["task-1"]}
      ...> ]
      iex> JobOrchestrator.TopologicalSort.sort(tasks)
      {:ok, [%Task{name: "task-1", ...}, %Task{name: "task-2", ...}]}
  """
  @spec sort([Task.t()]) :: {:ok, [Task.t()]} | {:error, String.t()}
  def sort([]), do: {:ok, []}

  def sort(tasks) when is_list(tasks) do
    Logger.debug("Starting topological sort for #{length(tasks)} tasks")

    with {:ok, task_map} <- build_task_map(tasks),
         :ok <- validate_dependencies(task_map),
         {:ok, sorted_names} <- kahn_sort(task_map) do
      sorted_tasks = Enum.map(sorted_names, &Map.fetch!(task_map, &1))
      Logger.debug("Topological sort completed successfully")
      {:ok, sorted_tasks}
    else
      {:error, reason} = error ->
        Logger.warning("Topological sort failed: #{reason}")
        error
    end
  end

  # Builds a map of task names to Task structs for quick lookup.
  @spec build_task_map([Task.t()]) :: {:ok, %{task_name() => Task.t()}} | {:error, String.t()}
  defp build_task_map(tasks) do
    task_map =
      tasks
      |> Enum.map(fn task -> {task.name, task} end)
      |> Enum.into(%{})

    duplicate_names = find_duplicate_names(tasks)

    if Enum.empty?(duplicate_names) do
      {:ok, task_map}
    else
      {:error, "Duplicate task names found: #{Enum.join(duplicate_names, ", ")}"}
    end
  end

  @spec find_duplicate_names([Task.t()]) :: [task_name()]
  defp find_duplicate_names(tasks) do
    tasks
    |> Enum.map(& &1.name)
    |> Enum.frequencies()
    |> Enum.filter(fn {_name, count} -> count > 1 end)
    |> Enum.map(fn {name, _count} -> name end)
  end

  # Validates that all task dependencies exist in the task map.
  @spec validate_dependencies(%{task_name() => Task.t()}) :: :ok | {:error, String.t()}
  defp validate_dependencies(task_map) do
    all_task_names = MapSet.new(Map.keys(task_map))

    missing_deps =
      task_map
      |> Enum.flat_map(fn {_name, task} ->
        task.requires
        |> Enum.reject(&MapSet.member?(all_task_names, &1))
        |> Enum.map(&{task.name, &1})
      end)

    if Enum.empty?(missing_deps) do
      :ok
    else
      error_msg =
        Enum.map_join(missing_deps, "; ", fn {task, dep} ->
          "Task '#{task}' depends on non-existent task '#{dep}'"
        end)

      {:error, error_msg}
    end
  end

  # Performs Kahn's algorithm for topological sorting.
  # This algorithm can detect cycles in the dependency graph.
  @spec kahn_sort(%{task_name() => Task.t()}) :: {:ok, [task_name()]} | {:error, String.t()}
  defp kahn_sort(task_map) do
    in_degrees = calculate_in_degrees(task_map)
    queue = :queue.from_list(find_zero_in_degree_tasks(in_degrees))

    kahn_sort_loop(task_map, in_degrees, queue, [])
  end

  @spec kahn_sort_loop(
          %{task_name() => Task.t()},
          in_degree_map(),
          :queue.queue(task_name()),
          [task_name()]
        ) :: {:ok, [task_name()]} | {:error, String.t()}
  defp kahn_sort_loop(task_map, in_degrees, queue, sorted) do
    case :queue.out(queue) do
      {{:value, task_name}, new_queue} ->
        task = Map.fetch!(task_map, task_name)
        new_sorted = [task_name | sorted]

        # Reduce in-degree for all tasks that depend on this one
        {new_in_degrees, new_queue_with_ready} =
          reduce_in_degrees_for_dependents(task_map, in_degrees, new_queue, task)

        kahn_sort_loop(task_map, new_in_degrees, new_queue_with_ready, new_sorted)

      {:empty, _queue} ->
        if length(sorted) == map_size(task_map) do
          {:ok, Enum.reverse(sorted)}
        else
          remaining_tasks = find_tasks_in_cycle(task_map, sorted)

          {:error,
           "Circular dependency detected involving tasks: #{Enum.join(remaining_tasks, ", ")}"}
        end
    end
  end

  @spec reduce_in_degrees_for_dependents(
          %{task_name() => Task.t()},
          in_degree_map(),
          :queue.queue(task_name()),
          Task.t()
        ) :: {in_degree_map(), :queue.queue(task_name())}
  defp reduce_in_degrees_for_dependents(task_map, in_degrees, queue, current_task) do
    dependents = find_dependents(task_map, current_task.name)

    Enum.reduce(dependents, {in_degrees, queue}, fn dependent_name, {acc_degrees, acc_queue} ->
      new_degree = Map.fetch!(acc_degrees, dependent_name) - 1
      updated_degrees = Map.put(acc_degrees, dependent_name, new_degree)

      updated_queue =
        if new_degree == 0 do
          :queue.in(dependent_name, acc_queue)
        else
          acc_queue
        end

      {updated_degrees, updated_queue}
    end)
  end

  # Calculates the in-degree (number of dependencies) for each task.
  @spec calculate_in_degrees(%{task_name() => Task.t()}) :: in_degree_map()
  defp calculate_in_degrees(task_map) do
    task_map
    |> Enum.map(fn {name, task} -> {name, length(task.requires)} end)
    |> Enum.into(%{})
  end

  # Finds all tasks with zero in-degree (no dependencies).
  @spec find_zero_in_degree_tasks(in_degree_map()) :: [task_name()]
  defp find_zero_in_degree_tasks(in_degrees) do
    in_degrees
    |> Enum.filter(fn {_name, degree} -> degree == 0 end)
    |> Enum.map(fn {name, _degree} -> name end)
  end

  # Finds all tasks that depend on the given task.
  @spec find_dependents(%{task_name() => Task.t()}, task_name()) :: [task_name()]
  defp find_dependents(task_map, task_name) do
    task_map
    |> Enum.filter(fn {_name, task} -> task_name in task.requires end)
    |> Enum.map(fn {name, _task} -> name end)
  end

  # Finds tasks that are part of a cycle (not included in the sorted list).
  @spec find_tasks_in_cycle(%{task_name() => Task.t()}, [task_name()]) :: [task_name()]
  defp find_tasks_in_cycle(task_map, sorted) do
    sorted_set = MapSet.new(sorted)

    task_map
    |> Map.keys()
    |> Enum.reject(&MapSet.member?(sorted_set, &1))
  end
end
