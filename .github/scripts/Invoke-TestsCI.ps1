# Installe Pester 5 ou plus recent puis lance tous les tests du dossier tests.
# Utilise par GitHub Actions, sous Windows PowerShell 5.1 et sous PowerShell 7.
# Le code de sortie est le nombre de tests en echec (0 = tout est passe).

$ErrorActionPreference = 'Stop'
Write-Host ("PowerShell " + $PSVersionTable.PSVersion.ToString())

if ($PSVersionTable.PSVersion.Major -lt 6) {
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
}
Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force -SkipPublisherCheck
Import-Module Pester -MinimumVersion 5.0
Write-Host ("Pester " + (Get-Module Pester).Version.ToString())

$racine = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$configuration = New-PesterConfiguration
$configuration.Run.Path = Join-Path $racine 'tests'
$configuration.Run.Exit = $true
$configuration.Output.Verbosity = 'Detailed'
Invoke-Pester -Configuration $configuration
