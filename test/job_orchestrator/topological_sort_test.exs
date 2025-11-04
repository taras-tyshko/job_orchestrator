defmodule JobOrchestrator.TopologicalSortTest do
  use ExUnit.Case, async: true

  alias JobOrchestrator.Task
  alias JobOrchestrator.TopologicalSort

  describe "sort/1" do
    test "returns empty list for no tasks" do
      assert {:ok, []} = TopologicalSort.sort([])
    end

    test "sorts a single task" do
      tasks = [%Task{name: "task-1", command: "echo hello", requires: []}]
      assert {:ok, ^tasks} = TopologicalSort.sort(tasks)
    end

    test "sorts two tasks with dependency" do
      task1 = %Task{name: "task-1", command: "echo hello", requires: []}
      task2 = %Task{name: "task-2", command: "echo world", requires: ["task-1"]}

      assert {:ok, [^task1, ^task2]} = TopologicalSort.sort([task2, task1])
      assert {:ok, [^task1, ^task2]} = TopologicalSort.sort([task1, task2])
    end

    test "sorts tasks with complex dependencies" do
      task1 = %Task{name: "task-1", command: "touch /tmp/file1", requires: []}
      task2 = %Task{name: "task-2", command: "cat /tmp/file1", requires: ["task-3"]}

      task3 = %Task{
        name: "task-3",
        command: "echo 'Hello World!' > /tmp/file1",
        requires: ["task-1"]
      }

      task4 = %Task{name: "task-4", command: "rm /tmp/file1", requires: ["task-2", "task-3"]}

      {:ok, sorted} = TopologicalSort.sort([task4, task3, task2, task1])

      # Verify the order is correct
      assert Enum.at(sorted, 0) == task1
      assert Enum.at(sorted, 1) == task3
      assert Enum.at(sorted, 2) == task2
      assert Enum.at(sorted, 3) == task4
    end

    test "handles multiple independent tasks" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: []}
      task2 = %Task{name: "task-2", command: "echo 2", requires: []}
      task3 = %Task{name: "task-3", command: "echo 3", requires: []}

      {:ok, sorted} = TopologicalSort.sort([task3, task1, task2])
      assert length(sorted) == 3
      assert task1 in sorted
      assert task2 in sorted
      assert task3 in sorted
    end

    test "handles diamond dependency pattern" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: []}
      task2 = %Task{name: "task-2", command: "echo 2", requires: ["task-1"]}
      task3 = %Task{name: "task-3", command: "echo 3", requires: ["task-1"]}
      task4 = %Task{name: "task-4", command: "echo 4", requires: ["task-2", "task-3"]}

      {:ok, sorted} = TopologicalSort.sort([task4, task3, task2, task1])

      task1_idx = Enum.find_index(sorted, &(&1.name == "task-1"))
      task2_idx = Enum.find_index(sorted, &(&1.name == "task-2"))
      task3_idx = Enum.find_index(sorted, &(&1.name == "task-3"))
      task4_idx = Enum.find_index(sorted, &(&1.name == "task-4"))

      # task-1 must come before task-2 and task-3
      assert task1_idx < task2_idx
      assert task1_idx < task3_idx

      # task-4 must come after task-2 and task-3
      assert task4_idx > task2_idx
      assert task4_idx > task3_idx
    end

    test "detects simple circular dependency" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: ["task-2"]}
      task2 = %Task{name: "task-2", command: "echo 2", requires: ["task-1"]}

      assert {:error, error_msg} = TopologicalSort.sort([task1, task2])
      assert error_msg =~ "Circular dependency detected"
      assert error_msg =~ "task-1"
      assert error_msg =~ "task-2"
    end

    test "detects complex circular dependency" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: ["task-3"]}
      task2 = %Task{name: "task-2", command: "echo 2", requires: ["task-1"]}
      task3 = %Task{name: "task-3", command: "echo 3", requires: ["task-2"]}

      assert {:error, error_msg} = TopologicalSort.sort([task1, task2, task3])
      assert error_msg =~ "Circular dependency detected"
    end

    test "detects self-referencing task" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: ["task-1"]}

      assert {:error, error_msg} = TopologicalSort.sort([task1])
      assert error_msg =~ "Circular dependency detected"
    end

    test "returns error for missing dependency" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: ["task-2"]}

      assert {:error, error_msg} = TopologicalSort.sort([task1])
      assert error_msg =~ "non-existent task"
      assert error_msg =~ "task-2"
    end

    test "returns error for multiple missing dependencies" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: ["task-2", "task-3"]}

      assert {:error, error_msg} = TopologicalSort.sort([task1])
      assert error_msg =~ "non-existent task"
    end

    test "returns error for duplicate task names" do
      task1 = %Task{name: "task-1", command: "echo 1", requires: []}
      task2 = %Task{name: "task-1", command: "echo 2", requires: []}

      assert {:error, error_msg} = TopologicalSort.sort([task1, task2])
      assert error_msg =~ "Duplicate task names"
      assert error_msg =~ "task-1"
    end
  end
end
