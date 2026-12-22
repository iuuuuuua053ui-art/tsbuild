;;; tsb-axml.el --- tsbuild: binary AndroidManifest.xml (AXML) encoder (step 3)  -*- lexical-binding: t; -*-
;;; last modified: 20261221 1614
(unless (featurep 'tsb)
  (load (expand-file-name "tsb.el" (file-name-directory (or load-file-name buffer-file-name)))))

(defconst tsb-axml-ns-uri "http://schemas.android.com/apk/res/android")

(defconst tsb-axml-ids
  '(("label" . #x01010001) ("name" . #x01010003) ("permission" . #x01010006)
    ("exported" . #x01010010) ("description" . #x01010020) ("resource" . #x01010025)
    ("minSdkVersion" . #x0101020c) ("versionCode" . #x0101021b)
    ("versionName" . #x0101021c) ("targetSdkVersion" . #x01010270))
  "Local android: attribute name -> framework resource id. Add more here later.")

;; Tree format: (TAG ATTRS . CHILDREN), ATTRS = list of (NAME . VALUE).
;; NAME "android:xxx" is in the android namespace, otherwise no namespace.
;; VALUE: string | integer | :true | :false | (:hex . N) | (:ref . N)
(defconst tsb-ts-manifest
  '("manifest" (("package" . "com.tsk.ts"))
    ("uses-sdk" (("android:minSdkVersion" . 26) ("android:targetSdkVersion" . 33)))
    ("application" (("android:label" . "ts"))
     ("service" (("android:name" . ".TsService")
                 ("android:exported" . :true)
                 ("android:permission" . "android.permission.BIND_ACCESSIBILITY_SERVICE"))
      ("intent-filter" nil
       ("action" (("android:name" . "android.accessibilityservice.AccessibilityService"))))))))

(defun tsb-axml--id (name)
  (or (cdr (assoc name tsb-axml-ids))
      (error "tsb-axml: no resource id known for %s" name)))

(defun tsb-axml--str (s)
  (let ((b (encode-coding-string s 'utf-16le)))
    (concat (tsb--le (/ (length b) 2) 2) b (tsb--le 0 2))))

(defun tsb-axml--chunk (type hsize body)
  (concat (tsb--le type 2) (tsb--le hsize 2) (tsb--le (+ 8 (length body)) 4) body))

(defun tsb-axml--android-names (node)
  (let (r)
    (dolist (a (cadr node))
      (when (string-prefix-p "android:" (car a))
        (push (substring (car a) 8) r)))
    (dolist (c (cddr node))
      (setq r (append (tsb-axml--android-names c) r)))
    r))

(defun tsb-axml--emit (node add uri)
  (let* ((tn (funcall add (car node))) (attrs nil) (ab "") (out ""))
    (dolist (a (cadr node))
      (let* ((k (car a)) (v (cdr a))
             (an (string-prefix-p "android:" k))
             (local (if an (substring k 8) k))
             (id (if an (tsb-axml--id local) 0))
             (ns (if an uri #xFFFFFFFF))
             (ni (funcall add local))
             raw type data)
        (cond ((stringp v) (setq raw (funcall add v) type 3 data raw))
              ((integerp v) (setq raw #xFFFFFFFF type #x10 data v))
              ((eq v :true) (setq raw #xFFFFFFFF type #x12 data #xFFFFFFFF))
              ((eq v :false) (setq raw #xFFFFFFFF type #x12 data 0))
              ((eq (car-safe v) :hex) (setq raw #xFFFFFFFF type #x11 data (cdr v)))
              ((eq (car-safe v) :ref) (setq raw #xFFFFFFFF type 1 data (cdr v)))
              (t (error "tsb-axml: bad value for %s" k)))
        (push (list id ni ns raw type data) attrs)))
    ;; Android requires attributes sorted by resource id (no-id ones first)
    (setq attrs (sort (nreverse attrs) (lambda (a b) (< (car a) (car b)))))
    (dolist (a attrs)
      (setq ab (concat ab
                       (tsb--le (nth 2 a) 4) (tsb--le (nth 1 a) 4) (tsb--le (nth 3 a) 4)
                       (tsb--le 8 2) (tsb--le 0 1) (tsb--le (nth 4 a) 1) (tsb--le (nth 5 a) 4))))
    (setq out (tsb-axml--chunk
               #x0102 16
               (concat (tsb--le 1 4) (tsb--le #xFFFFFFFF 4)
                       (tsb--le #xFFFFFFFF 4) (tsb--le tn 4)
                       (tsb--le 20 2) (tsb--le 20 2) (tsb--le (length attrs) 2)
                       (tsb--le 0 2) (tsb--le 0 2) (tsb--le 0 2)
                       ab)))
    (dolist (c (cddr node))
      (setq out (concat out (tsb-axml--emit c add uri))))
    (concat out (tsb-axml--chunk
                 #x0103 16
                 (concat (tsb--le 1 4) (tsb--le #xFFFFFFFF 4)
                         (tsb--le #xFFFFFFFF 4) (tsb--le tn 4))))))

(defun tsb-axml-build (root)
  "ROOT is a tree (see tsb-ts-manifest). Returns the binary XML as a unibyte string."
  (let* ((pool nil) (n 0) (h (make-hash-table :test 'equal)) (body "")
         (add (lambda (s)
                (or (gethash s h)
                    (prog1 n (puthash s n h) (push s pool) (setq n (1+ n))))))
         (names (sort (delete-dups (tsb-axml--android-names root))
                      (lambda (a b) (< (tsb-axml--id a) (tsb-axml--id b)))))
         (ids (mapcar #'tsb-axml--id names)))
    ;; strings that have resource ids must come first, in resource-map order
    (dolist (s names) (funcall add s))
    (let* ((pre (funcall add "android"))
           (uri (funcall add tsb-axml-ns-uri))
           (nsbody (concat (tsb--le 1 4) (tsb--le #xFFFFFFFF 4) (tsb--le pre 4) (tsb--le uri 4))))
      (setq body (concat (tsb-axml--chunk #x0100 16 nsbody)
                         (tsb-axml--emit root add uri)
                         (tsb-axml--chunk #x0101 16 nsbody))))
    (let* ((strs (mapcar #'tsb-axml--str (reverse pool)))
           (count (length strs)) (offs "") (o 0) (data ""))
      (dolist (s strs)
        (setq offs (concat offs (tsb--le o 4)))
        (setq o (+ o (length s)))
        (setq data (concat data s)))
      (while (/= 0 (% (length data) 4))
        (setq data (concat data (unibyte-string 0))))
      (let ((poolchunk (tsb-axml--chunk
                        1 28
                        (concat (tsb--le count 4) (tsb--le 0 4) (tsb--le 0 4)
                                (tsb--le (+ 28 (* 4 count)) 4) (tsb--le 0 4)
                                offs data)))
            (resmap (tsb-axml--chunk
                     #x0180 8 (apply #'concat (mapcar (lambda (i) (tsb--le i 4)) ids)))))
        (tsb-axml--chunk 3 8 (concat poolchunk resmap body))))))

;; ---- self-check (reads the binary back; checks consistency, not Android acceptance) ----
(defun tsb-axml--u (s pos n)
  (let ((r 0))
    (dotimes (i n) (setq r (logior r (ash (aref s (+ pos i)) (* 8 i)))))
    r))

(defun tsb-axml-check (s)
  (let ((total (tsb-axml--u s 4 4)) (pos 8))
    (insert (format "file type %04x, declared size %d, real size %d, match %s\n"
                    (tsb-axml--u s 0 2) total (length s) (= total (length s))))
    (while (< pos total)
      (let ((type (tsb-axml--u s pos 2)) (size (tsb-axml--u s (+ pos 4) 4)))
        (insert (format "chunk %04x size %d at %d\n" type size pos))
        (when (= type 1)
          (let ((count (tsb-axml--u s (+ pos 8) 4)) (start (tsb-axml--u s (+ pos 20) 4)))
            (dotimes (i count)
              (let* ((p (+ pos start (tsb-axml--u s (+ pos 28 (* 4 i)) 4)))
                     (len (tsb-axml--u s p 2)))
                (insert (format "  str %d: %s\n" i
                                (decode-coding-string
                                 (substring s (+ p 2) (+ p 2 (* 2 len))) 'utf-16le)))))))
        (when (or (= size 0) (> (+ pos size) total))
          (insert "  BAD chunk size, stopping\n") (setq pos total))
        (setq pos (+ pos size))))
    (insert (format "walk ended exactly at end: %s\n" (= pos total)))))

(defun tsb-axml-selftest ()
  (interactive)
  (message "tsb: building manifest...")
  (let* ((bin (tsb-axml-build tsb-ts-manifest))
         (path (expand-file-name "AndroidManifest.xml.bin" tsb-dir)))
    (message "tsb: writing %s" path)
    (tsb-write-file path bin)
    (with-current-buffer (get-buffer-create "*tsb*")
      (goto-char (point-max))
      (insert (format "\n== tsb-axml-selftest ==\nwrote %s, %d bytes, unibyte %s\n"
                      path (length bin) (not (multibyte-string-p bin))))
      (tsb-axml-check bin)
      (pop-to-buffer (current-buffer)))
    (message "tsb: done")))

(provide 'tsb-axml)
