;;; ------------------------------------------------------------
;;; BLSCALE  (BLOCKSCALE)  - ban co ho tro ATTRIBUTE va block DONG
;;; Chon 1 block -> nhap ti le mong muon -> ti le chen (Insert scale)
;;; cua block do va TAT CA block cung ten trong ban ve duoc doi.
;;; Ten block, kich thuoc hien thi va moi thuoc tinh khac khong doi.
;;;
;;; Cach hoat dong:
;;;   - Block chon co ti le hien tai = S, ti le muon = N, he so f = N / S
;;;   - Phan dinh nghia block (Block definition) duoc co ve 1/f
;;;     (gom ca ATTDEF: vi tri + chieu cao chu cua attribute)
;;;   - Moi INSERT cung ten (model, layout, ca block long trong block khac)
;;;     duoc nhan ti le voi f
;;;   - ATTRIB cua tung INSERT la doi tuong rieng, luu toa do/chieu cao
;;;     tuyet doi nen KHONG bi dung vao => chu attribute giu nguyen
;;;     vi tri, chieu cao, noi dung, goc xoay. Khi ATTSYNC / chen block
;;;     moi thi ATTDEF (da co ve 1/f) cho ra dung kich thuoc cu.
;;;   => Hinh hien thi giu nguyen, block duoc chon co ti le = N.
;;;
;;; Block dong (dynamic): khong the ScaleEntity vi se hong parameter/action,
;;;   nen lenh mo Block Editor (BEDIT), SCALE toan bo (ca parameter/action)
;;;   ve 1/f roi dong lai. Day la che do thu nghiem, se hoi xac nhan.
;;;   Goc xoay / flip / lookup cua tung block duoc luu truoc va khoi phuc sau khi scale.
;;;   Property loai khoang cach (distance) khong duoc khoi phuc - can kiem tra lai.
;;; Bo qua: xref, block an danh, block khong deu ti le.
;;; ------------------------------------------------------------
(defun c:BLSCALE ( / *error* doc blks ent sel done ed nm sx sy sz sc flag
                     newsc f inv org lst targets cnt um oldblk b o e
                     obj dyn ans nattdef nm2 oldcmd oldos bu dynsave saved p sv it)
  (vl-load-com)
  (setq doc  (vla-get-ActiveDocument (vlax-get-acad-object))
        blks (vla-get-Blocks doc)
        um   nil
        oldcmd (getvar "CMDECHO")
        oldos  (getvar "OSMODE"))

  (defun *error* (msg)
    (if (and msg
             (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*,*EXIT*")))
      (princ (strcat "\nLoi: " msg "\nCo the dung lenh UNDO de hoan tac.")))
    ;; neu dang ket trong Block Editor thi thoat, bo thay doi
    (if (= 1 (getvar "BLOCKEDITOR"))
      (progn
        (vl-catch-all-apply 'command (list "_.BCLOSE"))
        (while (> (getvar "CMDACTIVE") 0)
          (vl-catch-all-apply 'command (list "_No")))))
    (setvar "CMDECHO" oldcmd)
    (setvar "OSMODE" oldos)
    (if um (vl-catch-all-apply 'vla-EndUndoMark (list doc)))
    (setq um nil)
    (princ))

  ;; --- chon block (bam vao attribute cung duoc) ---
  (setq ent nil done nil)
  (while (not done)
    (setq sel (entsel "\nChon block can doi ti le: "))
    (cond
      ((null sel) (setq done T))
      ((= "INSERT" (cdr (assoc 0 (entget (car sel)))))
       (setq ent (car sel) done T))
      ((and (= "ATTRIB" (cdr (assoc 0 (entget (car sel)))))
            (cdr (assoc 330 (entget (car sel)))))
       (setq ent (cdr (assoc 330 (entget (car sel)))) done T))
      (T (princ "\nDoi tuong khong phai block, chon lai."))))

  (if (null ent)
    (princ "\nDa huy.")
    (progn
      (setq obj  (vlax-ename->vla-object ent)
            dyn  (= :vlax-true (vla-get-IsDynamicBlock obj))
            nm   (vla-get-EffectiveName obj)   ; ten that (ke ca block dong)
            ed   (entget ent)
            sx   (cdr (assoc 41 ed))
            sy   (cdr (assoc 42 ed))
            sz   (cdr (assoc 43 ed))
            flag (cdr (assoc 70 (tblsearch "BLOCK" nm))))

      ;; --- lech don vi: Properties hien ti le = ti le tho x he so don vi ---
      ;; vd block don vi Inches, ban ve mm => Properties hien 0.0394 du ti le tho = 1.
      ;; Dua don vi block ve cung don vi ban ve (hinh khong doi, chi doi metadata).
      (if (and (not (and flag (= 4 (logand 4 flag))))
               (> (getvar "INSUNITS") 0))
        (progn
          (setq bu (vl-catch-all-apply 'vla-get-Units (list (vla-Item blks nm))))
          (if (and (not (vl-catch-all-error-p bu))
                   (> bu 0)
                   (/= bu (getvar "INSUNITS")))
            (progn
              (vla-put-Units (vla-Item blks nm) (getvar "INSUNITS"))
              (princ (strcat "\nBlock \"" nm "\" lech don vi voi ban ve"
                             " - da dua don vi block ve cung don vi ban ve."))))))
      (cond
        ((and (not dyn) (wcmatch nm "`**"))
         (princ "\nBlock an danh (*...) - khong xu ly duoc."))
        ((and flag (= 4 (logand 4 flag)))
         (princ "\nDay la xref - bo qua."))
        ((not (and (equal (abs sx) (abs sy) 1e-9)
                   (equal (abs sx) (abs sz) 1e-9)))
         (princ "\nBlock co ti le X, Y, Z khong bang nhau - bo qua."))
        (T
         (setq sc (abs sx))
         (princ (strcat "\nBlock \"" nm "\""
                        (if dyn " (block DONG)" "")
                        " - ti le hien tai: " (rtos sc 2 6)))
         (initget 6)
         (setq newsc (getreal "\nNhap ti le mong muon <1>: "))
         (if (null newsc) (setq newsc 1.0))

         (cond
           ((equal newsc sc 1e-9)
            (princ "\nBlock da dung ti le nay, khong can doi."))
           (T
            (setq ans "Yes")
            (if dyn
              (progn
                (initget "Yes No")
                (setq ans (getkword
                  "\nBlock dong: se SCALE ca parameter/action trong Block Editor (thu nghiem). Nen test tren ban sao. Tiep tuc? [Yes/No] <No>: "))
                (if (null ans) (setq ans "No"))))
            (if (= ans "No")
              (princ "\nDa huy.")
              (progn
                (setq f   (/ newsc sc)
                      inv (/ 1.0 f)
                      org (vlax-3d-point '(0.0 0.0 0.0))
                      targets nil lst nil cnt 0 nattdef 0)

                (vla-StartUndoMark doc)
                (setq um T)

                ;; --- thu thap moi INSERT cung ten (model, layout, block long) ---
                (vlax-for b blks
                  (if (= :vlax-false (vla-get-IsXRef b))
                    (vlax-for o b
                      (if (member (vla-get-ObjectName o)
                                  '("AcDbBlockReference" "AcDbMInsertBlock"))
                        (progn
                          (setq nm2 (vl-catch-all-apply 'vla-get-EffectiveName (list o)))
                          (if (and (not (vl-catch-all-error-p nm2))
                                   (= (strcase nm) (strcase nm2)))
                            (setq targets (cons (vlax-vla-object->ename o) targets))))))))
                ;; --- block dong: luu gia tri property (goc xoay, flip, lookup...) ---
                ;; Khong luu loai distance/area vi hinh hoc cua chung bi scale theo.
                (setq dynsave nil)
                (if dyn
                  (foreach e targets
                    (setq saved nil)
                    (foreach p (vlax-safearray->list
                                 (vlax-variant-value
                                   (vla-GetDynamicBlockProperties (vlax-ename->vla-object e))))
                      (if (and (= :vlax-false (vla-get-ReadOnly p))
                               (not (member (vla-get-UnitsType p) '(2 3))))
                        (setq saved (cons (cons (vla-get-PropertyName p)
                                                (vlax-variant-value (vla-get-Value p)))
                                          saved))))
                    (setq dynsave (cons (cons e saved) dynsave))))

                ;; --- co phan dinh nghia block ve 1/f ---
                (if dyn
                  (progn
                    (setvar "CMDECHO" 0)
                    (setvar "OSMODE" 0)
                    (command "_.BEDIT" nm)
                    (command "_.SCALE" "_ALL" "" "0,0,0" inv)
                    (command "_.BCLOSE")
                    (while (> (getvar "CMDACTIVE") 0) (command "")) ; Save? -> Yes
                    (setvar "CMDECHO" oldcmd)
                    (setvar "OSMODE" oldos))
                  (progn
                    (setq oldblk (vla-Item blks nm))
                    (vlax-for o oldblk
                      (if (= "AcDbAttributeDefinition" (vla-get-ObjectName o))
                        (setq nattdef (1+ nattdef)))
                      (setq lst (cons o lst)))
                    (foreach o lst (vla-ScaleEntity o org inv))))



                ;; --- khoi phuc property sau khi BEDIT (tranh bi xoay/lech goc) ---
                (if dyn
                  (foreach it dynsave
                    (setq o (vlax-ename->vla-object (car it)))
                    (foreach p (vlax-safearray->list
                                 (vlax-variant-value (vla-GetDynamicBlockProperties o)))
                      (setq sv (assoc (vla-get-PropertyName p) (cdr it)))
                      (if (and sv
                               (= :vlax-false (vla-get-ReadOnly p))
                               (not (member (vla-get-UnitsType p) '(2 3)))
                               (not (equal (cdr sv) (vlax-variant-value (vla-get-Value p)) 1e-9)))
                        (vl-catch-all-apply
                          'vla-put-Value
                          (list p (vlax-make-variant
                                    (cdr sv)
                                    (vlax-variant-type (vla-get-Value p)))))))))

                ;; --- nhan ti le moi INSERT voi f ---
                ;; entmod chi doi INSERT, ATTRIB giu nguyen (dung y muon)
                (foreach e targets
                  (setq ed (entget e))
                  (setq ed (subst (cons 41 (* (cdr (assoc 41 ed)) f)) (assoc 41 ed) ed))
                  (setq ed (subst (cons 42 (* (cdr (assoc 42 ed)) f)) (assoc 42 ed) ed))
                  (setq ed (subst (cons 43 (* (cdr (assoc 43 ed)) f)) (assoc 43 ed) ed))
                  (if (entmod ed)
                    (progn (entupd e) (setq cnt (1+ cnt)))))

                (vla-EndUndoMark doc)
                (setq um nil)
                (vla-Regen doc 1)
                (princ (strcat "\nDa doi ti le block \"" nm "\" tu "
                               (rtos sc 2 6) " ve " (rtos newsc 2 6)
                               " (" (itoa cnt) " block cung ten"
                               (if (> nattdef 0)
                                 (strcat ", " (itoa nattdef) " attribute trong dinh nghia")
                                 "")
                               ")."))))))))))
  (setvar "CMDECHO" oldcmd)
  (setvar "OSMODE" oldos)
  (princ)
)

(defun c:BLOCKSCALE () (c:BLSCALE))
(princ "\nDa nap lenh BLSCALE (BLOCKSCALE) - ho tro attribute + block dong.")
(princ)
