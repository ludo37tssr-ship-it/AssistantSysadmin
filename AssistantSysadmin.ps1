<#
.SYNOPSIS
    Assistant sysadmin en langage naturel (point d'entree).

.DESCRIPTION
    Comprend des demandes d'administration ecrites en francais courant, affiche
    la commande PowerShell correspondante avant de l'executer, et exige une
    confirmation explicite ("oui") avant toute modification du systeme.
    Toutes les commandes proviennent d'un catalogue ferme (src\Catalogue.ps1).

.PARAMETER Simulation
    Affiche les commandes sans jamais les executer.

.EXAMPLE
    .\AssistantSysadmin.ps1

.EXAMPLE
    .\AssistantSysadmin.ps1 -Simulation
#>
[CmdletBinding()]
param(
    [switch]$Simulation
)

# Chargement des lots, dans l'ordre
foreach ($lot in 'Catalogue', 'Normalisation', 'Reconnaissance', 'Parametres', 'Execution', 'Aide', 'Assistant') {
    . (Join-Path $PSScriptRoot "src\$lot.ps1")
}

Start-Assistant -Simulation:$Simulation
