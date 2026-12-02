# =============================================================================
# MODELE DE COMMANDE - a copier dans le dossier commandes\ puis a remplir
# -----------------------------------------------------------------------------
# 1. Copier ce fichier dans commandes\ sous le nom <numero>_<id>.ps1
#      numero : 3 chiffres, le suivant libre de 10 en 10 (150, 160, ...)
#      id     : minuscules, chiffres et _, commence par une lettre
#      exemple : commandes\150_taches_planifiees.ps1
# 2. Remplacer chaque champ ci-dessous (et supprimer ces commentaires d'aide).
# 3. Lancer les tests : Invoke-Pester -Path .\tests
# Regles completes : CONTRIBUTING.md
#
# IMPORTANT : pas d'accents dans ce fichier (Windows PowerShell 5.1 lit mal
# l'UTF-8 sans BOM). Ecrire "arretes", "desactive", "systeme"...
# =============================================================================

# A garder seulement si un parametre extrait un nom (login, service, groupe) :
# $nom = '[a-z0-9._-]+'

[pscustomobject]@{
    # Identique a la partie <id> du nom du fichier
    Id         = 'mon_id'

    # Phrase courte affichee dans l'aide
    Libelle    = 'Lister les ...'

    # 'Lecture' : ne change rien, s'execute directement
    # 'Modification' : change le systeme, l'utilisateur doit taper "oui"
    Type       = 'Lecture'

    # Module PowerShell necessaire (ex. 'ActiveDirectory', 'NetTCPIP'), sinon $null
    # S'il manque, l'assistant affiche "demande indisponible" au lieu de planter.
    Prerequis  = $null

    # Motifs regex cherches dans la phrase NORMALISEE (minuscules, sans accents,
    # sans ponctuation) => poids. Une commande est reconnue a partir d'un score de 2.
    #   mot tres specifique a la commande : 3 ou 4
    #   mot utile mais partage avec d'autres commandes : 1 ou 2
    # \b = debut ou fin de mot ; '\bplanifi' trouve planifie, planifiees...
    MotsCles   = @{
        '\bmotspecifique' = 3
        '\bmotcommun\b'   = 1
    }

    # Au moins 2 phrases, deja normalisees (minuscules, sans accents ni ponctuation).
    # Les tests verifient automatiquement que chacune est reconnue comme CETTE commande.
    Exemples   = @('premiere phrase d exemple', 'deuxieme phrase d exemple')

    # Parametres extraits de la phrase ; @() s'il n'y en a pas. Exemple :
    #   @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 10; Min = 1; Max = 100
    #      Motifs = @('\b(?<v>\d+)\b') }
    # Le motif doit capturer la valeur dans le groupe nomme (?<v>...).
    Parametres = @()

    # Code execute. Il recoit $P, une hashtable des parametres DEJA valides :
    # $P.Nombre, $P.Login... Ce code est affiche tel quel avant execution.
    # Interdit : Invoke-Expression, ou construire du code a partir de $P.
    Action     = {
        param($P)
        Get-Service | Select-Object -First 5 Name, Status
    }
}
