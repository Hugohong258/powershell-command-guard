# PowerShell Command Guard

> A compact Codex skill for reliable Windows PowerShell execution.  
> 一个减少 PowerShell 路径、转义、进程和退出码错误的轻量 Codex Skill。

[![Codex Skill](https://img.shields.io/badge/Codex-Skill-111827)](https://github.com/openai/codex)
[![PowerShell](https://img.shields.io/badge/PowerShell-Windows-5391FE?logo=powershell&logoColor=white)](https://learn.microsoft.com/powershell/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

PowerShell Command Guard gives Codex a small set of high-value rules for executing PowerShell commands on Windows. It focuses on failures that are easy to introduce and expensive to debug: paths containing spaces, nested quoting, native exit codes, detached GUI processes, unsafe wildcard operations, and Unity batch-mode launches.

PowerShell Command Guard 为 Codex 提供一组精简、可复用的 PowerShell 执行规则。它不会替代 PowerShell 知识，而是约束最容易出错的部分，并要求用真实的退出码、进程状态、日志或产物验证结果。

## When the guard applies

- Run routine, authorized reads such as `git status` directly. A space in a correctly quoted fixed path alone needs no extra checks.
- Use the guard for fragile arguments, multiline text, computed paths, moves, deletions, launch failures and detached processes. Choose what will demonstrate success before running the command.
- Pause a mutation when its scope, link traversal, replacement or authorization is unclear. Check the actual GUI process or output after a detached launch. Load the [Unity guide](references/unity.md) only for Unity work. Redact credentials from diagnostics.

See the [skill entry point](SKILL.md) and [PowerShell examples](references/powershell-patterns.md).

## Installation

### Option 1: Clone directly into the Codex skills directory

```powershell
$skillsRoot = Join-Path $env:USERPROFILE '.codex\skills'
New-Item -ItemType Directory -Path $skillsRoot -Force | Out-Null
git clone 'https://github.com/Hugohong258/powershell-command-guard.git' (Join-Path $skillsRoot 'powershell-command-guard')
```

Start a new Codex turn after installation so the skill catalog refreshes.

### Option 2: Copy an existing checkout

```powershell
$destination = Join-Path $env:USERPROFILE '.codex\skills\powershell-command-guard'
Copy-Item -LiteralPath 'C:\path\to\powershell-command-guard' -Destination $destination -Recurse
```

Do not nest the repository as `powershell-command-guard/powershell-command-guard`; `SKILL.md` must be directly inside the installed skill folder.

## Usage

PowerShell Command Guard can be invoked by name for a Windows PowerShell task:

```text
Use $powershell-command-guard to run the Unity verification command and diagnose any failure.
```

```text
用 $powershell-command-guard 安全地移动这些文件，并验证目标路径和执行结果。
```

## Regression checks

The examples stop dependent work after a failed write, preserve the original launch error when a program is missing, and return a native program's exit code even when PowerShell 7 converts nonzero exits into errors. Multiline input keeps its UTF-8 bytes and final newlines.

Run from the repository root on Windows. The regression script uses temporary files and the installed PowerShell hosts.

```powershell
powershell.exe -NoProfile -File .\tests\regression.ps1
pwsh.exe -NoProfile -File .\tests\regression.ps1
```

Harmless sample results: **9/9** on Windows PowerShell 5.1 and **10/10** on PowerShell 7.6.9. The extra case exercises the native error preference. The suite checks received arguments, file bytes, exit status and stderr. GUI completion, Unity execution and skill loading in a fresh Codex chat were outside this runtime test.

Before publishing a change:

```powershell
python <path-to-skill-creator>\scripts\quick_validate.py .
```

The official validator requires Python and PyYAML. If it is unavailable, verify at minimum:

- valid YAML frontmatter with `name` and `description`;
- folder name and `name` both equal `powershell-command-guard`;
- no scaffold placeholders such as `TODO`;
- every referenced file exists;
- `agents/openai.yaml` contains a prompt that explicitly names `$powershell-command-guard`.

## Scope and limitations

PowerShell Command Guard reduces common command-construction and verification mistakes; it cannot repair a broken external tool, grant permissions, supply missing credentials, or guarantee that third-party applications behave correctly. It does not authorize destructive or external actions beyond the user's request.

## Contributing

Keep additions narrow and evidence-driven. Prefer correcting a demonstrated failure pattern over accumulating general PowerShell advice. Move substantial tool-specific rules into a focused reference so the default skill remains token-efficient.

## License

Released under the [MIT License](LICENSE).
