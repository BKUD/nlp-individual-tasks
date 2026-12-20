// Задача 14. TCP-калькулятор с обратной польской записью
// Сборка: scalac -encoding UTF-8 src/Server.scala src/Client.scala
// Запуск: scala Server 5555

import java.io.{IOException, OutputStreamWriter, PrintWriter}
import java.math.{BigDecimal, MathContext}
import java.net.{InetAddress, ServerSocket, Socket}
import scala.collection.mutable.Stack
import scala.io.Source
import scala.util.Try

object Server {
  // Десятичная арифметика с точностью до 34 значащих цифр.
  private val precision = MathContext.DECIMAL128

  def calculate(expression: String): String = {
    val text = expression.trim
    if (text.isEmpty) return "ERROR: пустое выражение"

    val stack = Stack.empty[BigDecimal]
    val tokens = text.split("\\s+").iterator
    try {
      while (tokens.hasNext) {
        val token = tokens.next()
        token match {
          case "+" | "-" | "*" | "/" =>
            if (stack.size < 2) return "ERROR: не хватает операндов"

            // С вершины сначала снимаем правый операнд, затем левый.
            val right = stack.pop()
            val left = stack.pop()
            val result = token match {
              case "+" => left.add(right, precision)
              case "-" => left.subtract(right, precision)
              case "*" => left.multiply(right, precision)
              case "/" =>
                if (right.signum() == 0) return "ERROR: деление на ноль"
                left.divide(right, precision)
            }
            stack.push(result)

          case _ =>
            stack.push(new BigDecimal(token, precision))
        }
      }

      if (stack.size != 1) return "ERROR: лишние операнды"

      // Убираем лишние нули. Для очень больших показателей сохраняем запись с E.
      val value = stack.pop().stripTrailingZeros()
      if (math.abs(value.scale().toLong) > 1000) value.toString
      else value.toPlainString
    } catch {
      case _: NumberFormatException => "ERROR: неверное число или операция"
      case _: ArithmeticException => "ERROR: число вне допустимого диапазона"
    }
  }

  private def serve(socket: Socket): Unit = {
    try {
      val input = Source.fromInputStream(socket.getInputStream, "UTF-8")
      val output = new PrintWriter(new OutputStreamWriter(socket.getOutputStream, "UTF-8"), true)

      // Каждая строка — самостоятельный запрос со своим стеком.
      val lines = input.getLines()
      while (lines.hasNext) {
        output.println(calculate(lines.next()))
        if (output.checkError()) return
      }
    } catch {
      case e: IOException => System.err.println("Ошибка соединения: " + e.getMessage)
    } finally {
      socket.close()
    }
  }

  def main(args: Array[String]): Unit = {
    val port = if (args.length == 1) Try(args(0).toInt).getOrElse(0) else 0
    if (port < 1 || port > 65535) {
      System.err.println("Запуск: scala Server <порт 1..65535>")
      sys.exit(1)
    }

    try {
      val server = new ServerSocket(port, 50, InetAddress.getByName("127.0.0.1"))
      println(s"Сервер запущен на 127.0.0.1:$port")
      try {
        while (true) {
          val socket = server.accept()
          // Пока один клиент вводит выражение, остальные могут получать ответы.
          new Thread(new Runnable {
            override def run(): Unit = serve(socket)
          }).start()
        }
      } finally {
        server.close()
      }
    } catch {
      case e: IOException =>
        System.err.println("Ошибка сервера: " + e.getMessage)
        sys.exit(1)
    }
  }
}
