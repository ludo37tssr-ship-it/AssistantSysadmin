# =============================================================================
# Commande 090 : ports_ecoute
# Lister les ports TCP en ecoute et leur processus
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'ports_ecoute'
    Libelle    = 'Lister les ports TCP en ecoute et leur processus'
    Type       = 'Lecture'
    Prerequis  = 'NetTCPIP'
    MotsCles   = @{
        '\bports?\b'        = 3
        '\becoute\b'        = 3
        '\blisten'          = 3
        '\bouverts?\b'      = 2
    }
    Exemples   = @('quels ports sont ouverts', 'ports en ecoute', 'liste des ports listen')
    Parametres = @()
    Action     = {
        param($P)
        Get-NetTCPConnection -State Listen | Sort-Object LocalPort -Unique |
            Select-Object LocalAddress, LocalPort, OwningProcess,
                @{ Name = 'Processus'; Expression = { (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName } }
    }
}
