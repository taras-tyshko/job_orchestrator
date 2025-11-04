defmodule JobOrchestrator.TaskTest do
  use ExUnit.Case, async: true

  alias JobOrchestrator.Task

  doctest Task

  describe "new/1" do
    test "creates a task with name and command" do
      assert {:ok, %Task{name: "task-1", command: "echo hello", requires: []}} =
               Task.new(%{"name" => "task-1", "command" => "echo hello"})
    end

    test "creates a task with dependencies" do
      assert {:ok, %Task{name: "task-2", command: "echo world", requires: ["task-1"]}} =
               Task.new(%{
                 "name" => "task-2",
                 "command" => "echo world",
                 "requires" => ["task-1"]
               })
    end

    test "returns error when name is missing" do
      assert {:error, "Task must have 'name' and 'command' fields"} =
               Task.new(%{"command" => "echo hello"})
    end

    test "returns error when command is missing" do
      assert {:error, "Task must have 'name' and 'command' fields"} =
               Task.new(%{"name" => "task-1"})
    end

    test "returns error when name is empty" do
      assert {:error, "Task name cannot be empty"} =
               Task.new(%{"name" => "", "command" => "echo hello"})
    end

    test "returns error when name is only whitespace" do
      assert {:error, "Task name cannot be empty"} =
               Task.new(%{"name" => "   ", "command" => "echo hello"})
    end

    test "returns error when command is empty" do
      assert {:error, "Task command cannot be empty"} =
               Task.new(%{"name" => "task-1", "command" => ""})
    end

    test "returns error when command is only whitespace" do
      assert {:error, "Task command cannot be empty"} =
               Task.new(%{"name" => "task-1", "command" => "   "})
    end

    test "returns error when requires is not a list" do
      assert {:error, "Task requires must be a list"} =
               Task.new(%{"name" => "task-1", "command" => "echo hello", "requires" => "task-2"})
    end

    test "returns error when requires contains non-strings" do
      assert {:error, "All task dependencies must be strings"} =
               Task.new(%{"name" => "task-1", "command" => "echo hello", "requires" => [1, 2]})
    end
  end

  describe "to_map/1" do
    test "converts task without dependencies to map" do
      task = %Task{name: "task-1", command: "echo hello", requires: []}
      assert %{"name" => "task-1", "command" => "echo hello"} = Task.to_map(task)
    end

    test "converts task with dependencies to map" do
      task = %Task{name: "task-2", command: "echo world", requires: ["task-1"]}

      assert %{"name" => "task-2", "command" => "echo world", "requires" => ["task-1"]} =
               Task.to_map(task)
    end
  end
end
