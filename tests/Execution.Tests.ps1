# =============================================================================
# Tests unitaires du lot L5 - Execution encadree (Pester 5/6)
# - Faux catalogue : les Actions ne touchent pas au systeme ; elles notent
#   seulement si elles ont ete executees.
# - Vrai catalogue : Get-Service et Restart-Service sont remplaces par des Mock
#   (Pester intercepte l'appel) : aucun service n'est reellement redemarre.
# - La confirmation est simulee par -LireReponse (aucune saisie clavier).
# =============================================================================

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    . (Join-Path $PSScriptRoot '..\src\Execution.ps1')
    $catalogue = Get-AssistantCatalogue
    function Get-Intention([string]$Id) { $catalogue | Where-Object { $_.Id -eq $Id } }

    # Temoin : compte les executions d'Action et les questions de confirmation
    $temoin = @{ Executions = 0; Questions = 0 }

    function New-FausseIntention([string]$Type, [scriptblock]$Action, [string]$Prerequis = $null) {
        [pscustomobject]@{ Id = 'fausse'; Libelle = 'test'; Type = $Type; Prerequis = $Prerequis; Action = $Action }
    }
    $actionTemoin = { param($P) $temoin.Executions++; "resultat $($P.Valeur)" }
    function New-Reponse([string]$Texte) {
        # Fabrique une fonction de saisie qui compte les questions et renvoie $Texte.
        # GetNewClosure() fige les variables locales ($Texte, $compteur) dans le bloc.
        $compteur = $temoin
        { param($question) $compteur.Questions++; $Texte }.GetNewClosure()
    }
}

Describe 'L5 - Apercu de la commande' {

    It 'affiche le code reel de l Action, sans la ligne param($P)' {
        $apercu = Get-ApercuCommande -Intention (Get-Intention 'services_arretes')
        $apercu | Should -Match 'Get-Service'
        $apercu | Should -Match "Where-Object Status -eq 'Stopped'"
        $apercu | Should -Not -Match 'param\(\$P\)'
    }

    It 'ajoute la valeur des parametres' {
        $apercu = Get-ApercuCommande -Intention (Get-Intention 'comptes_inactifs') -Parametres @{ Jours = 60 }
        $apercu | Should -Match '\$P\.Jours = 60'
    }
}

Describe 'L5 - Lecture et modification (faux catalogue)' {

    BeforeEach {
        $temoin.Executions = 0
        $temoin.Questions = 0
    }

    It 'execute une Lecture sans demander de confirmation' {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Lecture' $actionTemoin) -Parametres @{ Valeur = 42 } -LireReponse (New-Reponse 'non')
        $r.Statut | Should -Be 'Execute'
        $r.Resultat | Should -Be 'resultat 42'
        $temoin.Questions | Should -Be 0
        $temoin.Executions | Should -Be 1
    }

    It 'execute une Modification confirmee par "<Reponse>"' -ForEach @(
        @{ Reponse = 'oui' }
        @{ Reponse = 'OUI' }
        @{ Reponse = '  Oui  ' }
    ) {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Modification' $actionTemoin) -LireReponse (New-Reponse $Reponse)
        $r.Statut | Should -Be 'Execute'
        $temoin.Questions | Should -Be 1
        $temoin.Executions | Should -Be 1
    }

    It 'annule une Modification si la reponse est "<Reponse>"' -ForEach @(
        @{ Reponse = 'non' }
        @{ Reponse = 'o' }
        @{ Reponse = 'yes' }
        @{ Reponse = 'oui oui' }
        @{ Reponse = '' }
    ) {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Modification' $actionTemoin) -LireReponse (New-Reponse $Reponse)
        $r.Statut | Should -Be 'Annule'
        $temoin.Executions | Should -Be 0
    }

    It 'en simulation, n execute rien et ne demande rien' {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Modification' $actionTemoin) -Simulation -LireReponse (New-Reponse 'oui')
        $r.Statut | Should -Be 'Simule'
        $temoin.Questions | Should -Be 0
        $temoin.Executions | Should -Be 0
    }

    It 'renvoie le statut Erreur si l Action leve une exception' {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Lecture' { param($P) throw 'panne simulee' })
        $r.Statut | Should -Be 'Erreur'
        $r.Message | Should -Match 'panne simulee'
    }

    It 'intercepte aussi une erreur non bloquante (Write-Error)' {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Lecture' { param($P) Write-Error 'erreur douce' })
        $r.Statut | Should -Be 'Erreur'
    }

    It 'renvoie Indisponible si le module prerequis est absent, sans rien executer' {
        $r = Invoke-IntentionEncadree -Intention (New-FausseIntention 'Lecture' $actionTemoin 'ModuleQuiNExistePas')
        $r.Statut | Should -Be 'Indisponible'
        $temoin.Executions | Should -Be 0
    }
}

Describe 'L5 - Vrai catalogue avec Mock (aucun effet sur le systeme)' {

    It 'services_arretes ne renvoie que les services arretes' {
        Mock Get-Service {
            [pscustomobject]@{ Name = 'spooler';  DisplayName = 'Spouleur'; Status = 'Stopped'; StartType = 'Automatic' }
            [pscustomobject]@{ Name = 'dnscache'; DisplayName = 'Client DNS'; Status = 'Running'; StartType = 'Automatic' }
        }
        $r = Invoke-IntentionEncadree -Intention (Get-Intention 'services_arretes')
        $r.Statut | Should -Be 'Execute'
        @($r.Resultat).Count | Should -Be 1
        $r.Resultat.Name | Should -Be 'spooler'
    }

    It 'redemarrer_service appelle Restart-Service une seule fois apres "oui"' {
        Mock Restart-Service { [pscustomobject]@{ Name = 'spooler'; DisplayName = 'Spouleur'; Status = 'Running' } }
        $r = Invoke-IntentionEncadree -Intention (Get-Intention 'redemarrer_service') -Parametres @{ Service = 'spooler' } -LireReponse (New-Reponse 'oui')
        $r.Statut | Should -Be 'Execute'
        Should -Invoke -CommandName Restart-Service -Times 1 -Exactly -ParameterFilter { $Name -eq 'spooler' }
    }

    It 'redemarrer_service n appelle JAMAIS Restart-Service apres "non"' {
        Mock Restart-Service { }
        $r = Invoke-IntentionEncadree -Intention (Get-Intention 'redemarrer_service') -Parametres @{ Service = 'spooler' } -LireReponse (New-Reponse 'non')
        $r.Statut | Should -Be 'Annule'
        Should -Invoke -CommandName Restart-Service -Times 0 -Exactly
    }
}
