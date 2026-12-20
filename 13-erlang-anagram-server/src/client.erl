%% Задача 13. TCP-клиент проверки анаграмм
%% Запуск: escript src/client.erl 5555
%% Введите два слова через пробел и нажмите Enter. Завершение — конец ввода.

-module(client).
-export([main/1]).

main([PortText]) ->
    io:setopts([{encoding, unicode}]),
    case string:to_integer(PortText) of
        {Port, []} when Port >= 1, Port =< 65535 ->
            connect(Port);
        _ ->
            usage()
    end;
main(_) ->
    usage().

usage() ->
    io:format(standard_error, "Запуск: escript src/client.erl <порт 1..65535>~n", []),
    halt(1).

connect(Port) ->
    Options = [binary, {packet, line}, {active, false}],
    case gen_tcp:connect({127, 0, 0, 1}, Port, Options, 5000) of
        {ok, Socket} ->
            try
                loop(Socket)
            after
                gen_tcp:close(Socket)
            end;
        {error, Reason} ->
            fail(Reason)
    end.

loop(Socket) ->
    case io:get_line("") of
        eof -> ok;
        {error, Reason} -> fail(Reason);
        Line ->
            %% Добавляем ровно один перевод строки, даже при вводе из файла.
            Request = unicode:characters_to_binary([string:chomp(Line), $\n]),
            case gen_tcp:send(Socket, Request) of
                ok -> read_answer(Socket);
                {error, Reason} -> fail(Reason)
            end
    end.

read_answer(Socket) ->
    case gen_tcp:recv(Socket, 0, 5000) of
        {ok, Reply} ->
            io:put_chars(Reply),
            loop(Socket);
        {error, Reason} ->
            fail(Reason)
    end.

fail(Reason) ->
    io:format(standard_error, "Ошибка клиента: ~p~n", [Reason]),
    halt(1).
