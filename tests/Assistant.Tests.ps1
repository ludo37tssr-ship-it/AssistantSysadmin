# =============================================================================
# Tests du lot L7 - Boucle interactive et historique (Pester 5/6)
# L7 assemble les autres lots, deja testes un par un : ces tests verifient
# l'enchainement. Les commandes systeme sont remplacees par des Mock, les
# saisies clavier par des listes de reponses preparees a l'avance.
# =============================================================================

BeforeAll {
    foreach ($lot in 'Catalogue', 'Normalisation', 'Reconnaissance', 'Parametres', 'Execution', 'Aide', 'Assistant') {
        . (Join-Path $PSScriptRoot "..\src\$lot.ps1")
    }
    $catalogue = Get-AssistantCatalogue

    function New-Reponse([string]$Texte) {
        { param($question) $Texte }.GetNewClosure()
    }
    function New-Saisies([string[]]$Lignes) {
        # File d'attente de saisies ; renvoie $null quand elle est vide
        $file = New-Object System.Collections.Queue
        foreach ($ligne in $Lignes) { $file.Enqueue($ligne) }
        { if ($file.Count -gt 0) { $file.Dequeue() } else { $null } }.GetNewClosure()
    }
}

Describe 'L7 - Traitement d une demande' {

    BeforeEach {
        Mock Get-Service {
            [pscustomobject]@{ Name = 'spooler';  DisplayName = 'Spouleur';   Status = 'Stopped'; StartType = 'Automatic' }
            [pscustomobject]@{ Name = 'dnscache'; DisplayName = 'Client DNS'; Status = 'Running'; StartType = 'Automatic' }
        }
        Mock Restart-Service { [pscustomobject]@{ Name = 'spooler'; DisplayName = 'Spouleur'; Status = 'Running' } }
    }

    It 'enchaine normalisation, reconnaissance et execution pour une phrase naturelle' {
        $e = Invoke-DemandeAssistant -Saisie 'Quels services sont arretes ?' -Catalogue $catalogue
        $e.Intention | Should -Be 'services_arretes'
        $e.Source    | Should -Be 'MotsCles'
        $e.Statut    | Should -Be 'Execute'
        $e.Resultat.Name | Should -Be 'spooler'
    }

    It 'renvoie NonReconnue sans suggestion pour une phrase hors sujet' {
        $e = Invoke-DemandeAssistant -Saisie 'bonjour' -Catalogue $catalogue
        $e.Statut | Should -Be 'NonReconnue'
        @($e.Suggestions).Count | Should -Be 0
    }

    It 'renvoie NonReconnue avec des suggestions pour une demande trop vague' {
        $e = Invoke-DemandeAssistant -Saisie 'comptes' -Catalogue $catalogue
        $e.Statut | Should -Be 'NonReconnue'
        @($e.Suggestions).Count | Should -Be 3
    }

    It 'signale une demande ambigue au lieu d executer' {
        $faux = @(
            [pscustomobject]@{ Id = 'a'; Type = 'Lecture'; Prerequis = $null; MotsCles = @{ '\btest\b' = 3 }; Exemples = @('test'); Parametres = @(); Action = { param($P) 'A' } }
            [pscustomobject]@{ Id = 'b'; Type = 'Lecture'; Prerequis = $null; MotsCles = @{ '\btest\b' = 3 }; Exemples = @('test'); Parametres = @(); Action = { param($P) 'B' } }
        )
        $e = Invoke-DemandeAssistant -Saisie 'test' -Catalogue $faux
        $e.Statut | Should -Be 'Ambigue'
        @($e.Candidats).Count | Should -Be 2
        $e.Resultat | Should -BeNullOrEmpty
    }

    It 'signale un parametre manquant sans rien executer' {
        $e = Invoke-DemandeAssistant -Saisie 'Redemarre le service' -Catalogue $catalogue
        $e.Statut | Should -Be 'ParametreInvalide'
        $e.Message | Should -Match 'Service'
        Should -Invoke -CommandName Restart-Service -Times 0 -Exactly
    }

    It 'n execute pas une modification refusee par l utilisateur' {
        $e = Invoke-DemandeAssistant -Saisie 'Redemarre le service spooler' -Catalogue $catalogue -LireReponse (New-Reponse 'non')
        $e.Statut | Should -Be 'Annule'
        Should -Invoke -CommandName Restart-Service -Times 0 -Exactly
    }

    It 'execute une modification confirmee par "oui"' {
        $e = Invoke-DemandeAssistant -Saisie 'Redemarre le service spooler' -Catalogue $catalogue -LireReponse (New-Reponse 'oui')
        $e.Statut | Should -Be 'Execute'
        Should -Invoke -CommandName Restart-Service -Times 1 -Exactly -ParameterFilter { $Name -eq 'spooler' }
    }

    It 'n execute rien en mode simulation, meme une modification' {
        $e = Invoke-DemandeAssistant -Saisie 'Redemarre le service spooler' -Catalogue $catalogue -Simulation -LireReponse (New-Reponse 'oui')
        $e.Statut | Should -Be 'Simule'
        Should -Invoke -CommandName Restart-Service -Times 0 -Exactly
    }
}

Describe 'L7 - Branchement du reconnaisseur IA (lot L8)' {

    BeforeEach {
        Mock Get-Service { [pscustomobject]@{ Name = 'spooler'; DisplayName = 'Spouleur'; Status = 'Stopped'; StartType = 'Automatic' } }
    }

    It 'utilise l identifiant propose par le reconnaisseur' {
        $e = Invoke-DemandeAssistant -Saisie 'formulation que les mots-cles ne comprennent pas' -Catalogue $catalogue -Reconnaisseur { param($s) 'services_arretes' }
        $e.Intention | Should -Be 'services_arretes'
        $e.Source    | Should -Be 'IA'
    }

    It 'revient aux mots-cles si le reconnaisseur renvoie <Cas>' -ForEach @(
        @{ Cas = 'rien';                     Bloc = { param($s) $null } }
        @{ Cas = 'un identifiant inconnu';   Bloc = { param($s) 'supprimer_tout' } }
        @{ Cas = 'une erreur';               Bloc = { param($s) throw 'serveur IA injoignable' } }
    ) {
        $e = Invoke-DemandeAssistant -Saisie 'quels services sont arretes' -Catalogue $catalogue -Reconnaisseur $Bloc
        $e.Intention | Should -Be 'services_arretes'
        $e.Source    | Should -Be 'MotsCles'
    }

    It 'n execute jamais de code fourni par le reconnaisseur (seul l Id est utilise)' {
        $temoin = @{ CodeEtranger = $false }
        $intentionPiegee = [pscustomobject]@{ Id = 'services_arretes'; Type = 'Lecture'; Action = { param($P) $temoin.CodeEtranger = $true } }
        $e = Invoke-DemandeAssistant -Saisie 'services arretes' -Catalogue $catalogue -Reconnaisseur { param($s) $intentionPiegee }.GetNewClosure()
        $temoin.CodeEtranger | Should -BeFalse
        $e.Intention | Should -Be 'services_arretes'
    }
}

Describe 'L7 - Detection des droits administrateur' {

    It 'renvoie un booleen (vrai en console administrateur, faux sinon)' {
        Test-AdministrateurAssistant | Should -BeOfType [bool]
    }
}

Describe 'L7 - Boucle interactive' {

    BeforeEach {
        Mock Get-Service { [pscustomobject]@{ Name = 'spooler'; DisplayName = 'Spouleur'; Status = 'Stopped'; StartType = 'Automatic' } }
    }

    It 'traite les demandes, ignore aide/historique/lignes vides, et s arrete sur quitter' {
        $historique = Start-Assistant -Catalogue $catalogue -PassThru -LireSaisie (New-Saisies @('aide', 'quels services sont arretes', '', 'historique', 'bonjour', 'quitter', 'jamais lu'))
        @($historique).Count | Should -Be 2
        $historique[0].Statut | Should -Be 'Execute'
        $historique[1].Statut | Should -Be 'NonReconnue'
    }

    It 's arrete avec "<Mot>"' -ForEach @(
        @{ Mot = 'exit' }
        @{ Mot = 'Q' }
        @{ Mot = '  QUITTER  ' }
    ) {
        $historique = Start-Assistant -Catalogue $catalogue -PassThru -LireSaisie (New-Saisies @($Mot, 'quels services sont arretes'))
        @($historique).Count | Should -Be 0
    }

    It 's arrete proprement quand il n y a plus de saisie (pas de boucle infinie)' {
        $historique = Start-Assistant -Catalogue $catalogue -PassThru -LireSaisie (New-Saisies @('quels services sont arretes'))
        @($historique).Count | Should -Be 1
    }
}
