<#
.SYNOPSIS
    Assistant sysadmin en langage naturel (point d'entree).

.DESCRIPTION
    Comprend des demandes d'administration ecrites en francais courant, affiche
    la commande PowerShell correspondante avant de l'executer, et exige une
    confirmation explicite ("oui") avant toute modification du systeme.
    Toutes les commandes proviennent d'un catalogue ferme : un fichier par
    commande dans le dossier commandes\ (mode d'emploi : CONTRIBUTING.md).

    Si config\config.json active l'IA et que le serveur repond, un modele de
    langage local (llama-server) aide a reconnaitre les formulations variees.
    Sinon, la reconnaissance se fait par mots-cles uniquement.

.PARAMETER Simulation
    Affiche les commandes sans jamais les executer.

.PARAMETER SansIA
    Ignore la configuration IA : reconnaissance par mots-cles uniquement.

.PARAMETER Voix
    Annonce a voix haute un court resume de chaque reponse, avec la synthese
    vocale de Windows. Une voix francaise est choisie si elle est installee.

.EXAMPLE
    .\AssistantSysadmin.ps1

.EXAMPLE
    .\AssistantSysadmin.ps1 -Simulation -SansIA

.EXAMPLE
    .\AssistantSysadmin.ps1 -Voix
#>
[CmdletBinding()]
param(
    [switch]$Simulation,
    [switch]$SansIA,
    [switch]$Voix
)

# Chargement des lots, dans l'ordre
foreach ($lot in 'Catalogue', 'Normalisation', 'Reconnaissance', 'Parametres', 'Execution', 'Aide', 'IA', 'Voix', 'Assistant') {
    . (Join-Path $PSScriptRoot "src\$lot.ps1")
}

$catalogue = Get-AssistantCatalogue
$reconnaisseur = $null

# Lot L8 : IA optionnelle, activee uniquement si la configuration le demande et si le serveur repond
$cheminConfig = Join-Path $PSScriptRoot 'config\config.json'
if (-not $SansIA -and (Test-Path -LiteralPath $cheminConfig)) {
    $config = $null
    try   { $config = Get-Content -LiteralPath $cheminConfig -Raw | ConvertFrom-Json }
    catch { Write-Warning "config\config.json illisible : IA desactivee ($($_.Exception.Message))" }

    if ($config -and $config.IA -and $config.IA.Active) {
        $iaUrl    = [string]$config.IA.Url
        $iaModele = if ($config.IA.Modele) { [string]$config.IA.Modele } else { 'local' }
        $iaDelai  = [int]$config.IA.DelaiSecondes
        if ($iaDelai -lt 1 -or $iaDelai -gt 120) { $iaDelai = 10 }

        if (Test-ConnexionIA -Url $iaUrl) {
            # Le reconnaisseur ne renvoie qu'un identifiant : L7 reprend toujours l'intention du catalogue local
            $reconnaisseur = { param($saisie) Find-IntentionParIA -Saisie $saisie -Catalogue $catalogue -Url $iaUrl -Modele $iaModele -DelaiSecondes $iaDelai }
        }
        else {
            Write-Host "Serveur IA injoignable ($iaUrl) : reconnaissance par mots-cles uniquement." -ForegroundColor Yellow
        }
    }
}

# Lot L9 : synthese vocale optionnelle (-Voix)
$parleur = $null
if ($Voix) {
    $voixWindows = New-VoixAssistant
    if ($voixWindows) {
        $parleur = { param($texte) Invoke-ParoleAssistant -Voix $voixWindows -Texte $texte }
    }
    else {
        Write-Host 'Synthese vocale indisponible sur ce poste : l assistant continue sans voix.' -ForegroundColor Yellow
    }
}

Start-Assistant -Catalogue $catalogue -Simulation:$Simulation -Reconnaisseur $reconnaisseur -Parleur $parleur
