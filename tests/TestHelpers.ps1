<#
.SYNOPSIS
    Shared helper functions for modular CRM Codec test scripts.
#>

function Resolve-CrmTestContext {
    param(
        [string]$Arch = "auto"
    )
    $repoRoot = Split-Path -Parent $PSScriptRoot
    $resolvedArch = $Arch
    if ([string]::IsNullOrWhiteSpace($resolvedArch) -or $resolvedArch -eq "auto") {
        $resolvedArch = "x64"
        try {
            if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant() -eq "arm64") {
                $resolvedArch = "arm64"
            }
        } catch {
            if ($env:PROCESSOR_ARCHITECTURE -ieq "ARM64") { $resolvedArch = "arm64" }
        }
    }

    $cmakePath = Join-Path $repoRoot "CMakeLists.txt"
    $appVersion = "0.0.0"
    if (Test-Path $cmakePath) {
        $cmakeTxt = Get-Content -Path $cmakePath -Raw
        if ($cmakeTxt -match "project\s*\(\s*CRM\w*\s+VERSION\s+([0-9]+\.[0-9]+\.[0-9]+)") {
            $appVersion = $Matches[1]
        }
    }

    return [pscustomobject]@{
        RepoRoot   = $repoRoot
        BuildBin   = Join-Path $repoRoot "build\bin"
        DistDir    = Join-Path $repoRoot "dist"
        CmakePath  = $cmakePath
        Arch       = $resolvedArch
        AppVersion = $appVersion
    }
}

function Get-FirstLocalCrmSample {
    param([string]$RepoRoot)
    return Get-ChildItem -Path (Join-Path $RepoRoot ".local\test_videos"), $RepoRoot -Filter "*.CRM" -File -ErrorAction SilentlyContinue | Select-Object -First 1
}

function Get-AllLocalCrmSamples {
    param([string]$RepoRoot)
    return Get-ChildItem -Path (Join-Path $RepoRoot ".local\test_videos"), $RepoRoot -Filter "*.CRM" -File -ErrorAction SilentlyContinue
}

function Invoke-WithHkcuThumbMode {
    param(
        [Nullable[int]]$Mode,
        [scriptblock]$ScriptBlock
    )
    $hkcuKey = "HKCU:\SOFTWARE\CRMCodec"
    $hadKey = Test-Path $hkcuKey
    $prevMode = if ($hadKey) { (Get-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -ErrorAction SilentlyContinue).ThumbnailMode } else { $null }
    try {
        if ($null -eq $Mode) {
            if ($hadKey) { Remove-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -ErrorAction SilentlyContinue }
        } else {
            if (-not (Test-Path $hkcuKey)) { New-Item -Path $hkcuKey -Force | Out-Null }
            New-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -PropertyType DWord -Value $Mode -Force | Out-Null
        }
        & $ScriptBlock
    } finally {
        if ($hadKey) {
            if (-not (Test-Path $hkcuKey)) { New-Item -Path $hkcuKey -Force | Out-Null }
            if ($null -ne $prevMode) {
                Set-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -Value $prevMode -Force
            } else {
                Remove-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -ErrorAction SilentlyContinue
            }
        } else {
            Remove-ItemProperty -Path $hkcuKey -Name "ThumbnailMode" -ErrorAction SilentlyContinue
            if ((Test-Path $hkcuKey) -and ((Get-Item $hkcuKey).ValueCount -eq 0) -and ((Get-Item $hkcuKey).SubKeyCount -eq 0)) {
                Remove-Item -Path $hkcuKey -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

function Assert-RegisteredShellWorks {
    param(
        [string]$ScopeLabel,
        [string]$HivePrefix,
        [string]$ExpectedDir,
        [string]$TestThumbExe,
        $LocalCrm,
        [string]$TempOutDir
    )
    $clsidGuid = "{8B7C4E12-9F3A-4D65-A82C-19E4B07D3F21}"
    $propGuid = "{A2C4E891-5D73-4F02-9B14-6E8A0D3C7519}"
    $shellExGuid = "{E357FCCD-A995-4576-B01F-234630154E96}"
    $inproc = "$HivePrefix\SOFTWARE\Classes\CLSID\$clsidGuid\InprocServer32"
    $propInproc = "$HivePrefix\SOFTWARE\Classes\CLSID\$propGuid\InprocServer32"
    $propExt = "$HivePrefix\SOFTWARE\Microsoft\Windows\CurrentVersion\PropertySystem\PropertyHandlers\.crm"
    $extShellEx = "$HivePrefix\SOFTWARE\Classes\.crm\ShellEx\$shellExGuid"
    $assocShellEx = "$HivePrefix\SOFTWARE\Classes\SystemFileAssociations\.crm\ShellEx\$shellExGuid"
    $uninst = "$HivePrefix\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\CRMCodec"
    foreach ($rk in @($inproc, $propInproc, $propExt, $extShellEx, $assocShellEx, $uninst)) {
        if (-not (Test-Path $rk)) {
            throw "[$ScopeLabel] Missing expected registry key: $rk"
        }
    }
    $regDll = (Get-ItemProperty -Path $inproc -ErrorAction Stop)."(default)"
    $expectedDll = Join-Path $ExpectedDir "CRMThumbnailProvider.dll"
    if ([System.IO.Path]::GetFullPath($regDll) -ine [System.IO.Path]::GetFullPath($expectedDll)) {
        throw "[$ScopeLabel] InprocServer32 mismatch: expected $expectedDll, got $regDll"
    }

    if ((Test-Path "$HivePrefix\SOFTWARE\Classes\CLSID\{D4E91F0A-6C2B-4B8E-9D1A-3F58C207E4A1}") -or
        (Test-Path "$HivePrefix\SOFTWARE\Classes\CLSID\{E7A3C519-2B48-4D91-A0E2-8C31F954B217}") -or
        (Test-Path "$HivePrefix\SOFTWARE\Classes\CRMCodec.WMP64") -or
        (Test-Path "$HivePrefix\SOFTWARE\Classes\CRMCodec.Player.1") -or
        (Test-Path "$HivePrefix\SOFTWARE\Classes\Applications\CRMPlayer.exe")) {
        throw "[$ScopeLabel] Stale legacy Media Foundation / CRMPlayer keys must not remain registered"
    }

    if ($LocalCrm -and (Test-Path $TestThumbExe)) {
        $shellOut = Join-Path $TempOutDir "shell_$($ScopeLabel).png"
        $outLines = & $TestThumbExe $LocalCrm.FullName $shellOut --cx 256 --low-stack 2>&1
        $ec = $LASTEXITCODE
        $outLines | ForEach-Object { Write-Host "   [$ScopeLabel] $_" }
        if ($ec -ne 0) { throw "[$ScopeLabel] Live Windows Shell test_thumb failed with exit code $ec" }
        if (-not ($outLines -join "`n").Contains("mode=Windows Shell")) {
            throw "[$ScopeLabel] test_thumb did not report Windows Shell mode!"
        }
        if (-not (Test-Path $shellOut) -or (Get-Item $shellOut).Length -le 0) {
            throw "[$ScopeLabel] Live Windows Shell test did not produce PNG output."
        }
        $propLines = & $TestThumbExe --props $LocalCrm.FullName 2>&1
        $ecProp = $LASTEXITCODE
        $propLines | ForEach-Object { Write-Host "   [$ScopeLabel] $_" }
        if ($ecProp -ne 0) { throw "[$ScopeLabel] Live Windows Shell PropertyStore failed with exit code $ecProp" }
    } elseif (Test-Path $TestThumbExe) {
        $comLines = & $TestThumbExe --com-check 2>&1
        $ec = $LASTEXITCODE
        $comLines | ForEach-Object { Write-Host "   [$ScopeLabel] $_" }
        if ($ec -ne 0) { throw "[$ScopeLabel] test_thumb.exe --com-check failed with exit code $ec" }
    }
}
