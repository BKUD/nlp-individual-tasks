# Задача 7. Последовательность «Посмотри и произнеси».
# Запуск: julia src/look_and_say.jl 6
# Без аргумента программа читает N с клавиатуры.

# Каждую группу одинаковых цифр заменяем её длиной и самой цифрой.
# Например, 111221 разбивается на 111, 22, 1 и превращается в 312211.
function next_term(term::String)
    result = IOBuffer()
    digit = first(term)
    count = 1

    for current in Iterators.drop(term, 1)
        if current == digit
            count += 1
        else
            print(result, count, digit)
            digit = current
            count = 1
        end
    end

    # Последняя группа заканчивается вместе со строкой.
    print(result, count, digit)
    return String(take!(result))
end

function show_sequence(n::Int)
    term = "1"
    previous_length = 0

    println(rpad("№", 6), rpad("Длина", 10), rpad("Отношение", 14), "Член последовательности")
    for i in 1:n
        len = length(term)
        # Для первого члена нет предыдущей длины.
        ratio = i == 1 ? "—" : string(round(len / previous_length; digits=4))
        println(rpad(i, 6), rpad(len, 10), rpad(ratio, 14), term)

        if i < n
            previous_length = len
            term = next_term(term)
        end
    end
end

function main()
    input = isempty(ARGS) ? readline() : first(ARGS)
    n = tryparse(Int, strip(input))
    if length(ARGS) > 1 || isnothing(n) || n < 1
        println(stderr, "Введите одно целое положительное число N.")
        exit(1)
    end
    show_sequence(n)
end

main()
