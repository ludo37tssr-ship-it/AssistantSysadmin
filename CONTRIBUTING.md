# Contribuer : ajouter une commande à l'assistant

Ce guide explique pas à pas comment ajouter une nouvelle commande à l'assistant et la proposer au projet avec Git et GitHub, même si tu n'as jamais contribué à un projet.

**En résumé : une commande = un seul fichier à créer dans le dossier `commandes\`.** Tu ne modifies aucun autre fichier. L'aide, la reconnaissance des phrases, l'IA et les tests prennent ta commande en compte automatiquement.

## Sommaire

1. [Comment le projet est organisé](#1-comment-le-projet-est-organisé)
2. [À installer une seule fois](#2-à-installer-une-seule-fois)
3. [Le principe : fork, branche, Pull Request](#3-le-principe--fork-branche-pull-request)
4. [Pas à pas : ajouter une commande](#4-pas-à-pas--ajouter-une-commande)
5. [Écrire une bonne commande](#5-écrire-une-bonne-commande)
6. [Mettre ton fork à jour](#6-mettre-ton-fork-à-jour)
7. [Problèmes fréquents](#7-problèmes-fréquents)
8. [Checklist avant d'ouvrir la Pull Request](#8-checklist-avant-douvrir-la-pull-request)
9. [Pour le mainteneur du dépôt](#9-pour-le-mainteneur-du-dépôt)

---

## 1. Comment le projet est organisé

```text
AssistantSysadmin/
├── commandes/               <- TU TRAVAILLES ICI : un fichier par commande
│   ├── 010_services_arretes.ps1
│   ├── 020_processus_gourmands.ps1
│   ├── ...
│   └── 140_desactiver_compte.ps1
├── docs/
│   └── modele-commande.ps1  <- le modèle à copier
├── src/                     <- le moteur de l'assistant : on n'y touche pas pour ajouter une commande
├── tests/                   <- les tests Pester : ils testent aussi ta commande, automatiquement
└── AssistantSysadmin.ps1    <- point d'entrée
```

Au démarrage, l'assistant charge tous les fichiers `commandes\*.ps1`, dans l'ordre de leur numéro. Chaque participant crée **son propre fichier**. Deux personnes qui ajoutent chacune une commande ne modifient donc jamais le même fichier, et leurs contributions n'entrent pas en conflit.

## 2. À installer une seule fois

| Outil | Pourquoi | Installation |
|---|---|---|
| Compte GitHub | Pour copier le projet et proposer ta commande | [github.com/signup](https://github.com/signup) |
| Git | Pour suivre tes modifications et les envoyer | `winget install --id Git.Git -e` |
| PowerShell 5.1 ou 7 | Pour lancer l'assistant | Déjà présent sur Windows |
| Pester 5 ou plus récent | Pour lancer les tests | `Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck` |

Après l'installation de Git, **ferme et rouvre PowerShell** pour qu'il trouve la commande `git`. Ensuite, indique qui tu es (ces informations apparaissent dans l'historique) :

```powershell
git config --global user.name "ton-pseudo-github"
git config --global user.email "ton-adresse-noreply@users.noreply.github.com"
```

L'adresse *noreply* se trouve sur GitHub, dans **Settings → Emails**. Elle évite que ta vraie adresse soit publiée dans l'historique.

## 3. Le principe : fork, branche, Pull Request

Personne ne modifie directement la branche `main` du projet : elle est protégée. Tu travailles sur **ta copie**, puis tu **proposes** ta modification. Le vocabulaire :

| Mot | Ce que c'est |
|---|---|
| **Dépôt** (repository) | Le projet sur GitHub, avec tout son historique |
| **Fork** | Ta copie personnelle du dépôt, sur ton compte GitHub. Tu peux y faire ce que tu veux. |
| **Clone** | La copie de ton fork sur ton PC, pour travailler dessus |
| **Branche** | Une ligne de travail séparée. Tu en crées une par commande ajoutée. |
| **Commit** | Un enregistrement de tes modifications, avec un message qui explique ce que tu as fait |
| **Push** | L'envoi de tes commits de ton PC vers ton fork sur GitHub |
| **Pull Request (PR)** | La demande d'intégrer ta branche dans le projet d'origine |
| **CI** (intégration continue) | Les tests lancés automatiquement par GitHub sur ta PR |
| **Merge** (fusion) | L'intégration de ta PR dans `main`, faite par le mainteneur |

```text
Projet d'origine (GitHub) ──fork──> Ton fork (GitHub) ──clone──> Ton PC
        ^                                 ^                        │
        │                                 └────────push────────────┘
        └──────── Pull Request ── tests automatiques ── relecture ── merge
```

> Tu as été ajouté comme **collaborateur** du dépôt ? Tu peux sauter le fork : clone directement le dépôt d'origine (étape 2 avec son adresse), puis suis les mêmes étapes à partir de l'étape 3. Ta branche sera envoyée directement dans le dépôt d'origine, et `main` reste protégée de la même façon.

## 4. Pas à pas : ajouter une commande

Le fil rouge de ce tutoriel : ajouter la commande **« lister les tâches planifiées »**.

### Étape 1 - Forker le projet (sur GitHub)

1. Ouvre la page du projet : `https://github.com/ludo37tssr-ship-it/AssistantSysadmin`
2. Clique sur **Fork** en haut à droite, puis sur **Create fork**.

Tu as maintenant `https://github.com/<ton-pseudo>/AssistantSysadmin`.

### Étape 2 - Cloner ton fork sur ton PC

```powershell
Set-Location $HOME\Documents
git clone https://github.com/<ton-pseudo>/AssistantSysadmin.git
Set-Location .\AssistantSysadmin
git remote add upstream https://github.com/ludo37tssr-ship-it/AssistantSysadmin.git
git remote -v
```

- **`git clone`** télécharge ton fork dans un dossier `AssistantSysadmin`. Git le connaît sous le nom **`origin`**.
- **`git remote add upstream ...`** enregistre aussi le projet d'origine, sous le nom **`upstream`**. Il servira à récupérer les nouveautés des autres participants (partie 6).
- **`git remote -v`** vérifie : tu dois voir `origin` (ton fork) et `upstream` (le projet d'origine).

### Étape 3 - Créer une branche pour ta commande

```powershell
git switch main
git pull upstream main
git switch -c ajout-taches-planifiees
```

- **`git switch main`** se place sur la branche principale.
- **`git pull upstream main`** la met à jour avec la dernière version du projet, pour partir d'une base à jour.
- **`git switch -c ajout-taches-planifiees`** crée une nouvelle branche (`-c` pour *create*) et s'y place. Donne-lui un nom court qui décrit ta commande, sans espaces ni accents.

Une branche par commande : si ta PR doit être corrigée, ça n'en bloque pas d'autres.

### Étape 4 - Créer le fichier de ta commande

Regarde le dernier numéro utilisé, puis copie le modèle avec le numéro suivant (de 10 en 10) :

```powershell
Get-ChildItem .\commandes\*.ps1 | Select-Object -ExpandProperty Name
Copy-Item .\docs\modele-commande.ps1 .\commandes\150_taches_planifiees.ps1
notepad .\commandes\150_taches_planifiees.ps1
```

Le nom du fichier suit la règle `<numéro sur 3 chiffres>_<id>.ps1`. L'`Id` écrit dans le fichier doit être exactement la partie après le numéro (`taches_planifiees`), sinon l'assistant refuse de démarrer et t'indique pourquoi.

Remplis le fichier. Voici le résultat pour notre exemple :

```powershell
[pscustomobject]@{
    Id         = 'taches_planifiees'
    Libelle    = 'Lister les taches planifiees actives et le resultat de leur derniere execution'
    Type       = 'Lecture'
    Prerequis  = 'ScheduledTasks'
    MotsCles   = @{
        '\btaches?\b'     = 2
        '\bplanifi'       = 3
        '\bscheduled?\b'  = 3
        '\bcron\b'        = 2
    }
    Exemples   = @('quelles sont les taches planifiees', 'liste les taches planifiees', 'montre les scheduled tasks')
    Parametres = @()
    Action     = {
        param($P)
        Get-ScheduledTask | Where-Object State -ne 'Disabled' | Get-ScheduledTaskInfo |
            Sort-Object TaskName | Select-Object TaskName, LastRunTime, LastTaskResult, NextRunTime
    }
}
```

Chaque champ est expliqué dans la [partie 5](#5-écrire-une-bonne-commande) et dans les commentaires du modèle.

### Étape 5 - Tester sur ton PC

```powershell
Invoke-Pester -Path .\tests -Output Detailed
```

Le bilan doit afficher **`Failed: 0`**. Les tests vérifient automatiquement ta commande :
- le fichier se charge et son `Id` correspond à son nom ;
- tous les champs sont présents et bien formés (regex valides, au moins 2 exemples...) ;
- **chacun de tes exemples est reconnu comme ta commande**, et les exemples des autres commandes ne sont pas « volés » par tes mots-clés.

Ensuite, essaie ta commande pour de vrai. `-Simulation` affiche la commande sans l'exécuter :

```powershell
.\AssistantSysadmin.ps1 -Simulation
```

Tape une de tes phrases d'exemple, puis une formulation différente. Tape `aide` : ta commande doit apparaître dans la liste. Pour une commande de type **Lecture**, relance sans `-Simulation` pour voir le vrai résultat.

### Étape 6 - Enregistrer ta modification (commit)

```powershell
git status
git add .\commandes\150_taches_planifiees.ps1
git commit -m "Ajout commande taches_planifiees : lister les taches planifiees actives"
```

- **`git status`** liste ce qui a changé. Tu dois voir **uniquement** ton nouveau fichier. Si d'autres fichiers apparaissent, ne les ajoute pas.
- **`git add <fichier>`** prépare ce fichier pour le commit. On ajoute son fichier précisément, plutôt que `git add .`, pour ne rien envoyer par erreur.
- **`git commit -m "..."`** enregistre la modification. Le message commence par « Ajout commande », suivi de l'`Id` et d'une courte description.

### Étape 7 - Envoyer ta branche sur ton fork (push)

```powershell
git push -u origin ajout-taches-planifiees
```

- **`origin`** : ton fork.
- **`-u`** mémorise le lien entre ta branche locale et celle de ton fork. Ensuite, `git push` tout court suffira.

À la première connexion, une fenêtre te demande de te connecter à GitHub : choisis **Sign in with your browser**.

### Étape 8 - Ouvrir la Pull Request

1. Va sur la page de **ton fork**. Un bandeau jaune propose **Compare & pull request** : clique dessus. S'il n'apparaît pas : onglet **Pull requests** → **New pull request**.
2. Vérifie la direction, en haut :
   - **base repository** : `ludo37tssr-ship-it/AssistantSysadmin`, branche **`main`** ;
   - **head repository** : ton fork, branche **`ajout-taches-planifiees`**.
3. Le titre reprend ton message de commit. La description est pré-remplie avec une checklist : coche les cases et ajoute un exemple de phrase.
4. Clique sur **Create pull request**.

### Étape 9 - Tests automatiques et relecture

- GitHub lance aussitôt **les tests sur ta PR**, sous Windows PowerShell 5.1 et PowerShell 7. Le résultat s'affiche en bas de la PR : coche verte = OK, croix rouge = clique sur **Details** pour voir le test en échec.
- Le mainteneur **relit ton fichier**, en particulier le code de l'`Action`, puisque c'est lui qui sera exécuté. Il peut te demander des changements en commentaire.

**Pour corriger, pas besoin d'ouvrir une nouvelle PR.** Modifie ton fichier sur la même branche, puis :

```powershell
git add .\commandes\150_taches_planifiees.ps1
git commit -m "taches_planifiees : ajout d'un exemple de phrase"
git push
```

La PR se met à jour toute seule et les tests sont relancés.

### Étape 10 - Après la fusion (merge)

Quand le mainteneur a fusionné ta PR, ta commande fait partie du projet. Fais le ménage :

```powershell
git switch main
git pull upstream main
git push origin main
git branch -d ajout-taches-planifiees
```

- Tu remets ta branche `main` à jour avec le projet, qui contient maintenant ta commande, puis tu mets ton fork à jour.
- **`git branch -d`** supprime la branche locale devenue inutile. Sur GitHub, le bouton **Delete branch** de la PR supprime celle de ton fork.

Pour la commande suivante, recommence à l'étape 3.

## 5. Écrire une bonne commande

### Les champs

| Champ | Règle |
|---|---|
| `Id` | Minuscules, chiffres et `_`, commence par une lettre. Identique au nom du fichier sans le numéro. |
| `Libelle` | Une phrase courte, affichée dans l'aide. |
| `Type` | `'Lecture'` si la commande ne change rien. `'Modification'` si elle change quelque chose : l'utilisateur devra alors taper `oui`. **En cas de doute : Modification.** |
| `Prerequis` | Le module PowerShell nécessaire (`'ActiveDirectory'`, `'ScheduledTasks'`...) ou `$null`. Si le module manque, l'assistant affiche « demande indisponible » au lieu de planter. |
| `MotsCles` | Des motifs regex avec un poids (voir ci-dessous). |
| `Exemples` | Au moins 2 phrases, déjà normalisées : minuscules, sans accents, sans ponctuation. |
| `Parametres` | Les valeurs à extraire de la phrase (un nombre, un nom), ou `@()`. |
| `Action` | Le code exécuté, qui reçoit `$P` : les paramètres déjà validés. |

### Choisir les mots-clés et leur poids

La phrase de l'utilisateur est d'abord **normalisée** : « Quelles tâches sont planifiées ? » devient `quelles taches sont planifiees`. Chaque motif trouvé ajoute son poids au score de la commande. La commande au meilleur score gagne, à condition d'atteindre **2**.

- **3 ou 4** pour un mot propre à ta commande (`planifi`, `verrouill`).
- **1 ou 2** pour un mot partagé avec d'autres commandes (`compte`, `service`).
- `\b` marque une limite de mot : `'\btaches?\b'` trouve « tache » et « taches », mais pas « attaches ».
- Un motif sans `\b` final trouve toutes les terminaisons : `'\bplanifi'` trouve planifie, planifiees, planification.

Si un test indique qu'un exemple d'une **autre** commande est maintenant reconnu comme la tienne, tes mots-clés sont trop larges : baisse leur poids ou rends-les plus précis.

### Paramètres

Exemple : un nombre facultatif entre 1 et 100, avec 10 par défaut.

```powershell
Parametres = @(
    @{ Nom = 'Nombre'; Type = 'Entier'; Obligatoire = $false; Defaut = 10; Min = 1; Max = 100
       Motifs = @('\b(?<v>\d+)\b') }
)
```

La valeur est capturée par le groupe nommé `(?<v>...)`. Pour un nom (login, service, groupe), utilise le motif `$nom` (voir le modèle) : il n'accepte que les minuscules, les chiffres, `.`, `_` et `-`. Une valeur comme `spooler;stop-computer` ne peut donc pas passer. Pour vérifier qu'un nom existe vraiment, ajoute `Verification = { param($v) [bool](Get-Service -Name $v -ErrorAction SilentlyContinue) }` et `MessageRefus = 'service introuvable'`.

### Règles de sécurité

- **Jamais d'`Invoke-Expression`**, et jamais de code construit à partir du texte de l'utilisateur. L'`Action` utilise `$P.<Nom>` comme une valeur, jamais comme du code.
- Le code de l'`Action` est **affiché tel quel** à l'utilisateur avant l'exécution : garde-le court et lisible.
- Une commande de **Modification** doit être réversible ou sans danger pour les comptes sensibles. Inspire-toi de `140_desactiver_compte.ps1`, qui refuse l'Administrateur intégré, krbtgt et le compte courant.
- **Pas d'accents** dans le fichier `.ps1` : Windows PowerShell 5.1 lit mal l'UTF-8 sans BOM.

## 6. Mettre ton fork à jour

Pendant que tu travailles, d'autres participants ajoutent des commandes. Pour récupérer leurs nouveautés :

```powershell
git switch main
git pull upstream main
git push origin main
```

Tu peux aussi cliquer sur **Sync fork** sur la page de ton fork, puis faire `git pull` sur ton PC.

Si tu étais en train de travailler sur une branche, mets-la à jour aussi :

```powershell
git switch ajout-taches-planifiees
git merge main
```

Comme chaque commande est dans son propre fichier, il n'y a normalement **aucun conflit**. Le seul cas à surveiller : quelqu'un a ajouté entre-temps une commande avec le **même Id** que la tienne. Les tests de ta PR le détectent (« Id déclaré plusieurs fois ») : renomme alors ta commande.

## 7. Problèmes fréquents

| Message ou symptôme | Cause | Solution |
|---|---|---|
| `git : le terme 'git' n'est pas reconnu` | PowerShell a été ouvert avant l'installation de Git | Ferme et rouvre PowerShell |
| `Fichier ... : nom invalide` | Nom de fichier sans numéro sur 3 chiffres, avec majuscule ou tiret | Renomme : `150_mon_id.ps1` |
| `l'Id '...' ne correspond pas au nom du fichier` | L'`Id` du fichier est différent de son nom | Mets le même texte aux deux endroits |
| `doit renvoyer une seule commande, il en renvoie 0` | Il manque `[pscustomobject]@{`, ou il est en commentaire | Repars du modèle |
| `erreur au chargement` | Erreur de syntaxe : accolade ou guillemet manquant | Le message donne le nom du fichier et l'erreur exacte |
| Test « reconnaît l'exemple ... » en échec | Tes mots-clés ne trouvent pas l'exemple, ou une autre commande a un meilleur score | Ajoute un mot-clé, augmente un poids, ou change l'exemple |
| Accents remplacés par `Ã©` | Accents dans le fichier `.ps1` | Retire les accents |
| `impossible de charger le fichier ... l'exécution de scripts est désactivée` | Politique d'exécution de Windows | `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` |
| `! [rejected] ... (fetch first)` au push | Ta branche sur GitHub contient des commits que tu n'as pas sur ton PC | `git pull`, puis `git push` |
| `! [remote rejected] main (protected branch)` | Tu as essayé d'envoyer directement sur `main` | Crée une branche (étape 3) et passe par une PR |

## 8. Checklist avant d'ouvrir la Pull Request

- [ ] Un seul fichier ajouté, dans `commandes\`, nommé `<numéro>_<id>.ps1`
- [ ] `Id` identique au nom du fichier, pas d'accents dans le fichier
- [ ] `Type` correct : `Modification` dès que la commande change quelque chose
- [ ] Au moins 2 exemples de phrases, normalisés
- [ ] `Invoke-Pester -Path .\tests` affiche `Failed: 0`
- [ ] Commande essayée avec `.\AssistantSysadmin.ps1 -Simulation`
- [ ] Aucun `Invoke-Expression`, aucun mot de passe ni nom de serveur réel dans le code

## 9. Pour le mainteneur du dépôt

Pour que personne ne puisse envoyer de modification sur `main` sans passer par une PR testée :

1. **Settings → Rules → Rulesets → New ruleset → New branch ruleset.**
2. **Ruleset name** : `Protection main`, **Enforcement status** : **Active**.
3. **Target branches → Add target → Include default branch.**
4. Coche :
   - **Restrict deletions** et **Block force pushes** (cochées par défaut) ;
   - **Require a pull request before merging** ;
   - **Require status checks to pass**, puis **Add checks** : `Pester (powershell)` et `Pester (pwsh)`.
5. **Create.**

Avec un compte GitHub gratuit, les rulesets ne fonctionnent que sur un dépôt **public**.

Avant de fusionner une PR, relis surtout le code de l'`Action` et le `Type` : les tests vérifient que la commande est bien formée et bien reconnue, pas que son code est sans danger.
