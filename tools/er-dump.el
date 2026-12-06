;;; er-dump.el --- Dump d'un buffer Emacs vers un fichier temporaire  -*- lexical-binding: t; -*-
;;
;; Méthode de travail pour analyser l'interface Emacs Revolution
;; sans GUI (emacs -nw / --batch).
;;
;; Usage (depuis un shell) :
;;   emacs --batch -Q --load tools/er-dump.el --eval '(er/dump-setup)' \
;;          --eval '(er/dump-buffer-and-quit "<NOM-BUFFER>" "/tmp/er-dump.txt")'
;;
;; Ou dump de l'installer d'accueil :
;;   emacs --batch -Q --load tools/er-dump.el --eval '(er/dump-installer)'
;;
;; Le buffer est sauvegardé brut (contenu texte) dans le fichier tmp,
;; puis Emacs quitte. Il suffit de lire le fichier tmp pour connaître
;; l'état de l'interface.
;;; Commentary:
;;
;; Chaque analyse/action = (1) charger le contexte, (2) dump le buffer
;; courant dans un tmp, (3) quitter.  On relit le tmp.  Non destructif.
;;; Code:
(require 'cl-lib)

(defvar er/project-root
  (file-name-directory (directory-file-name
                        (file-name-directory load-file-name)))
  "Racine du projet Emacs-Revolution (dossier parent de tools/).")

(defun er/dump-setup ()
  "Charger la config du projet depuis `user-emacs-directory'."
  ;; Garantir que package.el est « loaded » avant le chargement de la config,
  ;; pour que les (with-eval-after-load 'package ...) du projet s'exécutent
  ;; (même ordre de chargement qu'un vrai démarrage `ne`).
  (require 'package nil t)
  (let ((user-emacs-directory (expand-file-name ".emacs.d/" er/project-root))
        (user-init-file (expand-file-name ".emacs" er/project-root)))
    (load user-init-file t t)))

(defun er/dump-buffer (buffer file)
  "Écrire le contenu du buffer BUFFER dans FILE.
BUFFER peut être un nom de buffer (string) ou un objet buffer."
  (let ((buf (get-buffer buffer)))
    (if (not buf)
        (progn (message "ER-DUMP: buffer absent: %s" buffer) nil)
      (with-current-buffer buf
        (let ((coding-system-for-write 'utf-8))
          (write-region (point-min) (point-max) file nil 'nomessage)))
      (message "ER-DUMP: buffer '%s' (%d chars) écrit dans %s"
               (buffer-name buf)
               (with-current-buffer buf (- (point-max) (point-min)))
               file)
      t)))

(defun er/dump-buffer-and-quit (buffer file)
  "Dump BUFFER dans FILE puis quitter Emacs (exit 0)."
  (if (er/dump-buffer buffer file)
      (kill-emacs 0)
    (kill-emacs 1)))

(defun er/dump-installer (&optional file)
  "Lancer l'installer d'accueil puis dump son buffer dans FILE.
FILE par défaut: /tmp/er-dump-installer.txt"
  (let ((file (or file "/tmp/er-dump-installer.txt")))
    ;; Point d'entrée de l'installer : essayer les noms connus (nouvel -> ancien).
    (let ((done nil))
      (dolist (fn '(er/install welcome-widget form-installer))
        (unless done
          (when (fboundp fn)
            (condition-case err
                (funcall fn)
              (error (message "ER-DUMP installer error (%s): %S" fn err)))
            (setq done t))))
      )
    (let ((buf (cl-find-if (lambda (b) (string-match-p "Bienvenue" (buffer-name b)))
                           (buffer-list))))
      (if buf
          (er/dump-buffer buf file)
        (message "ER-DUMP: buffer d'accueil non trouvé ; buffers=%S"
                 (mapcar #'buffer-name (buffer-list)))))))

(provide 'er-dump)
;;; er-dump.el ends here
