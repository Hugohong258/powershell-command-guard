# Run with powershell.exe or pwsh.exe -NoProfile -File .\tests\regression.ps1
$ErrorActionPreference = 'Stop'
$skill = Split-Path $PSScriptRoot -Parent
$reference = [IO.File]::ReadAllText((Join-Path $skill 'references\powershell-patterns.md'))
$hostExe = Join-Path $PSHOME $(if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh.exe' } else { 'powershell.exe' })
$utf8 = [Text.UTF8Encoding]::new($false)
$temp = Join-Path ([IO.Path]::GetTempPath()) ("guard [1]'s " + [guid]::NewGuid())
$driver = Join-Path $temp 'case.ps1'
$fixture = Join-Path $temp 'input.xml'
$probe = Join-Path $temp 'argv probe.ps1'
$body = Join-Path $temp "report [1]'s.txt"

function Get-Example($section) {
    $heading = [regex]::Escape($section)
    $pattern = '(?ms)^## ' + $heading + '\r?\n(?:(?!^## ).)*?^```powershell\r?\n(.*?)^```\r?$'
    $match = [regex]::Match($reference, $pattern)
    if (!$match.Success) { throw "Missing PowerShell example under $section" }
    $match.Groups[1].Value
}

function Invoke-Example($example, $inputData) {
    $inputData | Export-Clixml -LiteralPath $fixture
    $setup = @'
$data = Import-Clixml -LiteralPath (Join-Path $PSScriptRoot 'input.xml') -ErrorAction Stop
$handoffPath = $data.Path
$handoffText = $data.Text
$program = $data.Program
$toolArguments = @($data.Arguments)
$PSNativeCommandUseErrorActionPreference = $data.StrictNative
if ($data.SeedSuccess) {
    & $data.HostExe -NoProfile -NonInteractive -File $data.Probe
    if ($LASTEXITCODE -ne 0) { throw 'Failed to seed exit code zero' }
}
'@
    [IO.File]::WriteAllText($driver, $setup + [Environment]::NewLine + $example, [Text.UTF8Encoding]::new($true))
    # The generated driver is an absolute Windows filename ending in .ps1.
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $hostExe
    $start.Arguments = '-NoLogo -NoProfile -NonInteractive -File "{0}"' -f $driver
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $child = [Diagnostics.Process]::Start($start)
    try {
        $out = $child.StandardOutput.ReadToEndAsync()
        $err = $child.StandardError.ReadToEndAsync()
        $child.WaitForExit()
        [pscustomobject]@{ Code=$child.ExitCode; Out=$out.Result; Err=$err.Result }
    } finally {
        $child.Dispose()
    }
}

$write = Get-Example 'Literal multiline text'
$invoke = Get-Example 'Native arguments'
$failures = [Collections.Generic.List[string]]::new()
$count = 0
function Check($name, $ok, $detail) {
    if ($ok) { Write-Host "PASS $name" }
    else { $failures.Add($name); Write-Host "FAIL $name ($detail)" }
}

[void][IO.Directory]::CreateDirectory($temp)
try {
    # Read the child process's real argument vector before the script binder changes it.
    $probeSource = @'
$argv = [Environment]::GetCommandLineArgs()
$start = [Array]::IndexOf($argv, '-File') + 2
if ($start -lt 2) { throw 'Expected -File in process arguments' }
if ($start -eq $argv.Length) { exit 0 }
for ($i = $start; $i -lt $argv.Length; $i++) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($argv[$i])
    [Console]::WriteLine('ARG ' + [Convert]::ToBase64String($bytes))
}
[Console]::Error.WriteLine('guard fixture diagnostic')
exit ([int]$argv[-1])
'@
    [IO.File]::WriteAllText($probe, $probeSource)
    $bilingual = 'Report / ' + [char]0x62A5 + [char]0x544A
    $literal = 'Don''t expand "$name" or `code`.'
    $bodies = [ordered]@{
        'empty body' = ''
        'mixed language LF' = $bilingual + "`n" + $literal
        'one final CRLF' = $bilingual + "`r`n" + $literal + "`r`n"
        'two final LFs' = $bilingual + "`n`n"
        'here-string marker in data' = $bilingual + "`n'@`n" + $literal
    }
    foreach ($row in $bodies.GetEnumerator()) {
        # A fresh target ensures a missing write cannot pass on stale output.
        if ([IO.File]::Exists($body)) { [IO.File]::Delete($body) }
        $r = Invoke-Example $write @{Path=$body; Text=$row.Value}
        $ok = $r.Code -eq 0 -and [IO.File]::Exists($body)
        if ($ok) {
            $actual = [Convert]::ToBase64String([IO.File]::ReadAllBytes($body))
            $expected = [Convert]::ToBase64String($utf8.GetBytes($row.Value))
            $ok = $actual -ceq $expected
        }
        Check $row.Key $ok "exit $($r.Code), expected exact UTF-8"
        $count++
    }
    $badPath = Join-Path $temp 'missing-parent\unwritten.txt'
    $r = Invoke-Example ($write + "`nWrite-Output 'continued-after-write'") @{Path=$badPath; Text='sample'}
    Check 'failed write stops dependent work' ($r.Code -ne 0 -and $r.Err -match 'unwritten' -and $r.Out -notmatch 'continued-after-write') "exit $($r.Code)"
    $count++

    $tokens = @('left', "a b", "O'Brien", '[one]', '$literal', $body, 'right')
    $nativeCases = @(
        @{Name='argv and success'; Code=0; Strict=$false}
        @{Name='argv and nonzero'; Code=23; Strict=$false}
    )
    if ($PSVersionTable.PSVersion -ge [version]'7.3') {
        $nativeCases += @{Name='nonzero with native error preference'; Code=23; Strict=$true}
    }
    foreach ($case in $nativeCases) {
        $values = $tokens + [string]$case.Code
        $data = @{Program=$hostExe; Arguments=@('-NoProfile','-NonInteractive','-File',$probe) + $values; StrictNative=$case.Strict}
        $r = Invoke-Example $invoke $data
        $lines = @($values | ForEach-Object { 'ARG ' + [Convert]::ToBase64String($utf8.GetBytes($_)) })
        $ok = $r.Code -eq $case.Code -and $r.Out.TrimEnd() -ceq ($lines -join [Environment]::NewLine) -and $r.Err.Contains('guard fixture diagnostic')
        Check $case.Name $ok "exit $($r.Code), expected $($case.Code); compare argv and stderr"
        $count++
    }
    $absent = Join-Path $temp 'guard-missing.exe'
    $r = Invoke-Example $invoke @{Program=$absent; Arguments=@(); SeedSuccess=$true; Probe=$probe; HostExe=$hostExe}
    Check 'launch failure after success' ($r.Code -ne 0 -and $r.Err.Contains('guard-missing.exe')) "exit $($r.Code)"
    $count++
} finally {
    foreach ($file in @($fixture,$driver,$probe,$body)) { [IO.File]::Delete($file) }
    [IO.Directory]::Delete($temp)
}
Write-Host "PowerShell $($PSVersionTable.PSVersion): $($count - $failures.Count)/$count passed"
if ($failures.Count) { exit 1 }
