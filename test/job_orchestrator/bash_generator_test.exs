defmodule JobOrchestrator.BashGeneratorTest do
  use ExUnit.Case, async: true

  alias JobOrchestrator.BashGenerator
  alias JobOrchestrator.Task

  describe "generate/1" do
    test "generates shebang for empty task list" do
      assert BashGenerator.generate([]) == "#!/usr/bin/env bash"
    end

    test "generates bash script for single task" do
      tasks = [%Task{name: "task-1", command: "echo hello", requires: []}]
      expected = "#!/usr/bin/env bash\necho hello"

      assert BashGenerator.generate(tasks) == expected
    end

    test "generates bash script for multiple tasks" do
      tasks = [
        %Task{name: "task-1", command: "touch /tmp/file1", requires: []},
        %Task{name: "task-2", command: "echo 'Hello World!' > /tmp/file1", requires: ["task-1"]},
        %Task{name: "task-3", command: "cat /tmp/file1", requires: ["task-2"]},
        %Task{name: "task-4", command: "rm /tmp/file1", requires: ["task-3"]}
      ]

      expected =
        """
        #!/usr/bin/env bash
        touch /tmp/file1
        echo 'Hello World!' > /tmp/file1
        cat /tmp/file1
        rm /tmp/file1
        """
        |> String.trim()

      assert BashGenerator.generate(tasks) == expected
    end

    test "preserves command formatting" do
      tasks = [
        %Task{name: "task-1", command: "echo 'with spaces'", requires: []},
        %Task{name: "task-2", command: "ls -la /tmp", requires: []}
      ]

      result = BashGenerator.generate(tasks)

      assert result =~ "echo 'with spaces'"
      assert result =~ "ls -la /tmp"
    end
  end
end
