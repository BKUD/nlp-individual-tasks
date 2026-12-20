;; Задача 19. Преобразование плейлиста M3U в PLS
;; Поместите playlist.m3u в текущую папку и выполните:
;; clojure src/m3u_to_pls.clj

(ns m3u-to-pls
  (:require [clojure.string :as str]
            [clojure.java.io :as io]))

;; Поддерживаем пути Windows и Unix. У ссылок убираем параметры только в названии.
(defn file-name [path]
  (let [clean (if (str/includes? path "://")
                (first (str/split path #"[?#]" 2))
                path)]
    (last (str/split clean #"[/\\]"))))

;; Первая запятая отделяет длительность от названия. Остальные входят в название.
(defn parse-extinf [line]
  (when-let [[_ seconds title] (re-matches #"(?i)#EXTINF:\s*(-?\d+)\s*,(.*)" line)]
    {:length seconds :title (str/trim title)}))

(defn read-tracks [lines]
  (loop [remaining (seq lines), info nil, tracks []]
    (if-let [raw (first remaining)]
      (let [line (str/trim (str/replace-first raw #"^\uFEFF" ""))]
        (cond
          (str/starts-with? (str/upper-case line) "#EXTINF:")
          (recur (next remaining) (parse-extinf line) tracks)

          ;; Пустые строки и комментарии не сбрасывают данные следующего трека.
          (or (str/blank? line) (str/starts-with? line "#"))
          (recur (next remaining) info tracks)

          :else
          (let [track {:file line
                       :title (if (str/blank? (:title info)) (file-name line) (:title info))
                       :length (or (:length info) -1)}]
            ;; Строка #EXTINF относится только к одному треку.
            (recur (next remaining) nil (conj tracks track)))))
      tracks)))

(defn write-pls [writer tracks]
  (binding [*out* writer]
    (println "[playlist]")
    (doseq [[index {:keys [file title length]}] (map-indexed vector tracks)]
      (let [n (inc index)]
        (println (str "File" n "=" file))
        (println (str "Title" n "=" title))
        (println (str "Length" n "=" length))))
    (println (str "NumberOfEntries=" (count tracks)))
    (println "Version=2")))

(try
  (let [tracks (with-open [input (io/reader "playlist.m3u" :encoding "UTF-8")]
                 (read-tracks (line-seq input)))]
    (with-open [output (io/writer "playlist.pls" :encoding "UTF-8")]
      (write-pls output tracks))
    (println "Записано треков в playlist.pls:" (count tracks)))
  (catch java.io.IOException e
    (binding [*out* *err*]
      (println "Ошибка работы с файлом:" (.getMessage e)))
    (System/exit 1)))
