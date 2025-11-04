defmodule JobOrchestratorWeb.JobController do
  @moduledoc """
  Controller for processing job requests with task dependencies.
  Provides endpoints for JSON and bash script responses.
  """

  use JobOrchestratorWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias JobOrchestrator.Jobs
  alias JobOrchestrator.Task
  alias JobOrchestratorWeb.Schemas.ErrorResponse
  alias JobOrchestratorWeb.Schemas.JobRequest
  alias JobOrchestratorWeb.Schemas.JobResponse

  action_fallback JobOrchestratorWeb.FallbackController

  tags(["Jobs"])

  operation(:create,
    summary: "Process job and return sorted tasks as JSON",
    request_body: {"Job parameters", "application/json", JobRequest, required: true},
    responses: [
      ok: {"Sorted tasks", "application/json", JobResponse},
      unprocessable_entity: {"Validation error", "application/json", ErrorResponse}
    ]
  )

  @doc """
  Processes a job request and returns sorted tasks as JSON.

  ## Parameters

    - `conn` - The connection
    - `params` - Request parameters containing tasks

  ## Examples

      POST /api/jobs
      {
        "tasks": [
          {"name": "task-1", "command": "echo hello"},
          {"name": "task-2", "command": "echo world", "requires": ["task-1"]}
        ]
      }
  """
  def create(conn, %{"tasks" => tasks_data}) do
    case Jobs.process(tasks_data) do
      {:ok, sorted_tasks} ->
        tasks_response = Enum.map(sorted_tasks, &Task.to_map/1)

        conn
        |> put_status(:ok)
        |> json(%{tasks: tasks_response})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: reason})
    end
  end

  def create(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Missing 'tasks' field in request body"})
  end

  operation(:create_bash,
    summary: "Process job and return sorted tasks as bash script",
    request_body: {"Job parameters", "application/json", JobRequest, required: true},
    responses: [
      ok:
        {"Bash script", "text/plain",
         %OpenApiSpex.Schema{type: :string, example: "#!/usr/bin/env bash\necho hello"}},
      unprocessable_entity: {"Validation error", "application/json", ErrorResponse}
    ]
  )

  @doc """
  Processes a job request and returns a bash script.

  ## Parameters

    - `conn` - The connection
    - `params` - Request parameters containing tasks

  ## Examples

      POST /api/jobs/bash
      {
        "tasks": [
          {"name": "task-1", "command": "echo hello"},
          {"name": "task-2", "command": "echo world", "requires": ["task-1"]}
        ]
      }
  """
  def create_bash(conn, %{"tasks" => tasks_data}) do
    case Jobs.process_as_bash(tasks_data) do
      {:ok, bash_script} ->
        conn
        |> put_resp_content_type("text/plain")
        |> send_resp(:ok, bash_script)

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: reason})
    end
  end

  def create_bash(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Missing 'tasks' field in request body"})
  end
end
