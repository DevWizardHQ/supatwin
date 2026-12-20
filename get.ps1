& {
    $ErrorActionPreference = 'Stop'
    $version = '0.1.1'
    $commit = '22066ddb8a40c8673e647f35981dd756becfa7c8'
    $digest = 'a7ea8e3c7d10d82904977a6ec60b70df7066fe361cf2452a2502d7d4078c5cff'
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
