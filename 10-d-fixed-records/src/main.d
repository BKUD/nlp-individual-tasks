// Задача 10. Файл записей фиксированной длины
// Сборка: ldc2 src/main.d -of=employees
// Запуск: ./employees

import std.stdio;
import std.conv : to, ConvException;
import std.file : exists;
import std.math : isFinite;
import std.string : strip, indexOf;

enum fileName = "employees.dat";

struct Employee
{
    int id;
    char[20] name = 0;  // Неиспользованные байты заполняем нулями.
    double salary;
}

// Проверяем расположение полей и размер записи при компиляции.
static assert(Employee.id.offsetof == 0);
static assert(Employee.name.offsetof == 4);
static assert(Employee.salary.offsetof == 24);
static assert(Employee.sizeof == 32);

class EndOfInput : Exception
{
    this() { super("Ввод завершён."); }
}

string ask(string prompt)
{
    writeln(prompt);
    auto line = readln();
    if (line.length == 0)
        throw new EndOfInput();
    return strip(line);
}

// Сначала собираем все поля в памяти. При ошибке файл не изменяется.
bool inputEmployee(out Employee employee)
{
    employee.id = to!int(ask("ID:"));
    auto name = ask("Имя (до 20 байт в UTF-8):");
    if (name.length == 0 || name.length > employee.name.length || name.indexOf('\0') >= 0)
    {
        writeln("Имя должно занимать от 1 до 20 байт.");
        return false;
    }
    employee.name[0 .. name.length] = name[];

    employee.salary = to!double(ask("Зарплата:"));
    if (!isFinite(employee.salary))
    {
        writeln("Зарплата должна быть конечным числом.");
        return false;
    }
    return true;
}

// Номер записи начинается с нуля и не зависит от ID сотрудника.
void showEmployee(ref File file, ulong number)
{
    file.seek(cast(long)(number * Employee.sizeof));
    Employee[1] buffer;
    if (file.rawRead(buffer[]).length != 1)
        throw new Exception("Не удалось прочитать запись.");

    auto employee = buffer[0];
    auto end = employee.name[].indexOf('\0');
    auto name = end < 0 ? employee.name[] : employee.name[0 .. end];
    writefln("#%d: id=%d, name=%s, salary=%.2f", number, employee.id, name, employee.salary);
}

void saveEmployee(ref File file, ulong number, Employee employee)
{
    file.seek(cast(long)(number * Employee.sizeof));
    file.rawWrite([employee]);
    file.flush();
}

void menu(ref File file)
{
    if (file.size % Employee.sizeof != 0)
        throw new Exception("Размер файла не кратен 32 байтам. Проверьте employees.dat.");

    ulong count = file.size / Employee.sizeof;
    while (true)
    {
        auto command = ask("\n1 — добавить   2 — показать   3 — изменить   4 — список   0 — выход");
        try
        {
            switch (command)
            {
                case "0":
                    return;

                case "1":
                    Employee added;
                    if (inputEmployee(added))
                    {
                        saveEmployee(file, count, added);
                        writefln("Добавлена запись #%d.", count);
                        ++count;
                    }
                    break;

                case "2":
                case "3":
                    auto number = to!long(ask("Номер записи (с нуля):"));
                    if (number < 0 || cast(ulong)number >= count)
                    {
                        writeln("Записи с таким номером нет");
                        break;
                    }
                    if (command == "2")
                        showEmployee(file, number);
                    else
                    {
                        Employee updated;
                        if (inputEmployee(updated))
                        {
                            saveEmployee(file, number, updated);
                            writeln("Запись изменена.");
                        }
                    }
                    break;

                case "4":
                    if (count == 0)
                        writeln("Список пуст.");
                    foreach (number; 0 .. count)
                        showEmployee(file, number);
                    break;

                default:
                    writeln("Выберите команду от 0 до 4.");
            }
        }
        catch (ConvException e)
        {
            writeln("Некорректное число. Операция отменена.");
        }
    }
}

int main()
{
    try
    {
        // Существующий файл открываем без очистки и с возможностью перезаписи.
        auto file = File(fileName, exists(fileName) ? "r+b" : "w+b");
        menu(file);
        file.close();
    }
    catch (EndOfInput e)
    {
        return 0;
    }
    catch (Exception e)
    {
        stderr.writeln("Ошибка: ", e.msg);
        return 1;
    }
    return 0;
}
