# Задача 20. Преобразование PBM (P1) в ASCII-арт
# Запуск из папки с image.pbm: nim c -r src/pbm_ascii.nim 2
# Масштаб 1 или 2 задаёт число символов на один пиксель по горизонтали.

import std/[os, strutils, parseutils]

proc dimension(token: string): int =
  if not token.allCharsInSet(Digits) or
      parseutils.parseInt(token, result) != token.len or result <= 0:
    raise newException(ValueError, "Размеры изображения должны быть положительными целыми числами.")

proc render(path: string, scale: int): string =
  var tokens: seq[string]
  for line in lines(path):
    # Комментарий может занимать всю строку или начинаться после данных.
    let comment = line.find('#')
    let data = if comment < 0: line else: line[0 ..< comment]
    tokens.add(data.splitWhitespace())

  if tokens.len < 3 or tokens[0] != "P1":
    raise newException(ValueError, "Ожидается заголовок P1, ширина и высота.")

  let width = dimension(tokens[1])
  let height = dimension(tokens[2])
  if width > high(int) div height:
    raise newException(ValueError, "Слишком большие размеры изображения.")

  let expected = width * height
  var count = 0

  # Читаем каждый пиксель отдельно: подходят и «0 1 1», и «011».
  for i in 3 ..< tokens.len:
    for pixel in tokens[i]:
      if count == expected:
        raise newException(ValueError, "В файле больше пикселей, чем указано в заголовке.")
      let symbol = case pixel
        of '0': ' '
        of '1': '#'
        else: raise newException(ValueError, "Пиксель должен быть 0 или 1.")

      for j in 1 .. scale:
        result.add(symbol)
      inc count
      # Границу строки определяет ширина изображения, а не переносы в файле.
      if count mod width == 0:
        result.add('\n')

  if count < expected:
    raise newException(ValueError, "Не хватает пикселей: найдено " & $count & " из " & $expected & ".")

when isMainModule:
  if paramCount() != 1 or paramStr(1) notin ["1", "2"]:
    quit("Запуск: pbm_ascii <масштаб 1 или 2>", QuitFailure)

  try:
    let art = render("image.pbm", strutils.parseInt(paramStr(1)))
    writeFile("image.txt", art)
    stdout.write(art)
  except IOError, OSError, ValueError:
    quit("Ошибка: " & getCurrentExceptionMsg(), QuitFailure)
