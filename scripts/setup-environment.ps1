#Requires -Version 5.1

[CmdletBinding()]
param(
    [switch] $SkipProjectDependencies
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Write-Section {
    param([Parameter(Mandatory)][string] $Message)
    Write-Host "`n== $Message ==" -ForegroundColor Cyan
}

function Test-Command {
    param(
        [Parameter(Mandatory)][string] $Name,
        [Parameter(Mandatory)][string[]] $Arguments
    )

    if (-not (Get-Command -Name $Name -ErrorAction SilentlyContinue)) {
        return $false
    }

    try {
        & $Name @Arguments *> $null
        return ($LASTEXITCODE -eq 0)
    }
    catch {
        return $false
    }
}

function Refresh-ProcessPath {
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $entries = @($env:Path -split ';') + @($machinePath -split ';') + @($userPath -split ';')

    # Include the usual install locations in this PowerShell process in case
    # WinGet updated the persistent PATH after the shell was started.
    $entries += @(
        (Join-Path $env:ProgramFiles 'nodejs'),
        (Join-Path $env:ProgramFiles 'Git\cmd'),
        (Join-Path $env:ProgramFiles 'Docker\Docker\resources\bin')
    )

    $env:Path = ($entries |
        Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } |
        Select-Object -Unique) -join ';'
}

function Install-WinGetPackage {
    param(
        [Parameter(Mandatory)][string] $PackageId,
        [Parameter(Mandatory)][string] $DisplayName
    )

    if (-not (Get-Command -Name 'winget.exe' -ErrorAction SilentlyContinue)) {
        throw "WinGet is unavailable. Install Microsoft's App Installer from the Microsoft Store, then rerun this script."
    }

    Write-Host "Installing $DisplayName from the WinGet community source ($PackageId)..."
    & winget.exe install --id $PackageId --exact --source winget --silent `
        --accept-source-agreements --accept-package-agreements

    if ($LASTEXITCODE -ne 0) {
        throw "WinGet could not install $DisplayName (exit code $LASTEXITCODE)."
    }

    Refresh-ProcessPath
}

function Ensure-HostTool {
    param(
        [Parameter(Mandatory)][string] $Command,
        [Parameter(Mandatory)][string[]] $VersionArguments,
        [Parameter(Mandatory)][string] $PackageId,
        [Parameter(Mandatory)][string] $DisplayName
    )

    if (Test-Command -Name $Command -Arguments $VersionArguments) {
        Write-Host "$DisplayName is installed." -ForegroundColor Green
        return
    }

    Install-WinGetPackage -PackageId $PackageId -DisplayName $DisplayName
    if (-not (Test-Command -Name $Command -Arguments $VersionArguments)) {
        throw "$DisplayName was installed, but '$Command' is still unavailable. Restart PowerShell and rerun this script."
    }
    Write-Host "$DisplayName is ready." -ForegroundColor Green
}

function Get-DeclaredNpmDependencies {
    param([Parameter(Mandatory)] $Manifest)

    $declared = @{}
    foreach ($sectionName in @('dependencies', 'devDependencies', 'optionalDependencies')) {
        $sectionProperty = $Manifest.PSObject.Properties[$sectionName]
        if ($null -eq $sectionProperty -or $null -eq $sectionProperty.Value) {
            continue
        }

        foreach ($dependency in $sectionProperty.Value.PSObject.Properties) {
            $declared[$dependency.Name] = $dependency.Value
        }
    }

    return $declared
}

function Test-RequiredNpmDependency {
    param(
        [Parameter(Mandatory)][string] $Name,
        [Parameter(Mandatory)][string] $InstallSpec,
        [Parameter(Mandatory)][hashtable] $Declared
    )

    if (-not $Declared.ContainsKey($Name)) {
        return $false
    }

    # For explicitly major-pinned stack packages, replace a declared range
    # from another major (for example Prisma 8 RC with Prisma ORM 7 packages).
    $prefix = "$Name@"
    if (-not $InstallSpec.StartsWith($prefix, [StringComparison]::Ordinal)) {
        return $true
    }

    $requiredMajor = [regex]::Match($InstallSpec.Substring($prefix.Length), '^[\^~]?(\d+)')
    if (-not $requiredMajor.Success) {
        return $true
    }

    $declaredMajor = [regex]::Match([string]$Declared[$Name], '^[\s=\^~]*(\d+)')
    return ($declaredMajor.Success -and $declaredMajor.Groups[1].Value -eq $requiredMajor.Groups[1].Value)
}

function Invoke-Npm {
    param(
        [Parameter(Mandatory)][string[]] $Arguments,
        [Parameter(Mandatory)][string] $WorkingDirectory
    )

    Push-Location -LiteralPath $WorkingDirectory
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        # npm writes warnings to stderr. Merge that stream into output so
        # PowerShell 5.1/7 won't turn a successful npm warning into a
        # terminating NativeCommandError under ErrorActionPreference=Stop.
        & npm.cmd @Arguments 2>&1 | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) {
                Write-Host ($_.ToString()) -ForegroundColor Yellow
            }
            else {
                Write-Host ([string]$_)
            }
        }

        $npmExitCode = $LASTEXITCODE
        if ($npmExitCode -ne 0) {
            throw "npm failed (exit code $npmExitCode): npm $($Arguments -join ' ')"
        }
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
        Pop-Location
    }
}

function Ensure-ProjectDependencies {
    param([Parameter(Mandatory)][string] $ProjectRoot)

    $manifestPath = Join-Path $ProjectRoot 'package.json'
    $lockPath = Join-Path $ProjectRoot 'package-lock.json'

    foreach ($otherLockfile in @('pnpm-lock.yaml', 'yarn.lock', 'bun.lockb', 'bun.lock')) {
        if (Test-Path -LiteralPath (Join-Path $ProjectRoot $otherLockfile)) {
            throw "Found $otherLockfile. This setup script uses npm; it will not replace or modify another package manager's lockfile."
        }
    }

    if (-not (Test-Path -LiteralPath $manifestPath)) {
        Write-Host 'No package.json found; creating an npm manifest for the agreed application stack.'
        Invoke-Npm -Arguments @('init', '--yes') -WorkingDirectory $ProjectRoot
    }

    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $packageManagerProperty = $manifest.PSObject.Properties['packageManager']
    if ($null -ne $packageManagerProperty -and $packageManagerProperty.Value -and $packageManagerProperty.Value -notmatch '^npm@') {
        throw "package.json specifies '$($packageManagerProperty.Value)'. Rerun with -SkipProjectDependencies or adapt this script to that package manager."
    }

    $runtimePackages = [ordered]@{
        'next'                    = 'next'
        'react'                   = 'react@^19'
        'react-dom'               = 'react-dom@^19'
        'three'                   = 'three'
        '@react-three/fiber'      = '@react-three/fiber@^9'
        '@react-three/drei'       = '@react-three/drei'
        '@prisma/client'          = '@prisma/client@^7'
        '@prisma/adapter-pg'      = '@prisma/adapter-pg@^7'
        'pg'                      = 'pg@^8'
    }

    $developmentPackages = [ordered]@{
        'typescript'              = 'typescript'
        '@types/node'             = '@types/node'
        '@types/react'            = '@types/react'
        '@types/react-dom'        = '@types/react-dom'
        '@types/three'            = '@types/three'
        '@types/pg'               = '@types/pg'
        'eslint'                  = 'eslint'
        'eslint-config-next'      = 'eslint-config-next'
        # Keep the Prisma CLI on ORM 7; the unqualified `prisma` package currently resolves to the v8 release-candidate line.
        'prisma'                  = 'prisma@^7'
        'dotenv'                  = 'dotenv'
        'vitest'                  = 'vitest'
        'jsdom'                   = 'jsdom'
        '@testing-library/react'  = '@testing-library/react'
        '@testing-library/dom'    = '@testing-library/dom'
        '@testing-library/jest-dom' = '@testing-library/jest-dom'
        '@playwright/test'        = '@playwright/test'
        'tailwindcss'             = 'tailwindcss'
        '@tailwindcss/postcss'    = '@tailwindcss/postcss'
        'postcss'                 = 'postcss'
    }

    $declared = Get-DeclaredNpmDependencies -Manifest $manifest
    $missingRuntime = @($runtimePackages.GetEnumerator() |
        Where-Object { -not (Test-RequiredNpmDependency -Name $_.Key -InstallSpec $_.Value -Declared $declared) } |
        ForEach-Object { $_.Value })
    $missingDevelopment = @($developmentPackages.GetEnumerator() |
        Where-Object { -not (Test-RequiredNpmDependency -Name $_.Key -InstallSpec $_.Value -Declared $declared) } |
        ForEach-Object { $_.Value })

    $addedPackages = ($missingRuntime.Count -gt 0) -or ($missingDevelopment.Count -gt 0)
    if ($missingRuntime.Count -gt 0) {
        Write-Host "Adding missing application packages: $($missingRuntime -join ', ')"
        Invoke-Npm -Arguments (@('install', '--no-audit', '--no-fund') + $missingRuntime) -WorkingDirectory $ProjectRoot
    }
    if ($missingDevelopment.Count -gt 0) {
        Write-Host "Adding missing test and development packages: $($missingDevelopment -join ', ')"
        Invoke-Npm -Arguments (@('install', '--save-dev', '--no-audit', '--no-fund') + $missingDevelopment) -WorkingDirectory $ProjectRoot
    }

    if (-not $addedPackages) {
        if (Test-Path -LiteralPath $lockPath) {
            Write-Host 'Installing the locked npm dependencies with npm ci...'
            Invoke-Npm -Arguments @('ci', '--no-audit', '--no-fund') -WorkingDirectory $ProjectRoot
        }
        else {
            Write-Host 'No package-lock.json found; resolving the declared npm dependencies and creating one...'
            Invoke-Npm -Arguments @('install', '--no-audit', '--no-fund') -WorkingDirectory $ProjectRoot
        }
    }

    $playwrightCli = Join-Path $ProjectRoot 'node_modules\.bin\playwright.cmd'
    if (Test-Path -LiteralPath $playwrightCli) {
        Write-Host 'Ensuring Playwright Chromium is installed for the project version...'
        & $playwrightCli install chromium
        if ($LASTEXITCODE -ne 0) {
            throw "Playwright could not install Chromium (exit code $LASTEXITCODE)."
        }
    }
}

if ($env:OS -ne 'Windows_NT') {
    throw 'This script is for Windows 10/11 with PowerShell and WinGet.'
}

Write-Section 'Checking host tools'
Ensure-HostTool -Command 'git.exe' -VersionArguments @('--version') `
    -PackageId 'Git.Git' -DisplayName 'Git'
Ensure-HostTool -Command 'node.exe' -VersionArguments @('--version') `
    -PackageId 'OpenJS.NodeJS.LTS' -DisplayName 'Node.js LTS'
Ensure-HostTool -Command 'npm.cmd' -VersionArguments @('--version') `
    -PackageId 'OpenJS.NodeJS.LTS' -DisplayName 'npm'
Ensure-HostTool -Command 'docker.exe' -VersionArguments @('--version') `
    -PackageId 'Docker.DockerDesktop' -DisplayName 'Docker Desktop'
Ensure-HostTool -Command 'docker.exe' -VersionArguments @('compose', 'version') `
    -PackageId 'Docker.DockerDesktop' -DisplayName 'Docker Compose v2'

Write-Section 'Checking Docker Engine'
if (Test-Command -Name 'docker.exe' -Arguments @('info', '--format', '{{.ServerVersion}}')) {
    Write-Host 'Docker Engine is running.' -ForegroundColor Green
}
else {
    Write-Warning 'Docker Desktop and Compose are installed, but the Engine is not responding. Start Docker Desktop, wait for it to finish starting, then rerun this script.'
}

if (-not $SkipProjectDependencies) {
    Write-Section 'Checking project packages and browser'
    $repoRoot = Split-Path -Parent $PSScriptRoot
    Ensure-ProjectDependencies -ProjectRoot $repoRoot
}

Write-Section 'Setup complete'
Write-Host 'Host tools are installed. PostgreSQL is intended to run as a Docker Compose service, not as a separate Windows installation.' -ForegroundColor Green
