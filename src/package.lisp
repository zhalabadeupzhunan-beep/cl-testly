;;; package.lisp — Package and exported symbols

(defpackage :cl-testly
  (:use :cl)
  (:export
   ;; Core test definition
   :deftest
   :test
   :with-test-suite
   ;; Assertions
   :is
   :isnt
   :is-values
   :signals
   :finishes
   :skip
   ;; Running
   :run-tests
   :run-suite
   :explain-failure
   ;; Result access
   :test-result
   :test-passed-p
   :test-failed-p
   :test-skipped-p
   :test-name
   :test-duration
   :test-failures))