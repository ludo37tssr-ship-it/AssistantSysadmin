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

    It 'a un identifiant au bon format (minuscules, chiffres et _, commence par une lettre)' {
        $Intention.Id | Should -MatchExactly '^[a-z][a-z0-9_]*$'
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

Describe 'L1 - Chargement des fichiers du dossier commandes' {
    # Chaque test cree un dossier temporaire (TestDrive) avec de faux fichiers de
    # commande, pour verifier que le chargeur accepte les bons et refuse les mauvais.

    BeforeAll {
        function New-DossierTest {
            $dossier = Join-Path $TestDrive ([guid]::NewGuid().ToString())
            $null = New-Item -ItemType Directory -Path $dossier
            $dossier
        }
        function New-FichierTest([string]$Dossier, [string]$Nom, [string]$Contenu) {
            Set-Content -LiteralPath (Join-Path $Dossier $Nom) -Value $Contenu -Encoding ASCII
        }
    }

    It 'charge le dossier commandes du projet sans erreur' {
        { Get-AssistantCatalogue } | Should -Not -Throw
    }

    It 'charge les commandes dans l ordre de leur numero, pas dans l ordre alphabetique des Id' {
        $d = New-DossierTest
        New-FichierTest $d '020_alpha.ps1' "[pscustomobject]@{ Id = 'alpha' }"
        New-FichierTest $d '010_zulu.ps1'  "[pscustomobject]@{ Id = 'zulu' }"
        (Get-AssistantCatalogue -Dossier $d).Id -join ',' | Should -Be 'zulu,alpha'
    }

    It 'ignore les fichiers qui ne sont pas des scripts .ps1 (README.md...)' {
        $d = New-DossierTest
        New-FichierTest $d '010_alpha.ps1' "[pscustomobject]@{ Id = 'alpha' }"
        New-FichierTest $d 'README.md'     '# notes'
        @(Get-AssistantCatalogue -Dossier $d).Count | Should -Be 1
    }

    It 'refuse le fichier "<Nom>" (nom invalide)' -ForEach @(
        @{ Nom = 'alpha.ps1' }
        @{ Nom = '10_alpha.ps1' }
        @{ Nom = '010_Alpha.ps1' }
        @{ Nom = '010_ma-commande.ps1' }
    ) {
        $d = New-DossierTest
        New-FichierTest $d $Nom "[pscustomobject]@{ Id = 'alpha' }"
        { Get-AssistantCatalogue -Dossier $d } | Should -Throw "*$Nom*nom invalide*"
    }

    It 'refuse un fichier dont l Id ne correspond pas au nom' {
        $d = New-DossierTest
        New-FichierTest $d '010_alpha.ps1' "[pscustomobject]@{ Id = 'beta' }"
        { Get-AssistantCatalogue -Dossier $d } | Should -Throw '*ne correspond pas au nom du fichier*'
    }

    It 'refuse un fichier qui renvoie <Nombre> commande(s)' -ForEach @(
        @{ Nombre = 0; Contenu = '$x = 1' }
        @{ Nombre = 2; Contenu = "[pscustomobject]@{ Id = 'alpha' }; [pscustomobject]@{ Id = 'alpha' }" }
    ) {
        $d = New-DossierTest
        New-FichierTest $d '010_alpha.ps1' $Contenu
        { Get-AssistantCatalogue -Dossier $d } | Should -Throw "*il en renvoie $Nombre*"
    }

    It 'refuse un fichier en erreur, en donnant le nom du fichier' {
        $d = New-DossierTest
        New-FichierTest $d '010_alpha.ps1' "throw 'boum'"
        { Get-AssistantCatalogue -Dossier $d } | Should -Throw '*010_alpha.ps1*erreur au chargement*boum*'
    }

    It 'refuse la meme commande declaree dans deux fichiers' {
        $d = New-DossierTest
        New-FichierTest $d '010_alpha.ps1' "[pscustomobject]@{ Id = 'alpha' }"
        New-FichierTest $d '020_alpha.ps1' "[pscustomobject]@{ Id = 'alpha' }"
        { Get-AssistantCatalogue -Dossier $d } | Should -Throw '*plusieurs fois*alpha*'
    }

    It 'refuse un dossier vide ou absent' {
        { Get-AssistantCatalogue -Dossier (New-DossierTest) } | Should -Throw '*Aucune commande*'
        { Get-AssistantCatalogue -Dossier (Join-Path $TestDrive 'absent') } | Should -Throw '*introuvable*'
    }
}
