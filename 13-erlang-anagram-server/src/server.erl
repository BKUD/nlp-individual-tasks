%% Задача 13. TCP-сервер проверки анаграмм
%% Запуск: escript src/server.erl 5555

-module(server).
-export([main/1]).

main([PortText]) ->
    io:setopts([{encoding, unicode}]),
    case string:to_integer(PortText) of
        {Port, []} when Port >= 1, Port =< 65535 ->
            start(Port);
        _ ->
            usage()
    end;
main(_) ->
    usage().

usage() ->
    io:format(standard_error, "Запуск: escript src/server.erl <порт 1..65535>~n", []),
    halt(1).

start(Port) ->
    %% Один запрос занимает одну строку. Читаем данные через gen_tcp:recv/2.
    Options = [binary, {packet, line}, {active, false},
               {ip, {127, 0, 0, 1}}, {reuseaddr, true}],
    case gen_tcp:listen(Port, Options) of
        {ok, Listener} ->
            io:format("Сервер запущен на 127.0.0.1:~B~n", [Port]),
            accept_loop(Listener);
        {error, Reason} ->
            io:format(standard_error, "Не удалось открыть порт: ~p~n", [Reason]),
            halt(1)
    end.

accept_loop(Listener) ->
    case gen_tcp:accept(Listener) of
        {ok, Socket} ->
            %% Сначала передаём сокет отдельному процессу, затем разрешаем чтение.
            Pid = spawn(fun() ->
                receive
                    start -> handle_client(Socket);
                    stop -> ok
                end
            end),
            case gen_tcp:controlling_process(Socket, Pid) of
                ok ->
                    Pid ! start;
                {error, _} ->
                    Pid ! stop,
                    gen_tcp:close(Socket)
            end,
            accept_loop(Listener);
        {error, Reason} ->
            io:format(standard_error, "Ошибка приёма соединения: ~p~n", [Reason]),
            halt(1)
    end.

handle_client(Socket) ->
    try
        request_loop(Socket)
    after
        gen_tcp:close(Socket)
    end.

%% Один клиент может отправить несколько запросов по одному соединению.
request_loop(Socket) ->
    case gen_tcp:recv(Socket, 0) of
        {ok, Line} ->
            case gen_tcp:send(Socket, [answer(Line), <<"\n">>]) of
                ok -> request_loop(Socket);
                {error, _} -> ok
            end;
        {error, _} ->
            ok
    end.

answer(Line) ->
    case unicode:characters_to_list(Line) of
        Text when is_list(Text) ->
            case string:lexemes(string:chomp(Text), " \t") of
                [First, Second] ->
                    case letters(First) =:= letters(Second) of
                        true -> <<"YES">>;
                        false -> <<"NO">>
                    end;
                _ -> <<"ERROR">>
            end;
        _ -> <<"ERROR">>
    end.

%% Сравниваем буквы без учёта регистра, сохраняя количество повторов.
letters(Word) ->
    lists:sort(unicode:characters_to_nfc_list(string:casefold(Word))).
