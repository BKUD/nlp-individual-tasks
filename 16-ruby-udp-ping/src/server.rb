# Задача 16. UDP-сервер с имитацией потерь
# Запуск: ruby src/server.rb 9000 0.2

require 'socket'

port = Integer(ARGV[0], 10, exception: false)
loss = Float(ARGV[1], exception: false)

unless ARGV.size == 2 && port&.between?(1, 65_535) && loss&.between?(0.0, 1.0)
  abort 'Запуск: ruby src/server.rb <порт 1..65535> <вероятность потери 0..1>'
end

begin
  UDPSocket.open do |socket|
    socket.bind('127.0.0.1', port)
    $stdout.sync = true
    puts "Сервер запущен на 127.0.0.1:#{port}, вероятность потери: #{loss}"

    loop do
      data, sender = socket.recvfrom(65_535)

      # Для каждой датаграммы независимо решаем, пропустить ли ответ.
      next if rand < loss

      # Возвращаем исходные данные на IP-адрес и порт отправителя.
      socket.send(data, 0, sender[3], sender[1])
    end
  end
rescue Interrupt
  puts "\nСервер остановлен."
rescue SocketError, SystemCallError => e
  abort "Ошибка сервера: #{e.message}"
end
