defmodule JobOrchestratorWeb.Schemas.TaskSchema do
  @moduledoc """
  OpenAPI schema for a Task.
  """

  require OpenApiSpex
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "Task",
    description: "A task with a name, command, and optional dependencies",
    type: :object,
    properties: %{
      name: %Schema{
        type: :string,
        description: "Unique task identifier",
        example: "task-1"
      },
      command: %Schema{
        type: :string,
        description: "Shell command to execute",
        example: "echo 'Hello World!'"
      },
      requires: %Schema{
        type: :array,
        description: "List of task names that must be executed before this task",
        items: %Schema{type: :string},
        example: ["task-1", "task-2"]
      }
    },
    required: [:name, :command],
    example: %{
      "name" => "task-1",
      "command" => "touch /tmp/file1"
    }
  })
end
