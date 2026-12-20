% Задача 8. Игра с вычитанием
% Запуск: swipl -q -s src/game.pl
% Пример запроса: ?- analyze(12, [1, 3, 4]).

:- encoding(utf8).
:- use_module(library(lists), [member/2]).

% SWI-Prolog запоминает результат для каждой пары «куча, набор ходов».
:- table position/3.

% Из пустой кучи взять камни нельзя.
position(0, _, loss).

% Выигрывает тот, кто может оставить сопернику проигрышную позицию.
position(N, Moves, Result) :-
    N > 0,
    (   member(Move, Moves),
        Move =< N,
        Rest is N - Move,
        position(Rest, Moves, Next),
        Next == loss
    ->  Result = win(Move)
    ;   Result = loss
    ).

print_position(N, loss) :-
    format('~d: L~n', [N]).
print_position(N, win(Move)) :-
    format('~d: W (ход ~d)~n', [N, Move]).

% Каждый ход должен уменьшать кучу, иначе рекурсия может не завершиться.
valid_input(N, Moves) :-
    integer(N),
    N >= 0,
    is_list(Moves),
    forall(member(M, Moves), (integer(M), M > 0)).

analyze(N, Moves) :-
    (   valid_input(N, Moves)
    ->  % sort/2 удаляет повторы. Первый выигрышный ход будет наименьшим.
        sort(Moves, Sorted),
        forall(between(0, N, K),
               (position(K, Sorted, Result), print_position(K, Result)))
    ;   format(user_error, 'Ожидаются целое N >= 0 и список положительных целых ходов.~n', []),
        fail
    ).
