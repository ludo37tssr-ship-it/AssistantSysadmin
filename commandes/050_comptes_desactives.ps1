# =============================================================================
# Commande 050 : comptes_desactives
# Lister les comptes AD desactives
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'comptes_desactives'
    Libelle    = 'Lister les comptes AD desactives'
    Type       = 'Lecture'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\bcomptes? (utilisateurs? )?desactive' = 4
        '\butilisateurs? desactive'             = 4
        '\bdesacti(ves|vees)\b'                 = 3
        '\bcomptes?\b'                          = 1
    }
    Exemples   = @('liste les comptes desactives', 'quels utilisateurs sont desactives', 'montre les comptes utilisateurs desactives')
    Parametres = @()
    Action     = {
        param($P)
        Get-ADUser -Filter 'Enabled -eq $false' | Sort-Object SamAccountName |
            Select-Object SamAccountName, Name, DistinguishedName
    }
}
