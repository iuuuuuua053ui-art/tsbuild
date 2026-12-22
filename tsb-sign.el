;;; tsb-sign.el --- tsbuild: APK Signature Scheme v2 signer + hand-made X.509 cert (step 4b)  -*- lexical-binding: t; -*-
;;; last modified: 20261221 1627
(let ((d (file-name-directory (or load-file-name buffer-file-name))))
  (unless (featurep 'tsb) (load (expand-file-name "tsb.el" d)))
  (unless (featurep 'tsb-rsa) (load (expand-file-name "tsb-rsa.el" d)))
  (unless (featurep 'tsb-axml) (load (expand-file-name "tsb-axml.el" d))))

;; ---- DER helpers ----
(defun tsb-sg--minbytes (n)
  (let ((len 1))
    (while (>= n (ash 1 (* 8 len))) (setq len (1+ len)))
    (tsb-int-bytes n len)))

(defun tsb-sg--dlen (n)
  (if (< n 128)
      (unibyte-string n)
    (let ((b (tsb-sg--minbytes n)))
      (concat (unibyte-string (logior #x80 (length b))) b))))

(defun tsb-der (tag &rest parts)
  (let ((c (apply #'concat parts)))
    (concat (unibyte-string tag) (tsb-sg--dlen (length c)) c)))

(defun tsb-der-int (n)
  (let ((b (tsb-sg--minbytes n)))
    (when (>= (aref b 0) 128) (setq b (concat (unibyte-string 0) b)))
    (tsb-der 2 b)))

(defun tsb-der-oid (&rest bytes)
  (tsb-der 6 (apply #'unibyte-string bytes)))

(defconst tsb-sg-null (unibyte-string 5 0))

(defun tsb-sg--algid ()
  "AlgorithmIdentifier sha256WithRSAEncryption."
  (tsb-der #x30 (tsb-der-oid #x2a #x86 #x48 #x86 #xf7 #x0d 1 1 11) tsb-sg-null))

(defun tsb-sg--spki (key)
  "SubjectPublicKeyInfo (rsaEncryption) from KEY = (N E D)."
  (tsb-der #x30
           (tsb-der #x30 (tsb-der-oid #x2a #x86 #x48 #x86 #xf7 #x0d 1 1 1) tsb-sg-null)
           (tsb-der 3 (unibyte-string 0)
                    (tsb-der #x30 (tsb-der-int (nth 0 key)) (tsb-der-int (nth 1 key))))))

(defun tsb-sg--name ()
  (tsb-der #x30 (tsb-der #x31 (tsb-der #x30 (tsb-der-oid #x55 4 3) (tsb-der #x0c "ts")))))

(defun tsb-sg-cert (key)
  "Self-signed X.509 v3 certificate (DER, unibyte), CN=ts."
  (let* ((tbs (tsb-der #x30
                       (unibyte-string #xa0 3 2 1 2)
                       (tsb-der-int 1)
                       (tsb-sg--algid)
                       (tsb-sg--name)
                       (tsb-der #x30 (tsb-der #x17 "260101000000Z") (tsb-der #x17 "490101000000Z"))
                       (tsb-sg--name)
                       (tsb-sg--spki key)))
         (sig (tsb-sign tbs key)))
    (tsb-der #x30 tbs (tsb-sg--algid) (tsb-der 3 (unibyte-string 0) sig))))

;; ---- APK Signature Scheme v2 ----
(defun tsb-sg--lp (s) (concat (tsb--le (length s) 4) s))

(defun tsb-sg--u32 (s pos)
  (logior (aref s pos) (ash (aref s (+ pos 1)) 8)
          (ash (aref s (+ pos 2)) 16) (ash (aref s (+ pos 3)) 24)))

(defun tsb-sg--chunks (sec)
  "Digests of the 1 MB chunks of section SEC."
  (let ((pos 0) (n (length sec)) r)
    (while (< pos n)
      (let* ((e (min n (+ pos 1048576)))
             (c (substring sec pos e)))
        (push (tsb-sha256 (concat (unibyte-string #xa5) (tsb--le (length c) 4) c)) r)
        (setq pos e)))
    (nreverse r)))

(defun tsb-sg--digest (s1 s2 s3)
  (let ((ds (append (tsb-sg--chunks s1) (tsb-sg--chunks s2) (tsb-sg--chunks s3))))
    (tsb-sha256 (concat (unibyte-string #x5a) (tsb--le (length ds) 4) (apply #'concat ds)))))

(defvar tsb-sg--last nil "(SIGNED-DATA SIGNATURE KEY) of the last tsb-sg-apk call, for the selftest.")

(defun tsb-sg-apk (zip &optional key)
  "ZIP is an unsigned zip string from tsb-zip (no comment). Returns the v2-signed apk."
  (message "tsb: signing apk (%d bytes) ..." (length zip))
  (let* ((key (or key (tsb-key)))
         (n (length zip))
         (eocd (substring zip (- n 22)))
         (cdoff (tsb-sg--u32 eocd 16))
         (s1 (substring zip 0 cdoff))
         (s2 (substring zip cdoff (- n 22)))
         (dig (tsb-sg--digest s1 s2 eocd))
         (cert (progn (message "tsb: building certificate ...") (tsb-sg-cert key)))
         (signed (concat (tsb-sg--lp (tsb-sg--lp (concat (tsb--le #x0103 4) (tsb-sg--lp dig))))
                         (tsb-sg--lp (tsb-sg--lp cert))
                         (tsb-sg--lp "")))
         (sig (progn (message "tsb: signing data ...") (tsb-sign signed key)))
         (signer (concat (tsb-sg--lp signed)
                         (tsb-sg--lp (tsb-sg--lp (concat (tsb--le #x0103 4) (tsb-sg--lp sig))))
                         (tsb-sg--lp (tsb-sg--spki key))))
         (value (tsb-sg--lp (tsb-sg--lp signer)))
         (pair (concat (tsb--le (+ 4 (length value)) 8) (tsb--le #x7109871a 4) value))
         (bsize (+ (length pair) 8 16))
         (blk (concat (tsb--le bsize 8) pair (tsb--le bsize 8) "APK Sig Block 42")))
    (setq tsb-sg--last (list signed sig key))
    (message "tsb: signing block %d bytes" (length blk))
    (concat s1 blk s2
            (substring eocd 0 16)
            (tsb--le (+ cdoff (length blk)) 4)
            (substring eocd 20))))

;; ---- selftest: manifest-only apks (variants) with their own package names ----
(defun tsb-sg--mk-manifest (pkg label ver svc sdk)
  "Manifest tree. VER adds versionCode/versionName, SVC adds the service, SDK adds uses-sdk."
  `("manifest"
    (("package" . ,pkg)
     ,@(when ver '(("android:versionCode" . 1) ("android:versionName" . "1"))))
    ,@(when sdk '(("uses-sdk" (("android:minSdkVersion" . 26) ("android:targetSdkVersion" . 33)))))
    ("application" (("android:label" . ,label))
     ,@(when svc
         '(("service" (("android:name" . ".TsService")
                       ("android:exported" . :true)
                       ("android:permission" . "android.permission.BIND_ACCESSIBILITY_SERVICE"))
            ("intent-filter" nil
             ("action" (("android:name" . "android.accessibilityservice.AccessibilityService"))))))))))

(defun tsb-sg--build (fname pkg label ver svc sdk key)
  "Build, sign and write one test apk. Returns a one-line report string."
  (message "tsb: building %s ..." fname)
  (let* ((man (tsb-axml-build (tsb-sg--mk-manifest pkg label ver svc sdk)))
         (apk (tsb-sg-apk (tsb-zip (list (cons "AndroidManifest.xml" man))) key))
         (path (expand-file-name fname tsb-dir))
         (n (length apk))
         (cdoff (tsb-sg--u32 apk (- n 6)))
         (bsize (tsb-sg--u32 apk (- cdoff 24)))
         (bstart (- cdoff bsize 8))
         (ok (and (equal (substring apk 0 4) (unibyte-string #x50 #x4b 3 4))
                  (equal (substring apk cdoff (+ cdoff 4)) (unibyte-string #x50 #x4b 1 2))
                  (equal (substring apk (- cdoff 16) cdoff) "APK Sig Block 42")
                  (equal (substring apk bstart (+ bstart 8)) (substring apk (- cdoff 24) (- cdoff 16)))
                  (tsb-verify (nth 0 tsb-sg--last) (nth 1 tsb-sg--last) key))))
    (tsb-write-file path apk)
    (format "%s  %d bytes (manifest %d), package %s, checks ok: %s\n" fname n (length man) pkg ok)))

(defun tsb-sign-selftest ()
  (interactive)
  (message "tsb: sign selftest start")
  (let* ((t0 (float-time))
         (key (tsb-key))
         (rb (tsb-sg--build "test-b.apk" "com.tsk.tsbtb" "tsbtb" t t t key))
         (rc (tsb-sg--build "test-c.apk" "com.tsk.tsbtc" "tsbtc" t nil t key))
         (rd (tsb-sg--build "test-d.apk" "com.tsk.tsbtd" "tsbtd" t nil nil key)))
    (with-current-buffer (get-buffer-create "*tsb*")
      (goto-char (point-max))
      (insert "\n== tsb-sign-selftest (variants) ==\n"
              rb rc rd
              (format "all three built in %.1f s\n" (- (float-time) t0))
              "b = full manifest + versionCode/versionName; c = b without service; d = c without uses-sdk\n"
              "== done ==\n")
      (pop-to-buffer (current-buffer)))
    (message "tsb: sign selftest done")))

(provide 'tsb-sign)
