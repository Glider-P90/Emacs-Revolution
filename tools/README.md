# Méthode de test de l'interface Emacs-Revolution (sans GUI)

Objectif : inspecter / tester l'interface d'Emacs-Revolution en mode
terminal (`emacs -nw`) et en batch, **sans** ouvrir de GUI, **sans**
modifier l'état, de façon reproductible.

## Principe

Chaque analyse / action suit le même cycle :

1. **Charger** le contexte du projet (config + installer) dans un Emacs batch.
2. **Lancer** le point d'entrée de l'interface (installer, widget, buffer cible).
3. **Dump** du buffer courant dans un fichier temporaire (`/tmp/er-dump-*.txt`).
4. **Quitter** Emacs.
5. **Relire** le fichier tmp → on connaît l'état exact de l'interface.

Non destructif : on ne clique rien, on ne sauvegarde rien dans le projet.
Le fichier tmp est la « photographie texte » du buffer.

## Outil

`tools/er-dump.el` fournit :

- `er/dump-setup` — charge `.emacs` + `.emacs.d/` du projet (ordre de
  chargement identique à un vrai démarrage `ne`, via `(require 'package)`).
- `er/dump-buffer BUFFER FILE` — écrit le contenu brut de BUFFER dans FILE.
- `er/dump-buffer-and-quit BUFFER FILE` — dump puis `kill-emacs`.
- `er/dump-installer [&optional FILE]` — lance l'installer
  (essaie `er/install`, `welcome-widget`, `form-installer`), puis dump le
  buffer `*Bienvenue sur Emacs Revolution*`.

## Commande type (depuis la racine du projet)

```bash
EM=~/.local/bin/emacs      # alias `ne` = emacs -nw
$EM --batch -Q \
    --load tools/er-dump.el \
    --eval '(er/dump-setup)' \
    --eval '(er/dump-installer)'
cat /tmp/er-dump-installer.txt
```

`-Q` = no-init (on charge la config du projet explicitement).
Le premier `--batch` peut être lent (build straight ~15-20 s) ; les suivants
sont rapides. Utiliser `timeout 120` la première fois.

## Dump d'un buffer arbitraire

```bash
$EM --batch -Q --load tools/er-dump.el --eval '(er/dump-setup)' \
    --eval '(er/dump-buffer-and-quit "*Mon-Buffer*" "/tmp/out.txt")'
```

## Interface actuelle (capture du 2026-12-02)

Version **ancienne** de l'installer (celle de l'arbre de travail) :
banner ASCII « EMACS REVOLUTION », `# Step 1)`, choix radio
`(*) Automatic` / `( ) Customize`, bouton `[Installer]`, puis second
banner « REVOLUTION ». Fonctions : `welcome-widget`, `form-installer`,
`install-emacs-revolution` (buffer `*Bienvenue sur Emacs Revolution*`).

> Note : la version `er/install` (widgets + step-marker) décrite dans
> l'historique a été **revertée** ; l'arbre ne contient que l'ancienne.
