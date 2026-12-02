# =============================================================================
# Commande 140 : desactiver_compte
# Desactiver un compte AD (confirmation obligatoire)
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

# Motif d'un nom (login, service, groupe) : minuscules, chiffres, . _ - uniquement
$nom = '[a-z0-9._-]+'

[pscustomobject]@{
    Id         = 'desactiver_compte'
    Libelle    = 'Desactiver un compte AD (confirmation obligatoire)'
    Type       = 'Modification'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\bdesactiver\b'                                    = 4
        '\bdesactive (le|la|l|ce|cet|un|une|du)\b'          = 4
        '\bcomptes?\b'                                      = 1
    }
    Exemples   = @('desactive le compte c.dubois', 'desactiver l utilisateur k.haddad', 'il faut desactiver le compte de j.petit')
    Parametres = @(
        @{ Nom = 'Login'; Type = 'Texte'; Obligatoire = $true; Defaut = $null
           Motifs = @("\b(comptes?|utilisateurs?)\s+(de\s+)?(?<v>$nom)", "\bdesactiv\w*\s+(le\s+|la\s+|l\s+)?(?<v>$nom)")
           # Refuse l'Administrateur integre (RID 500), krbtgt (RID 502) et le compte qui lance l'assistant
           Verification = {
               param($v)
               $u = Get-ADUser -Filter "SamAccountName -eq '$v'"
               [bool]($u -and $u.SID.Value -notmatch '-(500|502)$' -and $v -ne $env:USERNAME)
           }
           MessageRefus = 'compte introuvable ou protege (Administrateur, krbtgt, compte courant)' }
    )
    Action     = {
        param($P)
        Disable-ADAccount -Identity $P.Login
        Get-ADUser -Identity $P.Login | Select-Object SamAccountName, Name, Enabled
    }
}
