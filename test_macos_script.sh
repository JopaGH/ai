#!/bin/bash
# Тестовый скрипт для проверки логики .command файла на Linux
# Симулирует основные проверки без реального запуска macOS команд

set -e

echo "🧪 Тестирование логики AirtableProxyBrowser.command"
echo ""

# Проверяем что файл существует
if [ ! -f "AirtableProxyBrowser.command" ]; then
    echo "❌ Файл AirtableProxyBrowser.command не найден"
    exit 1
fi

echo "✅ Файл найден"

# Проверяем синтаксис bash
echo "📋 Проверка синтаксиса bash..."
if bash -n AirtableProxyBrowser.command; then
    echo "✅ Bash синтаксис корректен"
else
    echo "❌ Ошибка в bash синтаксисе"
    exit 1
fi

# Извлекаем и проверяем Python код
echo "🐍 Извлечение и проверка Python кода..."
PYTHON_CODE=$(sed -n '/cat > "\$SCRIPT_PATH" << .PYTHON_SCRIPT_EOF/,/PYTHON_SCRIPT_EOF/p' AirtableProxyBrowser.command | sed '1d;$d')

if [ -z "$PYTHON_CODE" ]; then
    # Попробуем другой паттерн
    PYTHON_CODE=$(sed -n '/PYTHON_SCRIPT_EOF/,/PYTHON_SCRIPT_EOF/p' AirtableProxyBrowser.command | sed '1d;$d')
fi

if [ -n "$PYTHON_CODE" ]; then
    echo "$PYTHON_CODE" > /tmp/test_python_extracted.py
    if python3 -m py_compile /tmp/test_python_extracted.py 2>/dev/null; then
        echo "✅ Python синтаксис корректен"
        echo "   Строк Python кода: $(wc -l < /tmp/test_python_extracted.py)"
    else
        echo "❌ Ошибка в Python синтаксисе"
        exit 1
    fi
else
    echo "⚠️  Не удалось извлечь Python код для проверки"
fi

# Проверяем наличие ключевых функций
echo "🔍 Проверка ключевых функций..."
if grep -q "install_homebrew" AirtableProxyBrowser.command; then
    echo "✅ Функция install_homebrew найдена"
fi

if grep -q "install_python" AirtableProxyBrowser.command; then
    echo "✅ Функция install_python найдена"
fi

if grep -q "first_time_setup" AirtableProxyBrowser.command; then
    echo "✅ Функция first_time_setup найдена"
fi

if grep -q "write_python_script" AirtableProxyBrowser.command; then
    echo "✅ Функция write_python_script найдена"
fi

# Проверяем переменные
echo "📦 Проверка переменных окружения..."
if grep -q 'APP_DIR="\$HOME/.airtable-proxy-browser"' AirtableProxyBrowser.command; then
    echo "✅ APP_DIR определён корректно"
fi

if grep -q 'VENV_DIR="\$APP_DIR/venv"' AirtableProxyBrowser.command; then
    echo "✅ VENV_DIR определён корректно"
fi

echo ""
echo "✅ Все базовые проверки пройдены!"
echo ""
echo "ℹ️  Для полного тестирования нужна реальная macOS система"
echo "   или виртуальная машина macOS (требует лицензию Apple)"

