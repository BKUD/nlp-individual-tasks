// Задача 14. Клиент TCP-калькулятора
// Запуск: scala Client 5555
// Вводите по одному выражению в строке, например 3 4 + 2 *.

import java.io.{BufferedReader, IOException, InputStreamReader, OutputStreamWriter, PrintWriter}
import java.net.Socket
import scala.io.StdIn
import scala.util.Try

object Client {
  def main(args: Array[String]): Unit = {
    val port = if (args.length == 1) Try(args(0).toInt).getOrElse(0) else 0
    if (port < 1 || port > 65535) {
      System.err.println("Запуск: scala Client <порт 1..65535>")
      sys.exit(1)
    }

    try {
      val socket = new Socket("127.0.0.1", port)
      try {
        val input = new BufferedReader(new InputStreamReader(socket.getInputStream, "UTF-8"))
        val output = new PrintWriter(new OutputStreamWriter(socket.getOutputStream, "UTF-8"), true)

        // Одно соединение используется до конца ввода с клавиатуры.
        var expression = StdIn.readLine()
        while (expression != null) {
          output.println(expression)
          if (output.checkError()) throw new IOException("Запрос не отправлен.")

          val answer = input.readLine()
          if (answer == null) throw new IOException("Сервер закрыл соединение.")
          println(answer)
          expression = StdIn.readLine()
        }
      } finally {
        socket.close()
      }
    } catch {
      case e: IOException =>
        System.err.println("Ошибка клиента: " + e.getMessage)
        sys.exit(1)
    }
  }
}
