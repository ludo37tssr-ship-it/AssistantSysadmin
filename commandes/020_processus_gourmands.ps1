# =============================================================================
# Commande 020 : processus_gourmands
# Lister les processus les plus gourmands en CPU
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'processus_gourmands'
    Libelle    = 'Lister les processus les plus gourmands en CPU'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\bprocessus\b'     = 3
        '\bprocess\b'       = 3
        '\bgourmand'        = 3
        '\bconsomm'         = 2
        '\bcpu\b'           = 2
        '\bprocesseur'      = 2
        '\bmemoire\b'       = 1
        '\bram\b'           = 1
    }
    Exemples   = @('quels processus consomment le plus', 'top 10 des processus gourmands', 'qui utilise le cpu')
    Parametres = @(
        @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 5; Min = 1; Max = 50
           Motifs = @('\btop\s+(?<v>\d+)\b', '(?<v>\d+)\s+(premiers\s+)?(processus|process)\b') }
    )
    Action     = {
        param($P)
        Get-Process | Sort-Object CPU -Descending | Select-Object -First $P.Nombre Name, Id, CPU,
            @{ Name = 'MemoireMo'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } }
    }
}
