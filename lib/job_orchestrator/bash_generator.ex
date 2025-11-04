defmodule JobOrchestrator.BashGenerator do
  @moduledoc """
  Generates bash scripts from sorted tasks.
  """

  alias JobOrchestrator.Task

  @shebang "#!/usr/bin/env bash"

  @doc """
  Generates a bash script from a list of sorted tasks.

  ## Examples

      iex> tasks = [
      ...>   %Task{name: "task-1", command: "echo hello", requires: []},
      ...>   %Task{name: "task-2", command: "echo world", requires: ["task-1"]}
      ...> ]
      iex> JobOrchestrator.BashGenerator.generate(tasks)
      "#!/usr/bin/env bash\\necho hello\\necho world"
  """
  @spec generate([Task.t()]) :: String.t()
  def generate([]), do: @shebang

  def generate(tasks) when is_list(tasks) do
    commands = Enum.map_join(tasks, "\n", & &1.command)
    "#{@shebang}\n#{commands}"
  end
end
