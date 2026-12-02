# =============================================================================
# Lot L5 - Execution encadree
# -----------------------------------------------------------------------------
# 1. verifie que le module prerequis est present ;
# 2. affiche la commande EXACTE qui va etre executee (le texte meme de l'Action) ;
# 3. pour une Modification, exige une confirmation explicite : seule la reponse
#    "oui" (majuscules et espaces ignores) autorise l'execution ;
# 4. execute l'Action avec les parametres valides et intercepte toute erreur.
# Entree : intention (L1) + parametres valides (L4)
# Sortie : objet { Statut ; Resultat ; Message ; Commande }
#          Statut = Execute | Annule | Simule | Erreur | Indisponible
# La saisie de la confirmation est passee en parametre (-LireReponse) pour que
# les tests puissent simuler une reponse sans clavier.
# =============================================================================

function Get-ApercuCommande {
    # Renvoie le code de l'Action tel qu'il sera execute, sans la ligne param($P),
    # suivi des valeurs des parametres.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Intention,
        [hashtable]$Parametres = @{}
    )
    $lignes = @($Intention.Action.ToString() -split "`r?`n" | Where-Object {
        $_.Trim() -ne '' -and $_ -notmatch '^\s*param\(\$P\)\s*$'
    })
    $indentation = ($lignes | ForEach-Object { $_.Length - $_.TrimStart().Length } | Measure-Object -Minimum).Minimum
    $texte = ($lignes | ForEach-Object { $_.Substring($indentation) }) -join [Environment]::NewLine

    if ($Parametres.Count -gt 0) {
        $valeurs = $Parametres.GetEnumerator() | Sort-Object Name | ForEach-Object {
            $affichee = if ($null -eq $_.Value) { '(aucune)' } else { $_.Value }
            '$P.' + $_.Name + ' = ' + $affichee
        }
        $texte += [Environment]::NewLine + '# avec ' + ($valeurs -join ', ')
    }
    $texte
}

function Invoke-IntentionEncadree {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Intention,
        [hashtable]$Parametres = @{},

        # Affiche la commande sans l'executer (aucune confirmation demandee)
        [switch]$Simulation,

        # Fonction qui pose la question de confirmation et renvoie la reponse saisie
        [scriptblock]$LireReponse = { param($question) Read-Host $question }
    )

    $commande = Get-ApercuCommande -Intention $Intention -Parametres $Parametres

    # --- 1. Prerequis
    if ($Intention.Prerequis -and -not (Get-Module -ListAvailable -Name $Intention.Prerequis)) {
        return [pscustomobject]@{
            Statut = 'Indisponible'; Resultat = $null; Commande = $commande
            Message = "Demande indisponible sur ce poste : module '$($Intention.Prerequis)' absent"
        }
    }

    # --- 2. Affichage de la commande exacte
    $couleur = if ($Intention.Type -eq 'Modification') { 'Yellow' } else { 'Cyan' }
    Write-Host ''
    Write-Host "Commande ($($Intention.Type)) :" -ForegroundColor $couleur
    Write-Host $commande -ForegroundColor $couleur

    if ($Simulation) {
        return [pscustomobject]@{ Statut = 'Simule'; Resultat = $null; Commande = $commande; Message = 'Simulation : rien n a ete execute' }
    }

    # --- 3. Confirmation obligatoire pour une modification
    if ($Intention.Type -eq 'Modification') {
        Write-Host 'ATTENTION : cette commande MODIFIE le systeme.' -ForegroundColor Yellow
        $reponse = [string](& $LireReponse 'Tapez oui pour confirmer (toute autre reponse annule)')
        if ($reponse.Trim().ToLowerInvariant() -ne 'oui') {
            return [pscustomobject]@{ Statut = 'Annule'; Resultat = $null; Commande = $commande; Message = 'Annule : confirmation non donnee' }
        }
    }

    # --- 4. Execution : toute erreur, meme non bloquante, est interceptee
    $ErrorActionPreference = 'Stop'
    try {
        $resultat = & $Intention.Action $Parametres
        return [pscustomobject]@{ Statut = 'Execute'; Resultat = $resultat; Commande = $commande; Message = 'Commande executee' }
    }
    catch {
        return [pscustomobject]@{ Statut = 'Erreur'; Resultat = $null; Commande = $commande; Message = "Erreur : $($_.Exception.Message)" }
    }
}
