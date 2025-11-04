defmodule JobOrchestratorWeb.Schemas.ErrorResponse do
  @moduledoc """
  OpenAPI schema for error responses.
  """

  require OpenApiSpex
  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "ErrorResponse",
    description: "Error response with details",
    type: :object,
    properties: %{
      error: %Schema{
        type: :string,
        description: "Error message describing what went wrong",
        example: "Circular dependency detected involving tasks: task-1, task-2"
      }
    },
    required: [:error],
    example: %{
      "error" => "Circular dependency detected involving tasks: task-1, task-2"
    }
  })
end
