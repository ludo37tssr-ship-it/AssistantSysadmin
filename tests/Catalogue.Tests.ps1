# =============================================================================
# Tests unitaires du lot L1 - Catalogue des intentions (Pester 5)
# Lancement : Invoke-Pester -Path .\tests\Catalogue.Tests.ps1 -Output Detailed
# Ces tests ne lancent aucune Action : ils verifient seulement la structure des
# donnees. Ils fonctionnent donc sans Active Directory.
# =============================================================================

BeforeDiscovery {
    # Phase de decouverte : sert a generer un bloc de tests par intention
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    $intentions = Get-AssistantCatalogue | ForEach-Object { @{ Id = $_.Id; Intention = $_ } }
}

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    $catalogue = Get-AssistantCatalogue
}

Describe 'L1 - Catalogue : regles globales' {

    It 'contient au moins 10 intentions en lecture seule' {
        @($catalogue | Where-Object Type -eq 'Lecture').Count | Should -BeGreaterOrEqual 10
    }

    It 'contient au moins une intention de modification' {
        @($catalogue | Where-Object Type -eq 'Modification').Count | Should -BeGreaterOrEqual 1
    }

    It 'utilise des identifiants uniques' {
        $ids = @($catalogue.Id)
        @($ids | Select-Object -Unique).Count | Should -Be $ids.Count
    }
}

Describe 'L1 - Intention <Id>' -ForEach $intentions {

    It 'a un identifiant au bon format (minuscules et _)' {
        $Intention.Id | Should -MatchExactly '^[a-z_]+$'
    }

    It 'a un libelle' {
        $Intention.Libelle | Should -Not -BeNullOrEmpty
    }

    It 'a un type Lecture ou Modification' {
        $Intention.Type | Should -BeIn @('Lecture', 'Modification')
    }

    It 'a une Action avec un seul parametre nomme P' {
        $Intention.Action | Should -BeOfType [scriptblock]
        $parametres = $Intention.Action.Ast.ParamBlock.Parameters
        $parametres.Count | Should -Be 1
        $parametres[0].Name.VariablePath.UserPath | Should -Be 'P'
    }

    It 'a des mots-cles : regex valides, en minuscules sans accent, poids positifs' {
        $Intention.MotsCles.Count | Should -BeGreaterThan 0
        foreach ($motif in $Intention.MotsCles.Keys) {
            { [regex]::new($motif) } | Should -Not -Throw
            $motif | Should -Not -MatchExactly '[A-Z]'
            $motif | Should -Not -Match '[^\x00-\x7F]'
            $Intention.MotsCles[$motif] | Should -BeGreaterThan 0
        }
    }

    It 'a au moins 2 exemples ecrits sous forme normalisee' {
        @($Intention.Exemples).Count | Should -BeGreaterOrEqual 2
        foreach ($exemple in $Intention.Exemples) {
            $exemple | Should -MatchExactly '^[a-z0-9 ._-]+$'
        }
    }

    It 'a des parametres correctement definis' {
        foreach ($param in $Intention.Parametres) {
            $param.Nom | Should -Not -BeNullOrEmpty
            $param.Type | Should -BeIn @('Entier', 'Texte')
            $param.Obligatoire | Should -BeOfType [bool]
            @($param.Motifs).Count | Should -BeGreaterThan 0
            foreach ($motif in $param.Motifs) {
                { [regex]::new($motif) } | Should -Not -Throw
                $motif | Should -Match '\(\?<v>'
            }
            if ($param.Type -eq 'Entier' -and -not $param.Obligatoire) {
                $param.Defaut | Should -BeGreaterOrEqual $param.Min
                $param.Defaut | Should -BeLessOrEqual $param.Max
            }
            if ($param.Obligatoire) {
                $param.Defaut | Should -BeNullOrEmpty
            }
        }
    }
}
