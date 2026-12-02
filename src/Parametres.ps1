# =============================================================================
# Lot L4 - Extraction et validation des parametres
# -----------------------------------------------------------------------------
# Pour chaque parametre defini dans l'intention (lot L1) :
#   1. cherche une valeur avec les motifs regex (groupe nomme (?<v>...)),
#      en ignorant les mots vides ("le", "compte", "service"...) ;
#   2. applique la valeur par defaut, ou signale un parametre obligatoire manquant ;
#   3. valide la valeur : entier dans les bornes, ou texte limite a [a-z0-9._-] ;
#   4. lance la Verification de l'intention (existence du service, du compte...),
#      sauf si -SansVerification est demande (tests, simulation).
# Entree : texte normalise (lot L2) + intention (lot L1)
# Sortie : objet { Valide ; Parametres (hashtable) ; Erreurs (liste de messages) }
# Ecrit sans 'continue' ni 'break' (defaut de Windows PowerShell 5.1 rencontre au TP8).
# =============================================================================

function Find-ValeurParametre {
    # Renvoie la premiere valeur capturee par un motif qui n'est pas un mot vide, ou $null
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Texte,
        [Parameter(Mandatory)][string[]]$Motifs
    )
    $motsVides = @(
        'le', 'la', 'les', 'l', 'de', 'du', 'des', 'un', 'une',
        'compte', 'comptes', 'utilisateur', 'utilisateurs', 'service', 'services',
        'groupe', 'groupes', 'depuis', 'jour', 'jours', 'sur', 'dans', 'et', 'ou',
        'pour', 'moi', 'mon', 'ma', 'mes'
    )
    foreach ($motif in $Motifs) {
        foreach ($correspondance in [regex]::Matches($Texte, $motif)) {
            $candidat = $correspondance.Groups['v'].Value
            if ($candidat -and ($motsVides -notcontains $candidat)) { return $candidat }
        }
    }
    return $null
}

function Test-ValeurParametre {
    # Valide une valeur trouvee. Renvoie { Valeur ; Erreur } (Erreur = $null si tout va bien)
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Definition,
        [Parameter(Mandatory)][string]$Valeur,
        [switch]$SansVerification
    )
    $nomParam = $Definition.Nom

    if ($Definition.Type -eq 'Entier') {
        $nombre = 0
        if (-not [int]::TryParse($Valeur, [ref]$nombre)) {
            return [pscustomobject]@{ Valeur = $null; Erreur = "Parametre '$nomParam' : '$Valeur' n'est pas un nombre valide" }
        }
        if ($nombre -lt $Definition.Min -or $nombre -gt $Definition.Max) {
            return [pscustomobject]@{ Valeur = $null; Erreur = "Parametre '$nomParam' : $nombre hors limites (de $($Definition.Min) a $($Definition.Max))" }
        }
        $valeurFinale = $nombre
    }
    else {
        # Defense en profondeur : meme si un motif du catalogue etait trop large,
        # aucune valeur contenant guillemet, espace, point-virgule... n'est acceptee.
        if ($Valeur -notmatch '^[a-z0-9._-]{1,64}$') {
            return [pscustomobject]@{ Valeur = $null; Erreur = "Parametre '$nomParam' : valeur '$Valeur' refusee (caracteres non autorises)" }
        }
        $valeurFinale = $Valeur
    }

    if (-not $SansVerification -and $Definition.Verification) {
        $accepte = $false
        try   { $accepte = [bool](& $Definition.Verification $valeurFinale) }
        catch { $accepte = $false }
        if (-not $accepte) {
            return [pscustomobject]@{ Valeur = $null; Erreur = "Parametre '$nomParam' : '$valeurFinale' refuse ($($Definition.MessageRefus))" }
        }
    }

    return [pscustomobject]@{ Valeur = $valeurFinale; Erreur = $null }
}

function Get-ParametresDemande {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Texte,

        [Parameter(Mandatory)]
        [object]$Intention,

        # Ne lance pas les Verification (qui interrogent le systeme ou l'AD)
        [switch]$SansVerification
    )

    $parametres = @{}
    $erreurs = New-Object System.Collections.Generic.List[string]

    foreach ($definition in @($Intention.Parametres)) {
        if ($null -ne $definition) {
            $valeur = Find-ValeurParametre -Texte $Texte -Motifs $definition.Motifs

            if ($null -eq $valeur) {
                if ($definition.Obligatoire) {
                    $erreurs.Add("Parametre '$($definition.Nom)' manquant dans la demande")
                } else {
                    $parametres[$definition.Nom] = $definition.Defaut
                }
            }
            else {
                $controle = Test-ValeurParametre -Definition $definition -Valeur $valeur -SansVerification:$SansVerification
                if ($controle.Erreur) { $erreurs.Add($controle.Erreur) }
                else                  { $parametres[$definition.Nom] = $controle.Valeur }
            }
        }
    }

    [pscustomobject]@{
        Valide     = ($erreurs.Count -eq 0)
        Parametres = $parametres
        Erreurs    = $erreurs.ToArray()
    }
}
