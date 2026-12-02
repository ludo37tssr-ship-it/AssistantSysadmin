# =============================================================================
# Commande 130 : deverrouiller_compte
# Deverrouiller un compte AD (confirmation obligatoire)
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

# Motif d'un nom (login, service, groupe) : minuscules, chiffres, . _ - uniquement
$nom = '[a-z0-9._-]+'

[pscustomobject]@{
    Id         = 'deverrouiller_compte'
    Libelle    = 'Deverrouiller un compte AD (confirmation obligatoire)'
    Type       = 'Modification'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\bdeverrouill'     = 4
        '\bunlock'          = 4
        '\bdebloqu'         = 4
        '\bcomptes?\b'      = 1
    }
    Exemples   = @('deverrouille le compte c.dubois', 'debloque l utilisateur t.roux', 'unlock compte j.petit')
    Parametres = @(
        @{ Nom = 'Login'; Type = 'Texte'; Obligatoire = $true; Defaut = $null
           Motifs = @("\b(comptes?|utilisateurs?)\s+(de\s+)?(?<v>$nom)", "\b(deverrouill\w*|debloqu\w*|unlock)\s+(le\s+|la\s+|l\s+)?(?<v>$nom)")
           Verification = { param($v) [bool](Get-ADUser -Filter "SamAccountName -eq '$v'") }
           MessageRefus = 'compte introuvable' }
    )
    Action     = {
        param($P)
        Unlock-ADAccount -Identity $P.Login
        Get-ADUser -Identity $P.Login -Properties LockedOut | Select-Object SamAccountName, Name, LockedOut
    }
}
