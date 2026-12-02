# =============================================================================
# Commande 010 : services_arretes
# Lister les services arretes
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'services_arretes'
    Libelle    = 'Lister les services arretes'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\bservices?\b'                                      = 2
        '\barret'                                            = 3
        '\bstopp'                                            = 3
        'ne (tourne|tournent|fonctionne|fonctionnent) pas'   = 3
        '\binacti(f|fs|ve|ves)\b'                            = 2
    }
    Exemples   = @('quels services sont arretes', 'liste les services stoppes', 'les services qui ne tournent pas')
    Parametres = @()
    Action     = {
        param($P)
        Get-Service | Where-Object Status -eq 'Stopped' | Sort-Object DisplayName |
            Select-Object Name, DisplayName, StartType
    }
}
