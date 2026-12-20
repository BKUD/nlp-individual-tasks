# Задача 2. Конвейер из трёх процессов.
# Запуск: elixir src/pipeline.exs 10

defmodule Pipeline do
  def run(n) do
    parent = self()

    # Создаём процессы с конца, чтобы каждый знал адрес следующего.
    summer = spawn(fn -> sum_squares(parent, 0) end)
    filter = spawn(fn -> filter_even(summer, 0) end)
    spawn(fn -> generate(filter, n) end)

    # Ждём результата, иначе скрипт может завершиться раньше конвейера.
    receive do
      {:result, sum} -> IO.puts("Сумма квадратов: #{sum}")
    end
  end

  defp generate(filter, n) do
    # Явный шаг +1 делает диапазон пустым при n = 0.
    Enum.each(1..n//1, fn number -> send(filter, number) end)

    IO.puts("Генератор отправил: #{n}")
    send(filter, :done)
  end

  defp filter_even(summer, count) do
    receive do
      :done ->
        IO.puts("Фильтр пропустил: #{count}")
        send(summer, :done)

      number when rem(number, 2) == 0 ->
        send(summer, number)
        filter_even(summer, count + 1)

      _odd ->
        filter_even(summer, count)
    end
  end

  defp sum_squares(parent, sum) do
    receive do
      :done -> send(parent, {:result, sum})
      number -> sum_squares(parent, sum + number * number)
    end
  end
end

# Если аргумент не передан, читаем N из стандартного ввода.
input =
  case System.argv() do
    [arg] -> arg
    [] -> IO.read(:line)
    _ -> nil
  end

with true <- is_binary(input),
     {n, ""} when n >= 0 <- Integer.parse(String.trim(input)) do
  Pipeline.run(n)
else
  _ ->
    IO.puts(:stderr, "Укажите одно целое неотрицательное число N.")
    System.halt(1)
end
