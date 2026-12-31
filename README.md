# Arcane Fracture

Roguelike d'action en pixel art, suite parallèle d'[Arcane Surge](https://github.com/adamfast-tech/Arcane-Surge).
Quelqu'un est tombé du Cœur du Surge dans une Fracture du temps. Ici, il est toujours 5 h 59. À chaque mort, le fil remonte,
le monde se réassemble autrement, et tes choix, eux, restent.

**Contenu** : 7 classes, 56 runes, 28 fusions, 7 ultimes, 30 niveaux, 21 branches de compétences ; 4 régions, 5 boss (et une
volaille) ; un village à rebâtir, 18 quêtes, 18 rencontres à choix, 4 fins.

## Jouer

| Action | Téléphone (paysage) | Clavier et souris |
|---|---|---|
| Se déplacer | Joystick, moitié gauche | ZQSD ou flèches |
| Combo de 3 coups | Grand bouton (maintenir) | J, Entrée ou clic (maintenir) |
| Esquive (invincible) | Bouton vent | Espace ou clic droit |
| Sorts 1 et 2 : court = faible, tenu = moyen puis fort | Deux boutons de rune | K et L (ou E et R) |
| Roue, « Double appui » (de base) | Deux appuis rapides sur un sort, le second tenu, glisser, relâcher | Pareil sur K ou L |
| Roue, « Bouton grimoire » (Paramètres) | Bouton Grimoire tenu, glisser, relâcher | G + direction |
| Ultime (jauge pleine) | Petit bouton de droite | U ou F |
| Parler, toucher | Grand bouton, près de quelqu'un | J |
| Grimoire : compétences, attributs, runes, quêtes | Le livre, en haut à droite | C |
| Pause | En haut à droite | Échap ou P |

- **Échos** : une amélioration au choix après chaque salle ; elles se combinent et durent une partie.
- **Butin** : en tombant, un ennemi laisse parfois un cœur (vie) ou une plaque d'acier (bouclier, gardé de salle en salle). Un gardien laisse les deux, un boss aussi à chaque repère de sa barre.
- **Portails** : Écho, Source (soin), Tumulte (plus d'ennemis, Écho rare), Gardien (Écho rare et PV), Rencontre (un choix).
- **Orbe d'Écho** : un coup mortel la brise et fait reculer le temps de 3 secondes.
- **Éclats** : ils rebâtissent Havre-Aube, dont les bâtiments aident pour toujours.

## Développer

Godot **4.7.2**, rendu Compatibility. Conception : [`docs/conception.md`](docs/conception.md).

```bash
godot --headless --path . --import                 # après tout ajout d'image ou de script
tools/essais.sh godot 0.6 1 2 3 4                  # 4 parties automatiques (adresse 0,6) ; doit finir par « OK essais »
godot --headless --path . --export-release Web build/web/index.html
python3 tools/art/creatures.py <dossier>           # refaire les créatures ; decor.py pour le décor et les sols
python3 tools/art/hd_heros.py <dossier>            # images fines ; hd_creatures.py et hd_decor.py pour le reste
<godot> --path . -- --salle=3 --demo=roue1 --roue=1  # films de comparaison : roue1, roue2, persos
```

Accès direct dans le navigateur : `?zone=2&salle=6` (boss d'une région), `?salle=3&genre=elite`, `?village=1`,
`&echos=echo_jumeau,riposte`, `&graine=7`, `&classe=mage&niveau=12`.
