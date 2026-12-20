& {
    $ErrorActionPreference = 'Stop'
    $version = '0.2.0'
    $commit = '8140b092a92d6e9bbe561ea8f770be3e28400081'
    $digest = '65aed3b6b48e1d5db7008ce59e631ac9db656e958a08a5ed4b819d5fe345cc28'
    $repo = 'https://github.com/DevWizardHQ/supatwin'
    $work = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
    $src = Join-Path $work "supatwin-$version"
    New-Item -ItemType Directory -Path $work | Out-Null
    try {
        Write-Host "Getting SupaTwin v$version"
        if (Get-Command git.exe -ErrorAction SilentlyContinue) {
            git.exe -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$version" "$repo.git" "$src"
            if ($LASTEXITCODE -ne 0) { throw 'Git clone failed.' }
            $head = git.exe -C "$src" rev-parse HEAD
            if ($LASTEXITCODE -ne 0 -or $head -ne $commit) { throw 'Unexpected release commit.' }
        } else {
            $zip = Join-Path $work 'release.zip'
            Invoke-WebRequest -UseBasicParsing "$repo/releases/download/v$version/supatwin-$version.zip" -OutFile $zip
            if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $digest) { throw 'Archive checksum mismatch.' }
            Expand-Archive -LiteralPath $zip -DestinationPath $work
        }
        & (Join-Path $src 'install.ps1')
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
