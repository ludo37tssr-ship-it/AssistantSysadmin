# =============================================================================
# Commande 030 : espace_disque
# Afficher l'espace disque des lecteurs
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'espace_disque'
    Libelle    = 'Afficher l''espace disque des lecteurs'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\bdisques?\b'      = 3
        '\bespace\b'        = 2
        '\bstockage\b'      = 3
        '\bplace\b'         = 1
        '\blibre'           = 1
        '\bplein'           = 2
        '\bvolumes?\b'      = 2
        '\blecteurs?\b'     = 2
    }
    Exemples   = @('combien reste t il de place sur le disque', 'espace disque libre', 'le stockage est il plein')
    Parametres = @()
    Action     = {
        param($P)
        Get-PSDrive -PSProvider FileSystem | Where-Object { $null -ne $_.Used } | Select-Object Name,
            @{ Name = 'UtiliseGo'; Expression = { [math]::Round($_.Used / 1GB, 1) } },
            @{ Name = 'LibreGo';   Expression = { [math]::Round($_.Free / 1GB, 1) } },
            @{ Name = 'PctLibre';  Expression = { if (($_.Used + $_.Free) -gt 0) { [math]::Round(100 * $_.Free / ($_.Used + $_.Free), 1) } else { 0 } } }
    }
}
