# =============================================================================
# Lot L9 - Synthese vocale (optionnelle)
# -----------------------------------------------------------------------------
# L'assistant peut annoncer a voix haute un court resume de chaque reponse,
# grace au moteur de synthese vocale de Windows (SAPI, objet COM SAPI.SpVoice).
# Il ne lit jamais les tableaux de resultats : seulement une phrase courte.
#
# La voix est un simple scriptblock "parleur" passe a Start-Assistant
# (-Parleur), comme le reconnaisseur IA : les tests le remplacent par une liste
# qui note les phrases, sans haut-parleur ni SAPI.
#
# Le fichier reste en ASCII (Windows PowerShell 5.1 lit mal l'UTF-8 sans BOM) :
# les accents des phrases parlees sont ecrits {e} {E} {a}... et convertis par
# ConvertTo-TexteAccentue, pour que la voix les prononce correctement.
# =============================================================================

function ConvertTo-TexteAccentue {
    # {e} -> e accent aigu, {E} -> e accent grave, {ee} -> e circonflexe, {a} -> a accent grave
    [CmdletBinding()]
    param([AllowEmptyString()][string]$Texte)

    $Texte.Replace('{ee}', [string][char]0x00EA).Replace('{e}', [string][char]0x00E9).Replace('{E}', [string][char]0x00E8).Replace('{a}', [string][char]0x00E0)
}

function Get-TexteParle {
    # Phrase courte annoncee apres une demande, selon son statut
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Entree)

    $texte = switch ($Entree.Statut) {
        'Execute' {
            $nombre = @($Entree.Resultat | Where-Object { $null -ne $_ }).Count
            if ($nombre -eq 0)     { 'Aucun r{e}sultat.' }
            elseif ($nombre -eq 1) { 'Voici le r{e}sultat.' }
            else                   { "Voici les r{e}sultats : $nombre lignes." }
        }
        'Annule'            { 'Annul{e}, aucune modification effectu{e}e.' }
        'Simule'            { 'Simulation : la commande n''a pas {e}t{e} ex{e}cut{e}e.' }
        'Erreur'            { 'La commande a {e}chou{e}. Le d{e}tail est affich{e}.' }
        'Indisponible'      { 'Cette demande n''est pas disponible sur ce poste.' }
        'ParametreInvalide' { 'Demande comprise, mais un param{E}tre est invalide.' }
        'Ambigue'           { 'Plusieurs demandes sont possibles, pr{e}cisez.' }
        default {
            if (@($Entree.Suggestions).Count -gt 0) { 'Je n''ai pas compris. Voici des suggestions.' }
            else                                     { 'Je n''ai pas compris. Voici la liste des demandes.' }
        }
    }
    ConvertTo-TexteAccentue $texte
}

function Get-PhraseVoix {
    # Phrases fixes : accueil, confirmation, aide, fin de session
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidateSet('Accueil', 'Confirmation', 'Aide', 'Fin')][string]$Moment)

    $texte = switch ($Moment) {
        'Accueil'      { 'Assistant pr{ee}t. Que voulez-vous faire ?' }
        'Confirmation' { 'Attention, cette commande modifie le syst{E}me. Tapez oui pour confirmer.' }
        'Aide'         { 'Voici la liste des demandes.' }
        'Fin'          { 'Au revoir.' }
    }
    ConvertTo-TexteAccentue $texte
}

function New-VoixAssistant {
    # Cree la voix Windows (SAPI) et choisit une voix francaise si elle est installee.
    # Renvoie $null si la synthese vocale n'est pas disponible : l'assistant continue sans voix.
    [CmdletBinding()]
    param([int]$Vitesse = 0)

    try {
        $voix = New-Object -ComObject 'SAPI.SpVoice' -ErrorAction Stop
    }
    catch {
        return $null
    }

    # Attribut Language d'une voix SAPI : code de langue en hexadecimal, 40C = francais (France)
    $francaise = $null
    try {
        foreach ($jeton in $voix.GetVoices()) {
            if ($null -eq $francaise -and ([string]$jeton.GetAttribute('Language')) -match '(^|;)40c($|;)') {
                $francaise = $jeton
            }
        }
        if ($francaise) { $voix.Voice = $francaise }
    }
    catch {
        # Liste des voix illisible : on garde la voix par defaut
    }

    if ($Vitesse -ge -10 -and $Vitesse -le 10) { $voix.Rate = $Vitesse }
    $voix
}

function Invoke-ParoleAssistant {
    # Prononce le texte. Ne fait jamais echouer l'assistant : sans voix ou en cas
    # d'erreur (pas de carte son...), il ne se passe simplement rien.
    [CmdletBinding()]
    param(
        [object]$Voix,
        [AllowEmptyString()][string]$Texte
    )

    if ($null -eq $Voix -or [string]::IsNullOrWhiteSpace($Texte)) { return }
    try   { $null = $Voix.Speak($Texte) }
    catch { Write-Verbose "Synthese vocale indisponible : $($_.Exception.Message)" }
}
