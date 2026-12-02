# =============================================================================
# Tests unitaires du lot L2 - Normalisation du texte (Pester 5/6)
# Ce fichier contient des accents : il est enregistre en UTF-8 AVEC BOM pour
# que Windows PowerShell 5.1 le lise correctement. Garder cet encodage.
# =============================================================================

BeforeAll {
    . (Join-Path $PSScriptRoot '..\src\Normalisation.ps1')
}

Describe 'L2 - Normalisation du texte' {

    It 'transforme "<Entree>" en "<Attendu>"' -ForEach @(
        @{ Entree = 'Quels SERVICES sont arrêtés ?';        Attendu = 'quels services sont arretes' }
        @{ Entree = 'Montre-moi les comptes désactivés';     Attendu = 'montre-moi les comptes desactives' }
        @{ Entree = 'Désactive le compte c.dubois.';         Attendu = 'desactive le compte c.dubois' }
        @{ Entree = "Débloque l'utilisateur t.roux";         Attendu = 'debloque l utilisateur t.roux' }
        @{ Entree = '   plusieurs    espaces   ';            Attendu = 'plusieurs espaces' }
        @{ Entree = 'Ça plante !!!';                         Attendu = 'ca plante' }
        @{ Entree = 'Le cœur du système';                    Attendu = 'le coeur du systeme' }
        @{ Entree = 'Membres du groupe GRP-RH-Tous';         Attendu = 'membres du groupe grp-rh-tous' }
        @{ Entree = 'service -- spooler';                    Attendu = 'service spooler' }
        @{ Entree = '...test...';                            Attendu = 'test' }
        @{ Entree = 'Comptes inactifs depuis 60 jours ?';    Attendu = 'comptes inactifs depuis 60 jours' }
    ) {
        ConvertTo-TexteNormalise -Texte $Entree | Should -BeExactly $Attendu
    }

    It 'remplace l apostrophe typographique par un espace' {
        $texte = 'l' + [char]0x2019 + 'utilisateur'
        ConvertTo-TexteNormalise -Texte $texte | Should -BeExactly 'l utilisateur'
    }

    It 'renvoie une chaine vide pour une entree vide' {
        ConvertTo-TexteNormalise -Texte '' | Should -BeExactly ''
    }

    It 'accepte les entrees par le pipeline' {
        $resultats = @('ABC', 'Été') | ConvertTo-TexteNormalise
        ($resultats -join '|') | Should -BeExactly 'abc|ete'
    }

    It 'ne produit que des caracteres autorises (a-z, 0-9, espace, point, tiret, tiret bas)' {
        $sale = 'Ünïcödé ¿?¡! #@$% (test) [ok] {fin} «guillemets» 100€'
        ConvertTo-TexteNormalise -Texte $sale | Should -MatchExactly '^[a-z0-9 ._-]*$'
    }
}
