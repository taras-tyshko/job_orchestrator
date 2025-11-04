defmodule JobOrchestrator.Jobs do
  @moduledoc """
  Main business logic for processing job requests with tasks.
  Validates, sorts, and formats tasks according to their dependencies.
  """

  alias JobOrchestrator.BashGenerator
  alias JobOrchestrator.Task
  alias JobOrchestrator.TopologicalSort
  require Logger

  @doc """
  Processes a job request by sorting tasks and returning them in execution order.

  ## Parameters

    - `tasks_data` - A list of task maps from the request

  ## Returns

    - `{:ok, sorted_tasks}` - Successfully sorted tasks
    - `{:error, reason}` - Validation or sorting error

  ## Examples

      iex> tasks_data = [
      ...>   %{"name" => "task-1", "command" => "echo hello"},
      ...>   %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]}
      ...> ]
      iex> JobOrchestrator.Jobs.process(tasks_data)
      {:ok, [%Task{name: "task-1", ...}, %Task{name: "task-2", ...}]}
  """
  @spec process([map()]) :: {:ok, [Task.t()]} | {:error, String.t()}
  def process([]), do: {:error, "No tasks provided"}

  def process(tasks_data) when is_list(tasks_data) do
    Logger.info("Processing job with #{length(tasks_data)} tasks")

    with {:ok, tasks} <- parse_tasks(tasks_data),
         {:ok, sorted_tasks} <- TopologicalSort.sort(tasks) do
      Logger.info("Job processing completed successfully")
      {:ok, sorted_tasks}
    else
      {:error, reason} = error ->
        Logger.warning("Job processing failed: #{reason}")
        error
    end
  end

  def process(_), do: {:error, "Tasks must be a list"}

  @doc """
  Processes a job request and returns a bash script.

  ## Parameters

    - `tasks_data` - A list of task maps from the request

  ## Returns

    - `{:ok, bash_script}` - Successfully generated bash script
    - `{:error, reason}` - Validation or sorting error

  ## Examples

      iex> tasks_data = [%{"name" => "task-1", "command" => "echo hello"}]
      iex> JobOrchestrator.Jobs.process_as_bash(tasks_data)
      {:ok, "#!/usr/bin/env bash\\necho hello"}
  """
  @spec process_as_bash([map()]) :: {:ok, String.t()} | {:error, String.t()}
  def process_as_bash(tasks_data) do
    case process(tasks_data) do
      {:ok, sorted_tasks} ->
        bash_script = BashGenerator.generate(sorted_tasks)
        {:ok, bash_script}

      {:error, _reason} = error ->
        error
    end
  end

  # Parses raw task data into Task structs.
  @spec parse_tasks([map()]) :: {:ok, [Task.t()]} | {:error, String.t()}
  defp parse_tasks(tasks_data) do
    tasks_data
    |> Enum.with_index(1)
    |> Enum.reduce_while({:ok, []}, fn {task_data, index}, {:ok, acc} ->
      case Task.new(task_data) do
        {:ok, task} ->
          {:cont, {:ok, [task | acc]}}

        {:error, reason} ->
          {:halt, {:error, "Task at position #{index}: #{reason}"}}
      end
    end)
    |> case do
      {:ok, tasks} -> {:ok, Enum.reverse(tasks)}
      error -> error
    end
  end
end
