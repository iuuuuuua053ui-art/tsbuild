;;; tsb-rsa.el --- tsbuild: RSA-2048 key, PKCS#1 v1.5 SHA-256 sign/verify (step 4a)  -*- lexical-binding: t; -*-
;;; last modified: 20261221 1435

(defvar tsb-dir (file-name-directory (or load-file-name buffer-file-name)))

(defconst tsb-e 65537)

(defun tsb-modexp (b e m)
  (let ((r 1))
    (setq b (% b m))
    (while (> e 0)
      (when (= 1 (logand e 1)) (setq r (% (* r b) m)))
      (setq e (ash e -1) b (% (* b b) m)))
    r))

(defun tsb-prime-p (n)
  (let ((d (1- n)) (s 0)
        (small '(3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59 61 67 71 73 79 83 89 97)))
    (catch 'no
      (dolist (p small) (when (= 0 (% n p)) (throw 'no nil)))
      (while (= 0 (logand d 1)) (setq d (ash d -1) s (1+ s)))
      (dolist (a '(2 3 5 7 11 13 17 19 23 29))
        (let ((x (tsb-modexp a d n)))
          (unless (or (= x 1) (= x (1- n)))
            (let ((i 1) (comp t))
              (while (and comp (< i s))
                (setq x (% (* x x) n))
                (when (= x (1- n)) (setq comp nil))
                (setq i (1+ i)))
              (when comp (throw 'no nil))))))
      t)))

(defun tsb-gen-prime (bits)
  (let ((n 0) (tries 0))
    (while (progn
             (setq tries (1+ tries))
             (when (= 0 (% tries 50)) (message "tsb: prime search, tried %d" tries))
             (setq n (logior (ash 3 (- bits 2)) 1 (random (ash 1 (- bits 2)))))
             (or (= 0 (% (1- n) tsb-e)) (not (tsb-prime-p n)))))
    n))

(defun tsb-modinv (a m)
  (let ((r0 m) (r1 a) (t0 0) (t1 1))
    (while (/= r1 0)
      (let* ((q (/ r0 r1))
             (r2 (- r0 (* q r1)))
             (t2 (- t0 (* q t1))))
        (setq r0 r1 r1 r2 t0 t1 t1 t2)))
    (unless (= r0 1) (error "tsb: no modular inverse"))
    (if (< t0 0) (+ t0 m) t0)))

(defun tsb-keygen ()
  "Returns (N E D) with N 2048 bits."
  (random t)
  (message "tsb: generating prime p ...")
  (let* ((p (tsb-gen-prime 1024))
         (q (progn (message "tsb: generating prime q ...") (tsb-gen-prime 1024))))
    (while (= p q) (setq q (tsb-gen-prime 1024)))
    (let* ((n (* p q))
           (phi (* (1- p) (1- q)))
           (d (tsb-modinv tsb-e phi)))
      (list n tsb-e d))))

(defun tsb-key-file () (expand-file-name "key.eld" tsb-dir))

(defun tsb-key ()
  "Load the signing key from key.eld, creating it on first use."
  (let ((f (tsb-key-file)))
    (if (file-exists-p f)
        (with-temp-buffer (insert-file-contents f) (read (current-buffer)))
      (let ((k (tsb-keygen)))
        (with-temp-file f (prin1 k (current-buffer)))
        (message "tsb: key saved to %s" f)
        k))))

(defun tsb-int-bytes (n len)
  (let (r)
    (dotimes (_ len) (push (logand n 255) r) (setq n (ash n -8)))
    (apply #'unibyte-string r)))

(defun tsb-bytes-int (s)
  (let ((n 0))
    (dolist (b (append s nil)) (setq n (+ (ash n 8) b)))
    n))

(defconst tsb-sha256-prefix
  (unibyte-string #x30 #x31 #x30 #x0d #x06 #x09 #x60 #x86 #x48 #x01 #x65 #x03 #x04 #x02 #x01 #x05 #x00 #x04 #x20))

(defun tsb-sha256 (s) (secure-hash 'sha256 s nil nil t))

(defun tsb--em (data)
  (let* ((t1 (concat tsb-sha256-prefix (tsb-sha256 data)))
         (ps (apply #'unibyte-string (make-list (- 256 3 (length t1)) 255))))
    (concat (unibyte-string 0 1) ps (unibyte-string 0) t1)))

(defun tsb-sign (data key)
  "RSASSA-PKCS1-v1_5 SHA-256. Returns 256 signature bytes."
  (tsb-int-bytes (tsb-modexp (tsb-bytes-int (tsb--em data)) (nth 2 key) (nth 0 key)) 256))

(defun tsb-verify (data sig key)
  (equal (tsb-int-bytes (tsb-modexp (tsb-bytes-int sig) (nth 1 key) (nth 0 key)) 256)
         (tsb--em data)))

(defun tsb-rsa-selftest ()
  (interactive)
  (let* ((t0 (float-time))
         (had (file-exists-p (tsb-key-file)))
         (key (tsb-key))
         (t1 (float-time))
         (sig (tsb-sign "hello" key)))
    (switch-to-buffer (get-buffer-create "*tsb*"))
    (goto-char (point-max))
    (insert "\n--- start (rsa)\n"
            (format "key file existed before: %s, key ready in %.1f s\n" had (- t1 t0))
            (format "modulus bits: %d (expect 2048)\n" (1+ (logb (nth 0 key))))
            (format "sign time: %.2f s, sig length: %d\n" (- (float-time) t1) (length sig))
            (format "verify hello: %s (expect t)\n" (tsb-verify "hello" sig key))
            (format "verify hellp: %s (expect nil)\n" (tsb-verify "hellp" sig key))
            (format "sha256(abc) = %s\n  expect ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad\n"
                    (secure-hash 'sha256 "abc"))
            "--- done\n")))

(provide 'tsb-rsa)
