(* Задача 18. Преобразование TSV в таблицу Markdown.
   Положите data.tsv в текущую папку и выполните:
   ocaml src/tsv_to_md.ml *)

(* Сохраняем пустые ячейки, в том числе в конце строки. *)
let split_row line =
  let line =
    if String.ends_with ~suffix:"\r" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  String.split_on_char '\t' line |> Array.of_list

(* Для проверки разрешаем и точку, и запятую. В таблице оставляем исходный текст. *)
let is_number cell =
  let text = String.trim cell |> String.map (function ',' -> '.' | c -> c) in
  match float_of_string_opt text with
  | Some value -> Float.is_finite value
  | None -> false

let add_row buffer cells =
  Buffer.add_char buffer '|';
  Array.iter (fun cell ->
    Buffer.add_char buffer ' ';
    (* Экранируем обратную косую черту и разделитель столбцов. *)
    String.iter (function
      | '\\' -> Buffer.add_string buffer "\\\\"
      | '|' -> Buffer.add_string buffer "\\|"
      | c -> Buffer.add_char buffer c
    ) cell;
    Buffer.add_string buffer " |"
  ) cells;
  Buffer.add_char buffer '\n'

let convert input =
  let first =
    try input_line input
    with End_of_file -> failwith "Файл data.tsv пуст."
  in
  (* Убираем метку UTF-8 BOM, если она есть в начале файла. *)
  let header =
    if String.starts_with ~prefix:"\xEF\xBB\xBF" first then
      split_row (String.sub first 3 (String.length first - 3))
    else split_row first
  in
  let columns = Array.length header in
  let numeric = Array.make columns true in
  let body = Buffer.create 1024 in
  let rec read_rows line_number =
    match input_line input with
    | exception End_of_file -> ()
    | line ->
        let cells = split_row line in
        if Array.length cells <> columns then
          failwith (Printf.sprintf
            "Строка %d: ожидалось столбцов %d, получено %d."
            line_number columns (Array.length cells));
        (* Заголовок в проверке числовых значений не участвует. *)
        Array.iteri (fun i cell ->
          numeric.(i) <- numeric.(i) && is_number cell
        ) cells;
        add_row body cells;
        read_rows (line_number + 1)
  in
  read_rows 2;

  let separator = Array.map (fun numbers_only ->
    if numbers_only && Buffer.length body > 0 then "---:" else "---"
  ) numeric in

  (* Открываем файл результата только после проверки всех строк TSV. *)
  Out_channel.with_open_bin "data.md" (fun output ->
    let top = Buffer.create 128 in
    add_row top header;
    add_row top separator;
    Buffer.output_buffer output top;
    Buffer.output_buffer output body
  )

let () =
  try
    In_channel.with_open_bin "data.tsv" convert;
    print_endline "Таблица сохранена в data.md"
  with
  | Sys_error message | Failure message ->
      prerr_endline ("Ошибка: " ^ message);
      exit 1
