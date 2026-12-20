& {
    $ErrorActionPreference = 'Stop'
    $version = '0.2.1'
    $commit = '52f30fc2b9acb4b3164e61ad297f64444f8edf09'
    $digest = '880da78ca5e043386a109186d3c86f6901b2763e0521fda734e6b5c8e1f9075e'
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
