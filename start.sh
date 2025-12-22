#!/bin/bash
# start.sh - отслеживает изменения в указанных папках
# Использование: ./start.sh папка1 папка2 папка3 ...

echo "Мониторинг изменений файлов"

# Проверяем аргументы
if [ $# -eq 0 ]; then
    echo "Ошибка: укажите папки для отслеживания"
    echo "Пример: ./start.sh /Proj /newProj"
    exit 1
fi

# Создаем папку для логов
LOG_DIR="file_logs"
mkdir -p "$LOG_DIR"

# Файлы для хранения данных
LOG_FILE="$LOG_DIR/changes.log"
STATE_FILE="$LOG_DIR/file_sizes.txt"

echo "Логи: $LOG_DIR/"
echo "Отслеживаемые папки: $@"
echo ""

# Функция получает размер файла
get_file_size() {
    wc -c < "$1" 2>/dev/null || echo "0"
}

# Функция записывает изменение в лог
log_change() {
    local date=$(date "+%Y-%m-%d %H:%M:%S")
    local file="$1"
    local change="$2"
    local old_size="$3"
    local new_size="$4"
    
    echo "$date | $file | $change | $old_size | $new_size" >> "$LOG_FILE"
    echo "[$date] $change: $file ($old_size -> $new_size байт)"
}

# Первый запуск - запоминаем размеры всех файлов
if [ ! -f "$STATE_FILE" ]; then
    echo "Первый запуск. Сохраняю размеры файлов..."
    
    for folder in "$@"; do
        if [ -d "$folder" ]; then
            # Ищем все файлы в папке
            find "$folder" -type f | while read file; do
                size=$(get_file_size "$file")
                echo "$file:$size" >> "$STATE_FILE"
            done
        else
            echo "Внимание: папка '$folder' не существует!"
        fi
    done
    
    echo "Готово! Отслеживание изменений..."
    echo ""
fi

# Бесконечный цикл отслеживания
echo "Нажмите Ctrl+C для остановки"

while true; do
    # Временный файл для новых размеров
    TEMP_FILE="${STATE_FILE}.new"
    
    # Проверяем каждую папку
    for folder in "$@"; do
        if [ -d "$folder" ]; then
            # Ищем все файлы в папке
            find "$folder" -type f 2>/dev/null | while read file; do
                # Получаем текущий размер
                current_size=$(get_file_size "$file")
                
                # Ищем старый размер
                old_line=$(grep "^$file:" "$STATE_FILE" 2>/dev/null)
                
                if [ -n "$old_line" ]; then
                    # Файл уже был
                    old_size=$(echo "$old_line" | cut -d: -f2)
                    
                    if [ "$current_size" != "$old_size" ]; then
                        # Размер изменился
                        log_change "$file" "ИЗМЕНЕН" "$old_size" "$current_size"
                    fi
                else
                    # Новый файл
                    log_change "$file" "НОВЫЙ" "0" "$current_size"
                fi
                
                # Сохраняем новый размер
                echo "$file:$current_size" >> "$TEMP_FILE"
            done
        fi
    done
    
    # Обновляем файл с размерами
    mv "$TEMP_FILE" "$STATE_FILE"
    
    # Ждем 30 секунд перед следующей проверкой
    sleep 30
done