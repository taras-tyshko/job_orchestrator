defmodule JobOrchestratorWeb.FallbackControllerTest do
  use JobOrchestratorWeb.ConnCase, async: true

  describe "call/2" do
    test "returns not found error", %{conn: conn} do
      conn = JobOrchestratorWeb.FallbackController.call(conn, {:error, :not_found})

      assert json_response(conn, 404) == %{"error" => "Resource not found"}
    end

    test "returns unprocessable entity for string reason", %{conn: conn} do
      conn = JobOrchestratorWeb.FallbackController.call(conn, {:error, "Custom error message"})

      assert json_response(conn, 422) == %{"error" => "Custom error message"}
    end

    test "returns internal server error for other errors", %{conn: conn} do
      conn = JobOrchestratorWeb.FallbackController.call(conn, {:error, :some_other_error})

      assert json_response(conn, 500) == %{"error" => "Internal server error"}
    end
  end
end
