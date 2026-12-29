# Drownin Mini-lecteur

[![Télécharger Drownin Mini-lecteur pour Windows (.exe)](docs/bouton-telecharger.png)](https://github.com/ZERRADMOUNAIM/drownin-mini-lecteur/releases/latest/download/Drownin-Mini-Lecteur.exe)

Un mini-lecteur flottant pour Windows qui pilote Spotify Web dans Brave. Il affiche la pochette, le titre, l’artiste et la progression. Drownin est un projet indépendant de Spotify et de Brave.

## Un mini-lecteur plus petit, gratuitement

Spotify Web te propose Premium quand tu essaies de réduire davantage son mini-lecteur ? Avec Drownin, utilise le **mode compact** pour garder la pochette et les commandes, ou le **mode disque** pour réduire la fenêtre à une pastille flottante. Les deux modes sont accessibles avec un compte Spotify gratuit.

## Installation

1. Clique sur **Télécharger** en haut du README pour récupérer `Drownin-Mini-Lecteur.exe`.
2. Ouvre [Spotify Web](https://open.spotify.com/) dans [Brave](https://brave.com/) et lance un morceau.
3. Double-clique sur l’exécutable. Le lecteur reste au-dessus des autres fenêtres.

Utilise **Brave avec Shields activé** pour limiter les publicités pendant que tu écoutes Spotify Web. Brave peut bloquer certaines publicités, mais Spotify peut toujours en diffuser. Le blocage est géré par le navigateur. [Guide de Brave Shields](https://support.brave.app/hc/en-us/articles/360022806212-How-do-I-use-Shields-while-browsing)

## Les trois modes

| Mode | Commandes |
| --- | --- |
| Normal | Précédent, pause ou reprise et suivant. Clique sur le rectangle en haut à droite pour passer au mode compact. |
| Compact | Pochette, pause ou reprise et suivant. Clique sur la pochette pour agrandir le lecteur. |
| Disque | Un clic ailleurs replie le lecteur en disque. Clique sur le disque pour retrouver le dernier format utilisé. |

Le menu contextuel permet aussi de changer de mode ou de fermer le lecteur.

### Démo animée

![Passage du mode normal au mode compact, repli automatique en disque après un clic sur le bureau, puis réouverture au clic sur le disque](docs/captures/demo-trois-modes.gif)

## Captures d’écran

Les trois captures montrent le lecteur en bas à droite d’un bureau de démonstration. Tu peux déplacer le lecteur où tu veux.

### Mode normal

![Mode normal en bas à droite, avec la pochette, le morceau, les commandes et la progression](docs/captures/mode-normal.png)

### Mode compact

![Mode compact en bas à droite, avec la pochette, le bouton pause et le bouton suivant](docs/captures/mode-compact.png)

### Mode disque

![Mode disque en bas à droite, sous forme de pastille ronde cliquable](docs/captures/mode-disque.png)

## Compatibilité

Le lecteur utilise les commandes média de Windows et suit la session de lecture active de Brave. Il a été vérifié sous Windows 11. Si un autre onglet de Brave prend la main, relance la lecture dans Spotify. Le lecteur utilise la session existante du navigateur, sans clé API ni connexion supplémentaire.

## Compilation

Sur Windows avec Windows PowerShell 5.1 et le compilateur du .NET Framework 4.x, exécute cette commande depuis le dossier du projet.

```powershell
powershell.exe -NoProfile -File .\build.ps1
```

L’exécutable est créé dans `dist\Drownin-Mini-Lecteur.exe`. L’interface WPF et les commandes média se trouvent dans `src/MiniLecteur.ps1`, et le lanceur Windows dans `src/Launch.cs`.

## Licence

Le code et l’icône Drownin sont sous [licence MIT](LICENSE).
