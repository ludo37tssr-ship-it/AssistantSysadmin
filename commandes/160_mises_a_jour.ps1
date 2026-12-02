# =============================================================================
# Commande 160 : mises_a_jour
# Lister les dernieres mises a jour Windows installees
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'mises_a_jour'
    Libelle    = 'Lister les dernieres mises a jour Windows installees'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\bmises? a jour\b' = 4
        '\bmaj\b'           = 3
        '\bhotfix'          = 4
        '\bkb\b'            = 3
        '\bcorrectifs?\b'   = 3
        '\bupdates?\b'      = 3
        '\bpatch'           = 3
    }
    Exemples   = @('quelles mises a jour sont installees', 'liste les 5 derniers correctifs', 'montre les hotfix installes')
    Parametres = @(
        @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 10; Min = 1; Max = 100
           Motifs = @('\btop\s+(?<v>\d+)\b', '\b(?<v>\d+)\s+(dernier\w*\s+|premier\w*\s+)?(mises?|maj|hotfix\w*|kb|correctifs?|updates?|patch\w*)\b') }
    )
    Action     = {
        param($P)
        Get-HotFix | Sort-Object InstalledOn -Descending |
            Select-Object -First $P.Nombre HotFixID, Description, InstalledOn, InstalledBy
    }
}
