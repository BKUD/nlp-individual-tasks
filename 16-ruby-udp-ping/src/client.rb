# Задача 16. UDP-клиент для измерения времени отклика
# Запуск: ruby src/client.rb 127.0.0.1 9000

require 'socket'

COUNT = 10
TIMEOUT = 1.0  # секунды

# Монотонные часы не зависят от изменения системного времени.
def now
  Process.clock_gettime(Process::CLOCK_MONOTONIC)
end

def ping(socket, seq)
  sent_at = now
  packet = "#{seq} #{sent_at}"
  socket.send(packet, 0)
  deadline = sent_at + TIMEOUT

  loop do
    remaining = deadline - now
    return nil if remaining <= 0
    return nil unless IO.select([socket], nil, nil, remaining)

    # Запоздавшие ответы на предыдущие запросы не продлевают ожидание.
    reply = socket.recv_nonblock(65_535, exception: false)
    next unless reply == packet

    received_at = now
    return nil if received_at > deadline
    return (received_at - sent_at) * 1000  # миллисекунды
  end
end

host = ARGV[0]
port = Integer(ARGV[1], 10, exception: false)
unless ARGV.size == 2 && !host.empty? && port&.between?(1, 65_535)
  abort 'Запуск: ruby src/client.rb <адрес сервера> <порт 1..65535>'
end

times = []
$stdout.sync = true

begin
  UDPSocket.open do |socket|
    socket.connect(host, port)
    1.upto(COUNT) do |seq|
      rtt = ping(socket, seq)
      if rtt
        times << rtt
        printf "seq=%d rtt=%.2f ms\n", seq, rtt
      else
        puts "seq=#{seq} timeout"
      end
    end
  end
rescue SocketError, SystemCallError => e
  abort "Ошибка клиента: #{e.message}"
end

lost = COUNT - times.size
puts "#{COUNT} отправлено, #{times.size} получено, потеряно #{lost * 100 / COUNT}%"

# В статистику времени входят только полученные ответы.
if times.empty?
  puts 'rtt min/avg/max = нет данных'
else
  printf "rtt min/avg/max = %.2f/%.2f/%.2f ms\n", times.min, times.sum / times.size, times.max
end
