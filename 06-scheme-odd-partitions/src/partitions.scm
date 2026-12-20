;; Задача 6. Разбиения числа на различные нечётные слагаемые.
;; Запуск: guile --r7rs src/partitions.scm
;; Введите положительное целое число N, например 20.

;; Отдельные имена исключают конфликт со встроенными функциями Guile.
(import (rename (scheme base) (map list-map) (for-each list-for-each))
        (scheme read)
        (scheme write))

;; Возвращает список разбиений n со слагаемыми не больше max.
(define (parts n max)
  (cond
    ;; Сумма набрана. Есть один способ закончить разбиение — ничего не добавить.
    ((zero? n) '(()))
    ;; Сумма ещё не набрана, а положительных слагаемых больше нет.
    ((< max 1) '())
    (else
     (let* ((limit (min n max))
            (k (if (odd? limit) limit (- limit 1)))
            (next (- k 2)))
       ;; Сначала берём k, затем рассматриваем варианты без него.
       ;; В обеих ветвях следующее слагаемое строго меньше k.
       (append
        (list-map (lambda (tail) (cons k tail))
                  (parts (- n k) next))
        (parts n next))))))

;; Печатаем слагаемые, разделяя их знаком плюс.
(define (print-partition terms)
  (display (car terms))
  (list-for-each (lambda (term)
                   (display " + ")
                   (display term))
                 (cdr terms))
  (newline))

(define (show-results results)
  (if (null? results)
      (begin
        (display "Разбиений нет")
        (newline))
      (begin
        (display "Найдено разбиений: ")
        (display (length results))
        (newline)
        (list-for-each print-partition results))))

(let ((n (guard (err ((read-error? err) #f)) (read))))
  (if (and (exact-integer? n) (positive? n))
      (show-results (parts n n))
      (begin
        (display "Введите положительное целое число.")
        (newline))))
