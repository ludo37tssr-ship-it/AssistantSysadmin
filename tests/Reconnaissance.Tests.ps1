# =============================================================================
# Tests unitaires du lot L3 - Reconnaissance par mots-cles (Pester 5/6)
# Les phrases sont fournies deja normalisees : le lot L3 est teste seul,
# sans dependre du lot L2. Les cas limites utilisent un faux catalogue
# (donnees controlees) pour ne tester que la logique de calcul du score.
# =============================================================================

BeforeDiscovery {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')

    # Chaque exemple du catalogue doit etre reconnu comme sa propre intention
    $exemples = foreach ($intention in Get-AssistantCatalogue) {
        foreach ($exemple in $intention.Exemples) { @{ Id = $intention.Id; Exemple = $exemple } }
    }

    # Formulations absentes du catalogue (verifient qu'on ne colle pas seulement aux exemples)
    $formulations = @(
        @{ Phrase = 'y a t il des services stoppes';                  Id = 'services_arretes' }
        @{ Phrase = 'quels services sont inactifs';                    Id = 'services_arretes' }
        @{ Phrase = 'affiche les utilisateurs desactives';             Id = 'comptes_desactives' }
        @{ Phrase = 'montre-moi les comptes desactives';               Id = 'comptes_desactives' }
        @{ Phrase = 'donne moi l uptime';                              Id = 'infos_systeme' }
        @{ Phrase = 'le disque est presque plein';                     Id = 'espace_disque' }
        @{ Phrase = 'redemarre spooler';                               Id = 'redemarrer_service' }
        @{ Phrase = 'verifie les comptes bloques';                     Id = 'comptes_verrouilles' }
        @{ Phrase = 'quels sont les ports en ecoute sur le serveur';   Id = 'ports_ecoute' }
    )
}

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    . (Join-Path $PSScriptRoot '..\src\Reconnaissance.ps1')
    $catalogue = Get-AssistantCatalogue
}

Describe 'L3 - Exemples du catalogue' {

    It 'reconnait "<Exemple>" comme <Id>' -ForEach $exemples {
        $resultat = Find-IntentionParMotsCles -Texte $Exemple -Catalogue $catalogue
        $resultat.Intention.Id | Should -Be $Id
        $resultat.Ambigu | Should -BeFalse
    }
}

Describe 'L3 - Nouvelles formulations' {

    It 'reconnait "<Phrase>" comme <Id>' -ForEach $formulations {
        $resultat = Find-IntentionParMotsCles -Texte $Phrase -Catalogue $catalogue
        $resultat.Intention.Id | Should -Be $Id
    }
}

Describe 'L3 - Cas limites (faux catalogue)' {

    BeforeAll {
        $faux = @(
            [pscustomobject]@{ Id = 'premiere'; MotsCles = @{ '\btest\b' = 3 } }
            [pscustomobject]@{ Id = 'seconde';  MotsCles = @{ '\btest\b' = 3 } }
            [pscustomobject]@{ Id = 'faible';   MotsCles = @{ '\bfaible\b' = 1 } }
            [pscustomobject]@{ Id = 'somme';    MotsCles = @{ '\balpha\b' = 2; '\bbeta\b' = 3 } }
        )
    }

    It 'renvoie $null pour un texte vide' {
        Find-IntentionParMotsCles -Texte '' -Catalogue $catalogue | Should -BeNullOrEmpty
    }

    It 'renvoie $null pour une phrase hors sujet' {
        Find-IntentionParMotsCles -Texte 'bonjour comment vas tu' -Catalogue $catalogue | Should -BeNullOrEmpty
    }

    It 'additionne les poids de tous les motifs trouves' {
        (Find-IntentionParMotsCles -Texte 'alpha et beta' -Catalogue $faux).Score | Should -Be 5
    }

    It 'ignore une intention sous le seuil (2 par defaut)' {
        Find-IntentionParMotsCles -Texte 'faible' -Catalogue $faux | Should -BeNullOrEmpty
    }

    It 'retient la meme intention si le seuil est abaisse a 1' {
        (Find-IntentionParMotsCles -Texte 'faible' -Catalogue $faux -SeuilMinimum 1).Intention.Id | Should -Be 'faible'
    }

    It 'signale une egalite de score comme ambigue, avec les deux candidats' {
        $resultat = Find-IntentionParMotsCles -Texte 'un test' -Catalogue $faux
        $resultat.Ambigu | Should -BeTrue
        $resultat.Candidats.Count | Should -Be 2
        $resultat.Candidats | Should -Contain 'premiere'
        $resultat.Candidats | Should -Contain 'seconde'
    }

    It 'departage une egalite par l ordre du catalogue (resultat stable)' {
        (Find-IntentionParMotsCles -Texte 'un test' -Catalogue $faux).Intention.Id | Should -Be 'premiere'
    }
}
