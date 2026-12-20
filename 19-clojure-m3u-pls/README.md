# 19. Clojure — Плейлист M3U → PLS

[Все задания](../README.md) · [m3u_to_pls.clj](./src/m3u_to_pls.clj) · [playlist.m3u](./playlist.m3u)

## Условие

Преобразовать расширенный плейлист M3U в формат PLS. Если у записи нет строки `#EXTINF`, название берётся из имени файла (без каталога), а длительность равна `-1`.

## Запуск

Выполните команду в корне репозитория.

```bash
bash run.sh 19
```

Файл `playlist.pls` создаётся в папке задания.

### Запуск без run.sh

Начните в корне репозитория.

```bash
cd 19-clojure-m3u-pls
clojure src/m3u_to_pls.clj && cat playlist.pls
```

## Пример

**Входные данные.** `playlist.m3u`:

```
#EXTM3U
#EXTINF:215,Artist One - Song A
music/song_a.mp3
#EXTINF:187,Artist Two - Song B
music/song_b.mp3
```

**Ожидаемый результат.** `playlist.pls`:

```
[playlist]
File1=music/song_a.mp3
Title1=Artist One - Song A
Length1=215
File2=music/song_b.mp3
Title2=Artist Two - Song B
Length2=187
NumberOfEntries=2
Version=2
```

## Как работает программа

`parse-extinf` делит метаданные по первой запятой. `read-tracks` связывает их со следующим путём. Для отдельной строки `music/demo.mp3` без метаданных получатся название `demo.mp3` и длина `-1`. Порядок треков сохраняется.

**Средства языка.** `clojure.core`, `clojure.string`, `clojure.java.io`.

## Видеопрезентация

Видео пока не опубликовано.

<!-- После записи замените строку выше на [Смотреть демонстрацию](URL). -->
