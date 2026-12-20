// Задача 15. TCP-сервер голосования
// Запуск: groovy src/server.groovy 5555 java kotlin scala

import java.net.ServerSocket
import java.net.Socket
import java.net.InetAddress

class Poll {
    // LinkedHashMap сохраняет порядок вариантов из командной строки.
    private final Map<String, Integer> counts = new LinkedHashMap<>()
    private final Set<String> voters = new HashSet<>()

    Poll(List<String> options) {
        for (String option : options) {
            counts[option] = 0
        }
    }

    // Проверка имени и увеличение счётчика выполняются под одной блокировкой.
    synchronized String vote(String name, String option) {
        if (!counts.containsKey(option)) {
            return 'ERROR: нет такого варианта'
        }
        if (!voters.add(name)) {
            return 'ERROR: уже голосовал'
        }
        counts[option] = counts[option] + 1
        return 'OK'
    }

    // Пока формируется ответ, другие потоки не меняют счётчики.
    synchronized String results() {
        return counts.collect { option, count -> "${option}=${count}" }.join(' ')
    }
}

void handleClient(Socket socket, Poll poll) {
    try {
        socket.withCloseable {
            def input = socket.getInputStream().newReader('UTF-8')
            def output = new PrintWriter(socket.getOutputStream().newWriter('UTF-8'), true)

            String line
            while ((line = input.readLine()) != null) {
                def parts = line.tokenize()
                if (parts.size() == 3 && parts[0] == 'VOTE') {
                    output.println(poll.vote(parts[1], parts[2]))
                } else if (parts == ['RESULTS']) {
                    output.println(poll.results())
                } else if (parts == ['QUIT']) {
                    output.println('BYE')
                    break
                } else {
                    output.println('ERROR: неверная команда')
                }
                if (output.checkError()) break
            }
        }
    } catch (IOException e) {
        System.err.println("Ошибка соединения: ${e.message}")
    }
}

if (args.length < 2 || !args[0].isInteger() || !(args[0].toInteger() in 1..65535)) {
    System.err.println('Запуск: groovy src/server.groovy <порт> <вариант1> [вариант2 ...]')
    System.exit(1)
}

int port = args[0].toInteger()
def options = args.drop(1).toList()
if (options.any { !(it ==~ /\S+/) } || options.toSet().size() != options.size()) {
    System.err.println('Варианты должны быть уникальными словами без пробелов.')
    System.exit(1)
}

def poll = new Poll(options)
try {
    def listener = new ServerSocket(port, 50, InetAddress.getByName('127.0.0.1'))
    listener.withCloseable {
        println "Сервер запущен на 127.0.0.1:${port}"
        while (true) {
            Socket client = listener.accept()
            // У каждого клиента свой поток, а объект голосования общий.
            Thread.start { handleClient(client, poll) }
        }
    }
} catch (IOException e) {
    System.err.println("Ошибка сервера: ${e.message}")
    System.exit(1)
}
