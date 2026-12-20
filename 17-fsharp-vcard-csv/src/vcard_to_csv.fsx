// Задача 17. Преобразование контактов vCard в CSV
// Поместите contacts.vcf в текущую папку и выполните:
// dotnet fsi src/vcard_to_csv.fsx

open System
open System.IO
open System.Text

// Если строка начинается с пробела или табуляции, она продолжает предыдущую.
let unfold (lines: seq<string>) =
    seq {
        let current = StringBuilder()
        for line in lines do
            if line.StartsWith(" ") || line.StartsWith("\t") then
                current.Append(line.Substring(1)) |> ignore
            else
                if current.Length > 0 then yield current.ToString()
                current.Clear().Append(line) |> ignore
        if current.Length > 0 then yield current.ToString()
    }

// Ищем разделитель между именем поля и значением.
// Двоеточия внутри параметров в кавычках пропускаем.
let parseField (line: string) =
    let mutable quoted = false
    let mutable i = 0
    while i < line.Length && (quoted || line.[i] <> ':') do
        if line.[i] = '"' then quoted <- not quoted
        i <- i + 1

    if i = line.Length then None
    else
        // Например, item1.TEL;TYPE=CELL превращается в TEL.
        let key = line.Substring(0, i).Split(';').[0]
        let name = key.Substring(key.LastIndexOf('.') + 1).ToUpperInvariant()
        Some (name, line.Substring(i + 1))

// Восстанавливаем экранированные символы vCard за один проход.
let unescape (value: string) =
    let result = StringBuilder()
    let mutable i = 0
    while i < value.Length do
        if value.[i] = '\\' && i + 1 < value.Length then
            i <- i + 1
            match value.[i] with
            | 'n' | 'N' -> result.Append('\n') |> ignore
            | ',' | ';' | '\\' | '"' -> result.Append(value.[i]) |> ignore
            | c -> result.Append('\\').Append(c) |> ignore
        else
            result.Append(value.[i]) |> ignore
        i <- i + 1
    result.ToString()

let csvField (value: string) =
    if value.IndexOfAny([| ','; '"'; '\r'; '\n' |]) >= 0 then
        "\"" + value.Replace("\"", "\"\"") + "\""
    else
        value

let columns = [ "FN"; "TEL"; "EMAIL" ]

let convert lines =
    seq {
        yield "name,phone,email"
        let mutable inside = false
        let mutable fields = Map.empty<string, string>

        for line in unfold lines do
            match parseField line with
            | Some ("BEGIN", value) when value.ToUpperInvariant() = "VCARD" ->
                inside <- true
                fields <- Map.empty
            | Some ("END", value) when inside && value.ToUpperInvariant() = "VCARD" ->
                let row =
                    columns
                    |> List.map (fun key -> Map.tryFind key fields |> Option.defaultValue "" |> csvField)
                    |> String.concat ","
                yield row
                inside <- false
            | Some (key, value) when inside && List.contains key columns ->
                // Берём только первое вхождение, даже если его значение пустое.
                if not (Map.containsKey key fields) then
                    fields <- Map.add key (unescape value) fields
            | _ -> ()
    }

try
    let utf8 = UTF8Encoding(false, true)
    let rows = File.ReadLines("contacts.vcf", utf8) |> convert |> Seq.toArray
    File.WriteAllLines("contacts.csv", rows, utf8)
    printfn "Записано контактов в contacts.csv: %d" (rows.Length - 1)
with
| :? DecoderFallbackException ->
    eprintfn "Проверьте кодировку contacts.vcf. Ожидается UTF-8."
    exit 1
| :? IOException as error ->
    eprintfn "Ошибка работы с файлом: %s" error.Message
    exit 1
| :? UnauthorizedAccessException as error ->
    eprintfn "Нет доступа к файлу: %s" error.Message
    exit 1
