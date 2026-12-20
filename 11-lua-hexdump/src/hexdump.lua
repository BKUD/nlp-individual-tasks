-- Задача 11. Шестнадцатеричный дамп файла
-- lua src/hexdump.lua data.bin
-- lua src/hexdump.lua data.bin -o dump.txt

local function fail(message)
    io.stderr:write(message, "\n")
    os.exit(1)
end

-- В строке 16 байт: 8 пар по 4 цифры и 7 пробелов между ними.
local function formatLine(offset, block)
    local hex, ascii = {}, {}

    for i = 1, #block do
        local byte = string.byte(block, i)
        if i > 1 and i % 2 == 1 then
            hex[#hex + 1] = " "
        end
        hex[#hex + 1] = string.format("%02x", byte)

        -- Печатные символы ASCII занимают диапазон от пробела до тильды.
        ascii[i] = (byte >= 32 and byte <= 126) and string.char(byte) or "."
    end

    -- Ширина 39 сохраняет положение ASCII даже в неполной строке.
    return string.format("%08x: %-39s  %s\n", offset, table.concat(hex), table.concat(ascii))
end

local function parseArgs(args)
    if #args == 1 and args[1] ~= "-o" then
        return args[1]
    elseif (#args == 2 or #args == 3) and args[2] == "-o" then
        return args[1], args[3] or "dump.txt"
    elseif #args == 3 and args[1] == "-o" then
        return args[3], args[2]
    end
    fail("Запуск: lua hexdump.lua <файл> [-o [файл_дампа]]")
end

-- Учитываем запись одного пути как data.bin и ./data.bin.
local function pathKey(path)
    if package.config:sub(1, 1) == "\\" then
        path = path:gsub("\\", "/"):lower()
    end
    return ("/" .. path):gsub("/%./", "/")
end

local inputPath, outputPath = parseArgs(arg)
if outputPath and pathKey(inputPath) == pathKey(outputPath) then
    fail("Для дампа укажите другой файл.")
end

local input, err = io.open(inputPath, "rb")
if not input then
    fail("Не удалось открыть входной файл: " .. err)
end

local output
if outputPath then
    output, err = io.open(outputPath, "w")
    if not output then
        input:close()
        fail("Не удалось создать файл дампа: " .. err)
    end
end

-- Читаем по одной строке дампа, не загружая весь файл в память.
local offset = 0
while true do
    local block, readError = input:read(16)
    if readError then
        fail("Ошибка чтения: " .. readError)
    end
    if not block then
        break
    end

    local line = formatLine(offset, block)
    if not io.stdout:write(line) then
        fail("Ошибка вывода в консоль.")
    end
    if output and not output:write(line) then
        fail("Ошибка записи дампа.")
    end
    offset = offset + #block
end

input:close()
if output and not output:close() then
    fail("Не удалось сохранить файл дампа.")
end
