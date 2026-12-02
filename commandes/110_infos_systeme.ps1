# =============================================================================
# Commande 110 : infos_systeme
# Afficher les informations systeme et la duree de fonctionnement
# -----------------------------------------------------------------------------
# Un fichier = une commande. Ce fichier renvoie UN SEUL objet [pscustomobject].
# Nom du fichier : <numero sur 3 chiffres>_<Id>.ps1 (le numero fixe l'ordre).
# Mode d'emploi pour ajouter une commande : CONTRIBUTING.md
# =============================================================================

[pscustomobject]@{
    Id         = 'infos_systeme'
    Libelle    = 'Afficher les informations systeme et la duree de fonctionnement'
    Type       = 'Lecture'
    Prerequis  = $null
    MotsCles   = @{
        '\bsysteme\b'                       = 2
        '\buptime\b'                        = 4
        '\bdepuis quand\b'                  = 2
        '\bdemarr'                          = 2
        '\bversion\b'                       = 2
        '\bos\b'                            = 2
        '\binfos?\b|\binformations?\b'      = 2
        '\ballume'                          = 2
    }
    Exemples   = @('infos systeme', 'depuis quand le serveur est allume', 'quelle version de windows')
    Parametres = @()
    Action     = {
        param($P)
        $os = Get-CimInstance Win32_OperatingSystem
        [pscustomobject]@{
            Serveur             = $os.CSName
            Systeme             = $os.Caption
            Version             = $os.Version
            DernierDemarrage    = $os.LastBootUpTime
            DureeFonctionnement = '{0:%d} j {0:hh} h {0:mm} min' -f ((Get-Date) - $os.LastBootUpTime)
            MemoireTotaleGo     = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
            MemoireLibreGo      = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
        }
    }
}
