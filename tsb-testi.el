;;; tsb-testi.el --- tsbuild: resources.arsc + res/xml/cfg.xml, no code  -*- lexical-binding: t; -*-
;;; last modified: 

(let ((d (file-name-directory (or load-file-name buffer-file-name))))
  (unless (featurep 'tsb-sign) (load (expand-file-name "tsb-sign.el" d)))
  (unless (featurep 'tsb-axml) (load (expand-file-name "tsb-axml.el" d))))

;; ids read from this phone's framework-res.apk by tsb-ids.el
(dolist (p '(("hasCode" . #x0101000c)
             ("accessibilityEventTypes" . #x01010380)
             ("accessibilityFeedbackType" . #x01010382)
             ("notificationTimeout" . #x01010383)
             ("canRetrieveWindowContent" . #x01010385)))
  (add-to-list 'tsb-axml-ids p))

(defconst tsb-testi-manifest
  '("manifest" (("package" . "com.tsk.tsbti"))
    ("uses-sdk" (("android:minSdkVersion" . 26) ("android:targetSdkVersion" . 33)))
    ("application" (("android:label" . "tsbti") ("android:hasCode" . :false))
     ("service" (("android:name" . ".TsService")
                 ("android:exported" . :true)
                 ("android:permission" . "android.permission.BIND_ACCESSIBILITY_SERVICE"))
      ("intent-filter" nil
       ("action" (("android:name" . "android.accessibilityservice.AccessibilityService"))))
      ("meta-data" (("android:name" . "android.accessibilityservice")
                    ("android:resource" :ref . #x7f010000)))))))

;; 32 = typeWindowStateChanged, 16 = feedbackGeneric
(defconst tsb-testi-cfg
  '("accessibility-service"
    (("android:description" . "ts")
     ("android:accessibilityEventTypes" :hex . #x20)
     ("android:accessibilityFeedbackType" :hex . #x10)
     ("android:notificationTimeout" . 100)
     ("android:canRetrieveWindowContent" . :true))))

(defun tsb-testi--u2 (n) (tsb--le n 2))
(defun tsb-testi--u4 (n) (tsb--le n 4))

(defun tsb-testi--pool (strings)
  (let ((offs "") (data ""))
    (dolist (s strings)
      (setq offs (concat offs (tsb-testi--u4 (length data))))
      (setq data (concat data (tsb-axml--str s))))
    (while (/= 0 (% (length data) 4))
      (setq data (concat data (unibyte-string 0))))
    (tsb-axml--chunk
     1 28 (concat (tsb-testi--u4 (length strings)) (tsb-testi--u4 0) (tsb-testi--u4 0)
                  (tsb-testi--u4 (+ 28 (* 4 (length strings)))) (tsb-testi--u4 0)
                  offs data))))

(defun tsb-testi--arsc ()
  "One resource: 0x7f010000 = xml/cfg -> res/xml/cfg.xml."
  (let* ((values (tsb-testi--pool '("res/xml/cfg.xml")))
         (types (tsb-testi--pool '("xml")))
         (keys (tsb-testi--pool '("cfg")))
         (spec (tsb-axml--chunk
                #x0202 16 (concat (unibyte-string 1 0 0 0)
                                  (tsb-testi--u4 1) (tsb-testi--u4 0))))
         (type (tsb-axml--chunk
                #x0201 84
                (concat (unibyte-string 1 0 0 0)
                        (tsb-testi--u4 1) (tsb-testi--u4 88)
                        (tsb-testi--u4 64) (make-string 60 0)  ; default config
                        (tsb-testi--u4 0)                      ; offset of entry 0
                        (tsb-testi--u2 8) (tsb-testi--u2 0) (tsb-testi--u4 0)
                        (tsb-testi--u2 8) (unibyte-string 0 3) (tsb-testi--u4 0))))
         (name (let ((n (encode-coding-string "com.tsk.tsbti" 'utf-16le)))
                 (concat n (make-string (- 256 (length n)) 0))))
         (pkg (tsb-axml--chunk
               #x0200 288
               (concat (tsb-testi--u4 #x7f) name
                       (tsb-testi--u4 288) (tsb-testi--u4 1)
                       (tsb-testi--u4 (+ 288 (length types))) (tsb-testi--u4 1)
                       (tsb-testi--u4 0)
                       types keys spec type))))
    (tsb-axml--chunk 2 12 (concat (tsb-testi--u4 1) values pkg))))

(defun tsb-testi ()
  (interactive)
  (message "tsb: testi start, building ...")
  (let* ((arsc (tsb-testi--arsc))
         (man (tsb-axml-build tsb-testi-manifest))
         (cfg (tsb-axml-build tsb-testi-cfg))
         (key (progn (message "tsb: loading key ...") (tsb-key)))
         ;; arsc goes first so that its data lands on a 4-byte boundary
         (zip (progn (message "tsb: zipping ...")
                     (tsb-zip (list (cons "resources.arsc" arsc)
                                    (cons "AndroidManifest.xml" man)
                                    (cons "res/xml/cfg.xml" cfg)))))
         (at (string-search arsc zip))
         (path (expand-file-name "test-i.apk" tsb-dir)))
    (unless (and at (= 0 (% at 4)))
      (error "tsb: resources.arsc not stored and aligned, offset %s" at))
    (message "tsb: signing ...")
    (let ((apk (tsb-sg-apk zip key)))
      (message "tsb: writing %s" path)
      (tsb-write-file path apk)
      (with-current-buffer (get-buffer-create "*tsb*")
        (goto-char (point-max))
        (insert "\n== tsb-testi ==\n"
                (format "arsc %d bytes at offset %d, cfg %d bytes, wrote %s, %d bytes\n"
                        (length arsc) at (length cfg) path (length apk))
                (format "signature verifies (own check): %s\n"
                        (tsb-verify (nth 0 tsb-sg--last) (nth 1 tsb-sg--last) key))
                "== done ==\n")
        (pop-to-buffer (current-buffer))))
    (message "tsb: testi done")))

(provide 'tsb-testi)
