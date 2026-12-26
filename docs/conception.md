# Conception

## Histoire

- **Ligne alternative.** Morvaen, resté humain, est le guide. Le joueur est celui qui a fracturé le temps.
- **La boucle.** Mourir, c'est remonter le temps : les salles changent, Morvaen se souvient (`data/textes.json`).
- **But.** Dix éclats du temps, un par zone. La Sylvarche garde le premier.
- **Antagoniste.** Le héros d'Arcane Surge, capuche bleue, venu d'une ligne où Morvaen est le monstre. Il apparaît à la
  fin du prototype ; il est prévu comme boss final.

On reprend un genre (roguelike d'action par salles), jamais les noms, les personnages, l'art ou les textes d'un jeu existant.

## Boucle d'une partie

Salle (2 à 4 vagues) → cristal (1 Écho parmi 3 ou 4) ou source (soin) → 2 portails au choix → … → salle 5 → boss.

| Portail | Salle | Récompense |
|---|---|---|
| Écho | normale | 1 Écho parmi 3 |
| Source | normale | 45 % des PV |
| Tumulte | une vague de plus | 1 Écho parmi 4, rares garantis |
| Grand Cerf | gardien (une fois par partie) | 1 Écho rare et +15 PV max |

## Épéiste

- **Combo** : 10, 11, puis 21 dégâts. Le 3e coup repousse et interrompt. La visée va seule vers l'ennemi le plus proche,
  de préférence dans la direction du joystick.
- **Esquive** : 0,27 s d'invincibilité, recharge 0,85 s. **Fente** : traverse, 30 dégâts, 4 s. **Moulinet** : 1 s, 8 s.
- **Retour d'Écho** : rejoue à l'envers les 3 dernières secondes et rend les PV de ce moment (45 % au moins).

## Créatures

| Créature | Rôle | Réponse |
|---|---|---|
| Champignon sauteur | bondit après s'être tassé | esquive de côté |
| Lapin-épine | rapide, zigzague | combo |
| Feu-follet | éventail de 3 orbes | se glisser entre, Moulinet |
| Pixie sombre | 3 aiguilles rapides, garde ses distances | Fente |
| Dryade flétrie | soigne, ou fait jaillir des racines | la viser d'abord |
| Grand Cerf | charge ; étourdi s'il percute un obstacle | l'attirer contre un rocher |

**La Sylvarche** : (1) racines, balayage, pétales, sbires ; (2) écorce à 10 % de dégâts tant que vivent ses 3
Fleurs-sèves, puis 5 s de vulnérabilité (+50 %) ; (3) les Fractures lumineuses du sol s'embrasent : ne pas rester dessus.

## Technique

- `scripts/principal.gd` : enchaînement des écrans. `scripts/monde/salle.gd` : une salle, tout avance par `tick()`
  (pause, arrêt sur image, ralenti). Pas de moteur physique : cercles et bord en superellipse.
- Monde rendu à demi-définition dans un SubViewport (vrais pixels), interface en pleine définition.
- Équilibrage dans `data/ennemis.json`, `data/echos.json`, et `COUPS` dans `heros.gd`.
- **Images** : l'Épéiste et Morvaen sortent du modèle en volume d'Arcane Surge (`tools/art/heros_atlas.gd`, à lancer
  dans ce dépôt-là, avec `W = 60` et `H = 56` dans `hero_model.gd`). Créatures, décor et sols : sculptés en Python
  (`tools/art/vox.py`). Portraits, icônes, sons et musiques : repris d'Arcane Surge.

## Suite prévue

1. Les 6 autres classes (Mage, Archer, Clerc, Nécromancien, Chevalier, Berserker), avec leurs grimoires.
2. Havre-Aube : améliorations permanentes entre les parties.
3. Zones 2 à 10, leurs boss, et le Porteur de l'autre ligne en boss final.
