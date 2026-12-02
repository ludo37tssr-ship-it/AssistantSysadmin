# =============================================================================
# Commande 100 : config_ip
# Afficher la configuration IP des cartes reseau
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'config_ip'
    Libelle    = 'Afficher la configuration IP des cartes reseau'
    Type       = 'Lecture'
    Prerequis  = 'NetTCPIP'
    MotsCles   = @{
        '\bip\b'                    = 3
        '\bipconfig\b'              = 4
        '\bpasserelle\b'            = 2
        '\bdns\b'                   = 2
        '\bcartes? reseau\b'        = 3
        '\bconfiguration reseau\b'  = 3
        '\breseau\b'                = 1
    }
    Exemples   = @('quelle est mon adresse ip', 'configuration reseau du serveur', 'affiche la passerelle et le dns')
    Parametres = @()
    Action     = {
        param($P)
        Get-NetIPConfiguration | Select-Object InterfaceAlias,
            @{ Name = 'IPv4';       Expression = { $_.IPv4Address.IPAddress -join ', ' } },
            @{ Name = 'Passerelle'; Expression = { $_.IPv4DefaultGateway.NextHop -join ', ' } },
            @{ Name = 'DNS';        Expression = { $_.DNSServer.ServerAddresses -join ', ' } }
    }
}
