defmodule JobOrchestrator.Task do
  @moduledoc """
  Represents a single task with a name, command, and optional dependencies.
  """

  @enforce_keys [:name, :command]
  defstruct [:name, :command, requires: []]

  @type t :: %__MODULE__{
          name: String.t(),
          command: String.t(),
          requires: [String.t()]
        }

  @doc """
  Creates a new Task struct from a map.

  ## Examples

      iex> JobOrchestrator.Task.new(%{"name" => "task-1", "command" => "echo hello"})
      {:ok, %JobOrchestrator.Task{name: "task-1", command: "echo hello", requires: []}}

      iex> JobOrchestrator.Task.new(%{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]})
      {:ok, %JobOrchestrator.Task{name: "task-2", command: "echo world", requires: ["task-1"]}}
  """
  @spec new(map()) :: {:ok, t()} | {:error, String.t()}
  def new(%{"name" => name, "command" => command} = params)
      when is_binary(name) and is_binary(command) do
    requires = Map.get(params, "requires", [])

    cond do
      String.trim(name) == "" ->
        {:error, "Task name cannot be empty"}

      String.trim(command) == "" ->
        {:error, "Task command cannot be empty"}

      not is_list(requires) ->
        {:error, "Task requires must be a list"}

      not Enum.all?(requires, &is_binary/1) ->
        {:error, "All task dependencies must be strings"}

      true ->
        {:ok, %__MODULE__{name: name, command: command, requires: requires}}
    end
  end

  def new(_params) do
    {:error, "Task must have 'name' and 'command' fields"}
  end

  @doc """
  Converts a Task struct to a map suitable for JSON encoding.
  """
  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{name: name, command: command, requires: []}),
    do: %{"name" => name, "command" => command}

  def to_map(%__MODULE__{name: name, command: command, requires: requires}),
    do: %{"name" => name, "command" => command, "requires" => requires}
end
