defmodule JobOrchestrator.JobsTest do
  use ExUnit.Case, async: true

  alias JobOrchestrator.Jobs

  describe "process/1" do
    test "returns error for empty list" do
      assert {:error, "No tasks provided"} = Jobs.process([])
    end

    test "returns error for non-list input" do
      assert {:error, "Tasks must be a list"} = Jobs.process(%{})
      assert {:error, "Tasks must be a list"} = Jobs.process("tasks")
    end

    test "processes single valid task" do
      tasks_data = [%{"name" => "task-1", "command" => "echo hello"}]

      assert {:ok, [task]} = Jobs.process(tasks_data)
      assert task.name == "task-1"
      assert task.command == "echo hello"
      assert task.requires == []
    end

    test "processes and sorts multiple tasks" do
      tasks_data = [
        %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]},
        %{"name" => "task-1", "command" => "echo hello"}
      ]

      assert {:ok, [task1, task2]} = Jobs.process(tasks_data)
      assert task1.name == "task-1"
      assert task2.name == "task-2"
    end

    test "processes complex dependency graph from example" do
      tasks_data = [
        %{"name" => "task-1", "command" => "touch /tmp/file1"},
        %{"name" => "task-2", "command" => "cat /tmp/file1", "requires" => ["task-3"]},
        %{
          "name" => "task-3",
          "command" => "echo 'Hello World!' > /tmp/file1",
          "requires" => ["task-1"]
        },
        %{"name" => "task-4", "command" => "rm /tmp/file1", "requires" => ["task-2", "task-3"]}
      ]

      assert {:ok, sorted_tasks} = Jobs.process(tasks_data)
      assert length(sorted_tasks) == 4

      # Verify correct order
      assert Enum.at(sorted_tasks, 0).name == "task-1"
      assert Enum.at(sorted_tasks, 1).name == "task-3"
      assert Enum.at(sorted_tasks, 2).name == "task-2"
      assert Enum.at(sorted_tasks, 3).name == "task-4"
    end

    test "returns error for invalid task data" do
      tasks_data = [%{"name" => "task-1"}]

      assert {:error, error_msg} = Jobs.process(tasks_data)
      assert error_msg =~ "Task at position 1"
    end

    test "returns error with position for invalid task" do
      tasks_data = [
        %{"name" => "task-1", "command" => "echo hello"},
        %{"name" => "", "command" => "echo world"}
      ]

      assert {:error, error_msg} = Jobs.process(tasks_data)
      assert error_msg =~ "Task at position 2"
      assert error_msg =~ "cannot be empty"
    end

    test "returns error for circular dependency" do
      tasks_data = [
        %{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]},
        %{"name" => "task-2", "command" => "echo 2", "requires" => ["task-1"]}
      ]

      assert {:error, error_msg} = Jobs.process(tasks_data)
      assert error_msg =~ "Circular dependency"
    end

    test "returns error for missing dependency" do
      tasks_data = [
        %{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]}
      ]

      assert {:error, error_msg} = Jobs.process(tasks_data)
      assert error_msg =~ "non-existent task"
    end
  end

  describe "process_as_bash/1" do
    test "returns bash script for valid tasks" do
      tasks_data = [
        %{"name" => "task-1", "command" => "echo hello"},
        %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]}
      ]

      assert {:ok, bash_script} = Jobs.process_as_bash(tasks_data)
      assert bash_script =~ "#!/usr/bin/env bash"
      assert bash_script =~ "echo hello"
      assert bash_script =~ "echo world"

      # Verify order
      hello_pos = :binary.match(bash_script, "echo hello") |> elem(0)
      world_pos = :binary.match(bash_script, "echo world") |> elem(0)
      assert hello_pos < world_pos
    end

    test "returns bash script for example from requirements" do
      tasks_data = [
        %{"name" => "task-1", "command" => "touch /tmp/file1"},
        %{"name" => "task-2", "command" => "cat /tmp/file1", "requires" => ["task-3"]},
        %{
          "name" => "task-3",
          "command" => "echo 'Hello World!' > /tmp/file1",
          "requires" => ["task-1"]
        },
        %{"name" => "task-4", "command" => "rm /tmp/file1", "requires" => ["task-2", "task-3"]}
      ]

      assert {:ok, bash_script} = Jobs.process_as_bash(tasks_data)

      expected_lines = [
        "#!/usr/bin/env bash",
        "touch /tmp/file1",
        "echo 'Hello World!' > /tmp/file1",
        "cat /tmp/file1",
        "rm /tmp/file1"
      ]

      for line <- expected_lines do
        assert bash_script =~ line
      end
    end

    test "returns error for invalid tasks" do
      tasks_data = [%{"name" => "task-1"}]

      assert {:error, error_msg} = Jobs.process_as_bash(tasks_data)
      assert error_msg =~ "Task at position 1"
    end

    test "returns error for circular dependency" do
      tasks_data = [
        %{"name" => "task-1", "command" => "echo 1", "requires" => ["task-2"]},
        %{"name" => "task-2", "command" => "echo 2", "requires" => ["task-1"]}
      ]

      assert {:error, error_msg} = Jobs.process_as_bash(tasks_data)
      assert error_msg =~ "Circular dependency"
    end
  end
end
