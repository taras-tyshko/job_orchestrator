# Job Orchestrator - Architecture & Implementation

## Table of Contents
1. [Overview](#overview)
2. [Core Algorithm](#core-algorithm)
3. [Data Flow](#data-flow)
4. [Key Components](#key-components)
5. [Critical Dependencies](#critical-dependencies)
6. [Important Implementation Details](#important-implementation-details)
7. [Error Handling Strategy](#error-handling-strategy)
8. [Performance Considerations](#performance-considerations)

---

## Overview

Job Orchestrator is a Phoenix-based HTTP service that performs **topological sorting** of tasks with dependencies. The system ensures tasks are executed in the correct order by analyzing their dependency graph and detecting circular dependencies.

### Core Concepts

- **Task**: A unit of work with a name, shell command, and optional dependencies
- **Dependency Graph**: Directed graph where edges represent "requires" relationships
- **Topological Sort**: Ordering of tasks such that for every dependency A→B, A comes before B
- **Cycle Detection**: Identifying circular dependencies that make execution impossible

---

## Core Algorithm

### Kahn's Algorithm for Topological Sorting

The system uses **Kahn's algorithm** for topological sorting, which is optimal for detecting cycles while sorting.

#### Algorithm Steps:

1. **Calculate In-Degrees**: Count how many dependencies each task has
2. **Find Starting Points**: Identify tasks with zero dependencies (in-degree = 0)
3. **Process Queue**:
   - Remove a task with in-degree 0 from the queue
   - Add it to the sorted result
   - Reduce in-degree of all tasks that depend on it
   - Add newly zero-degree tasks to the queue
4. **Detect Cycles**: If sorted list size < total tasks, a cycle exists

#### Implementation Location
`lib/job_orchestrator/topological_sort.ex`

```elixir
defp kahn_sort(task_map) do
  in_degrees = calculate_in_degrees(task_map)
  queue = :queue.from_list(find_zero_in_degree_tasks(in_degrees))
  kahn_sort_loop(task_map, in_degrees, queue, [])
end
```

#### Why Kahn's Algorithm?

- **O(V + E) time complexity** where V = tasks, E = dependencies
- **Natural cycle detection** - leftover tasks indicate cycles
- **Stable sorting** - maintains relative order when possible
- **Single pass** - no need for multiple traversals

---

## Data Flow

### Request Processing Pipeline

```
HTTP Request
    ↓
Router (accepts JSON/text)
    ↓
JobController
    ↓
Jobs.process(tasks_data)
    ↓
Task.new() → Parse & Validate
    ↓
TopologicalSort.sort()
    ↓
    ├─→ Validate dependencies
    ├─→ Check for duplicates
    ├─→ Run Kahn's algorithm
    └─→ Detect cycles
    ↓
BashGenerator.generate() [optional]
    ↓
HTTP Response (JSON or text/plain)
```

### Critical Path Analysis

1. **Validation Phase** (Jobs module)
   - Parse each task from raw map
   - Validate name and command are non-empty
   - Ensure requires is a list of strings
   - Report position of invalid tasks

2. **Graph Analysis Phase** (TopologicalSort module)
   - Build task lookup map
   - Check for duplicate task names
   - Verify all dependencies exist
   - Calculate dependency graph

3. **Sorting Phase** (Kahn's algorithm)
   - Find tasks with no dependencies
   - Process tasks in dependency order
   - Track remaining tasks for cycle detection

4. **Generation Phase** (BashGenerator module)
   - Extract commands in sorted order
   - Join with newlines
   - Add shebang

---

## Key Components

### 1. Task Module (`lib/job_orchestrator/task.ex`)

**Purpose**: Represents a single task with validation

**Key Functions**:
- `new/1` - Creates and validates a task from a map
- `to_map/1` - Converts task back to JSON-serializable map

**Validation Rules**:
- Name and command are required and non-empty
- Requires must be a list of strings
- Whitespace-only names/commands are rejected

**Important Note**: 
The `to_map/1` function omits empty `requires` arrays to keep JSON responses clean.

### 2. TopologicalSort Module (`lib/job_orchestrator/topological_sort.ex`)

**Purpose**: Core sorting logic with cycle detection

**Key Functions**:
- `sort/1` - Main entry point, returns sorted tasks or error
- `build_task_map/1` - Creates efficient lookup structure
- `validate_dependencies/1` - Ensures all dependencies exist
- `kahn_sort/1` - Implements Kahn's algorithm
- `calculate_in_degrees/1` - Counts dependencies per task
- `find_dependents/2` - Finds tasks depending on a given task

**Data Structures**:
```elixir
task_map :: %{task_name() => Task.t()}
in_degree_map :: %{task_name() => non_neg_integer()}
queue :: :queue.queue(task_name())
```

**Critical Implementation Details**:

1. **Erlang Queue Usage**:
   ```elixir
   queue = :queue.from_list(zero_degree_tasks)
   {{:value, task_name}, new_queue} = :queue.out(queue)
   ```
   - Uses Erlang's efficient `:queue` module
   - O(1) enqueue/dequeue operations
   - Better than List for FIFO operations

2. **MapSet for Efficiency**:
   ```elixir
   all_task_names = MapSet.new(Map.keys(task_map))
   MapSet.member?(all_task_names, dependency)
   ```
   - O(log n) lookups vs O(n) for lists
   - Critical for large dependency sets

3. **In-Degree Tracking**:
   - Maintained as mutable map during algorithm
   - Updated as tasks are processed
   - Zero-degree tasks added to queue immediately

### 3. Jobs Module (`lib/job_orchestrator/jobs.ex`)

**Purpose**: Business logic coordinator and entry point

**Responsibilities**:
- Parse raw task data into Task structs
- Coordinate validation and sorting
- Handle both JSON and bash script outputs
- Provide clear error messages with context

**Error Reporting**:
- Includes position of invalid tasks: "Task at position 2: ..."
- Propagates sorting errors with full context
- Logs warnings for troubleshooting

### 4. BashGenerator Module (`lib/job_orchestrator/bash_generator.ex`)

**Purpose**: Convert sorted tasks to executable bash script

**Implementation**:
```elixir
def generate(tasks) when is_list(tasks) do
  commands = Enum.map_join(tasks, "\n", & &1.command)
  "#{@shebang}\n#{commands}"
end
```

**Performance Optimization**:
- Uses `Enum.map_join/3` instead of `Enum.map/2 |> Enum.join/1`
- Single pass over tasks list
- Efficient string building

---

## Critical Dependencies

### 1. Phoenix Framework (1.8.1)
**Usage**: Web framework, routing, controller infrastructure
**Why Critical**: Foundation of HTTP API
**Files**: `router.ex`, `endpoint.ex`, controllers

### 2. Bandit (1.5+)
**Usage**: HTTP server (alternative to Cowboy)
**Why Critical**: 
- Pure Elixir implementation
- Better performance than Cowboy
- Native HTTP/2 support
**Note**: Phoenix 1.7+ uses Bandit by default

### 3. OpenApiSpex (3.18+)
**Usage**: OpenAPI specification generation and Swagger UI
**Why Critical**: 
- Automatic API documentation
- Request/response validation
- Schema definitions as code
**Files**: `api_spec.ex`, `schemas/*`

### 4. Jason (1.4+)
**Usage**: JSON encoding/decoding
**Why Critical**: 
- Faster than Poison
- Phoenix default JSON library
- Used for all API responses

### 5. ExCoveralls (0.18+) [Dev/Test only]
**Usage**: Test coverage reporting
**Why Critical**: Ensures code quality metrics

### 6. Credo (1.7+) [Dev/Test only]
**Usage**: Static code analysis
**Configuration**: `.credo.exs` with strict mode
**Checks**: 
- Code consistency
- Readability issues
- Refactoring opportunities
- Potential bugs

### 7. Sobelow (0.13+) [Dev/Test only]
**Usage**: Security-focused static analysis
**Configuration**: `.sobelow-conf`
**Checks**:
- HTTPS configuration
- SQL injection risks
- XSS vulnerabilities
- Insecure configurations

---

## Important Implementation Details

### 1. Cycle Detection Algorithm

**How It Works**:
```elixir
if length(sorted) == map_size(task_map) do
  {:ok, Enum.reverse(sorted)}
else
  remaining_tasks = find_tasks_in_cycle(task_map, sorted)
  {:error, "Circular dependency detected involving tasks: #{remaining}"}
end
```

**Key Insight**: 
- If Kahn's algorithm terminates with unprocessed tasks, a cycle exists
- The remaining tasks are part of the cycle(s)
- No need for separate DFS-based cycle detection

### 2. Dependency Validation

**Before sorting**, all dependencies are validated:
```elixir
missing_deps = task_map
  |> Enum.flat_map(fn {_name, task} ->
    task.requires
    |> Enum.reject(&MapSet.member?(all_task_names, &1))
    |> Enum.map(&{task.name, &1})
  end)
```

**Why Important**:
- Fails fast with clear error messages
- Prevents processing invalid graphs
- Reports ALL missing dependencies, not just first one

### 3. Task Parsing with Position Tracking

```elixir
tasks_data
|> Enum.with_index(1)  # 1-indexed for human readability
|> Enum.reduce_while({:ok, []}, fn {task_data, index}, {:ok, acc} ->
  case Task.new(task_data) do
    {:ok, task} -> {:cont, {:ok, [task | acc]}}
    {:error, reason} -> {:halt, {:error, "Task at position #{index}: #{reason}"}}
  end
end)
```

**Why Important**:
- Users can quickly locate problematic tasks in large request bodies
- Position tracking adds minimal overhead
- Early termination on first error (fail-fast principle)

### 4. Duplicate Name Detection

Uses frequency counting for efficiency:
```elixir
tasks
|> Enum.map(& &1.name)
|> Enum.frequencies()
|> Enum.filter(fn {_name, count} -> count > 1 end)
```

**Complexity**: O(n) with single pass
**Alternative**: Nested loops would be O(n²)

### 5. Content-Type Handling

**Router Configuration**:
```elixir
plug :accepts, ["json", "text"]
```

**Why Both Formats**:
- JSON endpoint returns structured data
- Bash endpoint returns `text/plain`
- Single pipeline supports both use cases

**Controller Response**:
```elixir
# JSON response
json(conn, %{tasks: tasks_response})

# Text/plain response
conn
|> put_resp_content_type("text/plain")
|> send_resp(:ok, bash_script)
```

### 6. Logging Strategy

**Levels Used**:
- `Logger.debug/1` - Algorithm steps (development)
- `Logger.info/1` - Request processing (production)
- `Logger.warning/1` - Validation errors (troubleshooting)

**Example**:
```elixir
Logger.info("Processing job with #{length(tasks_data)} tasks")
Logger.warning("Topological sort failed: #{reason}")
```

**Why Important**:
- Debugging in production
- Monitoring error patterns
- Performance analysis

---

## Error Handling Strategy

### Error Types and Responses

1. **Validation Errors** (422 Unprocessable Entity)
   - Invalid task structure
   - Empty name/command
   - Invalid requires format

2. **Dependency Errors** (422 Unprocessable Entity)
   - Missing dependencies
   - Circular dependencies
   - Duplicate task names

3. **System Errors** (500 Internal Server Error)
   - Unexpected failures
   - Handled by FallbackController

### Error Message Structure

All errors include:
- **Context**: Which task or operation failed
- **Reason**: Why it failed
- **Position**: Where in the input (if applicable)

**Example**:
```json
{
  "error": "Task at position 3: Task name cannot be empty"
}
```

### FallbackController Pattern

Phoenix's `action_fallback` handles all error tuples:
```elixir
def call(conn, {:error, :not_found})  # 404
def call(conn, {:error, reason}) when is_binary(reason)  # 422
def call(conn, {:error, _reason})  # 500
```

---

## Performance Considerations

### Time Complexity

- **Task Validation**: O(n) where n = number of tasks
- **Duplicate Detection**: O(n) using frequency counting
- **Dependency Validation**: O(n × d) where d = average dependencies per task
- **Topological Sort**: O(n + e) where e = total dependencies (edges)
- **Overall**: **O(n + e)** - linear in graph size

### Space Complexity

- **Task Map**: O(n)
- **In-Degree Map**: O(n)
- **Queue**: O(n) worst case
- **Overall**: **O(n)** - linear in number of tasks

### Scalability Limits

**Current Design Can Handle**:
- ✅ Hundreds of tasks efficiently
- ✅ Complex dependency graphs
- ✅ Deep dependency chains

**Potential Bottlenecks**:
- ⚠️ Thousands of tasks (memory)
- ⚠️ Very dense dependency graphs (computation)
- ⚠️ Network payload size (JSON parsing)

**Mitigation Strategies**:
- Use streaming for large payloads (not implemented)
- Implement request size limits
- Add request timeouts
- Consider async processing for huge jobs

### Memory Management

**Elixir Advantages**:
- Immutable data structures prevent memory leaks
- Garbage collection per process
- Copy-on-write semantics
- Process isolation prevents cascade failures

**Pattern Matching Optimization**:
```elixir
# Efficient - pattern matches in function head
def call(conn, {:error, :not_found}), do: ...
def call(conn, {:error, reason}) when is_binary(reason), do: ...

# Less efficient - would require case statement in body
```

---

## Testing Strategy

### Test Coverage: 98.3%

**What's Tested**:
- ✅ All validation rules
- ✅ Cycle detection (simple and complex)
- ✅ Missing dependencies
- ✅ Duplicate names
- ✅ Empty inputs
- ✅ Large dependency graphs
- ✅ API endpoints (success and error cases)
- ✅ Bash script generation
- ✅ Health check endpoint

**Test Organization**:
```
test/
├── job_orchestrator/
│   ├── task_test.exs              # Unit tests
│   ├── topological_sort_test.exs  # Algorithm tests
│   ├── bash_generator_test.exs    # Generation tests
│   └── jobs_test.exs              # Integration tests
└── job_orchestrator_web/
    └── controllers/
        ├── job_controller_test.exs    # API tests
        ├── health_controller_test.exs # Health check tests
        └── fallback_controller_test.exs
```

### Key Test Cases

1. **Diamond Dependency Pattern**:
   ```
   task-1
    ├─→ task-2
    └─→ task-3
         ↓
       task-4
   ```

2. **Circular Dependencies**:
   - Simple: A→B→A
   - Complex: A→B→C→A
   - Self-reference: A→A

3. **Edge Cases**:
   - Empty task list
   - Single task
   - No dependencies
   - All tasks interdependent

---

## Monitoring and Observability

### Health Check Endpoint

**Endpoint**: `GET /api/health`

**Response**:
```json
{
  "status": "ok",
  "version": "0.1.0"
}
```

**Usage**:
- Load balancer health checks
- Kubernetes liveness/readiness probes
- Monitoring systems (Prometheus, DataDog, etc.)
- Uptime monitoring

### Metrics Considerations

**Recommended Metrics** (not implemented):
- Request rate by endpoint
- Response time percentiles (p50, p95, p99)
- Error rate by type
- Task count per request
- Dependency graph complexity

**Implementation**:
- Use Telemetry events (Phoenix built-in)
- Export to Prometheus via `TelemetryMetricsPrometheus`
- Dashboard with Grafana

---

## Security Considerations

### Implemented Protections

1. **HTTPS Enforcement** (Production)
   ```elixir
   # config/prod.exs
   config :job_orchestrator, JobOrchestratorWeb.Endpoint,
     force_ssl: [hsts: true]
   ```

2. **Input Validation**
   - All task fields validated
   - Whitespace trimming
   - Type checking
   - No SQL injection risk (no database)

3. **No Code Execution**
   - Commands are NOT executed by this service
   - Only sorting and returning
   - Execution is caller's responsibility

4. **Sobelow Security Scanning**
   - Automated security checks in CI
   - Configuration in `.sobelow-conf`

### Potential Risks

⚠️ **Command Injection** (Caller's Responsibility):
- This service does NOT execute commands
- Caller must sanitize commands before execution
- Consider shell escaping in bash output

⚠️ **Denial of Service**:
- Large payloads can consume memory
- Recommendation: Add request size limits
- Recommendation: Add timeouts

⚠️ **Information Disclosure**:
- Error messages include task details
- Consider sanitizing in production

---

## Future Enhancements

### Potential Improvements

1. **Async Processing**
   - Use GenServer for long-running sorts
   - Return job ID, poll for results
   - Support webhooks for completion

2. **Caching**
   - Cache sorted results by input hash
   - Use ETS or Redis
   - Implement TTL

3. **Batch Processing**
   - Accept multiple independent job graphs
   - Process in parallel
   - Return multiple results

4. **Enhanced Validation**
   - JSON Schema validation
   - Command syntax validation
   - Resource limit checks

5. **Visualization**
   - Generate DOT format for dependency graphs
   - Render with Graphviz
   - Show in Swagger UI

6. **Metrics Dashboard**
   - Real-time performance metrics
   - Request/error rates
   - Graph complexity distribution

---

## Conclusion

Job Orchestrator implements a robust, well-tested solution for task dependency resolution using proven algorithms and modern Elixir practices. The architecture prioritizes:

- **Correctness**: Mathematically sound topological sort with cycle detection
- **Performance**: O(n+e) complexity with efficient data structures
- **Maintainability**: Clear separation of concerns, comprehensive tests
- **Observability**: Logging, health checks, error reporting
- **Security**: Input validation, HTTPS, static analysis

The implementation leverages Elixir's strengths (pattern matching, immutability, fault tolerance) while following Phoenix and Elixir community best practices.

