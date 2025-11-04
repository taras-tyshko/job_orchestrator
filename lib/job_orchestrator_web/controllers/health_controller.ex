defmodule JobOrchestratorWeb.HealthController do
  @moduledoc """
  Health check endpoint for monitoring and load balancers.
  """

  use JobOrchestratorWeb, :controller
  use OpenApiSpex.ControllerSpecs

  tags(["Health"])

  operation(:check,
    summary: "Health check endpoint",
    description: "Returns the health status of the application",
    responses: [
      ok: {
        "Application is healthy",
        "application/json",
        %OpenApiSpex.Schema{
          type: :object,
          properties: %{
            status: %OpenApiSpex.Schema{type: :string, example: "ok"},
            version: %OpenApiSpex.Schema{type: :string, example: "0.1.0"}
          }
        }
      }
    ]
  )

  @doc """
  Returns the health status of the application.
  """
  def check(conn, _params) do
    version = Application.spec(:job_orchestrator, :vsn) |> to_string()

    json(conn, %{
      status: "ok",
      version: version
    })
  end
end
