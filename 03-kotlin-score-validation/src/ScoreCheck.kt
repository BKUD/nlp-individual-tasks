import java.util.concurrent.CountDownLatch
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlin.system.exitProcess

// Задача 3. Параллельная проверка оценок от 0 до 100 включительно.
// Первый аргумент — число потоков, остальные — оценки.
// Пример запуска: java -jar ScoreCheck.jar 4 85 90 105 76 100 0 42 98

fun main(args: Array<String>) {
    val requested = args.firstOrNull()?.toIntOrNull()
    if (requested == null || requested <= 0 || args.size < 2) {
        System.err.println("Укажите положительное число потоков и хотя бы одну оценку.")
        exitProcess(2)
    }

    val scores = args.drop(1)
    val workers = minOf(requested, scores.size)
    val size = scores.size / workers
    val remainder = scores.size % workers
    val start = CountDownLatch(1)
    val invalid = AtomicBoolean(false)

    val threads = List(workers) { index ->
        // Первые remainder потоков получают по одной дополнительной оценке.
        val from = index * size + minOf(index, remainder)
        val untilIndex = from + size + if (index < remainder) 1 else 0

        thread {
            start.await()
            for (i in from until untilIndex) {
                if (invalid.get()) break

                val score = scores[i].toIntOrNull()
                if (score == null || score !in 0..100) {
                    // Если ошибок несколько, сообщение выводит только один поток.
                    if (invalid.compareAndSet(false, true)) {
                        println("Ошибка в оценке №${i + 1}: ${scores[i]}")
                        println("Обнаружил поток ${index + 1} (позиции ${from + 1}–$untilIndex)")
                    }
                    break
                }
            }
        }
    }

    // Открываем общий старт после создания всех потоков.
    start.countDown()
    threads.forEach { it.join() }

    if (invalid.get()) exitProcess(1)
    println("Все оценки корректны. Проверено: ${scores.size}")
}
