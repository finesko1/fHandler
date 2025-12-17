#!/bin/bash
# start.sh - отслеживает файлы в указанных папках

# Проверяем аргументы
if [ $# -eq 0 ]; then
    echo "Использование: $0 <папка1> <папка2> ..."
    echo "Пример: $0 /Proj /newProj"
    exit 1
fi

# Показываем проверяемые папки
echo "Проверяем папки: $(printf "%s, " "$@" | sed 's/, $//')"

# Создаем папку для логов
LOG_DIR="file_monitor_logs"
LOG_FILE="$LOG_DIR/all_files.log"
STATE_FILE="$LOG_DIR/state.txt"
mkdir -p "$LOG_DIR"

echo "Логи будут в: $LOG_DIR"
echo "Файл логов: $LOG_FILE"

# Функция получения размера в байтах
get_size() {
    local file="$1"
    stat -c %s "$file" 2>/dev/null || wc -c < "$file"
}

# Функция проверки изменений
check_changes() {
    local file="$1"
    local current_size="$2"
    
    # Ищем предыдущий размер в state.txt
    if [ -f "$STATE_FILE" ]; then
        old_size=$(grep "^$file|" "$STATE_FILE" | cut -d'|' -f2)
        if [ -n "$old_size" ]; then
            if [ "$old_size" != "$current_size" ]; then
                # Размер изменился
                diff=$((current_size - old_size))
                echo "ИЗМЕНЕН: $file (было: $old_size, стало: $current_size, разница: $diff)"
                return 1  # Изменен
            else
                return 0  # Не изменился
            fi
        else
            # Файл новый
            echo "НОВЫЙ: $file (размер: $current_size)"
            return 2  # Новый
        fi
    else
        # Первый запуск - все файлы новые
        echo "НОВЫЙ: $file (размер: $current_size)"
        return 2
    fi
}

# Основной цикл
TOTAL_FILES=0
CHANGED_FILES=0
CURRENT_DATE=$(date "+%d-%m-%Y %H:%M:%S")

echo "Начало проверки: $CURRENT_DATE"
echo ""

# Временный файл для нового состояния
TEMP_STATE="${STATE_FILE}.tmp"

for folder in "$@"; do
    if [ -d "$folder" ]; then
        echo "Папка: $folder"
        
        # Ищем все файлы в папке
        while IFS= read -r file; do
            TOTAL_FILES=$((TOTAL_FILES + 1))
            
            # Получаем размер
            size=$(get_size "$file")
            
            # Проверяем изменения
            check_changes "$file" "$size"
            change_status=$?
            
            # Сохраняем в лог в зависимости от статуса
            case $change_status in
                1)  # Изменен
                    CHANGED_FILES=$((CHANGED_FILES + 1))
                    diff=$((size - old_size))
                    echo "$CURRENT_DATE $file $size ($diff)" >> "$LOG_FILE"
                    ;;
                2)  # Новый
                    CHANGED_FILES=$((CHANGED_FILES + 1))
                    echo "$CURRENT_DATE $file $size (НОВЫЙ)" >> "$LOG_FILE"
                    ;;
            esac
            
            # Сохраняем текущее состояние
            echo "$file|$size" >> "$TEMP_STATE"
            
        done < <(find "$folder" -type f 2>/dev/null)
        
    else
        echo "ОШИБКА: Папка '$folder' не существует!"
    fi
done

# Обновляем файл состояния
if [ -f "$TEMP_STATE" ]; then
    mv "$TEMP_STATE" "$STATE_FILE"
fi

echo ""
echo "Проверка завершена!"
echo "Всего файлов: $TOTAL_FILES"
echo "Изменено/новых: $CHANGED_FILES"
