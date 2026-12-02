# Dossier `commandes`

**Un fichier = une commande de l'assistant.** C'est le seul dossier à modifier pour ajouter une commande.

| Règle | Exemple |
|---|---|
| Nom du fichier : `<numéro sur 3 chiffres>_<id>.ps1` | `150_taches_planifiees.ps1` |
| Le numéro fixe l'ordre d'affichage dans l'aide : prendre le suivant libre, de 10 en 10 | 150, 160, 170… |
| L'`Id` dans le fichier est identique à la partie `<id>` du nom | `Id = 'taches_planifiees'` |
| Le fichier renvoie un seul objet `[pscustomobject]` | voir le modèle |
| Pas d'accents dans le fichier | `arretes`, `systeme` |

Pour commencer, copie le modèle [`docs/modele-commande.ps1`](../docs/modele-commande.ps1).

Le tutoriel complet, de la copie du dépôt jusqu'à la proposition de ta commande, est dans [`CONTRIBUTING.md`](../CONTRIBUTING.md).

Les fichiers qui ne se terminent pas par `.ps1` (comme ce README) sont ignorés par l'assistant.
