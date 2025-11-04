defmodule JobOrchestratorWeb.Schemas.JobResponse do
  @moduledoc """
  OpenAPI schema for Job response.
  """

  require OpenApiSpex
  alias JobOrchestratorWeb.Schemas.TaskSchema
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "JobResponse",
    description: "Response containing sorted tasks in execution order",
    type: :object,
    properties: %{
      tasks: %Schema{
        type: :array,
        description: "Sorted list of tasks in execution order",
        items: TaskSchema
      }
    },
    required: [:tasks],
    example: %{
      "tasks" => [
        %{
          "name" => "task-1",
          "command" => "touch /tmp/file1"
        },
        %{
          "name" => "task-3",
          "command" => "echo 'Hello World!' > /tmp/file1",
          "requires" => ["task-1"]
        },
        %{
          "name" => "task-2",
          "command" => "cat /tmp/file1",
          "requires" => ["task-3"]
        },
        %{
          "name" => "task-4",
          "command" => "rm /tmp/file1",
          "requires" => ["task-2", "task-3"]
        }
      ]
    }
  })
end
