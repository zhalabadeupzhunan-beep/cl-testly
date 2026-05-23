;;; test-example.lisp — Sample test suite demonstrating cl-testly features

(require 'asdf)
(asdf:load-system :cl-testly)

(in-package :cl-testly)

;; ============================================================================
;; Example: Math Tests
;; ============================================================================

(deftest (math addition-works)
  (is (= 4 (+ 2 2)))
  (is (= 0 (+ -5 5)))
  (is (= 1/2 (+ 1/4 1/4)) "Fractions should add correctly"))

(deftest (math subtraction-works)
  (is (= 5 (- 10 5)))
  (isnt (= 10 (- 5 3)) "5-3 should not be 10"))

(deftest (math multiplication-works)
  (is (= 6 (* 2 3)))
  (is (= 0 (* 100 0)) "Multiplying by zero gives zero"))

(deftest (math division-signals-error)
  (signals division-by-zero (/ 1 0)))

;; ============================================================================
;; Example: String Tests
;; ============================================================================

(deftest (strings concatenation)
  (is (string= "Hello, World!" (concatenate 'string "Hello, " "World!")))
  (is (= 13 (length (concatenate 'string "Hello, " "World!")))))

(deftest (strings case-conversion)
  (is (string= "HELLO" (string-upcase "hello")))
  (is (string= "hello" (string-downcase "HELLO"))))

(deftest (strings substring)
  (is (string= "World" (subseq "Hello, World!" 7 12))))

;; ============================================================================
;; Example: List Tests
;; ============================================================================

(deftest (lists basic-operations)
  (is (equal '(1 2 3) (list 1 2 3)))
  (is (= 1 (car '(1 2 3))))
  (is (equal '(2 3) (cdr '(1 2 3))))
  (is (= 3 (length '(a b c)))))

(deftest (lists mapcar)
  (is (equal '(2 4 6) (mapcar (lambda (x) (* 2 x)) '(1 2 3)))))

(deftest (lists remove-if)
  (is (equal '(1 3 5) (remove-if #'evenp '(1 2 3 4 5)))))

;; ============================================================================
;; Example: Multiple Values
;; ============================================================================

(deftest (values floor-returns-multiple)
  (is-values (floor 7 3) (2 1)))

(deftest (values round-returns-multiple)
  (is-values (round 3.6) (4 -0.4)))

;; ============================================================================
;; Example: Skip and Finishes
;; ============================================================================

(deftest (control-flow finishes-demo)
  (finishes (+ 1 2 3))
  (finishes (let ((x 10)) (* x x))))

(deftest (control-flow skip-demo)
  (skip "This test requires a database connection")
  (is (= 1 2)))  ;; never reached

;; ============================================================================
;; Run all tests
;; ============================================================================

(format t "~%Running all test suites...~%")
(run-tests)