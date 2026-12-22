;;; tsb-testj.el --- tsbuild: empty accessibility service from the DEX assembler  -*- lexical-binding: t; -*-
;;; last modified: 

(let ((d (file-name-directory (or load-file-name buffer-file-name))))
  (unless (featurep 'tsb-testi) (load (expand-file-name "tsb-testi.el" d)))
  (unless (featurep 'tsb-dex) (load (expand-file-name "tsb-dex.el" d))))

(defconst tsb-testj-manifest
  '("manifest" (("package" . "com.tsk.tsbtj"))
    ("uses-sdk" (("android:minSdkVersion" . 26) ("android:targetSdkVersion" . 33)))
    ("application" (("android:label" . "tsbtj"))
     ("service" (("android:name" . ".TsService")
                 ("android:exported" . :true)
                 ("android:permission" . "android.permission.BIND_ACCESSIBILITY_SERVICE"))
      ("intent-filter" nil
       ("action" (("android:name" . "android.accessibilityservice.AccessibilityService"))))
      ("meta-data" (("android:name" . "android.accessibilityservice")
                    ("android:resource" :ref . #x7f010000)))))))

(defconst tsb-testj-classes
  '((:name "Lcom/tsk/tsbtj/TsService;"
     :super "Landroid/accessibilityservice/AccessibilityService;"
     :methods
     ((:name "<init>" :ret "V" :params () :flags #x10001 :regs 1
       :code ((invoke-direct (0) ("Landroid/accessibilityservice/AccessibilityService;" "<init>" "V"))
              (return-void)))
      (:name "onAccessibilityEvent" :ret "V"
       :params ("Landroid/view/accessibility/AccessibilityEvent;") :flags 1 :regs 2
       :code ((return-void)))
      (:name "onInterrupt" :ret "V" :params () :flags 1 :regs 1
       :code ((return-void)))))))

(defun tsb-testj--arsc ()
  "test-i's resources.arsc with the package name changed (same length)."
  (let* ((a (tsb-testi--arsc))
         (old (encode-coding-string "com.tsk.tsbti" 'utf-16le))
         (new (encode-coding-string "com.tsk.tsbtj" 'utf-16le))
         (at (string-search old a)))
    (unless at (error "tsb: package name not found in arsc"))
    (concat (substring a 0 at) new (substring a (+ at (length old))))))

(defun tsb-testj ()
  (interactive)
  (message "tsb: testj start, building ...")
  (let* ((dex (tsb-dex-build tsb-testj-classes))
         (arsc (tsb-testj--arsc))
         (man (tsb-axml-build tsb-testj-manifest))
         (cfg (tsb-axml-build tsb-testi-cfg))
         (key (progn (message "tsb: loading key ...") (tsb-key)))
         (zip (progn (message "tsb: zipping ...")
                     (tsb-zip (list (cons "resources.arsc" arsc)
                                    (cons "AndroidManifest.xml" man)
                                    (cons "classes.dex" dex)
                                    (cons "res/xml/cfg.xml" cfg)))))
         (at (string-search arsc zip))
         (path (expand-file-name "test-j.apk" tsb-dir)))
    (unless (and at (= 0 (% at 4)))
      (error "tsb: resources.arsc not stored and aligned, offset %s" at))
    (message "tsb: signing ...")
    (let ((apk (tsb-sg-apk zip key)))
      (message "tsb: writing %s" path)
      (tsb-write-file path apk)
      (with-current-buffer (get-buffer-create "*tsb*")
        (goto-char (point-max))
        (insert "\n== tsb-testj ==\n"
                (format "dex %d bytes: %s\n" (length dex) tsb-dex-counts)
                (format "wrote %s, %d bytes\n" path (length apk))
                (format "signature verifies (own check): %s\n"
                        (tsb-verify (nth 0 tsb-sg--last) (nth 1 tsb-sg--last) key))
                "== done ==\n")
        (pop-to-buffer (current-buffer))))
    (message "tsb: testj done")))

(provide 'tsb-testj)
