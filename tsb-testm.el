;;; tsb-testm.el --- tsbuild: tap pastes, long-press shows 5 / 60  -*- lexical-binding: t; -*-
;;; last modified: 

(let ((d (file-name-directory (or load-file-name buffer-file-name))))
  (unless (featurep 'tsb-testj) (load (expand-file-name "tsb-testj.el" d))))

;; 64-bit constant from a 32-bit value, same layout as const
(add-to-list 'tsb-dex-ops '(const-wide/32 #x17 c32))

(defconst tsb-testm-manifest
  '("manifest" (("package" . "com.tsk.tsbtm"))
    ("uses-sdk" (("android:minSdkVersion" . 26) ("android:targetSdkVersion" . 33)))
    ("application" (("android:label" . "tsbtm"))
     ("service" (("android:name" . ".TsService")
                 ("android:exported" . :true)
                 ("android:permission" . "android.permission.BIND_ACCESSIBILITY_SERVICE"))
      ("intent-filter" nil
       ("action" (("android:name" . "android.accessibilityservice.AccessibilityService"))))
      ("meta-data" (("android:name" . "android.accessibilityservice")
                    ("android:resource" :ref . #x7f010000)))))))

(defconst tsb-testm-classes
  (let* ((me "Lcom/tsk/tsbtm/TsService;")
         (svc "Landroid/accessibilityservice/AccessibilityService;")
         (ctx "Landroid/content/Context;")
         (res "Landroid/content/res/Resources;")
         (dm "Landroid/util/DisplayMetrics;")
         (tvc "Landroid/widget/TextView;")
         (view "Landroid/view/View;")
         (ocl "Landroid/view/View$OnClickListener;")
         (olcl "Landroid/view/View$OnLongClickListener;")
         (run "Ljava/lang/Runnable;")
         (str "Ljava/lang/String;")
         (vm "Landroid/view/ViewManager;")
         (gd "Landroid/graphics/drawable/GradientDrawable;")
         (lp "Landroid/view/WindowManager$LayoutParams;")
         (sdf "Ljava/text/SimpleDateFormat;")
         (date "Ljava/util/Date;")
         (cs "Ljava/lang/CharSequence;")
         (cd "Landroid/content/ClipData;")
         (cm "Landroid/content/ClipboardManager;")
         (node "Landroid/view/accessibility/AccessibilityNodeInfo;")
         (ftv (list me "tv" tvc))
         (ft5 (list me "t5" tvc))
         (ft60 (list me "t60" tvc))
         (fwm (list me "wm" vm))
         (fd (list me "d" "F"))
         (fy (list me "y" "I")))
    `((:name ,me
       :super ,svc
       :interfaces (,ocl ,olcl ,run)
       :fields (("tv" ,tvc 2) ("t5" ,tvc 2) ("t60" ,tvc 2)
                ("wm" ,vm 2) ("d" "F" 2) ("y" "I" 2))
       :methods
       ((:name "<init>" :ret "V" :params () :flags #x10001 :regs 1
         :code ((invoke-direct (0) (,svc "<init>" "V"))
                (return-void)))

        ;; mk(text, background) -> styled TextView.  this=v4 s=v5 g=v6
        (:name "mk" :ret ,tvc :params (,str ,gd) :flags 1 :regs 7
         :code ((new-instance 0 ,tvc)
                (invoke-direct (0 4) (,tvc "<init>" "V" ,ctx))
                (invoke-virtual (0 5) (,tvc "setText" "V" ,cs))
                (const/4 1 -1)
                (invoke-virtual (0 1) (,tvc "setTextColor" "V" "I"))
                (const 1 #x41800000)              ; 16.0
                (invoke-virtual (0 1) (,tvc "setTextSize" "V" "F"))
                (iget 2 4 ,fd)
                (const 1 #x41200000)              ; 10 dp
                (mul-float 1 1 2)
                (float-to-int 1 1)
                (const 3 #x40e00000)              ; 7 dp
                (mul-float 3 3 2)
                (float-to-int 3 3)
                (invoke-virtual (0 1 3 1 3) (,tvc "setPadding" "V" "I" "I" "I" "I"))
                (const 1 #xff333333)
                (invoke-virtual (6 1) (,gd "setColor" "V" "I"))
                (invoke-virtual (0 6) (,view "setBackground" "V" "Landroid/graphics/drawable/Drawable;"))
                (invoke-virtual (0 4) (,view "setOnClickListener" "V" ,ocl))
                (return-object 0)))

        ;; lp(x, y) -> overlay layout params.  this=v2 x=v3 y=v4
        (:name "lp" :ret ,lp :params ("I" "I") :flags 1 :regs 5
         :code ((new-instance 0 ,lp)
                (invoke-direct (0) (,lp "<init>" "V"))
                (const/4 1 -2)                    ; wrap content
                (iput 1 0 (,lp "width" "I"))
                (iput 1 0 (,lp "height" "I"))
                (const/16 1 2032)                 ; accessibility overlay
                (iput 1 0 (,lp "type" "I"))
                (const/16 1 8)                    ; not focusable
                (iput 1 0 (,lp "flags" "I"))
                (const/4 1 -3)                    ; translucent
                (iput 1 0 (,lp "format" "I"))
                (const/16 1 53)                   ; top | right
                (iput 1 0 (,lp "gravity" "I"))
                (iput 3 0 (,lp "x" "I"))
                (iput 4 0 (,lp "y" "I"))
                (return-object 0)))

        ;; tile(text, y) -> tile left of T, added to screen.  this=v5 s=v6 y=v7
        (:name "tile" :ret ,tvc :params (,str "I") :flags 1 :regs 8
         :code ((new-instance 0 ,gd)
                (invoke-direct (0) (,gd "<init>" "V"))
                (iget 1 5 ,fd)
                (const 2 #x40c00000)              ; 6 dp
                (mul-float 2 2 1)
                (invoke-virtual (0 2) (,gd "setCornerRadius" "V" "F"))
                (invoke-virtual (5 6 0) (,me "mk" ,tvc ,str ,gd))
                (move-result-object 0)
                ;; x = T width + 8 dp
                (iget-object 2 5 ,ftv)
                (invoke-virtual (2) (,view "getWidth" "I"))
                (move-result 2)
                (int-to-float 2 2)
                (const 3 #x41000000)              ; 8 dp
                (mul-float 3 3 1)
                (add-float 2 2 3)
                (float-to-int 2 2)
                (invoke-virtual (5 2 7) (,me "lp" ,lp "I" "I"))
                (move-result-object 2)
                (iget-object 3 5 ,fwm)
                (invoke-interface (3 0 2) (,vm "addView" "V" ,view "Landroid/view/ViewGroup$LayoutParams;"))
                (return-object 0)))

        ;; remove the tiles if open.  this=v2
        (:name "close" :ret "V" :params () :flags 1 :regs 3
         :code ((iget-object 0 2 ,ft5)
                (if-eqz 0 :no5)
                (iget-object 1 2 ,fwm)
                (invoke-interface (1 0) (,vm "removeView" "V" ,view))
                (const/4 0 0)
                (iput-object 0 2 ,ft5)
                :no5
                (iget-object 0 2 ,ft60)
                (if-eqz 0 :no60)
                (iget-object 1 2 ,fwm)
                (invoke-interface (1 0) (,vm "removeView" "V" ,view))
                (const/4 0 0)
                (iput-object 0 2 ,ft60)
                :no60
                (return-void)))

        ;; timer: close tiles and show T again.  this=v2
        (:name "run" :ret "V" :params () :flags 1 :regs 3
         :code ((invoke-virtual (2) (,me "close" "V"))
                (iget-object 0 2 ,ftv)
                (if-eqz 0 :done)
                (const/4 1 0)                     ; VISIBLE
                (invoke-virtual (0 1) (,view "setVisibility" "V" "I"))
                :done
                (return-void)))

        ;; this=v7
        (:name "onServiceConnected" :ret "V" :params () :flags 4 :regs 8
         :code ((iget-object 0 7 ,ftv)
                (if-nez 0 :done)
                (const-string 0 "window")
                (invoke-virtual (7 0) (,ctx "getSystemService" "Ljava/lang/Object;" ,str))
                (move-result-object 0)
                (check-cast 0 ,vm)
                (iput-object 0 7 ,fwm)
                (invoke-virtual (7) (,ctx "getResources" ,res))
                (move-result-object 0)
                (invoke-virtual (0) (,res "getDisplayMetrics" ,dm))
                (move-result-object 0)
                (iget 1 0 (,dm "density" "F"))
                (iput 1 7 ,fd)
                (iget 2 0 (,dm "heightPixels" "I"))
                (int-to-float 2 2)
                (const 3 #x3ecccccd)              ; 0.4
                (mul-float 2 2 3)
                (float-to-int 2 2)
                (iput 2 7 ,fy)
                ;; T background, left corners only
                (new-instance 3 ,gd)
                (invoke-direct (3) (,gd "<init>" "V"))
                (const/16 0 8)
                (new-array 4 0 "[F")
                (const 0 #x40c00000)              ; 6 dp
                (mul-float 0 0 1)
                (const/4 5 0) (aput 0 4 5)
                (const/4 5 1) (aput 0 4 5)
                (const/4 5 6) (aput 0 4 5)
                (const/4 5 7) (aput 0 4 5)
                (invoke-virtual (3 4) (,gd "setCornerRadii" "V" "[F"))
                (const-string 0 "T")
                (invoke-virtual (7 0 3) (,me "mk" ,tvc ,str ,gd))
                (move-result-object 4)
                (invoke-virtual (4 7) (,view "setOnLongClickListener" "V" ,olcl))
                (const/4 0 0)
                (invoke-virtual (7 0 2) (,me "lp" ,lp "I" "I"))
                (move-result-object 5)
                (iget-object 0 7 ,fwm)
                (invoke-interface (0 4 5) (,vm "addView" "V" ,view "Landroid/view/ViewGroup$LayoutParams;"))
                (iput-object 4 7 ,ftv)
                :done
                (return-void)))

        ;; long press on T.  this=v6
        (:name "onLongClick" :ret "Z" :params (,view) :flags 1 :regs 8
         :code ((invoke-virtual (6) (,me "close" "V"))
                (iget-object 0 6 ,ftv)
                (invoke-virtual (0) (,view "getHeight" "I"))
                (move-result 1)
                (int-to-float 1 1)
                (iget 3 6 ,fy)
                (int-to-float 3 3)
                (const 2 #xbf19999a)              ; -0.6
                (mul-float 2 1 2)
                (add-float 2 3 2)
                (float-to-int 2 2)
                (const-string 4 "5")
                (invoke-virtual (6 4 2) (,me "tile" ,tvc ,str "I"))
                (move-result-object 4)
                (iput-object 4 6 ,ft5)
                (const 2 #x3f19999a)              ; +0.6
                (mul-float 2 1 2)
                (add-float 2 3 2)
                (float-to-int 2 2)
                (const-string 4 "60")
                (invoke-virtual (6 4 2) (,me "tile" ,tvc ,str "I"))
                (move-result-object 4)
                (iput-object 4 6 ,ft60)
                (invoke-virtual (0 6) (,view "removeCallbacks" "Z" ,run))
                (const-wide/16 4 4000)
                (invoke-virtual (0 6 4 5) (,view "postDelayed" "Z" ,run "J"))
                (const/4 0 1)                     ; handled, no click after
                (return 0)))

        ;; tap on T or on a tile.  this=v6 view=v7
        (:name "onClick" :ret "V" :params (,view) :flags 1 :regs 8
         :code ((iget-object 0 6 ,ftv)
                (if-eq 7 0 :paste)
                (iget-object 1 6 ,ft5)
                (const-wide/32 2 5000)
                (if-eq 7 1 :hide)
                (const-wide/32 2 60000)
                :hide
                (invoke-virtual (6) (,me "close" "V"))
                (invoke-virtual (0 6) (,view "removeCallbacks" "Z" ,run))
                (const/4 1 4)                     ; INVISIBLE
                (invoke-virtual (0 1) (,view "setVisibility" "V" "I"))
                (invoke-virtual (0 6 2 3) (,view "postDelayed" "Z" ,run "J"))
                (return-void)
                :paste
                (invoke-virtual (6) (,me "close" "V"))
                (invoke-virtual (0 6) (,view "removeCallbacks" "Z" ,run))
                (new-instance 0 ,sdf)
                (const-string 1 "yyyyMMdd HHmm")
                (invoke-direct (0 1) (,sdf "<init>" "V" ,str))
                (new-instance 1 ,date)
                (invoke-direct (1) (,date "<init>" "V"))
                (invoke-virtual (0 1) ("Ljava/text/DateFormat;" "format" ,str ,date))
                (move-result-object 0)
                (const-string 1 "ts")
                (invoke-static (1 0) (,cd "newPlainText" ,cd ,cs ,cs))
                (move-result-object 0)
                (const-string 1 "clipboard")
                (invoke-virtual (6 1) (,ctx "getSystemService" "Ljava/lang/Object;" ,str))
                (move-result-object 1)
                (check-cast 1 ,cm)
                (invoke-virtual (1 0) (,cm "setPrimaryClip" "V" ,cd))
                (const/4 0 1)                     ; FOCUS_INPUT
                (invoke-virtual (6 0) (,svc "findFocus" ,node "I"))
                (move-result-object 0)
                (if-eqz 0 :done)
                (const 1 #x8000)                  ; ACTION_PASTE
                (invoke-virtual (0 1) (,node "performAction" "Z" "I"))
                :done
                (return-void)))

        ;; this=v2
        (:name "onUnbind" :ret "Z" :params ("Landroid/content/Intent;") :flags 1 :regs 4
         :code ((iget-object 0 2 ,ftv)
                (if-eqz 0 :done)
                (invoke-virtual (0 2) (,view "removeCallbacks" "Z" ,run))
                (invoke-virtual (2) (,me "close" "V"))
                (iget-object 1 2 ,fwm)
                (invoke-interface (1 0) (,vm "removeView" "V" ,view))
                (const/4 0 0)
                (iput-object 0 2 ,ftv)
                :done
                (const/4 0 0)
                (return 0)))

        (:name "onAccessibilityEvent" :ret "V"
         :params ("Landroid/view/accessibility/AccessibilityEvent;") :flags 1 :regs 2
         :code ((return-void)))
        (:name "onInterrupt" :ret "V" :params () :flags 1 :regs 1
         :code ((return-void))))))))

(defun tsb-testm--arsc ()
  "test-i's resources.arsc with the package name changed (same length)."
  (let* ((a (tsb-testi--arsc))
         (old (encode-coding-string "com.tsk.tsbti" 'utf-16le))
         (new (encode-coding-string "com.tsk.tsbtm" 'utf-16le))
         (at (string-search old a)))
    (unless at (error "tsb: package name not found in arsc"))
    (concat (substring a 0 at) new (substring a (+ at (length old))))))

(defun tsb-testm ()
  (interactive)
  (message "tsb: testm start, building ...")
  (let* ((dex (tsb-dex-build tsb-testm-classes))
         (arsc (tsb-testm--arsc))
         (man (tsb-axml-build tsb-testm-manifest))
         (cfg (tsb-axml-build tsb-testi-cfg))
         (key (progn (message "tsb: loading key ...") (tsb-key)))
         (zip (progn (message "tsb: zipping ...")
                     (tsb-zip (list (cons "resources.arsc" arsc)
                                    (cons "AndroidManifest.xml" man)
                                    (cons "classes.dex" dex)
                                    (cons "res/xml/cfg.xml" cfg)))))
         (at (string-search arsc zip))
         (path (expand-file-name "test-m.apk" tsb-dir)))
    (unless (and at (= 0 (% at 4)))
      (error "tsb: resources.arsc not stored and aligned, offset %s" at))
    (message "tsb: signing ...")
    (let ((apk (tsb-sg-apk zip key)))
      (message "tsb: writing %s" path)
      (tsb-write-file path apk)
      (with-current-buffer (get-buffer-create "*tsb*")
        (goto-char (point-max))
        (insert "\n== tsb-testm ==\n"
                (format "dex %d bytes: %s\n" (length dex) tsb-dex-counts)
                (format "wrote %s, %d bytes\n" path (length apk))
                (format "signature verifies (own check): %s\n"
                        (tsb-verify (nth 0 tsb-sg--last) (nth 1 tsb-sg--last) key))
                "== done ==\n")
        (pop-to-buffer (current-buffer))))
    (message "tsb: testm done")))

(provide 'tsb-testm)
