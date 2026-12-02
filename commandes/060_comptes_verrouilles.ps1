# =============================================================================
# Commande 060 : comptes_verrouilles
# Lister les comptes AD verrouilles
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'comptes_verrouilles'
    Libelle    = 'Lister les comptes AD verrouilles'
    Type       = 'Lecture'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\bverrouill'       = 4
        '\block'            = 3
        '\bbloque(s|e|es)?\b' = 3
        '\bcomptes?\b'      = 1
    }
    Exemples   = @('quels comptes sont verrouilles', 'y a t il des comptes bloques', 'comptes locked out')
    Parametres = @()
    Action     = {
        param($P)
        Search-ADAccount -LockedOut -UsersOnly | Select-Object SamAccountName, Name, LastLogonDate
    }
}
