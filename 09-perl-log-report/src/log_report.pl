#!/usr/bin/env perl
# Задача 9. Анализ лог-файла
# Запуск: perl src/log_report.pl server.log

use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use Cwd qw(abs_path);
use Encode qw(decode FB_CROAK);
use IO::Handle;

# Проверяем число дней в месяце с учётом високосных лет.
sub valid_date {
    my ($year, $month, $day) = split /-/, shift;
    return 0 if $year == 0 || $month < 1 || $month > 12;

    my @days = (0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
    $days[2] = 29 if $year % 400 == 0 || ($year % 4 == 0 && $year % 100 != 0);
    return $day >= 1 && $day <= $days[$month];
}

@ARGV == 1 or die "Запуск: perl src/log_report.pl <путь к лог-файлу>\n";
my $path = $ARGV[0];
my $output = 'report.txt';

open my $log, '<:raw', $path or die "Не удалось открыть лог-файл: $!\n";
-f $log or die "Укажите путь к обычному файлу.\n";

# Не перезаписываем исходный лог, если он сам является файлом отчёта.
if (-e $output) {
    my ($dev, $ino) = stat $log;
    my ($out_dev, $out_ino) = stat $output;
    # На некоторых системах stat не возвращает номер файла.
    my $same = $ino && $out_ino
        ? ($dev == $out_dev && $ino == $out_ino)
        : (abs_path($path) eq abs_path($output));
    die "Лог-файл и файл отчёта совпадают.\n" if $same;
}

my ($parsed, $skipped) = (0, 0);
my ($first, $last);
my (%levels, %messages);
my (@level_order, @message_order);

# Читаем по одной строке. Ошибка кодировки портит только текущую запись.
while (my $raw = <$log>) {
    my $line = eval { decode('UTF-8', $raw, FB_CROAK) };
    if (!defined $line) {
        ++$skipped;
        next;
    }
    $line =~ s/^\x{FEFF}// if $. == 1;
    $line =~ s/\r?\n\z//;

    my ($date, $time, $level, $message) = $line =~ m{
        \A ([0-9]{4}-[0-9]{2}-[0-9]{2}) \h+
        ((?:[01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]) \h+
        \[ (\p{Lu}[\p{Lu}0-9_-]*) \] \h+
        (\S.*) \z
    }x;

    if (!defined $date || !valid_date($date)) {
        ++$skipped;
        next;
    }

    ++$parsed;
    push @level_order, $level unless exists $levels{$level};
    push @message_order, $message unless exists $messages{$message};
    ++$levels{$level};
    ++$messages{$message};

    # Формат даты позволяет сравнивать метки времени как строки.
    my $stamp = "$date $time";
    $first = $stamp if !defined $first || $stamp lt $first;
    $last  = $stamp if !defined $last  || $stamp gt $last;
}
die "Ошибка чтения лог-файла.\n" if $log->error;
close $log or die "Ошибка закрытия лог-файла: $!\n";

my $report = "Строк разобрано: $parsed, пропущено: $skipped\n";
for my $level (@level_order) {
    $report .= "$level: $levels{$level}\n";
}

if ($parsed) {
    # При равной частоте выбираем первое сообщение в файле.
    my $best = $message_order[0];
    for my $message (@message_order) {
        $best = $message if $messages{$message} > $messages{$best};
    }
    $report .= "Период: $first — $last\n";
    $report .= "Самое частое сообщение: «$best» ($messages{$best})\n";
} else {
    $report .= "Нет корректных записей.\n";
}

# Выводим один и тот же отчёт в файл и в консоль.
open my $out, '>', $output or die "Не удалось создать $output: $!\n";
print {$out} $report or die "Ошибка записи в $output: $!\n";
close $out or die "Не удалось сохранить $output: $!\n";
print $report;
