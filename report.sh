#!/bin/bash
# report.sh - показывает изменения в файлах

LOG_FILE="file_monitor_logs/all_files.log"

# Проверяем существование лога
if [ ! -f "$LOG_FILE" ]; then
    echo "Лог-файл не найден: $LOG_FILE"
    echo "Сначала запустите start.sh"
    exit 1
fi

echo "ОТЧЕТ ОБ ИЗМЕНЕНИЯХ ФАЙЛОВ"
echo "Лог-файл: $LOG_FILE"
echo "Всего записей: $(wc -l < "$LOG_FILE")"
echo ""

# Группируем по папкам
echo "ИЗМЕНЕНИЯ ПО ПАПКАМ:"

# Получаем список папок из лога
folders=$(awk '{print $3}' "$LOG_FILE" | xargs dirname | sort -u)

for folder in $folders; do
    echo ""
    echo "Папка: $folder"
    
    # Получаем файлы этой папки
    grep "$folder" "$LOG_FILE" | while read line; do
        # Разбираем строку
        date=$(echo "$line" | awk '{print $1}')
        time=$(echo "$line" | awk '{print $2}')
        file=$(echo "$line" | awk '{print $3}')
        size=$(echo "$line" | awk '{print $4}')
        info=$(echo "$line" | cut -d' ' -f5-)
        
        # Получаем только имя файла
        filename=$(basename "$file")
        
        # Форматируем вывод
        printf "  %s %-20s %-10s %s\n" "$date" "$filename" "$size байт" "$info"
    done
done

echo ""
echo "ПОДРОБНАЯ СТАТИСТИКА:"

# Считаем статистику
echo "Количество изменений по файлам:"
awk '{print $3}' "$LOG_FILE" | sort | uniq -c | sort -rn | head -10 | while read count file; do
    echo "  $file: $count раз(а)"
done

echo ""
echo "Изменения за последние дни:"
awk '{print $1}' "$LOG_FILE" | sort | uniq -c | sort -rn | while read count date; do
    echo "  $date: $count изменений"
done

echo ""
echo "Самые большие изменения:"
# Ищем строки с указанием разницы в скобках
grep '(' "$LOG_FILE" | while read line; do
    file=$(echo "$line" | awk '{print $3}')
    diff=$(echo "$line" | grep -o '([^)]*)' | tr -d '()')
    echo "  $file: $diff"
done | head -10
