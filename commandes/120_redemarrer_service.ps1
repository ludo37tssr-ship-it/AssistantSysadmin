# =============================================================================
# Commande 120 : redemarrer_service
# Redemarrer un service (confirmation obligatoire)
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

# Motif d'un nom (login, service, groupe) : minuscules, chiffres, . _ - uniquement
$nom = '[a-z0-9._-]+'

[pscustomobject]@{
    Id         = 'redemarrer_service'
    Libelle    = 'Redemarrer un service (confirmation obligatoire)'
    Type       = 'Modification'
    Prerequis  = $null
    MotsCles   = @{
        '\bredemarr'        = 4
        '\brelanc'          = 4
        '\brestart'         = 4
        '\bservices?\b'     = 1
    }
    Exemples   = @('redemarre le service spooler', 'relance le service wuauserv', 'restart service dnscache')
    Parametres = @(
        @{ Nom = 'Service'; Type = 'Texte'; Obligatoire = $true; Defaut = $null
           Motifs = @("\bservices?\s+(?<v>$nom)", "\b(redemarr\w*|relanc\w*|restart)\s+(le\s+|la\s+|l\s+)?(?<v>$nom)")
           Verification = { param($v) [bool](Get-Service -Name $v -ErrorAction SilentlyContinue) }
           MessageRefus = 'service introuvable' }
    )
    Action     = {
        param($P)
        Restart-Service -Name $P.Service -PassThru | Select-Object Name, DisplayName, Status
    }
}
