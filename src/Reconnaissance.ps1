# =============================================================================
# Lot L3 - Reconnaissance par mots-cles
# -----------------------------------------------------------------------------
# Calcule un score pour chaque intention du catalogue : somme des poids des
# motifs (regex) trouves dans le texte normalise. Retient la meilleure intention
# si son score atteint le seuil.
# Entree : texte normalise (lot L2) + catalogue (lot L1)
# Sortie : objet { Intention ; Score ; Ambigu ; Candidats } ou $null
#   Ambigu = $true si plusieurs intentions ont le meilleur score : l'appelant
#   doit alors demander a l'utilisateur de preciser au lieu d'executer.
# =============================================================================

function Find-IntentionParMotsCles {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Texte,

        [Parameter(Mandatory)]
        [object[]]$Catalogue,

        [ValidateRange(1, 100)]
        [int]$SeuilMinimum = 2
    )

    if ([string]::IsNullOrWhiteSpace($Texte)) { return $null }

    # Score de chaque intention ; Ordre = position dans le catalogue (departage stable)
    $scores = for ($i = 0; $i -lt $Catalogue.Count; $i++) {
        $intention = $Catalogue[$i]
        $score = 0
        foreach ($motif in $intention.MotsCles.Keys) {
            if ($Texte -match $motif) { $score += $intention.MotsCles[$motif] }
        }
        [pscustomobject]@{ Intention = $intention; Score = $score; Ordre = $i }
    }

    $retenus = @($scores | Where-Object { $_.Score -ge $SeuilMinimum } |
        Sort-Object -Property @{ Expression = 'Score'; Descending = $true }, @{ Expression = 'Ordre'; Descending = $false })

    if ($retenus.Count -eq 0) { return $null }

    $meilleur = $retenus[0]
    $exAequo  = @($retenus | Where-Object { $_.Score -eq $meilleur.Score })

    [pscustomobject]@{
        Intention = $meilleur.Intention
        Score     = $meilleur.Score
        Ambigu    = ($exAequo.Count -gt 1)
        Candidats = @($exAequo | ForEach-Object { $_.Intention.Id })
    }
}
