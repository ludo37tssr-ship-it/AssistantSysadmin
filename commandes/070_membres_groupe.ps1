# =============================================================================
# Commande 070 : membres_groupe
# Lister les membres d'un groupe AD (par defaut : Admins du domaine)
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

# Motif d'un nom (login, service, groupe) : minuscules, chiffres, . _ - uniquement
$nom = '[a-z0-9._-]+'

[pscustomobject]@{
    Id         = 'membres_groupe'
    Libelle    = 'Lister les membres d''un groupe AD (par defaut : Admins du domaine)'
    Type       = 'Lecture'
    Prerequis  = 'ActiveDirectory'
    MotsCles   = @{
        '\bmembres?\b'               = 3
        '\bgroupes?\b'               = 2
        '\bappartien'                = 2
        '\badmins?\b'                = 1
        '\bqui (est|sont) dans\b'    = 2
    }
    Exemples   = @('qui sont les membres des admins du domaine', 'membres du groupe grp-direction', 'qui est dans le groupe grp-rh-tous')
    Parametres = @(
        @{ Nom = 'Groupe'; Type = 'Texte'; Obligatoire = $false; Defaut = $null
           Motifs = @("\bgroupes?\s+(?<v>$nom)") }
    )
    Action     = {
        param($P)
        if ($P.Groupe) { $groupe = Get-ADGroup -Identity $P.Groupe }
        else           { $groupe = Get-ADGroup -Identity "$((Get-ADDomain).DomainSID.Value)-512" }
        Get-ADGroupMember -Identity $groupe -Recursive | Sort-Object Name |
            Select-Object Name, SamAccountName, objectClass
    }
}
