# =============================================================================
# Lot L1 - Catalogue des intentions
# -----------------------------------------------------------------------------
# Seul endroit du projet qui contient du code executable. Chaque intention :
#   Id         identifiant unique (minuscules et _)
#   Libelle    description affichee dans l'aide
#   Type       'Lecture' ou 'Modification' (une modification exige une confirmation)
#   Prerequis  module PowerShell necessaire, ou $null
#   MotsCles   motifs regex (texte normalise : minuscules, sans accents) => poids
#   Exemples   phrases qui doivent etre reconnues comme cette intention
#   Parametres definitions des parametres extraits de la phrase (lot L4)
#   Action     code execute ; il recoit une hashtable $P de parametres valides
# Les textes sont volontairement sans accents : Windows PowerShell 5.1 lit mal
# les fichiers UTF-8 sans BOM.
# =============================================================================

function Get-AssistantCatalogue {
    [CmdletBinding()]
    param()

    # Motifs reutilises pour extraire un nom (login, service, groupe) :
    # lettres minuscules, chiffres, point, tiret et tiret bas uniquement.
    $nom = '[a-z0-9._-]+'

    @(
        # ---------------------------------------------------------------- 1
        [pscustomobject]@{
            Id         = 'services_arretes'
            Libelle    = 'Lister les services arretes'
            Type       = 'Lecture'
            Prerequis  = $null
            MotsCles   = @{
                '\bservices?\b'                                      = 2
                '\barret'                                            = 3
                '\bstopp'                                            = 3
                'ne (tourne|tournent|fonctionne|fonctionnent) pas'   = 3
                '\binacti(f|fs|ve|ves)\b'                            = 2
            }
            Exemples   = @('quels services sont arretes', 'liste les services stoppes', 'les services qui ne tournent pas')
            Parametres = @()
            Action     = {
                param($P)
                Get-Service | Where-Object Status -eq 'Stopped' | Sort-Object DisplayName |
                    Select-Object Name, DisplayName, StartType
            }
        }

        # ---------------------------------------------------------------- 2
        [pscustomobject]@{
            Id         = 'processus_gourmands'
            Libelle    = 'Lister les processus les plus gourmands en CPU'
            Type       = 'Lecture'
            Prerequis  = $null
            MotsCles   = @{
                '\bprocessus\b'     = 3
                '\bprocess\b'       = 3
                '\bgourmand'        = 3
                '\bconsomm'         = 2
                '\bcpu\b'           = 2
                '\bprocesseur'      = 2
                '\bmemoire\b'       = 1
                '\bram\b'           = 1
            }
            Exemples   = @('quels processus consomment le plus', 'top 10 des processus gourmands', 'qui utilise le cpu')
            Parametres = @(
                @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 5; Min = 1; Max = 50
                   Motifs = @('\btop\s+(?<v>\d+)\b', '(?<v>\d+)\s+(premiers\s+)?(processus|process)\b') }
            )
            Action     = {
                param($P)
                Get-Process | Sort-Object CPU -Descending | Select-Object -First $P.Nombre Name, Id, CPU,
                    @{ Name = 'MemoireMo'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } }
            }
        }

        # ---------------------------------------------------------------- 3
        [pscustomobject]@{
            Id         = 'espace_disque'
            Libelle    = 'Afficher l''espace disque des lecteurs'
            Type       = 'Lecture'
            Prerequis  = $null
            MotsCles   = @{
                '\bdisques?\b'      = 3
                '\bespace\b'        = 2
                '\bstockage\b'      = 3
                '\bplace\b'         = 1
                '\blibre'           = 1
                '\bplein'           = 2
                '\bvolumes?\b'      = 2
                '\blecteurs?\b'     = 2
            }
            Exemples   = @('combien reste t il de place sur le disque', 'espace disque libre', 'le stockage est il plein')
            Parametres = @()
            Action     = {
                param($P)
                Get-PSDrive -PSProvider FileSystem | Where-Object { $null -ne $_.Used } | Select-Object Name,
                    @{ Name = 'UtiliseGo'; Expression = { [math]::Round($_.Used / 1GB, 1) } },
                    @{ Name = 'LibreGo';   Expression = { [math]::Round($_.Free / 1GB, 1) } },
                    @{ Name = 'PctLibre';  Expression = { if (($_.Used + $_.Free) -gt 0) { [math]::Round(100 * $_.Free / ($_.Used + $_.Free), 1) } else { 0 } } }
            }
        }

        # ---------------------------------------------------------------- 4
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

        # ---------------------------------------------------------------- 5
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

        # ---------------------------------------------------------------- 6
        [pscustomobject]@{
            Id         = 'comptes_verrouilles'
            Libelle    = 'Lister les comptes AD verrouilles'
            Type       = 'Lecture'
            Prerequis  = 'ActiveDirectory'
            MotsCles   = @{
                '\bverrouill'       = 4
                '\block'            = 3
                '\bbloque(s|e|es)?\b' = 3
                '\bcomptes?\b'      = 1
            }
            Exemples   = @('quels comptes sont verrouilles', 'y a t il des comptes bloques', 'comptes locked out')
            Parametres = @()
            Action     = {
                param($P)
                Search-ADAccount -LockedOut -UsersOnly | Select-Object SamAccountName, Name, LastLogonDate
            }
        }

        # ---------------------------------------------------------------- 7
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

        # ---------------------------------------------------------------- 8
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

        # ---------------------------------------------------------------- 9
        [pscustomobject]@{
            Id         = 'ports_ecoute'
            Libelle    = 'Lister les ports TCP en ecoute et leur processus'
            Type       = 'Lecture'
            Prerequis  = 'NetTCPIP'
            MotsCles   = @{
                '\bports?\b'        = 3
                '\becoute\b'        = 3
                '\blisten'          = 3
                '\bouverts?\b'      = 2
            }
            Exemples   = @('quels ports sont ouverts', 'ports en ecoute', 'liste des ports listen')
            Parametres = @()
            Action     = {
                param($P)
                Get-NetTCPConnection -State Listen | Sort-Object LocalPort -Unique |
                    Select-Object LocalAddress, LocalPort, OwningProcess,
                        @{ Name = 'Processus'; Expression = { (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName } }
            }
        }

        # ---------------------------------------------------------------- 10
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

        # ---------------------------------------------------------------- 11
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

        # ---------------------------------------------------------------- 12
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

        # ---------------------------------------------------------------- 13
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

        # ---------------------------------------------------------------- 14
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
    )
}
