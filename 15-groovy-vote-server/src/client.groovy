// Задача 15. TCP-клиент голосования
// Запуск: groovy src/client.groovy 5555
// Команды: VOTE <имя> <вариант>, RESULTS, QUIT

import java.net.Socket

if (args.length != 1 || !args[0].isInteger() || !(args[0].toInteger() in 1..65535)) {
    System.err.println('Запуск: groovy src/client.groovy <порт 1..65535>')
    System.exit(1)
}

int port = args[0].toInteger()
try {
    new Socket('127.0.0.1', port).withCloseable { socket ->
        def keyboard = System.in.newReader('UTF-8')
        def input = socket.getInputStream().newReader('UTF-8')
        def output = new PrintWriter(socket.getOutputStream().newWriter('UTF-8'), true)

        // Отправляем одну команду и ждём одну строку ответа.
        String command
        while ((command = keyboard.readLine()) != null) {
            output.println(command)
            if (output.checkError()) throw new IOException('Не удалось отправить команду.')

            String reply = input.readLine()
            if (reply == null) throw new IOException('Сервер закрыл соединение.')

            println reply
            if (reply == 'BYE') break
        }
    }
} catch (IOException e) {
    System.err.println("Ошибка клиента: ${e.message}")
    System.exit(1)
}
