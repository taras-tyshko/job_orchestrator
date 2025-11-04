defmodule JobOrchestratorWeb.HealthControllerTest do
  use JobOrchestratorWeb.ConnCase, async: true

  describe "GET /api/health" do
    test "returns ok status", %{conn: conn} do
      conn = get(conn, ~p"/api/health")

      assert %{"status" => "ok", "version" => version} = json_response(conn, 200)
      assert is_binary(version)
    end

    test "returns current application version", %{conn: conn} do
      conn = get(conn, ~p"/api/health")

      response = json_response(conn, 200)
      assert response["version"] == "0.1.0"
    end
  end
end
