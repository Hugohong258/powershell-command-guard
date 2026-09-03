---
name: powershell-command-guard
description: Execute Windows PowerShell commands reliably. Use when a task runs shell commands on Windows, especially with paths containing spaces, external programs, quoting, variables, file operations, or detached GUI processes.
---

# PowerShell Command Guard

Prevent avoidable PowerShell failures while keeping command execution concise.

## Construct commands safely

- Treat the active shell as PowerShell. Do not wrap ordinary commands in another `powershell -Command` call.
- Use PowerShell cmdlets for filesystem and process work. Use `-LiteralPath` for user-provided or computed targets; use `-Path` only when wildcard expansion is intentional.
- Put fixed paths in single quotes. Invoke a quoted executable path with `&` and pass fragile arguments as an array.
- Never execute an assembled string with `Invoke-Expression` when direct invocation works.
- Prefer literal values over backticks, command substitutions, and interpolated strings. In double-quoted strings, delimit adjacent variables as `${name}`.
- Do not chain dependent operations without checking that the prior operation succeeded.

## Verify outcomes

1. Probe uncertain executables with `Get-Command` and uncertain targets with `Test-Path -LiteralPath`. Skip redundant probes for already verified paths.
2. Add `-ErrorAction Stop` when a cmdlet failure must terminate the workflow.
3. Check the execution tool's returned exit code. Read `$LASTEXITCODE` only immediately after a native executable in the same invocation.
4. When an application detaches, verify its process, window, output artifact, or log; the launcher's exit code is not completion.
5. Diagnose the actual error before retrying. Never repeat an identical failed command more than once.

## Protect files and processes

- Use the available patch/edit tool for source files instead of encoding multiline content inside a shell command.
- Resolve destructive targets to absolute paths and verify their intended parent before recursive deletion or movement.
- Prefer a known process ID over broad name matching. Ask GUI applications to close gracefully before considering termination.
- Do not print environment blocks, tokens, credentials, or commands containing secrets.

For complex quoting, path, process, and deletion patterns, read [references/powershell-patterns.md](references/powershell-patterns.md).
For Unity commands on Windows, read [references/unity.md](references/unity.md).

Report the resolved cause of a failure and the final verified outcome. Do not narrate every shell detail.
