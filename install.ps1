<#
.SYNOPSIS
  KeelCode installer for Windows. Finds Git Bash and runs install.sh with the same options.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File $HOME\keelcode\install.ps1 --target . --hooks

.NOTES
  KeelCode's scripts run in bash. On Windows that means Git Bash, which comes with Git for Windows
  (https://git-scm.com/download/win). WSL's bash is deliberately not used: it sees a different file system.
#>
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

$candidates = @(
  (Join-Path $env:ProgramFiles 'Git\bin\bash.exe'),
  (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')
)
if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'Git\bin\bash.exe') }
$git = Get-Command git -ErrorAction SilentlyContinue
if ($git) {
  $gitRoot = Split-Path (Split-Path $git.Source)
  $candidates += (Join-Path $gitRoot 'bin\bash.exe')
  $candidates += (Join-Path (Split-Path $gitRoot) 'bin\bash.exe')
}
$bash = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $bash) {
  Write-Host "KeelCode needs Git for Windows, which includes Git Bash."
  Write-Host "Install it from https://git-scm.com/download/win, then run this again."
  exit 1
}

$installer = (Join-Path $here 'install.sh') -replace '\\', '/'
& $bash $installer @args
exit $LASTEXITCODE
