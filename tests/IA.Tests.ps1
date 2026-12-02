# =============================================================================
# Tests unitaires du lot L8 - Connecteur IA (Pester 5/6)
# Aucun serveur IA n'est necessaire : Invoke-RestMethod est remplace par un Mock
# qui renvoie des reponses preparees (bonnes, piegees, en erreur).
# =============================================================================

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    . (Join-Path $PSScriptRoot '..\src\IA.ps1')
    $catalogue = Get-AssistantCatalogue
    $ids = @($catalogue.Id)
    $url = 'http://192.0.2.10:8080/v1/chat/completions'   # adresse de documentation (RFC 5737), jamais joignable

    function New-ReponseServeur([string]$Contenu) {
        [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = $Contenu } }) }
    }
}

Describe 'L8 - Construction de la requete' {

    It 'demande une reponse deterministe (temperature 0) et courte' {
        $requete = New-RequeteIA -Saisie 'test' -Catalogue $catalogue
        $requete.temperature | Should -Be 0
        $requete.max_tokens  | Should -BeLessOrEqual 64
    }

    It 'donne au modele la liste fermee de tous les identifiants' {
        $consigne = (New-RequeteIA -Saisie 'test' -Catalogue $catalogue).messages[0].content
        foreach ($id in $ids) { $consigne | Should -Match ([regex]::Escape($id)) }
        $consigne | Should -Match 'AUCUNE'
    }

    It 'transmet la demande telle quelle dans le message utilisateur' {
        (New-RequeteIA -Saisie 'quels services tournent pas' -Catalogue $catalogue).messages[1].content | Should -BeExactly 'quels services tournent pas'
    }

    It 'tronque une demande trop longue a 300 caracteres' {
        $longue = 'a' * 5000
        (New-RequeteIA -Saisie $longue -Catalogue $catalogue).messages[1].content.Length | Should -Be 300
    }
}

Describe 'L8 - Lecture de la reponse du modele' {

    It 'extrait <Attendu> de la reponse "<Contenu>"' -ForEach @(
        @{ Contenu = 'services_arretes';                                     Attendu = 'services_arretes' }
        @{ Contenu = '  `espace_disque`.';                                   Attendu = 'espace_disque' }
        @{ Contenu = 'L intention est comptes_inactifs.';                     Attendu = 'comptes_inactifs' }
        @{ Contenu = 'COMPTES_DESACTIVES';                                   Attendu = 'comptes_desactives' }
        @{ Contenu = '<think>peut-etre desactiver_compte</think>comptes_desactives'; Attendu = 'comptes_desactives' }
        @{ Contenu = 'comptes_inactifs ou comptes_desactives';               Attendu = 'comptes_inactifs' }
    ) {
        ConvertFrom-ReponseIA -Contenu $Contenu -IdsAutorises $ids | Should -Be $Attendu
    }

    It 'renvoie $null pour la reponse "<Contenu>"' -ForEach @(
        @{ Contenu = 'AUCUNE' }
        @{ Contenu = 'supprimer_tout_le_domaine' }
        @{ Contenu = 'Remove-ADUser -Filter *' }
        @{ Contenu = '' }
    ) {
        ConvertFrom-ReponseIA -Contenu $Contenu -IdsAutorises $ids | Should -BeNullOrEmpty
    }

    It 'renvoie $null pour une reponse vide ($null)' {
        ConvertFrom-ReponseIA -Contenu $null -IdsAutorises $ids | Should -BeNullOrEmpty
    }
}

Describe 'L8 - Appel du serveur (Mock)' {

    It 'renvoie l identifiant propose par le serveur' {
        Mock Invoke-RestMethod { New-ReponseServeur 'ports_ecoute' }
        Find-IntentionParIA -Saisie 'qu est ce qui ecoute sur le reseau' -Catalogue $catalogue -Url $url -DelaiSecondes 5 | Should -Be 'ports_ecoute'
        Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter { $Method -eq 'Post' -and $TimeoutSec -eq 5 -and "$Uri" -eq 'http://192.0.2.10:8080/v1/chat/completions' }
    }

    It 'renvoie $null si le serveur est injoignable ou trop lent' {
        Mock Invoke-RestMethod { throw 'Le delai d attente de l operation a expire' }
        Find-IntentionParIA -Saisie 'test' -Catalogue $catalogue -Url $url | Should -BeNullOrEmpty
    }

    It 'renvoie $null si le serveur propose un identifiant hors catalogue' {
        Mock Invoke-RestMethod { New-ReponseServeur 'formater_le_disque' }
        Find-IntentionParIA -Saisie 'test' -Catalogue $catalogue -Url $url | Should -BeNullOrEmpty
    }

    It 'renvoie $null si la reponse n a pas le format attendu' {
        Mock Invoke-RestMethod { [pscustomobject]@{ erreur = 'modele non charge' } }
        Find-IntentionParIA -Saisie 'test' -Catalogue $catalogue -Url $url | Should -BeNullOrEmpty
    }
}

Describe 'L8 - Test de connexion au demarrage (Mock)' {

    It 'renvoie vrai si /health repond, en interrogeant bien /health' {
        Mock Invoke-RestMethod { [pscustomobject]@{ status = 'ok' } }
        Test-ConnexionIA -Url $url | Should -BeTrue
        Should -Invoke -CommandName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter { "$Uri" -eq 'http://192.0.2.10:8080/health' }
    }

    It 'renvoie faux si le serveur ne repond pas' {
        Mock Invoke-RestMethod { throw 'connexion refusee' }
        Test-ConnexionIA -Url $url | Should -BeFalse
    }

    It 'renvoie faux pour une adresse invalide' {
        Mock Invoke-RestMethod { throw 'adresse invalide' }
        Test-ConnexionIA -Url 'pas une adresse' | Should -BeFalse
    }
}
