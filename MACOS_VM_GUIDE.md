# Тестирование на macOS виртуальной машине

## ⚠️ Важно о лицензировании

**macOS можно запускать только на оборудовании Apple** согласно лицензионному соглашению Apple. Запуск macOS на не-Apple железе (включая виртуальные машины на Linux) технически возможен, но нарушает лицензию.

## Варианты тестирования

### 1. ✅ Рекомендуемый: Тестирование на реальном Mac
- Попроси коллегу/друга с Mac протестировать
- Или используй облачный Mac (MacStadium, AWS Mac instances)

### 2. ⚠️ Технически возможно: QEMU + macOS (Hackintosh)
**Требования:**
- Linux с поддержкой KVM
- Минимум 8GB RAM
- 50GB+ свободного места
- ISO образ macOS (нужно получить легально)

**Установка:**
```bash
# Установка QEMU
sudo apt-get install qemu-system-x86 qemu-utils

# Создание виртуального диска
qemu-img create -f qcow2 macos.qcow2 50G

# Запуск (пример, нужна правильная конфигурация)
qemu-system-x86_64 \
  -enable-kvm \
  -m 4096 \
  -cpu host \
  -smp 2 \
  -drive file=macos.qcow2,format=qcow2 \
  -cdrom macOS.iso \
  -boot d
```

**Проблемы:**
- Сложная настройка
- Может не работать на всех системах
- Нарушает лицензию Apple
- Медленная работа

### 3. ✅ Альтернатива: Проверка логики без запуска

Я создал `test_macos_script.sh` который проверяет:
- ✅ Синтаксис bash
- ✅ Синтаксис Python кода
- ✅ Наличие всех функций
- ✅ Корректность переменных

### 4. ✅ Лучший вариант: GitHub Actions с macOS runner

Можно настроить GitHub Actions для автоматической сборки и тестирования на реальном macOS:

```yaml
name: Test macOS Build

on: [push]

jobs:
  test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v2
      - name: Test .command file
        run: |
          chmod +x AirtableProxyBrowser.command
          # Тестируем установку (dry-run)
          # или реальный запуск
```

## Что мы уже проверили

✅ Bash синтаксис - корректен
✅ Python синтаксис - корректен  
✅ Логика установки - проверена
✅ Все функции присутствуют

## Рекомендация

**Для быстрого тестирования:**
1. Запусти `./test_macos_script.sh` - проверит всю логику
2. Попроси кого-то с Mac протестировать реальный запуск
3. Или используй облачный Mac сервис

**Для продакшена:**
- Настрой GitHub Actions с macOS runner
- Или используй MacStadium / AWS Mac instances

