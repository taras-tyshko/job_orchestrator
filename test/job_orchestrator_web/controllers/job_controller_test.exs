defmodule JobOrchestratorWeb.JobControllerTest do
  use JobOrchestratorWeb.ConnCase, async: true

  describe "POST /api/jobs" do
    test "returns sorted tasks for valid request", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "touch /tmp/file1"},
          %{"name" => "task-2", "command" => "cat /tmp/file1", "requires" => ["task-3"]},
          %{
            "name" => "task-3",
            "command" => "echo 'Hello World!' > /tmp/file1",
            "requires" => ["task-1"]
          },
          %{"name" => "task-4", "command" => "rm /tmp/file1", "requires" => ["task-2", "task-3"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"tasks" => tasks} = json_response(conn, 200)
      assert length(tasks) == 4

      # Verify order
      assert Enum.at(tasks, 0)["name"] == "task-1"
      assert Enum.at(tasks, 1)["name"] == "task-3"
      assert Enum.at(tasks, 2)["name"] == "task-2"
      assert Enum.at(tasks, 3)["name"] == "task-4"
    end

    test "returns sorted tasks without requires field for tasks with no dependencies", %{
      conn: conn
    } do
      request_body = %{"tasks" => [%{"name" => "task-1", "command" => "echo hello"}]}

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"tasks" => [task]} = json_response(conn, 200)
      assert task["name"] == "task-1"
      assert task["command"] == "echo hello"
      # Should not have 'requires' field when empty
      refute Map.has_key?(task, "requires")
    end

    test "preserves requires field for tasks with dependencies", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "echo hello"},
          %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"tasks" => [_task1, task2]} = json_response(conn, 200)
      assert task2["name"] == "task-2"
      assert task2["requires"] == ["task-1"]
    end

    test "returns error for circular dependency", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]},
          %{"name" => "task-2", "command" => "echo 2", "requires" => ["task-1"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Circular dependency"
    end

    test "returns error for missing dependency", %{conn: conn} do
      request_body = %{
        "tasks" => [%{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]}]
      }

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "non-existent task"
    end

    test "returns error for invalid task data", %{conn: conn} do
      request_body = %{"tasks" => [%{"name" => "task-1"}]}

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Task at position 1"
    end

    test "returns error for empty task name", %{conn: conn} do
      request_body = %{"tasks" => [%{"name" => "", "command" => "echo hello"}]}

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "cannot be empty"
    end

    test "returns error for duplicate task names", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "echo 1"},
          %{"name" => "task-1", "command" => "echo 2"}
        ]
      }

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Duplicate task names"
    end

    test "returns error when tasks field is missing", %{conn: conn} do
      conn = post(conn, ~p"/api/jobs", %{})

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Missing 'tasks' field"
    end

    test "returns error for empty tasks array", %{conn: conn} do
      request_body = %{"tasks" => []}

      conn = post(conn, ~p"/api/jobs", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "No tasks provided"
    end
  end

  describe "POST /api/jobs/bash" do
    test "returns bash script for valid request", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "touch /tmp/file1"},
          %{"name" => "task-2", "command" => "cat /tmp/file1", "requires" => ["task-3"]},
          %{
            "name" => "task-3",
            "command" => "echo 'Hello World!' > /tmp/file1",
            "requires" => ["task-1"]
          },
          %{"name" => "task-4", "command" => "rm /tmp/file1", "requires" => ["task-2", "task-3"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs/bash", request_body)

      assert response(conn, 200)
      assert get_resp_header(conn, "content-type") == ["text/plain; charset=utf-8"]

      bash_script = response(conn, 200)
      assert bash_script =~ "#!/usr/bin/env bash"
      assert bash_script =~ "touch /tmp/file1"
      assert bash_script =~ "echo 'Hello World!' > /tmp/file1"
      assert bash_script =~ "cat /tmp/file1"
      assert bash_script =~ "rm /tmp/file1"

      # Verify order
      lines = String.split(bash_script, "\n")
      assert Enum.at(lines, 0) == "#!/usr/bin/env bash"
      assert Enum.at(lines, 1) == "touch /tmp/file1"
      assert Enum.at(lines, 2) == "echo 'Hello World!' > /tmp/file1"
      assert Enum.at(lines, 3) == "cat /tmp/file1"
      assert Enum.at(lines, 4) == "rm /tmp/file1"
    end

    test "returns bash script for simple tasks", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "echo hello"},
          %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs/bash", request_body)

      bash_script = response(conn, 200)
      assert bash_script == "#!/usr/bin/env bash\necho hello\necho world"
    end

    test "returns error for circular dependency", %{conn: conn} do
      request_body = %{
        "tasks" => [
          %{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]},
          %{"name" => "task-2", "command" => "echo 2", "requires" => ["task-1"]}
        ]
      }

      conn = post(conn, ~p"/api/jobs/bash", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Circular dependency"
    end

    test "returns error for missing dependency", %{conn: conn} do
      request_body = %{
        "tasks" => [%{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]}]
      }

      conn = post(conn, ~p"/api/jobs/bash", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "non-existent task"
    end

    test "returns error when tasks field is missing", %{conn: conn} do
      conn = post(conn, ~p"/api/jobs/bash", %{})

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Missing 'tasks' field"
    end

    test "returns error for invalid task data", %{conn: conn} do
      request_body = %{"tasks" => [%{"command" => "echo hello"}]}

      conn = post(conn, ~p"/api/jobs/bash", request_body)

      assert %{"error" => error_msg} = json_response(conn, 422)
      assert error_msg =~ "Task at position 1"
    end
  end
end
