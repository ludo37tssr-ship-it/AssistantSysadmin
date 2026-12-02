# =============================================================================
# Lot L6 - Aide et demandes non reconnues
# -----------------------------------------------------------------------------
# Get-AideAssistant       : liste des demandes disponibles (ou d'une selection)
# Get-SuggestionsDemande  : propose les demandes les plus proches d'une phrase
#                           non reconnue, en comptant les mots significatifs
#                           communs avec les exemples et le libelle de chaque
#                           intention.
# Entree : texte normalise (lot L2) + catalogue (lot L1)
# Sortie : liste { Id ; Type ; Libelle ; Exemple } (aide) ou { Id ; Libelle ; Exemple } (suggestions)
# =============================================================================

function Get-AideAssistant {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object[]]$Catalogue,
        # Limite l'aide a certaines intentions (ex : candidats d'une demande ambigue)
        [string[]]$Ids
    )
    $Catalogue | Where-Object { -not $Ids -or ($Ids -contains $_.Id) } | ForEach-Object {
        [pscustomobject]@{ Id = $_.Id; Type = $_.Type; Libelle = $_.Libelle; Exemple = @($_.Exemples)[0] }
    }
}

function Get-MotsSignificatifs {
    # Decoupe un texte en mots d'au moins 3 lettres, sans les mots trop courants,
    # avec une racine simple (retrait du s final : "comptes" -> "compte").
    [CmdletBinding()]
    param([AllowEmptyString()][string]$Texte)
    $courants = @(
        'les', 'des', 'une', 'qui', 'que', 'quel', 'quels', 'quelle', 'quelles', 'est', 'sont',
        'pour', 'dans', 'sur', 'moi', 'mon', 'mes', 'avec', 'par', 'pas', 'plus', 'montre',
        'liste', 'lister', 'affiche', 'afficher', 'donne', 'il', 'y', 'a', 't'
    )
    $mots = $Texte.ToLowerInvariant() -split '[^a-z0-9]+' | Where-Object { $_.Length -ge 3 -and $courants -notcontains $_ }
    $mots | ForEach-Object {
        if ($_.Length -gt 3 -and $_.EndsWith('s')) { $_.Substring(0, $_.Length - 1) } else { $_ }
    } | Select-Object -Unique
}

function Get-SuggestionsDemande {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Texte,
        [Parameter(Mandatory)][object[]]$Catalogue,
        [ValidateRange(1, 20)][int]$Nombre = 3
    )
    $motsDemande = @(Get-MotsSignificatifs -Texte $Texte)
    if ($motsDemande.Count -eq 0) { return }

    $classement = for ($i = 0; $i -lt $Catalogue.Count; $i++) {
        $intention = $Catalogue[$i]
        $reference = @(Get-MotsSignificatifs -Texte ((@($intention.Exemples) + $intention.Libelle) -join ' '))
        $communs = @($motsDemande | Where-Object { $reference -contains $_ }).Count
        [pscustomobject]@{
            Id = $intention.Id; Libelle = $intention.Libelle; Exemple = @($intention.Exemples)[0]
            Communs = $communs; Ordre = $i
        }
    }

    $classement | Where-Object { $_.Communs -gt 0 } |
        Sort-Object -Property @{ Expression = 'Communs'; Descending = $true }, @{ Expression = 'Ordre'; Descending = $false } |
        Select-Object -First $Nombre -Property Id, Libelle, Exemple
}
