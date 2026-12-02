## Commande ajoutée ou modifiée

- **Fichier** : `commandes/________.ps1`
- **Type** : Lecture / Modification
- **Exemple de phrase** : « ... »
- **Ce que fait la commande** :

## Vérifications

- [ ] Un seul fichier ajouté dans `commandes/`, nommé `<numéro>_<id>.ps1`, sans accents
- [ ] `Type` = `Modification` si la commande change quelque chose sur le système
- [ ] `Invoke-Pester -Path .\tests` affiche `Failed: 0` sur mon PC
- [ ] Essayée avec `.\AssistantSysadmin.ps1 -Simulation`
- [ ] Pas d'`Invoke-Expression`, pas de mot de passe ni de nom de serveur réel

Guide complet : [CONTRIBUTING.md](https://github.com/ludo37tssr-ship-it/AssistantSysadmin/blob/main/CONTRIBUTING.md)
