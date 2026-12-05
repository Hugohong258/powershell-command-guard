# PowerShell patterns

Use the section for the decision at hand. The two script examples take their inputs as variables so the regression suite can exercise the same code with harmless fixtures.

## Native arguments

Set `$program` to the executable path and `$toolArguments` to an array, for example `@('--project', "C:\Work Folder\O'Brien [1]", '--mode', 'verify')`. Keep each option and each value in its own element. Use ASCII quote delimiters and `${name}` at an ambiguous interpolation boundary. Avoid building shell source, `Invoke-Expression` and an extra `powershell -Command` layer.

In a standalone script, keep these preferences local to the script. PowerShell 7.3+ can convert a nonzero native exit into a PowerShell error; handle the program's status explicitly here. Leave stderr visible. A launch error stops execution before a stale exit code can be read.

```powershell
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
& $program @toolArguments
$toolExitCode = $LASTEXITCODE
if ($toolExitCode -ne 0) { exit $toolExitCode }
```

Use the tool's documented exit semantics when branching (for example a search can return no matches). A cmdlet reports errors through PowerShell; use `-ErrorAction Stop` for a cmdlet that another step depends on. An exit code belongs to the current shell invocation.

Windows PowerShell 5.1 can lose empty arguments or embedded double quotes during native serialization. For exact content, use the program's documented file or stdin input with its expected encoding. If no such interface exists, verify the receiver's actual argument vector with a harmless example before relying on that spelling.

## Literal multiline text

For prose edits, prefer the edit tool. For shell literals, start a single-quoted here-string with `@'` followed by a newline and end with `'@` in column one. The newline before the closing delimiter is excluded. If a payload line starts with the closing marker, supply the text as data from a file or edit tool. In ordinary single-quoted strings double an apostrophe; pasted smart quotes can act as delimiters.

Given the complete string in `$handoffText` and an authorized absolute filesystem filename in `$handoffPath`, write the body exactly, including any final newline already present. This example replaces the named file. Use a fresh private temporary file for a CLI body, then pass its path as a separate argument to the supported file option.

```powershell
$ErrorActionPreference = 'Stop'
[System.IO.File]::WriteAllText($handoffPath, $handoffText, [System.Text.UTF8Encoding]::new($false))
```

## Path decisions

Exclude home, workspace and drive roots, unresolved variables and wildcards as targets for recursive moves or removal.

Use `Join-Path` to assemble components and `-LiteralPath` where supported to prevent wildcard expansion. `New-Item` uses `-Path`; supply a fixed or validated target. Base relative paths on the intended PowerShell filesystem location before passing an absolute path to .NET.

| Request or counterexample | Decision |
| --- | --- |
| Show `git status`, a simple `rg` query, or read a correctly quoted fixed path | Run directly. Skip routine command, path and version probes. |
| Write `report [1].txt` under a computed output directory | Check the intended directory and use the literal filename; a wildcard lookup could select `report 1.txt`. |
| Delete a named child recursively | Resolve the child and allowed directory independently. Reject equality, a drive/share root, and a sibling such as `C:\Work-old` for `C:\Work`. Compare full paths at a directory separator boundary using Windows path semantics. |
| The proposed child crosses a junction or symlink, or link traversal inside the tree is unclear | Pause the mutation. Lexical normalization removes `..` but cannot establish the physical target. Inspect relevant links and the operation's traversal behavior before proceeding. |
| Move a tree into a directory that already contains a same-named item | Check the effective destination including the resulting child name. Resolve any unintended replacement or scope change before moving. |
| A move failed after creating part of the destination | Keep the original diagnostic. Inspect both endpoints to determine what completed before any retry. |

## Asynchronous GUI programs

Launching a GUI application can return success before the application finishes initialization. Verify a stable signal appropriate to the task:

- a process with the expected ID or command line;
- a non-empty main window title;
- an output artifact with a recent timestamp;
- a log containing a final success marker;
- or the absence of compilation/runtime errors after completion.

Use bounded waits and read new state between waits.

When an authorized task requires closing a GUI, identify its exact process and request a graceful close first.

## Rerun the examples

From the installed skill directory, run `powershell.exe -NoProfile -File .\tests\regression.ps1` and `pwsh.exe -NoProfile -File .\tests\regression.ps1`. Each uses its own host and temporary files. The suite reads the executable examples above, compares the probe's received arguments and checks file bytes, stderr and exit status. The path decisions are review examples.
