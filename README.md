# CL-Testly

A lightweight, macro-powered testing framework for Common Lisp (SBCL).

## Why CL-Testly?

CL-Testly showcases Common Lisp's unique strengths:

- **Macro system** — `deftest`, `is`, `signals` are macros that transform concise DSL into full test logic at compile time
- **CLOS** — test results are first-class objects with methods for printing and inspection
- **Condition system** — failures are structured conditions, not just strings; you can `handler-bind` and restart from them
- **Interactive development** — redefine tests on the fly without restarting

## Installation

```lisp
;; Clone into ~/common-lisp/ or your ASDF registry path
(require 'asdf)
(push #p"/path/to/cl-testly/" asdf:*central-registry*)
(asdf:load-system :cl-testly)
```

Dependencies: `alexandria` (available via Quicklisp).

## Quick Start

```lisp
(in-package :cl-testly)

;; Define a test
(deftest addition-works
  (is (= 4 (+ 2 2)))
  (is (= 0 (- 5 5))))

;; Group tests into suites
(deftest (math division-safe)
  (signals division-by-zero (/ 1 0)))

;; Run everything
(run-tests)

;; Run a specific suite only
(run-tests :suite :math)
```

## Assertions

| Assertion   | Description                          |
|-------------|--------------------------------------|
| `is`        | Assert form is non-NIL               |
| `isnt`      | Assert form is NIL                   |
| `is-values` | Assert multiple return values        |
| `signals`   | Assert a condition is signaled       |
| `finishes`  | Assert no error is signaled          |
| `skip`      | Skip the test with a reason          |

## Example Output

```
============================================================
Suite: MATH (3 tests)
============================================================
  PASS ADDITION-WORKS 0.5 ms
  PASS SUBTRACTION-WORKS 0.3 ms
  PASS DIVISION-SAFE 0.4 ms

============================================================
Results:
  Passed:  3
  Failed:  0
  Skipped: 0
  Total:   3 tests in 1.2 ms

ALL TESTS PASSED!
```

## License

MIT