defmodule JobOrchestratorWeb.ApiSpecTest do
  use JobOrchestratorWeb.ConnCase, async: true

  describe "GET /api/openapi" do
    test "returns OpenAPI specification", %{conn: conn} do
      conn = get(conn, ~p"/api/openapi")

      assert response = json_response(conn, 200)
      assert response["openapi"] == "3.0.0"
      assert response["info"]["title"] == "Job Orchestrator API"
      assert response["info"]["version"] == "1.0.0"

      # Verify paths are present
      assert response["paths"]["/api/jobs"]
      assert response["paths"]["/api/jobs/bash"]
    end

    test "OpenAPI spec contains job endpoints documentation", %{conn: conn} do
      conn = get(conn, ~p"/api/openapi")
      response = json_response(conn, 200)

      # Check /api/jobs POST endpoint
      jobs_post = response["paths"]["/api/jobs"]["post"]
      assert jobs_post["summary"] == "Process job and return sorted tasks as JSON"
      assert jobs_post["requestBody"]
      assert jobs_post["responses"]["200"]
      assert jobs_post["responses"]["422"]

      # Check /api/jobs/bash POST endpoint
      bash_post = response["paths"]["/api/jobs/bash"]["post"]
      assert bash_post["summary"] == "Process job and return sorted tasks as bash script"
      assert bash_post["requestBody"]
      assert bash_post["responses"]["200"]
    end

    test "OpenAPI spec contains schema definitions", %{conn: conn} do
      conn = get(conn, ~p"/api/openapi")
      response = json_response(conn, 200)

      # Check schemas exist
      assert response["components"]["schemas"]["JobRequest"]
      assert response["components"]["schemas"]["JobResponse"]
      assert response["components"]["schemas"]["Task"]
      assert response["components"]["schemas"]["ErrorResponse"]
    end
  end

  describe "GET /swagger" do
    test "serves Swagger UI", %{conn: conn} do
      conn = get(conn, "/swagger/")

      assert html_response(conn, 200)
      assert response = html_response(conn, 200)
      assert response =~ "Swagger UI"
    end
  end
end
