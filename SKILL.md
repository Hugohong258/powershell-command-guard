---
name: powershell-command-guard
description: Use for PowerShell argument or multiline-text ambiguity, computed paths, moves/deletes, command failures, detached GUI programs, or Unity tasks. Skip routine read-only git/gh/rg calls and correctly quoted fixed paths.
---

# PowerShell Command Guard

**Run directly** for routine authorized reads with simple arguments. A quoted executable or a space in a fixed path alone needs no extra probes.

**Use the guard** for ambiguous arguments, multiline text, computed paths, moves, deletes, errors or detached launches. Before acting, choose the observable result: received arguments, exact bytes, affected paths or the failure the caller sees.

- Keep data in the active shell. Invoke the executable with separate arguments. Use a supported file input for fragile text. See [arguments and text](references/powershell-patterns.md#native-arguments).
- Keep moves and deletions in PowerShell. Resolve the authorized scope, source and destination before a recursive operation. **Pause the mutation** if containment, link traversal, replacement or authorization is uncertain. Inspect only what resolves the uncertainty; ask when the remaining decision belongs to the user. See [path decisions](references/powershell-patterns.md#path-decisions).
- Stop dependent work on errors. Preserve the launch diagnostic or the native exit code and stderr. After a partial failure, inspect the affected target before retrying.
- For a detached GUI, verify the requested outcome using the actual process, window, log or output. Follow the [GUI checks](references/powershell-patterns.md#asynchronous-gui-programs). For Unity Editor, builds or Play Mode, read the [Unity guide](references/unity.md) on demand.
- Redact secrets in diagnostics. Keep environment blocks, tokens, credentials and commands containing secrets out of output.

Report the observed result and any untested boundary. When maintaining this skill, add a reproducer for a confirmed defect to the [regression suite](tests/regression.ps1).
