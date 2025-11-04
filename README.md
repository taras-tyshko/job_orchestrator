# Job Orchestrator

An HTTP job processing service that intelligently sorts tasks based on their dependencies and returns them in proper execution order.

## Features

- **Topological Sorting**: Automatically determines the correct execution order for tasks with dependencies
- **Cycle Detection**: Identifies and reports circular dependencies in task graphs
- **Multiple Output Formats**: 
  - JSON response with sorted tasks
  - Bash script ready for execution
- **Comprehensive Validation**: Validates task structure, dependencies, and detects various error conditions
- **OpenAPI Documentation**: Interactive Swagger UI for API exploration
- **Production Ready**: Includes code quality checks (Credo), security analysis (Sobelow), and comprehensive test coverage

## Requirements

- **Elixir**: 1.19.1
- **Erlang/OTP**: 28.1

## Architecture

The application is structured into several key modules:

- **`JobOrchestrator.Task`**: Task struct and validation
- **`JobOrchestrator.TopologicalSort`**: Kahn's algorithm implementation for dependency sorting
- **`JobOrchestrator.BashGenerator`**: Bash script generation
- **`JobOrchestrator.Jobs`**: Main business logic coordinator
- **`JobOrchestratorWeb.JobController`**: HTTP API endpoints
- **`JobOrchestratorWeb.HealthController`**: Health check endpoint
- **OpenAPI Schemas**: Request/response validation and documentation

### Technical Documentation

For detailed information about the internal workings, algorithms, and implementation details, see:

📖 **[ARCHITECTURE.md](ARCHITECTURE.md)** - Complete technical documentation covering:
- Core algorithms (Kahn's topological sort)
- Data flow and processing pipeline
- Critical dependencies and why they're used
- Performance characteristics (O(n+e) complexity)
- Error handling strategies
- Security considerations
- Testing approach
- Future enhancement possibilities

## Installation

### Using asdf (Recommended)

1. Install asdf if you haven't already:
```bash
# macOS
brew install asdf

# Or follow instructions at https://asdf-vm.com/guide/getting-started.html
```

2. Install Erlang and Elixir plugins:
```bash
asdf plugin add erlang https://github.com/asdf-vm/asdf-erlang.git
asdf plugin add elixir https://github.com/asdf-vm/asdf-elixir.git
```

3. Clone the repository:
```bash
git clone git@github.com:taras-tyshko/job_orchestrator.git
cd job_orchestrator
```

4. Install the required versions (defined in `.tool-versions`):
```bash
asdf install
```

5. Install dependencies:
```bash
mix deps.get
```

6. Compile the project:
```bash
mix compile
```

### Manual Installation

If you prefer to install Elixir and Erlang manually:

1. Install Erlang 28.1 and Elixir 1.19.1 using your preferred method

2. Clone and setup:
```bash
git clone git@github.com:taras-tyshko/job_orchestrator.git
cd job_orchestrator
mix deps.get
mix compile
```

## Running the Application

Start the Phoenix server:

```bash
mix phx.server
```

Or start it inside IEx:

```bash
iex -S mix phx.server
```

The server will start on `http://localhost:4000`

## API Documentation

Once the server is running, visit the Swagger UI for interactive API documentation:

**http://localhost:4000/swagger**

## API Endpoints

### 1. Health Check

**GET** `/api/health`

Returns the health status of the application. Useful for monitoring, load balancers, and orchestration tools.

**Request Example:**
```bash
curl http://localhost:4000/api/health
```

**Response:**
```json
{
  "status": "ok",
  "version": "0.1.0"
}
```

### 2. Process Job (JSON Response)

**POST** `/api/jobs`

Processes tasks and returns them sorted in proper execution order as JSON.

**Request Example:**
```bash
curl -X POST http://localhost:4000/api/jobs \
  -H "Content-Type: application/json" \
  -d '{
    "tasks": [
      {
        "name": "task-1",
        "command": "touch /tmp/file1"
      },
      {
        "name": "task-2",
        "command": "cat /tmp/file1",
        "requires": ["task-3"]
      },
      {
        "name": "task-3",
        "command": "echo '\''Hello World!'\'' > /tmp/file1",
        "requires": ["task-1"]
      },
      {
        "name": "task-4",
        "command": "rm /tmp/file1",
        "requires": ["task-2", "task-3"]
      }
    ]
  }'
```

**Response:**
```json
{
  "tasks": [
    {
      "name": "task-1",
      "command": "touch /tmp/file1"
    },
    {
      "name": "task-3",
      "command": "echo 'Hello World!' > /tmp/file1",
      "requires": ["task-1"]
    },
    {
      "name": "task-2",
      "command": "cat /tmp/file1",
      "requires": ["task-3"]
    },
    {
      "name": "task-4",
      "command": "rm /tmp/file1",
      "requires": ["task-2", "task-3"]
    }
  ]
}
```

### 3. Process Job (Bash Script Response)

**POST** `/api/jobs/bash`

Processes tasks and returns a ready-to-execute bash script.

**Request Example:**
```bash
curl -X POST http://localhost:4000/api/jobs/bash \
  -H "Content-Type: application/json" \
  -d '{
    "tasks": [
      {
        "name": "task-1",
        "command": "touch /tmp/file1"
      },
      {
        "name": "task-2",
        "command": "cat /tmp/file1",
        "requires": ["task-3"]
      },
      {
        "name": "task-3",
        "command": "echo '\''Hello World!'\'' > /tmp/file1",
        "requires": ["task-1"]
      },
      {
        "name": "task-4",
        "command": "rm /tmp/file1",
        "requires": ["task-2", "task-3"]
      }
    ]
  }'
```

**Response:**
```bash
#!/usr/bin/env bash
touch /tmp/file1
echo 'Hello World!' > /tmp/file1
cat /tmp/file1
rm /tmp/file1
```

You can save and execute the script directly:
```bash
curl -X POST http://localhost:4000/api/jobs/bash \
  -H "Content-Type: application/json" \
  -d @request.json > script.sh
chmod +x script.sh
./script.sh
```

## Error Handling

The API validates all inputs and provides clear error messages:

### Missing Dependencies
```json
{
  "error": "Task 'task-1' depends on non-existent task 'task-2'"
}
```

### Circular Dependencies
```json
{
  "error": "Circular dependency detected involving tasks: task-1, task-2"
}
```

### Invalid Task Data
```json
{
  "error": "Task at position 1: Task name cannot be empty"
}
```

### Duplicate Task Names
```json
{
  "error": "Duplicate task names found: task-1"
}
```

## Development

### Running Tests

Run all tests with coverage:
```bash
mix test --cover
```

### Code Quality

Run all quality checks:
```bash
mix precommit
```

This runs:
- Compilation with warnings as errors
- Unused dependencies check
- Code formatting check
- Credo (static code analysis)
- Sobelow (security analysis)
- Full test suite

Individual checks:

```bash
# Check code formatting
mix format --check-formatted

# Run Credo
mix credo --strict

# Run Sobelow security analysis
mix sobelow --config

# Check for unused dependencies
mix deps.unlock --check-unused
```

### Generate Documentation

Generate HTML documentation:
```bash
mix docs
```

View documentation:
```bash
mix docs
open doc/index.html
```

## CI/CD

The project includes GitHub Actions workflows:

### Continuous Integration (on every push/PR):
- **Tests**: Run the full test suite with 98.3% coverage
- **Code Quality**: Formatting checks, Credo (strict mode), Sobelow security analysis
- **Compilation**: Warnings treated as errors

### README Deployment (on push to master):
- **Deploy**: Publish README to GitHub Pages
- **View online**: https://taras-tyshko.github.io/job_orchestrator/

All checks must pass before merging.