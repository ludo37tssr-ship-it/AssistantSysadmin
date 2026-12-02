# =============================================================================
# Tests du lot L9 - Synthese vocale (Pester 5/6)
# Aucun haut-parleur ni moteur SAPI n'est necessaire : la voix Windows est
# remplacee par un faux objet (Mock de New-Object, limite a SAPI.SpVoice :
# sans ce filtre, le Mock intercepterait aussi les autres New-Object), et le "parleur" passe a
# Start-Assistant est une liste qui note les phrases annoncees.
# =============================================================================

BeforeAll {
    foreach ($lot in 'Catalogue', 'Normalisation', 'Reconnaissance', 'Parametres', 'Execution', 'Aide', 'Voix', 'Assistant') {
        . (Join-Path $PSScriptRoot "..\src\$lot.ps1")
    }
    $catalogue = Get-AssistantCatalogue
    $eAigu = [string][char]0x00E9

    function New-Reponse([string]$Texte) {
        { param($question) $Texte }.GetNewClosure()
    }
    function New-Saisies([string[]]$Lignes) {
        $file = New-Object System.Collections.Queue
        foreach ($ligne in $Lignes) { $file.Enqueue($ligne) }
        { if ($file.Count -gt 0) { $file.Dequeue() } else { $null } }.GetNewClosure()
    }
    # Fausse voix SAPI : memes membres que l'objet COM (GetVoices, Speak, Voice, Rate)
    function New-FauxJeton([string]$Nom, [string]$Langue) {
        $jeton = [pscustomobject]@{ Nom = $Nom; Langue = $Langue }
        $jeton | Add-Member -MemberType ScriptMethod -Name GetAttribute -Value { param($attribut) if ($attribut -eq 'Language') { $this.Langue } }
        $jeton
    }
    function New-FausseVoix([object[]]$Jetons) {
        $voix = [pscustomobject]@{ Voice = 'defaut'; Rate = 0; Jetons = $Jetons; Dits = [System.Collections.Generic.List[string]]::new() }
        $voix | Add-Member -MemberType ScriptMethod -Name GetVoices -Value { $this.Jetons }
        $voix | Add-Member -MemberType ScriptMethod -Name Speak -Value { param($texte) $this.Dits.Add($texte); 1 }
        $voix
    }
}

Describe 'L9 - Phrases parlees' {

    It 'convertit les marqueurs d accents ({e} -> e accent aigu, etc.)' {
        $attendu = 'r' + $eAigu + 'sultat ' + [char]0x00E8 + ' ' + [char]0x00EA + ' ' + [char]0x00E0
        ConvertTo-TexteAccentue 'r{e}sultat {E} {ee} {a}' | Should -BeExactly $attendu
    }

    It 'annonce "<Attendu>" pour le statut <Statut>' -ForEach @(
        @{ Statut = 'Annule';            Attendu = '*aucune modification*' }
        @{ Statut = 'Simule';            Attendu = 'Simulation*' }
        @{ Statut = 'Erreur';            Attendu = 'La commande a*chou*' }
        @{ Statut = 'Indisponible';      Attendu = '*pas disponible sur ce poste*' }
        @{ Statut = 'ParametreInvalide'; Attendu = '*param*tre est invalide*' }
        @{ Statut = 'Ambigue';           Attendu = 'Plusieurs demandes*' }
    ) {
        Get-TexteParle -Entree ([pscustomobject]@{ Statut = $Statut }) | Should -BeLike $Attendu
    }

    It 'annonce le nombre de lignes d un resultat (<Nombre> ligne(s))' -ForEach @(
        @{ Nombre = 0; Resultat = @($null);                    Attendu = 'Aucun r*sultat.' }
        @{ Nombre = 1; Resultat = @('a');                      Attendu = 'Voici le r*sultat.' }
        @{ Nombre = 3; Resultat = @('a', 'b', 'c');            Attendu = '*3 lignes.' }
    ) {
        Get-TexteParle -Entree ([pscustomobject]@{ Statut = 'Execute'; Resultat = $Resultat }) | Should -BeLike $Attendu
    }

    It 'distingue une demande non comprise avec ou sans suggestions' {
        Get-TexteParle -Entree ([pscustomobject]@{ Statut = 'NonReconnue'; Suggestions = @('x') }) | Should -BeLike '*suggestions*'
        Get-TexteParle -Entree ([pscustomobject]@{ Statut = 'NonReconnue'; Suggestions = @() })   | Should -BeLike '*liste des demandes*'
    }

    It 'ne laisse aucun marqueur d accent non converti' {
        $phrases = foreach ($s in 'Execute', 'Annule', 'Simule', 'Erreur', 'Indisponible', 'ParametreInvalide', 'Ambigue', 'NonReconnue') {
            Get-TexteParle -Entree ([pscustomobject]@{ Statut = $s; Resultat = @(); Suggestions = @() })
        }
        $phrases += foreach ($m in 'Accueil', 'Confirmation', 'Aide', 'Fin') { Get-PhraseVoix -Moment $m }
        foreach ($phrase in $phrases) { $phrase | Should -Not -Match '[{}]' }
    }
}

Describe 'L9 - Voix Windows (SAPI)' {

    It 'renvoie $null si la synthese vocale n existe pas sur le poste' {
        Mock New-Object { throw 'Classe COM non enregistree' } -ParameterFilter { $ComObject -eq 'SAPI.SpVoice' }
        New-VoixAssistant | Should -BeNullOrEmpty
    }

    It 'choisit une voix francaise quand elle est installee' {
        Mock New-Object { New-FausseVoix -Jetons @((New-FauxJeton 'Zira' '409'), (New-FauxJeton 'Hortense' '40C')) } -ParameterFilter { $ComObject -eq 'SAPI.SpVoice' }
        (New-VoixAssistant).Voice.Nom | Should -Be 'Hortense'
    }

    It 'garde la voix par defaut s il n y a pas de voix francaise' {
        Mock New-Object { New-FausseVoix -Jetons @((New-FauxJeton 'Zira' '409')) } -ParameterFilter { $ComObject -eq 'SAPI.SpVoice' }
        (New-VoixAssistant).Voice | Should -Be 'defaut'
    }

    It 'prononce le texte demande' {
        $voix = New-FausseVoix -Jetons @()
        Invoke-ParoleAssistant -Voix $voix -Texte 'Bonjour'
        $voix.Dits.Count | Should -Be 1
        $voix.Dits[0]    | Should -Be 'Bonjour'
    }

    It 'ne fait jamais echouer l assistant (pas de voix, texte vide, erreur du moteur)' {
        { Invoke-ParoleAssistant -Voix $null -Texte 'Bonjour' } | Should -Not -Throw
        $voix = New-FausseVoix -Jetons @()
        Invoke-ParoleAssistant -Voix $voix -Texte ''
        $voix.Dits.Count | Should -Be 0
        $voix | Add-Member -MemberType ScriptMethod -Name Speak -Value { throw 'pas de carte son' } -Force
        { Invoke-ParoleAssistant -Voix $voix -Texte 'Bonjour' } | Should -Not -Throw
    }
}

Describe 'L9 - Voix dans la boucle de l assistant' {

    BeforeEach {
        Mock Get-Service {
            [pscustomobject]@{ Name = 'spooler';  DisplayName = 'Spouleur';   Status = 'Stopped'; StartType = 'Automatic' }
            [pscustomobject]@{ Name = 'dnscache'; DisplayName = 'Client DNS'; Status = 'Running'; StartType = 'Automatic' }
        }
        Mock Restart-Service { }
    }

    It 'annonce l accueil, l aide, chaque reponse et la fin de session, dans l ordre' {
        $dits = New-Object System.Collections.Generic.List[string]
        $parleur = { param($texte) $dits.Add($texte) }.GetNewClosure()
        $null = Start-Assistant -Catalogue $catalogue -Parleur $parleur -LireSaisie (New-Saisies @('aide', 'quels services sont arretes', 'bonjour', 'quitter'))
        $dits.Count | Should -Be 5
        $dits[0] | Should -Be (Get-PhraseVoix -Moment Accueil)
        $dits[1] | Should -Be (Get-PhraseVoix -Moment Aide)
        $dits[2] | Should -BeLike 'Voici le r*sultat.'
        $dits[3] | Should -BeLike 'Je n''ai pas compris*'
        $dits[4] | Should -Be (Get-PhraseVoix -Moment Fin)
    }

    It 'annonce la confirmation avant de lire la reponse, puis l annulation, sans rien executer' {
        $dits = New-Object System.Collections.Generic.List[string]
        $parleur = { param($texte) $dits.Add($texte) }.GetNewClosure()
        $historique = Start-Assistant -Catalogue $catalogue -PassThru -Parleur $parleur -LireReponse (New-Reponse 'non') -LireSaisie (New-Saisies @('redemarre le service spooler', 'quitter'))
        $historique[0].Statut | Should -Be 'Annule'
        $iConfirmation = $dits.IndexOf((Get-PhraseVoix -Moment Confirmation))
        $iConfirmation | Should -BeGreaterThan 0
        $dits[$iConfirmation + 1] | Should -BeLike 'Annul*aucune modification*'
        Should -Invoke -CommandName Restart-Service -Times 0 -Exactly
    }

    It 'fonctionne exactement comme avant sans -Parleur' {
        $historique = Start-Assistant -Catalogue $catalogue -PassThru -LireSaisie (New-Saisies @('quels services sont arretes', 'quitter'))
        $historique[0].Statut | Should -Be 'Execute'
    }
}
