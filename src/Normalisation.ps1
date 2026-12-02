# =============================================================================
# Lot L2 - Normalisation du texte
# -----------------------------------------------------------------------------
# Met une phrase sous une forme comparable aux motifs du catalogue :
#   minuscules, accents retires, ponctuation remplacee par des espaces,
#   espaces multiples reduits. Le point, le tiret et le tiret bas sont gardes
#   a l'interieur des mots (logins comme c.dubois, groupes comme grp-rh-tous).
# Entree : "Quels SERVICES sont arretes ?" (avec accents)
# Sortie : "quels services sont arretes"
# =============================================================================

function ConvertTo-TexteNormalise {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowEmptyString()]
        [string]$Texte
    )
    process {
        # 1. Minuscules (InvariantCulture : resultat identique quelle que soit la langue du systeme)
        $resultat = $Texte.ToLowerInvariant()

        # 2. Ligatures que la decomposition Unicode ne separe pas
        $resultat = $resultat.Replace([string][char]0x0153, 'oe').Replace([string][char]0x00E6, 'ae')

        # 3. Accents : la forme D separe chaque lettre de son accent (e + accent aigu),
        #    puis on supprime les accents (categorie NonSpacingMark)
        $decompose = $resultat.Normalize([System.Text.NormalizationForm]::FormD)
        $sansAccent = New-Object System.Text.StringBuilder
        foreach ($caractere in $decompose.ToCharArray()) {
            $categorie = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($caractere)
            if ($categorie -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
                [void]$sansAccent.Append($caractere)
            }
        }
        $resultat = $sansAccent.ToString()

        # 4. Tout ce qui n'est pas lettre, chiffre, point, tiret, tiret bas ou espace -> espace
        #    (apostrophes droites et typographiques, ponctuation, symboles)
        $resultat = $resultat -replace '[^a-z0-9._\s-]', ' '

        # 5. Points et tirets isoles ou en bord de mot -> espace ("c.dubois." -> "c.dubois")
        $resultat = $resultat -replace '(?<![a-z0-9])[._-]+|[._-]+(?![a-z0-9])', ' '

        # 6. Espaces multiples -> un seul, et suppression des espaces en debut et fin
        ($resultat -replace '\s+', ' ').Trim()
    }
}
