defmodule JobOrchestratorWeb.Router do
  use JobOrchestratorWeb, :router

  pipeline :api do
    plug :accepts, ["json", "text"]
    plug OpenApiSpex.Plug.PutApiSpec, module: JobOrchestratorWeb.ApiSpec
  end

  scope "/api" do
    pipe_through :api

    get "/openapi", OpenApiSpex.Plug.RenderSpec, []
  end

  scope "/api", JobOrchestratorWeb do
    pipe_through :api

    get "/health", HealthController, :check
    post "/jobs", JobController, :create
    post "/jobs/bash", JobController, :create_bash
  end

  scope "/swagger" do
    get "/", OpenApiSpex.Plug.SwaggerUI, path: "/api/openapi"
  end
end
