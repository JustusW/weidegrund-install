<#
.SYNOPSIS
    Install Weidegrund, or update an installation that is already there.

.DESCRIPTION
    Everything this does on its own:
      1. installs Git and the GitHub CLI with winget, if either is missing;
      2. signs you in to GitHub, if you are not signed in;
      3. clones the private repository JustusW/weidegrund (your GitHub
         account needs access to it), or updates a clone already at -Path;
      4. runs the installer that repository carries.

    Run it from PowerShell:

        irm https://raw.githubusercontent.com/JustusW/weidegrund-install/main/install.ps1 | iex

    or, to choose where it goes:

        & ([scriptblock]::Create((irm https://raw.githubusercontent.com/JustusW/weidegrund-install/main/install.ps1))) -Path D:\Weidegrund

.PARAMETER Path
    Where Weidegrund lives. Defaults to a folder named Weidegrund in your
    home directory.
#>
param(
    [string]$Path = (Join-Path $HOME "Weidegrund")
)

$ErrorActionPreference = "Stop"
$Repository = "JustusW/weidegrund"

function Say([string]$message) { Write-Host "  $message" }

function Have([string]$command) {
    [bool](Get-Command $command -ErrorAction SilentlyContinue)
}

# A native command whose FAILURE is an answer, run with its output
# discarded. Windows PowerShell 5.1 - all a fresh machine has - turns a
# redirected native stderr line into an error record, and under "Stop"
# that ends the script instead of letting the exit code be read.
function Quietly([scriptblock]$run) {
    $keep = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { & $run *> $null }
    finally { $ErrorActionPreference = $keep }
    $LASTEXITCODE
}

function Reload-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
        [Environment]::GetEnvironmentVariable("Path", "User")
}

Write-Host ""
Write-Host "Weidegrund" -ForegroundColor Cyan
Say "into     $Path"

foreach ($tool in @(
        @{ Command = "git"; Package = "Git.Git" },
        @{ Command = "gh"; Package = "GitHub.cli" }
    )) {
    if (Have $tool.Command) { continue }
    # By name, else where Windows keeps its alias: a shell that was not
    # started interactively need not have WindowsApps on PATH.
    $winget = (Get-Command winget -ErrorAction SilentlyContinue).Source
    if (-not $winget) {
        $alias = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps\winget.exe"
        if (Test-Path -LiteralPath $alias) { $winget = $alias }
    }
    if (-not $winget) {
        throw "$($tool.Command) is missing, and so is winget to install it - install 'App Installer' from the Microsoft Store, then run this again"
    }
    Say "install  $($tool.Package)"
    & $winget install --id $tool.Package --exact --source winget `
        --accept-package-agreements --accept-source-agreements
    Reload-Path
    if (-not (Have $tool.Command)) {
        throw "$($tool.Command) was installed but this terminal cannot see it yet - open a new one and run this again"
    }
}

# THE ACTIVE ACCOUNT'S TOKEN, not `gh auth status`: that exits non-zero
# when ANY account listed for the host is broken, and asked a machine
# that was signed in to sign in again (tim, on a laptop with a second,
# expired account, 2026-12-11).
if ((Quietly { gh auth token --hostname github.com }) -ne 0) {
    Say "sign in  to GitHub (a browser opens)"
    & gh auth login --hostname github.com --git-protocol https --web
    if ($LASTEXITCODE -ne 0) { throw "signing in to GitHub did not finish" }
}
# git uses the GitHub CLI's sign-in for github.com from now on.
& gh auth setup-git --hostname github.com
if ($LASTEXITCODE -ne 0) { throw "git could not be given the GitHub sign-in" }

if (Test-Path -LiteralPath (Join-Path $Path ".git")) {
    $what = "update"
    Say "found    an installation; updating it"
}
else {
    $what = "install"
    Say "clone    $Repository"
    & git clone "https://github.com/$Repository.git" $Path
    if ($LASTEXITCODE -ne 0) {
        throw "the clone failed - does your GitHub account have access to $Repository?"
    }
}

# Its own installer, in a PowerShell of its own: a script file needs an
# execution policy that allows it, and this one asks for that alone.
$installer = Join-Path $Path "tools\install.ps1"
& powershell -NoProfile -ExecutionPolicy Bypass -File $installer $what
# What the installer put on the user's PATH (uv) is in the registry now;
# this window - the user's own, under `irm | iex` - should see it too.
Reload-Path
# NO `exit`: run through `irm | iex` this script IS the user's session,
# and an exit would close their window on whatever it just said.
if ($LASTEXITCODE -ne 0) { throw "the Weidegrund installer exited $LASTEXITCODE" }
