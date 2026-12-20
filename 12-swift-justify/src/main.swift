// Задача 12. Выравнивание текста по ширине
// Поместите text.txt в текущую папку, запустите swift src/main.swift
// и введите ширину строки, например 20.

import Foundation

// Выравниваем собранную строку, кроме последней.
func formatLine(_ words: [Substring], letters: Int, width: Int) -> String {
    let gaps = words.count - 1
    if gaps == 0 {
        // Одно короткое слово дополняем справа, длинное оставляем целиком.
        return String(words[0]) + String(repeating: " ", count: max(0, width - letters))
    }

    let spaces = width - letters
    let base = spaces / gaps
    let extra = spaces % gaps
    var line = ""

    for (index, word) in words.enumerated() {
        if index > 0 {
            // Первые extra промежутков получают по одному лишнему пробелу.
            let count = base + (index <= extra ? 1 : 0)
            line += String(repeating: " ", count: count)
        }
        line += word
    }
    return line
}

func justify(_ text: String, width: Int) -> String {
    var result = ""
    var line: [Substring] = []
    var letters = 0

    for word in text.split(whereSeparator: { $0.isWhitespace }) {
        let length = word.count
        // Для добавления слова нужно как минимум line.count пробелов между словами.
        if !line.isEmpty && letters + line.count + length > width {
            result += formatLine(line, letters: letters, width: width) + "\n"
            line.removeAll(keepingCapacity: true)
            letters = 0
        }
        line.append(word)
        letters += length
    }

    // В последней строке оставляем по одному пробелу между словами.
    if !line.isEmpty {
        result += line.joined(separator: " ") + "\n"
    }
    return result
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let inputPath = "text.txt"
let outputPath = "output.txt"

guard FileManager.default.isReadableFile(atPath: inputPath) else {
    fail("Не удалось открыть text.txt в текущей папке.")
}

guard let input = readLine(),
      let width = Int(input.trimmingCharacters(in: .whitespaces)),
      width > 0 else {
    fail("Ширина строки должна быть целым положительным числом.")
}

do {
    let text = try String(contentsOfFile: inputPath, encoding: .utf8)
    let result = justify(text, width: width)
    try result.write(toFile: outputPath, atomically: true, encoding: .utf8)
    print(result, terminator: "")
} catch {
    fail("Ошибка работы с файлом: \(error.localizedDescription)")
}
