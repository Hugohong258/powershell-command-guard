# Unity on Windows

Read this reference only for Unity Editor, batch mode, builds, or Play Mode verification on Windows.

- Resolve the exact Unity Editor executable before invocation. Prefer the project-pinned editor version when known.
- Invoke Unity with `&`, and pass `-projectPath`, `-logFile`, and `-executeMethod` as separate arguments.
- If the project has an established `-noUpm` workaround and does not require package resolution, preserve it. Do not apply this flag to unrelated projects by default.
- Unity cannot open the same project in two editor instances. Check for an existing instance and close its window gracefully before batch mode.
- Do not trust a detached launcher's immediate exit code as the Unity result. Track the actual editor process and inspect the requested log.
- A successful verification requires no compilation errors and a positive completion signal from the invoked method or test report.
- Use waits of at most 60 seconds per observation, then inspect new process or log state before waiting again.

Typical invocation shape:

```powershell
$unity = 'C:\Program Files\Unity\Hub\Editor\<version>\Editor\Unity.exe'
$arguments = @(
    '-batchmode',
    '-quit',
    '-projectPath', 'C:\Projects\Game',
    '-executeMethod', 'Project.Editor.Verification.Run',
    '-logFile', 'C:\Projects\Game-verification.log'
)
& $unity @arguments
```

Treat paths and flags in this example as placeholders. Use verified values from the current project.
