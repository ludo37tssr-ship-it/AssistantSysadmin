# =============================================================================
# Tests unitaires du lot L6 - Aide et demandes non reconnues (Pester 5/6)
# =============================================================================

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    . (Join-Path $PSScriptRoot '..\src\Aide.ps1')
    $catalogue = Get-AssistantCatalogue
}

Describe 'L6 - Aide' {

    It 'liste toutes les demandes du catalogue' {
        @(Get-AideAssistant -Catalogue $catalogue).Count | Should -Be $catalogue.Count
    }

    It 'donne pour chaque demande un type, un libelle et un exemple' {
        foreach ($ligne in Get-AideAssistant -Catalogue $catalogue) {
            $ligne.Type    | Should -BeIn @('Lecture', 'Modification')
            $ligne.Libelle | Should -Not -BeNullOrEmpty
            $ligne.Exemple | Should -Not -BeNullOrEmpty
        }
    }

    It 'peut se limiter a une selection (candidats d une demande ambigue)' {
        $aide = @(Get-AideAssistant -Catalogue $catalogue -Ids 'espace_disque', 'ports_ecoute')
        $aide.Count | Should -Be 2
        $aide.Id | Should -Contain 'espace_disque'
        $aide.Id | Should -Contain 'ports_ecoute'
    }
}

Describe 'L6 - Suggestions pour une demande non reconnue' {

    It 'propose les 3 demandes les plus proches de "comptes", dans l ordre du catalogue' {
        $ids = @(Get-SuggestionsDemande -Texte 'comptes' -Catalogue $catalogue).Id
        ($ids -join ',') | Should -Be 'comptes_inactifs,comptes_desactives,comptes_verrouilles'
    }

    It 'propose "<Attendu>" pour "<Texte>"' -ForEach @(
        @{ Texte = 'le groupe'; Attendu = 'membres_groupe' }
        @{ Texte = 'windows';   Attendu = 'infos_systeme' }
    ) {
        @(Get-SuggestionsDemande -Texte $Texte -Catalogue $catalogue)[0].Id | Should -Be $Attendu
    }

    It 'ne propose rien pour "<Texte>"' -ForEach @(
        @{ Texte = 'bonjour' }
        @{ Texte = '' }
    ) {
        @(Get-SuggestionsDemande -Texte $Texte -Catalogue $catalogue).Count | Should -Be 0
    }

    It 'respecte le nombre maximum de suggestions demande' {
        @(Get-SuggestionsDemande -Texte 'comptes' -Catalogue $catalogue -Nombre 2).Count | Should -Be 2
    }

    It 'reduit les mots a une racine simple (comptes -> compte)' {
        @(Get-MotsSignificatifs -Texte 'les comptes')[0] | Should -Be 'compte'
    }
}
