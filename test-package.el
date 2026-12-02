;;; test-package.el --- Unit tests for Emacs Revolution package management -*- lexical-binding: t; -*-
;;; Commentary:
;; ======================================================================
;; @license Copyright 2026 Pierre Schebath
;; ======================================================================
;; @description: Test suite for package management integrity.
;; Run: emacs --batch -l test-package.el
;; ======================================================================
;;; Code:

(require 'ert)
(require 'package)
(require 'subr-x)

;; =====================================================================
;; Suite 1: Package Infrastructure
;; =====================================================================

(ert-deftest er-test-package-archives-configured ()
  "package-archives must contain melpa, gnu, and nongnu."
  (let ((names (mapcar #'car package-archives)))
    (should (member "melpa" names))
    (should (member "gnu" names))
    (should (member "nongnu" names))))

(ert-deftest er-test-package-archives-urls-valid ()
  "Each archive URL must be a valid https endpoint."
  (dolist (pair package-archives)
    (should (string-match-p "^https://" (cdr pair)))))

(ert-deftest er-test-package-initialize-no-error ()
  "package-initialize must run without signaling."
  (should-not (condition-case nil (progn (package-initialize) t)
                (error nil))))

;; =====================================================================
;; Suite 2: Core Packages — existence & load
;; =====================================================================

(defconst er-core-packages
  '(use-package auto-package-update quelpa quelpa-use-package
    el-patch org org-modern org-bullets dash f s)
  "Packages Emacs Revolution requires at bootstrap.")

(ert-deftest er-test-core-packages-installed ()
  "Every core package must be installed."
  (dolist (pkg er-core-packages)
    (should (package-installed-p pkg))))

(ert-deftest er-test-core-packages-loadable ()
  "Every core package must be require-able."
  (dolist (pkg er-core-packages)
    (should-not (condition-case nil
                    (progn (require pkg) nil)
                  (error t)))))

;; =====================================================================
;; Suite 3: Straight.el bootstrap
;; =====================================================================

(ert-deftest er-test-straight-bootstrapped ()
  "straight.el must be loaded and functional."
  (should (fboundp 'straight-use-package)))

(ert-deftest er-test-straight-loads-el-patch ()
  "el-patch must be available via straight."
  (should (fboundp 'el-patch-apply)))

;; =====================================================================
;; Suite 4: use-package
;; =====================================================================

(ert-deftest er-test-use-package-always-ensure ()
  "use-package-always-ensure must be set to t."
  (should (eq use-package-always-ensure t)))

(ert-deftest er-test-use-package-macro-expands ()
  "use-package macro must expand without error."
  (should
   (condition-case nil
       (progn (eval '(use-package dash :ensure t)) t)
     (error nil))))

;; =====================================================================
;; Suite 5: auto-package-update
;; =====================================================================

(ert-deftest er-test-auto-package-update-config ()
  "auto-package-update variables must be bound and typed correctly."
  (should (boundp 'auto-package-update-interval))
  (should (integerp auto-package-update-interval))
  (should (boundp 'auto-package-update-prompt-before-update))
  (should (booleanp auto-package-update-prompt-before-update)))

;; =====================================================================
;; Suite 6: Update logic (er/package-needs-update)
;; =====================================================================

(defvar er-packages-to-update '())
(defvar er-package-update-at-date 30)

(defun er/package-needs-update (package)
  "Return non-nil if PACKAGE is older than er-package-update-at-date days."
  (let* ((sym (intern package))
         (entry (assoc sym er-packages-to-update))
         (now (time-to-days (current-time)))
         (at-date (or er-package-update-at-date 30)))
    (if entry
        (let ((old-days (time-to-days (string-to-time (cdr entry)))))
          (> (- now old-days) at-date))
      (add-to-list 'er-packages-to-update
                   `(,sym . ,(format-time-string "%Y-%m-%d")))
      nil)))

(ert-deftest er-test-update-new-package ()
  "A new package returns nil (no update needed) and is registered."
  (let ((er-packages-to-update '()))
    (should-not (er/package-needs-update "dashboard"))
    (should (= 1 (length er-packages-to-update)))))

(ert-deftest er-test-update-old-package-triggers ()
  "A package older than the threshold triggers an update."
  (let ((er-packages-to-update '((dashboard . "2026-01-01")))
        (er-package-update-at-date 30))
    (should (er/package-needs-update "dashboard"))))

(ert-deftest er-test-update-recent-package-skips ()
  "A package within the threshold does not trigger an update."
  (let* ((today (format-time-string "%Y-%m-%d"))
         (er-packages-to-update `((dashboard . ,today)))
         (er-package-update-at-date 30))
    (should-not (er/package-needs-update "dashboard"))))

;; =====================================================================
;; Suite 7: System dependencies (Packages.org)
;; =====================================================================

(defconst er-system-apt-packages
  '("clangd" "bash-language-server")
  "APT packages expected.")

(defconst er-system-npm-packages
  '("bash-language-server" "vscode-langservers-extracted"
    "intelephense" "typescript")
  "npm global packages expected.")

(defconst er-system-pip-packages
  '("cmake-language-server" "jedi-language-server")
  "pip packages expected.")

(ert-deftest er-test-apt-clangd-present ()
  "clangd must be on PATH."
  (should (executable-find "clangd")))

(ert-deftest er-test-npm-bash-language-server-present ()
  "bash-language-server binary must be on PATH."
  (should (executable-find "bash-language-server")))

(ert-deftest er-test-pip-jedi-language-server-present ()
  "jedi-language-server binary must be on PATH."
  (should (executable-find "jedi-language-server")))

;; =====================================================================
;; Suite 8: Install script integrity
;; =====================================================================

(ert-deftest er-test-install-script-exists ()
  "install script must exist and be executable."
  (let ((script (expand-file-name "install"
                                  (file-name-directory (or load-file-name buffer-file-name)))))
    (should (file-exists-p script))
    (should (file-executable-p script))))

(ert-deftest er-test-install-script-syntax ()
  "install script must pass bash -n syntax check."
  (let ((script (expand-file-name "install"
                                  (file-name-directory (or load-file-name buffer-file-name)))))
    (let ((exit (call-process "bash" nil nil "-n" script)))
      (should (eq exit 0)))))

;; =====================================================================
;; Suite 9: Config file integrity
;; =====================================================================

(ert-deftest er-test-emacs-file-exists ()
  ".emacs must exist in project root."
  (let ((f (expand-file-name ".emacs"
                             (file-name-directory (or load-file-name buffer-file-name)))))
    (should (file-exists-p f))))

(ert-deftest er-test-emacs-file-parses ()
  ".emacs must parse as valid Elisp."
  (let ((f (expand-file-name ".emacs"
                             (file-name-directory (or load-file-name buffer-file-name)))))
    (should-not
     (condition-case nil
         (progn (with-temp-buffer
                  (insert-file-contents f)
                  (goto-char (point-min))
                  (while (not (eobp)) (forward-sexp 1)))
                nil)
       (error t)))))

(ert-deftest er-test-revolution-org-exists ()
  "emacs-revolution.org must exist."
  (let ((f (expand-file-name ".emacs.d/revolution/emacs-revolution.org"
                             (file-name-directory (or load-file-name buffer-file-name)))))
    (should (file-exists-p f))))

;; =====================================================================
;; Suite 10: Archive connectivity (smoke test)
;; =====================================================================

(ert-deftest er-test-melpa-reachable ()
  "MELPA archive URL must be reachable (HEAD request)."
  (skip-unless (fboundp 'url-retrieve-synchronously))
  (let ((buf (url-retrieve-synchronously
              "https://melpa.org/packages/" 'silent 'inhibit-cookies t 10)))
    (unwind-protect
        (should (and buf (with-current-buffer buf
                           (goto-char (point-min))
                           (looking-at "HTTP/1.[01] 2"))))
      (when buf (kill-buffer buf)))))

;; =====================================================================
;; Entry point
;; =====================================================================

(when non-interactive
  (ert-run-tests-batch-and-exit))

;;; test-package.el ends here
