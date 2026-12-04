;;; tips.el --- Tips bar for Emacs Revolution -*- lexical-binding: t; -*-
;;; Commentary:
;; Barre d'astuces Emacs Revolution affichée dans le minibuffer.
;;; Code:

(defcustom er-tips-interval 10
  "Number of seconds between two tips displayed by `er-tips-bar'."
  :type 'integer
  :group 'emacs-revolution)

(defcustom er-tips-list
  '("M-x execute-extended-command : la commande universelle d'Emacs."
    "C-h k : décrire une touche, C-h f : décrire une fonction."
    "C-x C-f : ouverture de fichier avec complétion par couches."
    "M-x toggle-truncate-lines : afficher les lignes trop longues."
    "C-s puis C-g : recherche incrémentale, sortie propre."
    "M-x revert-buffer : recharger le fichier depuis le disque."
    "C-x r k : couper la région marquée, sans toucher au registre."
    "M-x ispell-region : corriger l'orthographe d'une région."
    "C-u M-x shell-command : passer l'argument universel à une commande."
    "M-x er-docgen : générer la documentation Emacs Revolution."
    "M-x er-web-docs : servir la documentation en local."
    "C-h i : ouvrir le manuel GNU Emacs intégré."
    "M-x er-tips-bar : activer/désactiver la barre d'astuces (C-c t)."
    "Faire un don pour soutenir Emacs Revolution : https://github.com/sponsors/Glider-P90")
  "List of tips displayed in the minibuffer by `er-tips-bar'."
  :type '(repeat string)
  :group 'emacs-revolution)

(defvar er-tips-bar-timer nil
  "Timer used by `er-tips-bar'.")

(defvar er-tips-bar-index 0
  "Index of the last tip displayed by `er-tips-bar'.")

(defun er-tips-bar-show ()
  "Display the next tip in the minibuffer."
  (when er-tips-list
    (let ((tip (nth (mod er-tips-bar-index (length er-tips-list)) er-tips-list)))
      (setq er-tips-bar-index (1+ er-tips-bar-index))
      (message "[E-R] %s" tip))))

(defun er-tips-bar-start ()
  "Start the Emacs Revolution tips bar."
  (interactive)
  (when er-tips-bar-timer
    (cancel-timer er-tips-bar-timer))
  (setq er-tips-bar-timer
        (run-at-time t er-tips-interval #'er-tips-bar-show))
  (message "[E-R] Tips bar enabled."))

(defun er-tips-bar-stop ()
  "Stop the Emacs Revolution tips bar."
  (interactive)
  (when er-tips-bar-timer
    (cancel-timer er-tips-bar-timer)
    (setq er-tips-bar-timer nil))
  (message "[E-R] Tips bar disabled."))

(defun er-tips-bar ()
  "Toggle the Emacs Revolution tips bar."
  (interactive)
  (if er-tips-bar-timer
      (er-tips-bar-stop)
    (er-tips-bar-start)))

(with-eval-after-load 'emacs-revolution
  (global-set-key (kbd "C-c t") #'er-tips-bar))

(provide 'tips)
;;; tips.el ends here
