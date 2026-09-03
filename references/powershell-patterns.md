# Reliable PowerShell Patterns

Read this reference only when a command involves complex arguments, computed paths, asynchronous processes, or destructive file operations.

## External programs

Prefer an argument array so each value remains a distinct argument:

```powershell
$arguments = @('--project', 'C:\Work Folder\Project', '--mode', 'verify')
& 'C:\Program Files\Tool\tool.exe' @arguments
if ($LASTEXITCODE -ne 0) { throw "Tool failed with exit code $LASTEXITCODE" }
```

Do not use `Invoke-Expression` to compensate for incorrect quoting.

## Computed paths

```powershell
$target = Join-Path 'C:\Work' 'output\report.json'
$absoluteTarget = [System.IO.Path]::GetFullPath($target)
```

Use `-LiteralPath` for the resulting path. `New-Item` is an exception: it exposes `-Path`, not `-LiteralPath`; only pass a fixed or already validated value to it.

## Native and cmdlet failures

`$LASTEXITCODE` describes the most recently invoked native executable in the current PowerShell process. It does not reliably describe a prior tool call or an ordinary cmdlet.

For cmdlets:

```powershell
try {
    Copy-Item -LiteralPath $source -Destination $destination -ErrorAction Stop
} catch {
    throw "Copy failed: $($_.Exception.Message)"
}
```

For a tool API that already returns `exit_code`, prefer that structured result.

## Destructive operations

Before recursive deletion or movement:

1. Resolve the target with `GetFullPath`.
2. Resolve the intended parent independently.
3. Confirm the target is below that parent and is not equal to it.
4. Use the exact absolute target without wildcard expansion.

Never use a home directory, drive root, workspace root, unresolved variable, or wildcard as a recursive destructive target.

## Asynchronous GUI programs

Launching a GUI application can return success before the application finishes initialization. Verify a stable signal appropriate to the task:

- a process with the expected ID or command line;
- a non-empty main window title;
- an output artifact with a recent timestamp;
- a log containing a final success marker;
- or the absence of compilation/runtime errors after completion.

Use bounded waits and read new state between waits.
