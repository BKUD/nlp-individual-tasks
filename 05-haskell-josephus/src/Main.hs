-- Задача 5. Задача Иосифа
-- Запуск: runghc src/Main.hs
-- Введите в одной строке число участников n и шаг k, например 7 3.

module Main where

-- В рекуррентной формуле позиции нумеруются с нуля.
josephus :: Integer -> Integer -> Integer
josephus 1 _ = 0
josephus n k = (josephus (n - 1) k + k) `mod` n

-- Первый список хранит тех, кого ещё предстоит обойти.
-- Во второй складываем пропущенных участников в обратном порядке.
eliminationOrder :: Integer -> Integer -> [Integer]
eliminationOrder n k = go n (skip n) [1 .. n] []
  where
    -- Полные обороты по кругу не меняют позицию.
    skip count = (k - 1) `mod` count

    -- Последний участник остаётся в круге.
    go 1 _ _ _ = []
    go count steps [] back = go count steps (reverse back) []
    -- Выбывает текущий участник, новый отсчёт начинается со следующего.
    go count 0 (x : xs) back = x : go (count - 1) (skip (count - 1)) xs back
    go count steps (x : xs) back = go count (steps - 1) xs (x : back)

readPositive :: String -> Maybe Integer
readPositive text =
    case reads text of
        [(x, "")] | x > 0 -> Just x
        _ -> Nothing

main :: IO ()
main = do
    input <- getContents
    case traverse readPositive (words (takeWhile (/= '\n') input)) of
        Just [n, k] -> do
            let order = eliminationOrder n k
            putStrLn (unwords ("Порядок выбывания:" : map show order))
            -- Возвращаемся к нумерации участников с единицы.
            putStrLn ("Остался: " ++ show (josephus n k + 1))
        _ -> putStrLn "Введите два целых положительных числа n и k."
