# Arcane Fracture : règles de travail

- Réponses en français, courtes, la réponse d'abord. Montrer des captures rendues par le jeu avant de demander un avis.
- `main` est la version en ligne : jamais de push sur `main` sans le « go » du joueur. Travailler sur une branche.
- Avant chaque push : `tools/essais.sh <godot> 0.6 1 2 3 4` doit finir par « OK essais ».
- Code et commentaires en français, GDScript typé. Un tableau typé ne reçoit pas un tableau littéral non typé par ternaire.
- Contrôles d'interface créés par code : `set_anchors_and_offsets_preset`, pas `set_anchors_preset` (sinon taille nulle).
- Univers : le lore de référence est `docs/design/00-lore.md` d'Arcane Surge ; l'histoire d'ici est dans `docs/conception.md`.
- Tout est original : ne copier ni nom, ni personnage, ni image, ni texte d'un jeu existant.
- Sauvegarde web : même adresse qu'Arcane Surge (adamfast-tech.github.io), donc base du navigateur renommée dans `head_include` (`/userfs-arcane-fracture`). Ne pas l'enlever : sinon un jeu écrase la sauvegarde de l'autre.
