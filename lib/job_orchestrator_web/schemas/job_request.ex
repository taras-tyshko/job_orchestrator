defmodule JobOrchestratorWeb.Schemas.JobRequest do
  @moduledoc """
  OpenAPI schema for Job request.
  """

  require OpenApiSpex
  alias JobOrchestratorWeb.Schemas.TaskSchema
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "JobRequest",
    description: "Request containing a list of tasks to be sorted and executed",
    type: :object,
    properties: %{
      tasks: %Schema{
        type: :array,
        description: "List of tasks to be processed",
        items: TaskSchema,
        minItems: 1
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
          "name" => "task-2",
          "command" => "cat /tmp/file1",
          "requires" => ["task-3"]
        },
        %{
          "name" => "task-3",
          "command" => "echo 'Hello World!' > /tmp/file1",
          "requires" => ["task-1"]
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
