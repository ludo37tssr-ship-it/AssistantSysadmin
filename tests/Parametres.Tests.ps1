# =============================================================================
# Tests unitaires du lot L4 - Extraction et validation des parametres (Pester 5/6)
# Les phrases sont fournies deja normalisees (lot L2 non utilise).
# -SansVerification evite d'interroger le systeme ou l'AD : la logique de
# Verification est testee a part avec un faux catalogue (donnees controlees).
# =============================================================================

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Catalogue.ps1')
    . (Join-Path $PSScriptRoot '..\src\Parametres.ps1')
    $catalogue = Get-AssistantCatalogue
    function Get-Intention([string]$Id) { $catalogue | Where-Object { $_.Id -eq $Id } }
}

Describe 'L4 - Extraction sur le vrai catalogue' {

    It 'extrait <Nom> = <Attendu> de "<Phrase>"' -ForEach @(
        @{ Id = 'comptes_inactifs';     Phrase = 'utilisateurs inactifs depuis 60 jours';        Nom = 'Jours';   Attendu = 60 }
        @{ Id = 'comptes_inactifs';     Phrase = 'montre moi les comptes inactifs';              Nom = 'Jours';   Attendu = 90 }
        @{ Id = 'processus_gourmands';  Phrase = 'top 10 des processus gourmands';               Nom = 'Nombre';  Attendu = 10 }
        @{ Id = 'processus_gourmands';  Phrase = 'quels processus consomment le plus';           Nom = 'Nombre';  Attendu = 5 }
        @{ Id = 'processus_gourmands';  Phrase = 'les 3 premiers processus';                     Nom = 'Nombre';  Attendu = 3 }
        @{ Id = 'erreurs_journal';      Phrase = 'montre les 20 derniers evenements en erreur';  Nom = 'Nombre';  Attendu = 20 }
        @{ Id = 'erreurs_journal';      Phrase = 'erreurs dans les logs';                        Nom = 'Nombre';  Attendu = 10 }
        @{ Id = 'membres_groupe';       Phrase = 'membres du groupe grp-direction';              Nom = 'Groupe';  Attendu = 'grp-direction' }
        @{ Id = 'redemarrer_service';   Phrase = 'redemarre le service spooler';                 Nom = 'Service'; Attendu = 'spooler' }
        @{ Id = 'redemarrer_service';   Phrase = 'relance wuauserv';                             Nom = 'Service'; Attendu = 'wuauserv' }
        @{ Id = 'deverrouiller_compte'; Phrase = 'deverrouille le compte c.dubois';              Nom = 'Login';   Attendu = 'c.dubois' }
        @{ Id = 'deverrouiller_compte'; Phrase = 'debloque l utilisateur t.roux';                Nom = 'Login';   Attendu = 't.roux' }
        @{ Id = 'desactiver_compte';    Phrase = 'il faut desactiver le compte de j.petit';      Nom = 'Login';   Attendu = 'j.petit' }
    ) {
        $resultat = Get-ParametresDemande -Texte $Phrase -Intention (Get-Intention $Id) -SansVerification
        $resultat.Valide | Should -BeTrue
        $resultat.Parametres[$Nom] | Should -Be $Attendu
    }

    It 'convertit un parametre Entier en nombre (et non en texte)' {
        $resultat = Get-ParametresDemande -Texte 'comptes inactifs depuis 60 jours' -Intention (Get-Intention 'comptes_inactifs')
        $resultat.Parametres['Jours'] | Should -BeOfType [int]
    }

    It 'laisse un parametre facultatif sans defaut a $null (groupe non precise)' {
        $resultat = Get-ParametresDemande -Texte 'qui sont les membres des admins du domaine' -Intention (Get-Intention 'membres_groupe')
        $resultat.Valide | Should -BeTrue
        $resultat.Parametres['Groupe'] | Should -BeNullOrEmpty
    }

    It 'renvoie un resultat valide et vide pour une intention sans parametre' {
        $resultat = Get-ParametresDemande -Texte 'quels services sont arretes' -Intention (Get-Intention 'services_arretes')
        $resultat.Valide | Should -BeTrue
        $resultat.Parametres.Count | Should -Be 0
    }
}

Describe 'L4 - Refus des valeurs absentes ou invalides' {

    It 'refuse "<Phrase>" (<Motif>)' -ForEach @(
        @{ Id = 'comptes_inactifs';     Phrase = 'comptes inactifs depuis 0 jours';            Motif = 'hors limites' }
        @{ Id = 'comptes_inactifs';     Phrase = 'comptes inactifs depuis 9999 jours';         Motif = 'hors limites' }
        @{ Id = 'comptes_inactifs';     Phrase = 'comptes inactifs depuis 99999999999 jours';  Motif = 'pas un nombre valide' }
        @{ Id = 'redemarrer_service';   Phrase = 'redemarre le service';                       Motif = 'manquant' }
        @{ Id = 'deverrouiller_compte'; Phrase = 'deverrouille le compte';                     Motif = 'manquant' }
    ) {
        $resultat = Get-ParametresDemande -Texte $Phrase -Intention (Get-Intention $Id) -SansVerification
        $resultat.Valide | Should -BeFalse
        ($resultat.Erreurs -join ' ') | Should -Match $Motif
    }
}

Describe 'L4 - Securite' {

    It 'ne capture que des caracteres autorises, meme dans un texte piege' {
        $resultat = Get-ParametresDemande -Texte 'redemarre le service spooler;stop-computer' -Intention (Get-Intention 'redemarrer_service') -SansVerification
        $resultat.Parametres['Service'] | Should -BeExactly 'spooler'
    }

    It 'refuse une valeur dangereuse meme si le motif du catalogue est trop large' {
        $intentionLarge = [pscustomobject]@{
            Id = 'large'
            Parametres = @(@{ Nom = 'Cible'; Type = 'Texte'; Obligatoire = $true; Defaut = $null; Motifs = @('cible (?<v>.+)') })
        }
        $resultat = Get-ParametresDemande -Texte "cible x'; remove-item c:\" -Intention $intentionLarge -SansVerification
        $resultat.Valide | Should -BeFalse
        ($resultat.Erreurs -join ' ') | Should -Match 'caracteres non autorises'
    }
}

Describe 'L4 - Verification metier (faux catalogue)' {

    BeforeAll {
        $intentionVerifiee = [pscustomobject]@{
            Id = 'verifiee'
            Parametres = @(@{
                Nom = 'Login'; Type = 'Texte'; Obligatoire = $true; Defaut = $null
                Motifs = @('compte\s+(?<v>[a-z0-9._-]+)')
                Verification = { param($v) $v -eq 'existant' }
                MessageRefus = 'compte introuvable'
            })
        }
        $intentionEnPanne = [pscustomobject]@{
            Id = 'panne'
            Parametres = @(@{
                Nom = 'Login'; Type = 'Texte'; Obligatoire = $true; Defaut = $null
                Motifs = @('compte\s+(?<v>[a-z0-9._-]+)')
                Verification = { param($v) throw 'serveur injoignable' }
                MessageRefus = 'verification impossible'
            })
        }
    }

    It 'accepte une valeur qui passe la verification' {
        (Get-ParametresDemande -Texte 'compte existant' -Intention $intentionVerifiee).Valide | Should -BeTrue
    }

    It 'refuse une valeur qui echoue a la verification, avec le message prevu' {
        $resultat = Get-ParametresDemande -Texte 'compte fantome' -Intention $intentionVerifiee
        $resultat.Valide | Should -BeFalse
        ($resultat.Erreurs -join ' ') | Should -Match 'compte introuvable'
    }

    It 'saute la verification avec -SansVerification' {
        (Get-ParametresDemande -Texte 'compte fantome' -Intention $intentionVerifiee -SansVerification).Valide | Should -BeTrue
    }

    It 'considere une verification en erreur comme un refus (jamais comme un accord)' {
        (Get-ParametresDemande -Texte 'compte existant' -Intention $intentionEnPanne).Valide | Should -BeFalse
    }
}
