;;; core.lisp — Core macros: test definitions and assertions

(in-package :cl-testly)

;; ============================================================================
;; Test Result — CLOS class for structured test outcomes
;; ============================================================================

(defclass test-result ()
  ((name      :initarg :name      :reader test-name)
   (suite     :initarg :suite     :reader test-suite     :initform nil)
   (passed    :initarg :passed    :reader test-passed-p  :initform t)
   (skipped   :initarg :skipped   :reader test-skipped-p :initform nil)
   (failures  :initarg :failures  :reader test-failures  :initform nil)
   (duration  :initarg :duration  :reader test-duration  :initform 0.0))
  (:documentation "Structured result of a single test run."))

(defun test-failed-p (result)
  "True if RESULT has at least one failure."
  (and (not (test-skipped-p result))
       (test-failures result)))

(defmethod print-object ((obj test-result) stream)
  (print-unreadable-object (obj stream :type t)
    (format stream "~A ~A" (test-name obj)
            (cond ((test-skipped-p obj) "SKIPPED")
                  ((test-failed-p obj)  "FAILED")
                  (t                    "PASSED")))))

;; ============================================================================
;; Failure Condition — uses CL condition system for structured error reporting
;; ============================================================================

(define-condition test-failure (error)
  ((expected :initarg :expected :reader failure-expected)
   (actual   :initarg :actual   :reader failure-actual)
   (form     :initarg :form     :reader failure-form)
   (reason   :initarg :reason   :reader failure-reason :initform nil))
  (:report (lambda (c stream)
             (format stream "Test failure in ~S~%~@[  Reason: ~A~%~]  Expected: ~S~%  Got:      ~S"
                     (failure-form c)
                     (failure-reason c)
                     (failure-expected c)
                     (failure-actual c))))
  (:documentation "Condition signaled when a test assertion fails."))

(define-condition test-skipped (condition)
  ((reason :initarg :reason :reader skip-reason))
  (:report (lambda (c stream)
             (format stream "Test skipped: ~A" (skip-reason c))))
  (:documentation "Condition signaled when a test is skipped."))

;; ============================================================================
;; Suite — simple suite registry
;; ============================================================================

(defvar *test-suites* (make-hash-table :test 'equal)
  "Registry of test suites. Keys are suite names (keywords), values are lists of test functions.")

(defun register-test (suite-name test-fn)
  "Register TEST-FN under SUITE-NAME."
  (push test-fn (gethash suite-name *test-suites*)))

;; ============================================================================
;; DEFTEST — macro for defining tests
;; ============================================================================

(defmacro deftest (name &body body)
  "Define a test named NAME. BODY is executed as a test.
Example:
  (deftest addition-works
    (is (= 4 (+ 2 2)))
    (is (= 0 (- 5 5))))
You can optionally specify a suite:
  (deftest (my-suite addition-works) ...)
or just:
  (deftest addition-works ...)  ;; goes into :default suite"
  (let ((suite :default)
        (test-name name))
    (when (consp name)
      (setf suite (first name)
            test-name (second name)))
    (let ((fn-name (intern (format nil "TEST-~A" (string-upcase test-name)))))
      `(progn
         (defun ,fn-name ()
           ,(format nil "Test: ~A" test-name)
           (let ((*test-result* (make-instance 'test-result :name ',test-name :suite ',suite)))
             (handler-case
                 (progn ,@body)
               (test-skipped (c)
                 (setf (slot-value *test-result* 'skipped) t
                       (slot-value *test-result* 'failures)
                       (list (format nil "SKIPPED: ~A" (skip-reason c))))))))
         (register-test ',suite #',fn-name)
         ',test-name))))

;; ============================================================================
;; Dynamic test result — bound during test execution
;; ============================================================================

(defvar *test-result* nil
  "Bound to the current TEST-RESULT instance during test execution.")

(defun add-failure (expected actual form &optional reason)
  "Record a failure in the current test result."
  (push (make-condition 'test-failure
                        :expected expected
                        :actual actual
                        :form form
                        :reason reason)
        (slot-value *test-result* 'failures))
  (setf (slot-value *test-result* 'passed) nil))

;; ============================================================================
;; Assertion Macros
;; ============================================================================

(defmacro is (form &optional (description nil desc-p))
  "Assert FORM evaluates to non-NIL. Optionally provide a DESCRIPTION string.
Example: (is (> x 10) \"x should be greater than 10\")"
  (let ((desc (if desc-p description `(format nil "~S" ',form))))
    `(let ((result ,form))
       (unless result
         (add-failure t nil ',form ,desc)))))

(defmacro isnt (form &optional (description nil desc-p))
  "Assert FORM evaluates to NIL.
Example: (isnt (find 5 list) \"5 should not be in the list\")"
  (let ((desc (if desc-p description `(format nil "(NOT ~S)" ',form))))
    `(when ,form
       (add-failure nil ,form ',form ,desc))))

(defmacro is-values (form expected-values &optional (description nil desc-p))
  "Assert FORM returns multiple values equal to EXPECTED-VALUES.
Example: (is-values (floor 7 3) '(2 1))"
  (let ((desc (if desc-p description
                  `(format nil "~S => ~S" ',form ',expected-values))))
    `(multiple-value-bind (vals) (multiple-value-list ,form)
       (unless (equal vals ',expected-values)
         (add-failure ',expected-values vals ',form ,desc)))))

(defmacro signals (condition-class &body body)
  "Assert BODY signals CONDITION-CLASS.
Example: (signals division-by-zero (/ 1 0))"
  `(handler-case
       (progn ,@body
              (add-failure ',condition-class nil '(signals ,condition-class ,@body)
                           "Expected condition was not signaled"))
     (,condition-class (c)
       (declare (ignore c))
       t)))

(defmacro finishes (&body body)
  "Assert BODY finishes without signaling an error.
Example: (finishes (open \"valid-file.txt\"))"
  `(handler-case
       (progn ,@body t)
     (error (c)
       (add-failure "no error" c '(finishes ,@body)))))

(defmacro skip (reason)
  "Skip the current test with REASON."
  `(signal 'test-skipped :reason ,reason))

;; ============================================================================
;; WITH-TEST-SUITE — define a suite block
;; ============================================================================

(defmacro with-test-suite (suite-name &body tests)
  "Define a group of tests under SUITE-NAME.
Example:
  (with-test-suite :math
    (deftest addition ...)
    (deftest subtraction ...))"
  `(progn ,@tests))