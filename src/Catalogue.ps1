# =============================================================================
# Lot L1 - Catalogue des intentions
# -----------------------------------------------------------------------------
# Les commandes ne sont plus ecrites ici : chacune a son propre fichier dans le
# dossier commandes\ (un fichier = une commande). Ce lot se contente de les
# charger, dans l'ordre de leur nom, et de refuser tout fichier mal forme.
#
# Regles d'un fichier de commande (detail dans CONTRIBUTING.md) :
#   - nom : <numero sur 3 chiffres>_<Id>.ps1, par exemple 150_taches_planifiees.ps1
#   - le fichier renvoie UN SEUL [pscustomobject] dont l'Id est celui du nom
#   - champs : Id, Libelle, Type, Prerequis, MotsCles, Exemples, Parametres, Action
# Les autres fichiers du dossier (README.md...) sont ignores.
# Les textes sont volontairement sans accents : Windows PowerShell 5.1 lit mal
# les fichiers UTF-8 sans BOM.
# =============================================================================

function Get-AssistantCatalogue {
    [CmdletBinding()]
    param(
        # Dossier des commandes ; par defaut, le dossier commandes\ du projet
        [string]$Dossier = (Join-Path (Split-Path -Parent $PSScriptRoot) 'commandes')
    )

    if (-not (Test-Path -LiteralPath $Dossier -PathType Container)) {
        throw "Dossier des commandes introuvable : $Dossier"
    }

    $fichiers = @(Get-ChildItem -LiteralPath $Dossier -Filter '*.ps1' -File | Sort-Object Name)
    if ($fichiers.Count -eq 0) {
        throw "Aucune commande dans $Dossier"
    }

    $catalogue = foreach ($fichier in $fichiers) {
        Import-CommandeAssistant -Fichier $fichier
    }
    $catalogue = @($catalogue)

    # Deux fichiers ne peuvent pas declarer la meme commande (ex. 150_x.ps1 et 160_x.ps1)
    $doublons = @($catalogue | Group-Object Id | Where-Object Count -gt 1)
    if ($doublons.Count -gt 0) {
        throw "Id declare plusieurs fois dans $Dossier : $(($doublons.Name) -join ', ')"
    }

    $catalogue
}

function Import-CommandeAssistant {
    # Charge un fichier de commande et verifie qu'il respecte les regles.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][System.IO.FileInfo]$Fichier
    )

    if ($Fichier.Name -cnotmatch '^\d{3}_(?<id>[a-z][a-z0-9_]*)\.ps1$') {
        throw "Fichier $($Fichier.Name) : nom invalide. Attendu <numero sur 3 chiffres>_<id>.ps1, en minuscules (ex. 150_taches_planifiees.ps1)."
    }
    $idAttendu = $Matches['id']

    try {
        $resultat = @(& $Fichier.FullName)
    }
    catch {
        throw "Fichier $($Fichier.Name) : erreur au chargement : $($_.Exception.Message)"
    }

    if ($resultat.Count -ne 1) {
        throw "Fichier $($Fichier.Name) : doit renvoyer une seule commande, il en renvoie $($resultat.Count)."
    }
    $commande = $resultat[0]
    if ($null -eq $commande -or -not ($commande.PSObject.Properties.Name -contains 'Id')) {
        throw "Fichier $($Fichier.Name) : l'objet renvoye n'a pas de champ Id."
    }
    if ($commande.Id -cne $idAttendu) {
        throw "Fichier $($Fichier.Name) : l'Id '$($commande.Id)' ne correspond pas au nom du fichier (attendu '$idAttendu')."
    }

    $commande
}
