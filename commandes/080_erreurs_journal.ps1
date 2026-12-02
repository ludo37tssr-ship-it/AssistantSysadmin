# =============================================================================
# Commande 080 : erreurs_journal
# Afficher les dernieres erreurs du journal Systeme
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'erreurs_journal'
    Libelle    = 'Afficher les dernieres erreurs du journal Systeme'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\berreurs?\b'                  = 2
        '\bjournal\b|\bjournaux\b'      = 3
        '\blogs?\b'                     = 3
        '\bevenements?\b|\bevent'       = 3
        '\bsysteme\b'                   = 1
    }
    Exemples   = @('dernieres erreurs du journal systeme', 'montre les 20 derniers evenements en erreur', 'erreurs dans les logs')
    Parametres = @(
        @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 10; Min = 1; Max = 100
           Motifs = @('(?<v>\d+)\s+(dernier(e|s|es)?\s+)?(erreurs?|evenements?|events?)\b') }
    )
    Action     = {
        param($P)
        Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1, 2 } -MaxEvents $P.Nombre -ErrorAction SilentlyContinue |
            Select-Object TimeCreated, Id, ProviderName, Message
    }
}
