$ErrorActionPreference = 'Stop'
function Find-GitBash {
    $locations = @("$env:ProgramFiles\Git", "$env:LOCALAPPDATA\Programs\Git")
    $git = Get-Command git.exe -ErrorAction SilentlyContinue
    if ($git) { $locations += Split-Path (Split-Path $git.Source) }
    foreach ($root in $locations) {
        $exe = Join-Path $root 'bin\bash.exe'
        if (Test-Path $exe) { return $exe }
    }
}
$bash = Find-GitBash
if (!$bash) {
    if (!(Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'Install Microsoft App Installer (winget) or Git for Windows first.'
    }
    if ((Read-Host 'Install Git for Windows with winget? [Y/n]') -match '^n') { exit 1 }
    winget install --id Git.Git --exact --source winget
    if ($LASTEXITCODE -ne 0) { throw 'Git for Windows installation failed.' }
    $bash = Find-GitBash
    if (!$bash) { throw 'Open Git Bash in this folder and run bash install.sh.' }
}
$env:HOME = $HOME
Push-Location $PSScriptRoot
try {
    & $bash -c 'export PATH=/usr/bin:$PATH; bash ./install.sh'
    if ($LASTEXITCODE -ne 0) { throw 'SupaTwin installation failed.' }
    $bin = Join-Path $HOME '.local\bin'
    $launcher = Join-Path $bin 'supatwin.cmd'
    if ((Test-Path $launcher) -and !(Select-String -Quiet -LiteralPath $launcher -Pattern '^@rem SupaTwin')) {
        throw 'Existing unrelated supatwin.cmd found.'
    }
    @('@rem SupaTwin', ('@"' + $bash + '" -c "export PATH=/usr/bin:$PATH; exec ~/.local/bin/supatwin \"$@\"" supatwin %*')) |
        Set-Content -LiteralPath $launcher -Encoding Ascii
    $current = [Environment]::GetEnvironmentVariable('Path','User')
    if (($current -split ';') -notcontains $bin) {
        [Environment]::SetEnvironmentVariable('Path', "$bin;$current", 'User')
    }
    $env:Path = "$bin;$env:Path"
    Write-Host 'Open a new PowerShell or CMD window and run supatwin doctor.'
} finally { Pop-Location }
