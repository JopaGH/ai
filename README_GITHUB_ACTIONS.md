# GitHub Actions для тестирования macOS версии

## 🚀 Быстрый старт

1. **Создай репозиторий на GitHub** (если ещё нет)
2. **Закоммить файлы:**
   ```bash
   git init
   git add AirtableProxyBrowser.command
   git add .github/workflows/
   git commit -m "Add macOS Airtable Proxy Browser"
   git remote add origin https://github.com/твой-username/твой-репозиторий.git
   git push -u origin main
   ```

3. **Проверь Actions:**
   - Зайди на GitHub → вкладка **Actions**
   - Workflow запустится автоматически
   - Через 2-3 минуты увидишь результат

## 📋 Что тестируется

### Основной workflow (`test-macos.yml`):
- ✅ Синтаксис bash
- ✅ Синтаксис Python кода
- ✅ Структура скрипта (все функции)
- ✅ Логика установки (dry-run)
- ⏱️ **Время: ~2-3 минуты**

### Полный тест (`full-test-macos.yml`):
- ✅ Всё из основного теста
- ✅ Реальная установка зависимостей
- ✅ Проверка что всё работает
- ⏱️ **Время: ~5-10 минут** (запускается вручную)

## 🎯 Как запустить

### Автоматически:
- При каждом push файла `AirtableProxyBrowser.command`
- При создании Pull Request

### Вручную:
1. GitHub → Actions
2. Выбери workflow
3. Нажми **Run workflow**

## ✅ Результат

Если все тесты зелёные ✅ — файл готов к использованию!

Если есть ошибки ❌ — GitHub покажет что именно не так.

## 💡 Советы

- **Бесплатно** для публичных репозиториев
- **2000 минут/месяц** для приватных (обычно хватает)
- Тесты запускаются на **реальном macOS** (macos-latest)

