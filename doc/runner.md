# Runner conventions

Each scenario runner is a `runner.sh` file sourced by `test.sh`.

## Function names

- Every function defined by a runner must start with its test ID, followed by an underscore (e.g. `t0501_` or `t2000_`).
- The entry point must be named `<testid>_runner()`.
- A runner-specific test implementation must be named `<testid>_run_test()`.
- Internal helpers use descriptive names with the same prefix.
- Call shared framework functions directly; do not add wrappers just for naming.

## Actions

The entry point receives the action as its first argument.

- `register_case`: register the test cases through the framework.
- `run_case`: execute selected cases through the framework or as a bulk test.
- Bulk runners may register cases dynamically and implement the additional `select` and `prepare` actions when needed.
- `after_case`: optional hook after a successful single-case test.
- Ignore actions that the runner does not implement.

## Scope

- Declare runner-specific variables locally inside functions.
- Avoid global variables owned by a runner. Persistent state is an exception only when required.
- Where needed, determine the scenario directory with `$(dirname "${BASH_SOURCE[0]}")` inside the function.
- Use framework-owned variables only as required by the runner interface.
