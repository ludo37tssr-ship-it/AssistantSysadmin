# =============================================================================
# Lot L7 - Boucle interactive et historique
# -----------------------------------------------------------------------------
# Invoke-DemandeAssistant : traite UNE demande en enchainant les lots
#     L2 normalisation -> (L8 IA optionnelle) -> L3 mots-cles -> L4 parametres
#     -> L5 execution encadree ; ou L6 suggestions si rien n'est reconnu.
#     Renvoie une entree d'historique.
# Start-Assistant         : boucle jusqu'a "quitter", commandes "aide" et
#     "historique", affichage des resultats.
# Les saisies et confirmations sont passees en parametres (-LireSaisie,
# -LireReponse) pour pouvoir tester la boucle sans clavier.
# =============================================================================

function Invoke-DemandeAssistant {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Saisie,
        [Parameter(Mandatory)][object[]]$Catalogue,
        [switch]$Simulation,
        [scriptblock]$LireReponse = { param($question) Read-Host $question },

        # Lot L8 (optionnel) : recoit la phrase et renvoie UNIQUEMENT un identifiant
        # d'intention (texte) ou $null. L'objet intention est toujours repris du
        # catalogue local : un reconnaisseur ne peut jamais fournir de code a executer.
        [scriptblock]$Reconnaisseur
    )

    $entree = [pscustomobject]@{
        Date = Get-Date; Demande = $Saisie; Source = $null; Intention = $null; Statut = $null
        Message = $null; Resultat = $null; Commande = $null; Suggestions = @(); Candidats = @()
    }
    $texte = ConvertTo-TexteNormalise -Texte $Saisie

    # --- 1. Reconnaissance : IA si disponible, sinon (ou en cas d'echec) mots-cles
    $reconnaissance = $null
    if ($Reconnaisseur) {
        $idPropose = $null
        try   { $idPropose = [string](& $Reconnaisseur $Saisie) }
        catch { $idPropose = $null }
        $intentionIA = $Catalogue | Where-Object { $_.Id -eq $idPropose } | Select-Object -First 1
        if ($intentionIA) {
            $reconnaissance = [pscustomobject]@{ Intention = $intentionIA; Ambigu = $false; Candidats = @($intentionIA.Id) }
            $entree.Source = 'IA'
        }
    }
    if (-not $reconnaissance) {
        $reconnaissance = Find-IntentionParMotsCles -Texte $texte -Catalogue $Catalogue
        if ($reconnaissance) { $entree.Source = 'MotsCles' }
    }

    if (-not $reconnaissance) {
        $entree.Statut = 'NonReconnue'
        $entree.Message = 'Demande non reconnue'
        $entree.Suggestions = @(Get-SuggestionsDemande -Texte $texte -Catalogue $Catalogue)
        return $entree
    }
    if ($reconnaissance.Ambigu) {
        $entree.Statut = 'Ambigue'
        $entree.Message = 'Plusieurs demandes correspondent : precisez votre demande'
        $entree.Candidats = @($reconnaissance.Candidats)
        return $entree
    }

    $intention = $reconnaissance.Intention
    $entree.Intention = $intention.Id

    # --- 2. Parametres
    $extraction = Get-ParametresDemande -Texte $texte -Intention $intention
    if (-not $extraction.Valide) {
        $entree.Statut = 'ParametreInvalide'
        $entree.Message = $extraction.Erreurs -join ' ; '
        return $entree
    }

    # --- 3. Execution encadree
    $execution = Invoke-IntentionEncadree -Intention $intention -Parametres $extraction.Parametres -Simulation:$Simulation -LireReponse $LireReponse
    $entree.Statut   = $execution.Statut
    $entree.Message  = $execution.Message
    $entree.Resultat = $execution.Resultat
    $entree.Commande = $execution.Commande
    $entree
}

function Show-AideAssistant {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Catalogue, [string[]]$Ids)
    Get-AideAssistant -Catalogue $Catalogue -Ids $Ids |
        Format-Table -AutoSize -Property Type, Libelle, @{ Name = 'Exemple de phrase'; Expression = { $_.Exemple } } | Out-Host
    Write-Host "Commandes : aide, historique, quitter" -ForegroundColor DarkGray
}

function Show-HistoriqueAssistant {
    [CmdletBinding()]
    param([object[]]$Historique)
    if (@($Historique).Count -eq 0) {
        Write-Host 'Aucune demande dans cette session.' -ForegroundColor DarkGray
        return
    }
    $Historique | Format-Table -AutoSize -Property @{ Name = 'Heure'; Expression = { $_.Date.ToString('HH:mm:ss') } },
        Demande, Intention, Source, Statut | Out-Host
}

function Show-ResultatDemande {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Entree, [Parameter(Mandatory)][object[]]$Catalogue)

    if ($Entree.Statut -eq 'Execute') {
        # On retire les $null : @($null).Count vaut 1 (lecon du TP6)
        $lignes = @($Entree.Resultat | Where-Object { $null -ne $_ })
        if ($lignes.Count -eq 0)     { Write-Host 'Aucun resultat.' -ForegroundColor Green }
        elseif ($lignes.Count -eq 1) { $lignes | Format-List | Out-Host }
        # -Wrap plutot que -AutoSize : -AutoSize supprime en silence les colonnes
        # qui ne tiennent pas dans la fenetre (constate au TP2 et pendant les essais)
        else                         { $lignes | Format-Table -Wrap | Out-Host }
    }
    elseif ($Entree.Statut -eq 'Annule')       { Write-Host 'Annule : aucune modification effectuee.' -ForegroundColor Yellow }
    elseif ($Entree.Statut -eq 'Simule')       { Write-Host 'Mode simulation : la commande n a pas ete executee.' -ForegroundColor Cyan }
    elseif ($Entree.Statut -eq 'Erreur')       { Write-Host $Entree.Message -ForegroundColor Red }
    elseif ($Entree.Statut -eq 'Indisponible') { Write-Host $Entree.Message -ForegroundColor Yellow }
    elseif ($Entree.Statut -eq 'ParametreInvalide') {
        $exemple = @(($Catalogue | Where-Object { $_.Id -eq $Entree.Intention }).Exemples)[0]
        Write-Host "Demande comprise ($($Entree.Intention)) mais : $($Entree.Message)" -ForegroundColor Red
        Write-Host "Exemple : $exemple" -ForegroundColor DarkGray
    }
    elseif ($Entree.Statut -eq 'Ambigue') {
        Write-Host 'Plusieurs demandes possibles, precisez :' -ForegroundColor Yellow
        Show-AideAssistant -Catalogue $Catalogue -Ids $Entree.Candidats
    }
    else {
        Write-Host 'Je n ai pas compris cette demande.' -ForegroundColor Yellow
        if (@($Entree.Suggestions).Count -gt 0) {
            Write-Host 'Vouliez-vous dire :' -ForegroundColor Yellow
            $Entree.Suggestions | Format-Table -AutoSize -Property Libelle, @{ Name = 'Exemple de phrase'; Expression = { $_.Exemple } } | Out-Host
        } else {
            Show-AideAssistant -Catalogue $Catalogue
        }
    }
}

function Test-AdministrateurAssistant {
    # Vrai si la console est lancee en administrateur
    $identite = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    $identite.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Start-Assistant {
    [CmdletBinding()]
    param(
        [object[]]$Catalogue = (Get-AssistantCatalogue),
        [switch]$Simulation,
        [scriptblock]$LireSaisie = { Read-Host 'Demande' },
        [scriptblock]$LireReponse = { param($question) Read-Host $question },
        [scriptblock]$Reconnaisseur,
        # Lot L9 (optionnel) : recoit une phrase courte et la prononce (voir src\Voix.ps1)
        [scriptblock]$Parleur,
        # Renvoie l'historique a la fin de la session (utile pour les tests)
        [switch]$PassThru
    )

    $historique = New-Object System.Collections.Generic.List[object]

    Write-Host ''
    Write-Host '=== Assistant sysadmin ===' -ForegroundColor Cyan
    Write-Host "Ecrivez votre demande en francais. 'aide' pour la liste, 'quitter' pour sortir." -ForegroundColor DarkGray
    if ($Simulation)    { Write-Host 'MODE SIMULATION : aucune commande ne sera executee.' -ForegroundColor Yellow }
    if ($Reconnaisseur) { Write-Host 'Reconnaissance par IA activee (repli automatique sur les mots-cles).' -ForegroundColor DarkGray }
    if (-not (Test-AdministrateurAssistant)) {
        Write-Host 'Console non administrateur : les demandes de modification echoueront (lancez PowerShell en administrateur).' -ForegroundColor Yellow
    }

    # Avec la voix, la demande de confirmation est aussi annoncee a voix haute.
    # Noms de variables uniques : ce scriptblock est appele plus bas dans la pile
    # (L5), ou une variable $LireReponse existe deja.
    $lectureReponse = $LireReponse
    if ($Parleur) {
        Write-Host 'Synthese vocale activee.' -ForegroundColor DarkGray
        $voixConfirmation    = $Parleur
        $reponseSansVoix     = $LireReponse
        $phraseConfirmation  = Get-PhraseVoix -Moment Confirmation
        $lectureReponse = { param($question) & $voixConfirmation $phraseConfirmation; & $reponseSansVoix $question }
        & $Parleur (Get-PhraseVoix -Moment Accueil)
    }

    $continuer = $true
    while ($continuer) {
        $saisie = & $LireSaisie
        # Une saisie $null (fin de flux) vaut "quitter" : jamais de boucle infinie
        $commande = if ($null -eq $saisie) { 'quitter' } else { ([string]$saisie).Trim().ToLowerInvariant() }

        if (@('quitter', 'exit', 'q') -contains $commande) {
            $continuer = $false
        }
        elseif (@('aide', 'help', '?') -contains $commande) {
            Show-AideAssistant -Catalogue $Catalogue
            if ($Parleur) { & $Parleur (Get-PhraseVoix -Moment Aide) }
        }
        elseif ($commande -eq 'historique') {
            Show-HistoriqueAssistant -Historique $historique.ToArray()
        }
        elseif ($commande -ne '') {
            $entree = Invoke-DemandeAssistant -Saisie $saisie -Catalogue $Catalogue -Simulation:$Simulation -LireReponse $lectureReponse -Reconnaisseur $Reconnaisseur
            $historique.Add($entree)
            Show-ResultatDemande -Entree $entree -Catalogue $Catalogue
            if ($Parleur) { & $Parleur (Get-TexteParle -Entree $entree) }
        }
    }

    Write-Host "Fin de session : $($historique.Count) demande(s) traitee(s)." -ForegroundColor Cyan
    if ($Parleur) { & $Parleur (Get-PhraseVoix -Moment Fin) }
    if ($PassThru) { $historique.ToArray() }
}
