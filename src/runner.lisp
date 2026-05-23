;;; runner.lisp — Test runner with colorful console output

(in-package :cl-testly)

;; ============================================================================
;; ANSI color helpers (no external dependencies)
;; ============================================================================

(defun green  (str) (format nil "~c[32m~A~c[0m" #\Esc str #\Esc))
(defun red    (str) (format nil "~c[31m~A~c[0m" #\Esc str #\Esc))
(defun yellow (str) (format nil "~c[33m~A~c[0m" #\Esc str #\Esc))
(defun bold   (str) (format nil "~c[1m~A~c[0m" #\Esc str #\Esc))

;; ============================================================================
;; Formatting helpers
;; ============================================================================

(defun format-duration (seconds)
  "Format duration in a human-readable way."
  (cond ((< seconds 0.001) (format nil "~D μs" (round (* seconds 1000000))))
        ((< seconds 1.0)   (format nil "~D ms" (round (* seconds 1000))))
        (t                 (format nil "~,2F s" seconds))))

(defun bar (width &optional (char #\=))
  "Return a string of CHAR repeated WIDTH times."
  (make-string width :initial-element char))

;; ============================================================================
;; EXPLAIN-FAILURE — detailed failure explanation
;; ============================================================================

(defun explain-failure (condition)
  "Return a human-readable explanation of a test failure CONDITION."
  (with-output-to-string (s)
    (format s "~%  ~A~%" (red "FAIL"))
    (format s "  ~A~%" (bar 60 #\-))
    (format s "  Form:     ~S~%" (failure-form condition))
    (format s "  Expected: ~S~%" (failure-expected condition))
    (format s "  Actual:   ~S~%" (failure-actual condition))
    (when (failure-reason condition)
      (format s "  Reason:   ~A~%" (failure-reason condition)))))

;; ============================================================================
;; RUN-SUITE — run a single suite
;; ============================================================================

(defun run-suite (suite-name &key (stream *standard-output*))
  "Run all tests in SUITE-NAME. Return a list of TEST-RESULT objects."
  (let* ((tests (reverse (gethash suite-name *test-suites*)))
         (total (length tests))
         (passed 0)
         (failed 0)
         (skipped 0)
         (results nil)
         (suite-start (get-internal-real-time)))

    (format stream "~%~A~%" (bold (format nil "Suite: ~A (~D test~:P)" suite-name total)))
    (format stream "~A~%~%" (bar 60))

    (dolist (test-fn tests)
      (let* ((start (get-internal-real-time))
             (*test-result* nil))
        (handler-case
            (funcall test-fn)
          (error (c)
            (unless *test-result*
              (setf *test-result*
                    (make-instance 'test-result
                                   :name (gensym "UNKNOWN")
                                   :suite suite-name)))
            (add-failure "no unexpected error"
                         (format nil "~A" c)
                         (format nil "~S" test-fn))))
        (let* ((duration (/ (- (get-internal-real-time) start)
                            internal-time-units-per-second 1.0))
               (result *test-result*))
          (setf (slot-value result 'duration) duration)
          (push result results)

          (cond
            ((test-skipped-p result)
             (format stream "  ~A ~A ~A~%"
                     (yellow "SKIP")
                     (test-name result)
                     (format-duration duration))
             (incf skipped))

            ((test-failed-p result)
             (format stream "  ~A ~A ~A~%"
                     (red "FAIL")
                     (test-name result)
                     (format-duration duration))
             (dolist (f (reverse (test-failures result)))
               (write-string (explain-failure f) stream))
             (terpri stream)
             (incf failed))

            (t
             (format stream "  ~A ~A ~A~%"
                     (green "PASS")
                     (test-name result)
                     (format-duration duration))
             (incf passed)))))

    ;; Suite summary
    (let ((suite-duration (/ (- (get-internal-real-time) suite-start)
                             internal-time-units-per-second 1.0)))
      (format stream "~%~A~%" (bar 60))
      (format stream "~A~%" (bold "Results:"))
      (format stream "  Passed:  ~A~%" (green (princ-to-string passed)))
      (format stream "  Failed:  ~A~%" (if (zerop failed) "0" (red (princ-to-string failed))))
      (format stream "  Skipped: ~A~%" (if (zerop skipped) "0" (yellow (princ-to-string skipped))))
      (format stream "  Total:   ~D test~:P in ~A~%"
              total (format-duration suite-duration))
      (if (and (zerop failed) (zerop skipped))
          (format stream "~%~A~%" (green (bold "ALL TESTS PASSED!")))
          (when (plusp failed)
            (format stream "~%~A~%" (red (bold "SOME TESTS FAILED."))))))

    (nreverse results)))

;; ============================================================================
;; RUN-TESTS — run all suites
;; ============================================================================

(defun run-tests (&key (suite nil) (stream *standard-output*))
  "Run all registered tests. If SUITE is specified, run only that suite.
Returns an alist of (suite-name . results)."
  (format stream "~%~A~%" (bold "CL-TESTLY — Common Lisp Testing Framework"))
  (format stream "~A~%~%" (bar 60))

  (if suite
      (run-suite suite :stream stream)
      (let ((all-results nil)
            (grand-passed 0)
            (grand-failed 0)
            (grand-skipped 0)
            (grand-total 0))
        (maphash
         (lambda (suite-name tests)
           (declare (ignore tests))
           (let* ((results (run-suite suite-name :stream stream))
                  (p (count-if #'test-passed-p results))
                  (f (count-if #'test-failed-p results))
                  (s (count-if #'test-skipped-p results)))
             (push (cons suite-name results) all-results)
             (incf grand-passed p)
             (incf grand-failed f)
             (incf grand-skipped s)
             (incf grand-total (length results))))
         *test-suites*)

        (format stream "~%~A~%" (bold (bar 60 #\=)))
        (format stream "~A~%" (bold "GRAND TOTAL"))
        (format stream "~A~%" (bar 60 #\=))
        (format stream "  Passed:  ~A~%" (green (princ-to-string grand-passed)))
        (format stream "  Failed:  ~A~%" (if (zerop grand-failed) "0" (red (princ-to-string grand-failed))))
        (format stream "  Skipped: ~A~%" (if (zerop grand-skipped) "0" (yellow (princ-to-string grand-skipped))))
        (format stream "  Total:   ~D test~:P~%" grand-total)
        (if (zerop grand-failed)
            (format stream "~%~A~%" (green (bold "ALL TESTS PASSED!")))
            (format stream "~%~A~%" (red (bold "SOME TESTS FAILED."))))

        (nreverse all-results)))))