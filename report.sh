#!/bin/bash
# report.sh - формирует отчет об изменениях файлов
# Использование: ./report.sh

echo "ОТЧЕТ ОБ ИЗМЕНЕНИЯХ ФАЙЛОВ"

# Проверяем наличие логов
LOG_DIR="file_logs"
LOG_FILE="$LOG_DIR/changes.log"

if [ ! -f "$LOG_FILE" ]; then
    echo "Ошибка: лог-файл не найден"
    echo "Сначала запустите: ./start.sh папка1 папка2 ..."
    exit 1
fi

echo "Лог-файл: $LOG_FILE"
echo "Всего записей: $(wc -l < "$LOG_FILE")"
echo ""

echo "ОБЩАЯ СТАТИСТИКА"

# Считаем количество изменений
total_changes=$(wc -l < "$LOG_FILE")
new_files=$(grep -c "НОВЫЙ" "$LOG_FILE")
changed_files=$(grep -c "ИЗМЕНЕН" "$LOG_FILE")

echo "Всего изменений: $total_changes"
echo "Новых файлов: $new_files"
echo "Изменений файлов: $changed_files"
echo ""

echo "ИЗМЕНЕНИЯ ПО ПАПКАМ"

# Получаем все папки из лога
grep "|" "$LOG_FILE" | cut -d'|' -f2 | while read line; do
    # Получаем путь к файлу (второе поле после удаления пробелов)
    file=$(echo "$line" | xargs)
    dirname "$file"
done | sort -u | while read folder; do
    # Считаем изменения в этой папке
    count=$(grep "$folder" "$LOG_FILE" | wc -l)
    if [ "$count" -gt 0 ]; then
        echo "$folder: $count изменений"
    fi
done

echo ""


echo "САМЫЕ АКТИВНЫЕ ФАЙЛЫ (топ-5)"

# Получаем имена файлов и считаем изменения
grep "|" "$LOG_FILE" | cut -d'|' -f2 | sed 's/^ *//;s/ *$//' | sort | uniq -c | sort -rn | head -5 | while read count file; do
    filename=$(basename "$file")
    folder=$(dirname "$file")
    echo "$filename ($folder): $count раз"
done

echo ""

echo "ИЗМЕНЕНИЯ ПО ДНЯМ"

# Группируем по дате
cut -d'|' -f1 "$LOG_FILE" | cut -d' ' -f1 | sort | uniq -c | while read count date; do
    echo "$date: $count изменений"
done

echo ""

# 5. ПОСЛЕДНИЕ ИЗМЕНЕНИЯ
echo "ПОСЛЕДНИЕ 10 ИЗМЕНЕНИЙ"

tail -10 "$LOG_FILE" | while read line; do
    # Разбираем строку лога
    date=$(echo "$line" | cut -d'|' -f1)
    file=$(echo "$line" | cut -d'|' -f2)
    change=$(echo "$line" | cut -d'|' -f3)
    old_size=$(echo "$line" | cut -d'|' -f4)
    new_size=$(echo "$line" | cut -d'|' -f5)
    
    # Берем только имя файла для краткости
    filename=$(basename "$file")
    
    # Считаем разницу
    diff=$((new_size - old_size))
    
    if [ "$change" = "НОВЫЙ" ]; then
        echo "$date: НОВЫЙ $filename (+$new_size байт)"
    else
        if [ "$diff" -gt 0 ]; then
            echo "$date: ИЗМЕНЕН $filename (+$diff байт)"
        elif [ "$diff" -lt 0 ]; then
            echo "$date: ИЗМЕНЕН $filename ($diff байт)"
        else
            echo "$date: ИЗМЕНЕН $filename (размер не изменился)"
        fi
    fi
done

echo ""
echo "САМЫЕ БОЛЬШИЕ ИЗМЕНЕНИЯ"

# Ищем самые большие изменения размера
grep "ИЗМЕНЕН" "$LOG_FILE" | while read line; do
    file=$(echo "$line" | cut -d'|' -f2 | xargs)
    old_size=$(echo "$line" | cut -d'|' -f4 | xargs)
    new_size=$(echo "$line" | cut -d'|' -f5 | xargs)
    
    diff=$((new_size - old_size))
    # Берем абсолютное значение для сортировки
    abs_diff=${diff#-}  # Убираем минус если есть
    
    echo "$abs_diff:$diff:$file:$old_size:$new_size"
done | sort -rn -t: -k1 | head -10 | while IFS=':' read abs_diff diff file old_size new_size; do
    filename=$(basename "$file")
    if [ "$diff" -gt 0 ]; then
        echo "$filename: +$diff байт (было $old_size, стало $new_size)"
    else
        echo "$filename: $diff байт (было $old_size, стало $new_size)"
    fi
done

echo ""
echo "Лог: $LOG_FILE"
echo "Для очистки логов: rm -rf $LOG_DIR"