# Assistant sysadmin en langage naturel

![Tests Pester](https://github.com/ludo37tssr-ship-it/AssistantSysadmin/actions/workflows/tests.yml/badge.svg)

Assistant en ligne de commande, écrit en PowerShell, qui comprend des demandes d'administration tapées en **français courant** (« quels services sont arrêtés ? », « comptes inactifs depuis 60 jours »), affiche la cmdlet correspondante **avant** de l'exécuter, et **ne modifie jamais rien sans confirmation explicite**.

Projet réalisé dans le cadre d'une formation d'administrateur systèmes (TP9 - projet PowerShell complet).

> ⚠️ **Usage** : outil d'administration destiné à des systèmes dont vous avez la responsabilité. Testez-le d'abord sur un environnement de labo, en mode `-Simulation`.

---

## Principe de sécurité

L'assistant **ne génère jamais de commande**.

- Toutes les commandes exécutables sont écrites à l'avance dans un **catalogue fermé** : un fichier par commande, dans le dossier `commandes/`.
- La reconnaissance (mots-clés ou IA) se contente de **choisir un identifiant** dans ce catalogue.
- Les paramètres (nombre de jours, nom de service, login) sont extraits par des motifs stricts : nombres bornés, noms limités à `a-z 0-9 . _ -`. Un guillemet ou un point-virgule ne peut pas passer.
- La commande affichée est **le code exact** qui sera exécuté, et non une description.
- Toute commande de **modification** exige de taper `oui`. Toute autre réponse annule.
- Si l'IA est utilisée, elle ne renvoie qu'un identifiant. Une réponse hors catalogue, une erreur ou un délai dépassé font revenir l'assistant aux mots-clés. **L'IA ne peut ni fournir de code ni contourner la confirmation.**

## Demandes disponibles

| Type | Demande | Exemple de phrase |
|---|---|---|
| Lecture | Services arrêtés | quels services sont arrêtés ? |
| Lecture | Processus les plus gourmands | top 10 des processus gourmands |
| Lecture | Espace disque | combien reste-t-il de place sur le disque ? |
| Lecture | Comptes AD inactifs depuis N jours | utilisateurs inactifs depuis 60 jours |
| Lecture | Comptes AD désactivés | liste les comptes désactivés |
| Lecture | Comptes AD verrouillés | quels comptes sont verrouillés ? |
| Lecture | Membres d'un groupe AD (défaut : Admins du domaine) | membres du groupe grp-direction |
| Lecture | Dernières erreurs du journal Système | montre les 20 derniers événements en erreur |
| Lecture | Ports TCP en écoute | quels ports sont ouverts ? |
| Lecture | Configuration IP | quelle est mon adresse IP ? |
| Lecture | Informations système et durée de fonctionnement | depuis quand le serveur est allumé ? |
| **Modification** | Redémarrer un service | redémarre le service spooler |
| **Modification** | Déverrouiller un compte AD | déverrouille le compte c.dubois |
| **Modification** | Désactiver un compte AD (Administrateur intégré, krbtgt et compte courant protégés) | désactive le compte c.dubois |

Commandes de session : `aide`, `historique`, `quitter` (ou `exit`, `q`).

## Prérequis

| Élément | Détail |
|---|---|
| Système | Windows 10/11 ou Windows Server 2016 et plus récent |
| PowerShell | Windows PowerShell 5.1 ou PowerShell 7 |
| Module ActiveDirectory | Uniquement pour les demandes AD (contrôleur de domaine, ou outils RSAT). Sans lui, ces demandes sont signalées « indisponibles » et les autres fonctionnent. |
| Droits | Lecture : utilisateur standard. Modifications : console lancée **en administrateur** (l'assistant prévient au démarrage). |
| IA (optionnelle) | Un serveur [llama.cpp](https://github.com/ggml-org/llama.cpp) `llama-server` accessible sur le réseau local |
| Tests (développement) | [Pester](https://pester.dev) 5 ou plus récent |

## Installation

```powershell
git clone https://github.com/ludo37tssr-ship-it/AssistantSysadmin.git
Set-Location .\AssistantSysadmin
```

Si les scripts sont bloqués, autorisez les scripts locaux pour votre compte : `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`. Si les fichiers ont été téléchargés (zip), débloquez-les : `Get-ChildItem -Recurse -File | Unblock-File`.

## Utilisation

```powershell
.\AssistantSysadmin.ps1              # utilisation normale
.\AssistantSysadmin.ps1 -Simulation  # affiche les commandes sans jamais les exécuter
.\AssistantSysadmin.ps1 -SansIA      # ignore la configuration IA (mots-clés uniquement)
.\AssistantSysadmin.ps1 -Voix        # annonce un résumé de chaque réponse à voix haute
Get-Help .\AssistantSysadmin.ps1 -Full
```

| Paramètre | Effet |
|---|---|
| `-Simulation` | Aucune commande n'est exécutée : seule la commande prévue est affichée. |
| `-SansIA` | Reconnaissance par mots-clés uniquement, même si l'IA est configurée. |
| `-Voix` | Synthèse vocale de Windows : l'assistant annonce l'accueil, chaque demande de confirmation et un court résumé de chaque réponse (« Voici les résultats : 12 lignes. »). Les tableaux ne sont jamais lus. Une voix française est choisie si elle est installée. |

Exemple de session :

```text
Demande: Redémarre le service spooler

Commande (Modification) :
Restart-Service -Name $P.Service -PassThru | Select-Object Name, DisplayName, Status
# avec $P.Service = spooler
ATTENTION : cette commande MODIFIE le systeme.
Tapez oui pour confirmer (toute autre reponse annule): non
Annule : aucune modification effectuee.
```

## Configuration de l'IA (optionnelle)

1. Lancer `llama-server` en écoute sur le réseau local, par exemple `--host 0.0.0.0 --port 8080`, en restreignant l'accès au réseau local par le pare-feu.
2. Copier la configuration d'exemple et l'adapter :

```powershell
Copy-Item .\config\config.example.json .\config\config.json
```

```json
{
    "IA": {
        "Active": true,
        "Url": "http://192.168.1.10:8080/v1/chat/completions",
        "Modele": "local",
        "DelaiSecondes": 10
    }
}
```

Au démarrage, l'assistant interroge `/health`. Si le serveur ne répond pas, l'IA n'est pas utilisée. `config/config.json` est exclu du dépôt par `.gitignore`.

Les demandes sont envoyées au serveur IA **en clair (HTTP)** : à réserver à un serveur local de confiance.

## Architecture

Le projet est découpé en 9 lots, chacun testé seul avant d'être intégré :

| Lot | Fichier | Rôle |
|---|---|---|
| L1 | `src/Catalogue.ps1` + `commandes/` | Chargement et contrôle des commandes : un fichier par commande dans `commandes/` (mots-clés, exemples, paramètres, code) |
| L2 | `src/Normalisation.ps1` | Minuscules, accents et ponctuation retirés |
| L3 | `src/Reconnaissance.ps1` | Score par mots-clés pondérés, détection des ambiguïtés |
| L4 | `src/Parametres.ps1` | Extraction et validation des paramètres |
| L5 | `src/Execution.ps1` | Affichage de la commande, confirmation, exécution, erreurs |
| L6 | `src/Aide.ps1` | Aide et suggestions pour les demandes non reconnues |
| L7 | `src/Assistant.ps1` | Boucle interactive, historique, enchaînement des lots |
| L8 | `src/IA.ps1` | Connecteur `llama-server` (optionnel), repli sur les mots-clés |
| L9 | `src/Voix.ps1` | Synthèse vocale Windows (optionnelle, `-Voix`) |

Pour ajouter une demande, il suffit de créer **un fichier** dans `commandes/`, sans toucher au reste du projet : voir [Contribuer](#contribuer).

## Tests

323 tests [Pester](https://pester.dev) (le nombre augmente avec chaque commande ajoutée), exécutés automatiquement par GitHub Actions sous Windows PowerShell 5.1 et PowerShell 7 :

```powershell
Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck   # une seule fois
Invoke-Pester -Path .\tests -Output Detailed
```

Les tests n'ont besoin ni d'Active Directory ni de serveur IA : les commandes système (`Get-Service`, `Restart-Service`, `Invoke-RestMethod`) sont remplacées par des `Mock`. Ils vérifient notamment qu'un refus de confirmation **n'appelle jamais** la commande de modification.

## Limites connues

- Une seule machine : l'assistant administre le poste ou le serveur sur lequel il tourne.
- Les demandes sont reconnues en français, à partir de mots-clés : une formulation très éloignée des exemples peut ne pas être comprise (l'IA optionnelle améliore ce point).
- Les messages affichés sont sans accents : Windows PowerShell 5.1 lit mal les scripts UTF-8 sans BOM.
- Synthèse vocale : la voix dépend des voix installées dans Windows. Sans voix française, la voix par défaut (souvent anglaise) lit le texte avec un accent. Sans moteur de synthèse ou sans carte son, l'assistant continue sans voix.
- L'historique est conservé pour la session seulement : il n'est pas enregistré sur disque.
- La qualité de la reconnaissance par IA dépend du modèle utilisé. Les modifications restent toujours soumises à confirmation.

## Contribuer

Les contributions sont les bienvenues, en particulier de **nouvelles commandes**. Chaque commande est un fichier indépendant :

```text
commandes/150_taches_planifiees.ps1   <- le seul fichier à créer
```

1. Forker le dépôt, puis créer une branche.
2. Copier [`docs/modele-commande.ps1`](docs/modele-commande.ps1) dans `commandes/` et le remplir.
3. Lancer `Invoke-Pester -Path .\tests` : les tests vérifient automatiquement la nouvelle commande.
4. Ouvrir une Pull Request : les tests sont relancés par GitHub Actions avant la relecture.

Le tutoriel complet, pas à pas, est dans **[CONTRIBUTING.md](CONTRIBUTING.md)**.

## Licence

[MIT](LICENSE)
