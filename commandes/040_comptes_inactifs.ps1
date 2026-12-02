# =============================================================================
# Commande 040 : comptes_inactifs
# Lister les comptes AD actifs mais inutilises depuis N jours
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'comptes_inactifs'
    Libelle    = 'Lister les comptes AD actifs mais inutilises depuis N jours'
    Type       = 'Lecture'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\binacti(f|fs|ve|ves)\b'   = 3
        '\bplus connecte'           = 3
        '\bpas connecte'            = 2
        'derniere connexion'        = 3
        '\bcomptes?\b'              = 1
        '\butilisateurs?\b'         = 1
        '\bjours?\b'                = 1
    }
    Exemples   = @('montre moi les comptes inactifs', 'utilisateurs inactifs depuis 60 jours', 'qui ne s est plus connecte depuis 30 jours')
    Parametres = @(
        @{ Nom = 'Jours'; Type = 'Entier'; Obligatoire = $false; Defaut = 90; Min = 1; Max = 3650
           Motifs = @('(?<v>\d+)\s*jours?\b') }
    )
    Action     = {
        param($P)
        $limite = (Get-Date).AddDays(-$P.Jours)
        Get-ADUser -Filter 'Enabled -eq $true' -Properties LastLogonDate, WhenCreated |
            Where-Object { ($_.LastLogonDate -and $_.LastLogonDate -lt $limite) -or
                           (-not $_.LastLogonDate -and $_.WhenCreated -lt $limite) } |
            Sort-Object LastLogonDate | Select-Object SamAccountName, Name, LastLogonDate, WhenCreated
    }
}
