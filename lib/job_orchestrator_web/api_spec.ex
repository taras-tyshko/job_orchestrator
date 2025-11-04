defmodule JobOrchestratorWeb.ApiSpec do
  @moduledoc """
  OpenAPI specification for the Job Orchestrator API.
  """

  alias JobOrchestratorWeb.Endpoint
  alias JobOrchestratorWeb.Router
  alias OpenApiSpex.Info
  alias OpenApiSpex.OpenApi
  alias OpenApiSpex.Paths
  alias OpenApiSpex.Server
  @behaviour OpenApi

  @impl OpenApi
  def spec do
    %OpenApi{
      servers: [Server.from_endpoint(Endpoint)],
      info: %Info{
        title: "Job Orchestrator API",
        version: "1.0.0",
        description: """
        An HTTP job processing service that sorts tasks based on their dependencies
        and returns them in proper execution order.

        ## Features

        - Topological sorting of tasks with dependencies
        - Cycle detection in task dependencies
        - JSON and bash script output formats
        - Comprehensive validation and error handling
        """
      },
      paths: Paths.from_router(Router)
    }
    |> OpenApiSpex.resolve_schema_modules()
  end
end
