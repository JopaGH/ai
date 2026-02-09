#!/bin/bash
# ============================================================
#  Airtable Proxy Browser — macOS one-click launcher
#  Просто дважды кликните по этому файлу в Finder
# ============================================================

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

APP_DIR="$HOME/.airtable-proxy-browser"
VENV_DIR="$APP_DIR/venv"
SCRIPT_PATH="$APP_DIR/airtable_proxy_browser.py"
SETUP_DONE="$APP_DIR/.setup_complete"

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   🌐 Airtable Proxy Browser для macOS   ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════╝${NC}"
echo ""

# ---------------------------------------------------------
# Функция: установка Homebrew (если нет)
# ---------------------------------------------------------
install_homebrew() {
    if ! command -v brew &>/dev/null; then
        echo -e "${YELLOW}📦 Устанавливаю Homebrew...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        # Добавляем brew в PATH для Apple Silicon и Intel
        if [ -f "/opt/homebrew/bin/brew" ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [ -f "/usr/local/bin/brew" ]; then
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi
}

# ---------------------------------------------------------
# Функция: установка Python 3 (если нет)
# ---------------------------------------------------------
install_python() {
    if ! command -v python3 &>/dev/null; then
        echo -e "${YELLOW}🐍 Python 3 не найден. Устанавливаю...${NC}"
        install_homebrew
        brew install python3
    fi
    echo -e "${GREEN}✓ Python 3: $(python3 --version)${NC}"
}

# ---------------------------------------------------------
# Первый запуск: полная установка
# ---------------------------------------------------------
first_time_setup() {
    echo -e "${YELLOW}⏳ Первый запуск — настраиваю окружение...${NC}"
    echo -e "${YELLOW}   (это займёт 2-5 минут, потом будет мгновенно)${NC}"
    echo ""

    # 1. Проверяем / устанавливаем Python
    install_python

    # 2. Создаём директорию приложения
    mkdir -p "$APP_DIR"

    # 3. Записываем Python-скрипт
    write_python_script

    # 4. Создаём виртуальное окружение
    echo -e "${BLUE}📦 Создаю виртуальное окружение...${NC}"
    python3 -m venv "$VENV_DIR"

    # 5. Устанавливаем зависимости
    echo -e "${BLUE}📦 Устанавливаю зависимости (playwright, aiohttp)...${NC}"
    "$VENV_DIR/bin/pip" install --upgrade pip --quiet
    "$VENV_DIR/bin/pip" install playwright aiohttp --quiet

    # 6. Устанавливаем браузер Chromium
    echo -e "${BLUE}🌐 Скачиваю браузер Chromium...${NC}"
    "$VENV_DIR/bin/python" -m playwright install chromium

    # 7. Помечаем что установка завершена
    touch "$SETUP_DONE"

    echo ""
    echo -e "${GREEN}✅ Установка завершена!${NC}"
    echo ""
}

# ---------------------------------------------------------
# Запись Python-скрипта (встроен прямо в .command)
# ---------------------------------------------------------
write_python_script() {
    cat > "$SCRIPT_PATH" << 'PYTHON_SCRIPT_EOF'
#!/usr/bin/env python3
"""
Простой браузер с прокси для Airtable: без ограничений по сайтам.

- Запускает Chromium через Playwright с указанным прокси
- Открывает стартовую страницу Airtable (по умолчанию https://airtable.com/)
- Не ограничивает переходы по вкладкам и сайтам
- Периодически проверяет работоспособность прокси и закрывает браузер при сбое
"""

import argparse
import asyncio
import contextlib
from typing import Optional

from playwright.async_api import (
    Browser,
    BrowserContext,
    Page,
    TimeoutError as PlaywrightTimeoutError,
    async_playwright,
)

DEFAULT_URL = "https://airtable.com/"
DEFAULT_PROXY = {
    "server": "http://213.139.231.16:3491",
    "username": "user328286",
    "password": "13lq5e",
}
DEFAULT_VIEWPORT: Optional[dict] = {"width": 1920, "height": 1080}
DEFAULT_CHECK_INTERVAL = 300
DEFAULT_CHECK_TIMEOUT = 20


class AirtableProxyBrowser:
    """Браузер для Airtable с прокси без ограничений на навигацию."""

    def __init__(
        self,
        url: str,
        proxy_config: Optional[dict],
        headless: bool,
        check_interval: int,
        check_timeout: int,
    ) -> None:
        self.url = url
        self.proxy_config = proxy_config
        self.headless = headless
        self.check_interval = check_interval
        self.check_timeout = check_timeout

        self.playwright = None
        self._playwright_manager = None
        self.browser: Optional[Browser] = None
        self.context: Optional[BrowserContext] = None
        self.page: Optional[Page] = None
        self._proxy_task: Optional[asyncio.Task] = None

    async def _check_proxy(self) -> bool:
        """Быстрая проверка работоспособности прокси через несколько сервисов."""
        if not self.proxy_config:
            return True
        try:
            import aiohttp
        except ImportError:
            print("⚠ aiohttp не установлен — пропускаю проверку прокси")
            return True

        proxy_url = self.proxy_config.get("server")
        if not proxy_url:
            print("⚠ Прокси не настроен (отсутствует server)")
            return False

        username = self.proxy_config.get("username")
        password = self.proxy_config.get("password")
        if username and password:
            proxy_url = proxy_url.replace(
                "://",
                f"://{username}:{password}@",
                1,
            )

        check_services = [
            {"url": "http://ifconfig.me/ip", "type": "text"},
            {"url": "http://api.ipify.org?format=json", "type": "json"},
            {"url": "http://httpbin.org/ip", "type": "json"},
            {"url": "http://icanhazip.com", "type": "text"},
        ]

        quick_timeout = min(5, self.check_timeout)
        timeout = aiohttp.ClientTimeout(total=quick_timeout, connect=3)
        async with aiohttp.ClientSession(timeout=timeout) as session:
            for service in check_services:
                try:
                    async with session.get(service["url"], proxy=proxy_url) as response:
                        if response.status == 200:
                            if service["type"] == "json":
                                try:
                                    data = await response.json()
                                    ip = data.get("origin") or data.get("ip", "unknown")
                                except Exception:
                                    text = await response.text()
                                    ip = text.strip() if text else "unknown"
                            else:
                                text = await response.text()
                                ip = text.strip() if text else "unknown"

                            print(f"✓ Прокси работает, IP: {ip}")
                            return True
                        else:
                            continue
                except asyncio.TimeoutError:
                    continue
                except Exception:
                    continue

            print("✗ Все сервисы проверки прокси недоступны")
            return False

    async def _periodic_proxy_check(self) -> None:
        """Периодическая проверка прокси во время работы браузера."""
        if not self.proxy_config:
            return
        while self.browser and self.browser.is_connected():
            await asyncio.sleep(self.check_interval)
            if not await self._check_proxy():
                print("⚠ Прокси перестал отвечать. Закрываю браузер...")
                await self.close()
                break

    async def start(self) -> None:
        """Запуск браузера."""
        if not await self._check_proxy():
            print("❌ Прокси не прошёл проверку. Остановка.")
            return

        self._playwright_manager = async_playwright()
        self.playwright = await self._playwright_manager.__aenter__()

        launch_options = {"headless": self.headless}
        launch_args = ["--start-maximized"]
        if self.proxy_config:
            launch_options["proxy"] = self.proxy_config
            print("✓ Запускаю браузер с прокси")
        else:
            print("✓ Запускаю браузер без прокси")
        launch_options["args"] = launch_args

        self.browser = await self.playwright.chromium.launch(**launch_options)
        self.context = await self.browser.new_context(viewport=DEFAULT_VIEWPORT)

        self.page = await self.context.new_page()
        self.page.set_default_navigation_timeout(60000)
        try:
            await self.page.goto(self.url, wait_until="domcontentloaded")
            print(f"✓ Страница загружена: {self.page.url}")
        except PlaywrightTimeoutError:
            print("⚠ Таймаут загрузки страницы — продолжаю с текущим DOM")

        if self.proxy_config:
            self._proxy_task = asyncio.create_task(self._periodic_proxy_check())

        try:
            while self.browser and self.browser.is_connected():
                await asyncio.sleep(1)
        except KeyboardInterrupt:
            print("\n⚠ Остановка по Ctrl+C")
        finally:
            await self.close()

    async def close(self) -> None:
        """Корректное закрытие браузера и освобождение ресурсов."""
        if self._proxy_task:
            self._proxy_task.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await self._proxy_task
            self._proxy_task = None

        if self.context:
            await self.context.close()
        if self.browser:
            await self.browser.close()
        if self._playwright_manager:
            await self._playwright_manager.__aexit__(None, None, None)

        self.browser = None
        self.context = None
        self.page = None
        self.playwright = None
        self._playwright_manager = None


async def main() -> None:
    parser = argparse.ArgumentParser(
        description="Простой браузер с прокси для Airtable (без ограничений)"
    )
    parser.add_argument("--url", default=DEFAULT_URL, help="URL для открытия")
    parser.add_argument("--headless", action="store_true", help="Запуск без окна")
    parser.add_argument("--proxy", type=str, help="Адрес прокси (http://host:port)")
    parser.add_argument("--proxy-user", type=str, help="Логин прокси")
    parser.add_argument("--proxy-pass", type=str, help="Пароль прокси")
    parser.add_argument(
        "--check-interval",
        type=int,
        default=DEFAULT_CHECK_INTERVAL,
        help="Интервал проверки прокси",
    )
    parser.add_argument(
        "--check-timeout",
        type=int,
        default=DEFAULT_CHECK_TIMEOUT,
        help="Таймаут проверки прокси",
    )
    args = parser.parse_args()

    proxy_config = DEFAULT_PROXY.copy() if DEFAULT_PROXY else None
    if args.proxy:
        proxy_config = {"server": args.proxy}
        if args.proxy_user and args.proxy_pass:
            proxy_config["username"] = args.proxy_user
            proxy_config["password"] = args.proxy_pass

    browser = AirtableProxyBrowser(
        url=args.url,
        proxy_config=proxy_config,
        headless=args.headless,
        check_interval=args.check_interval,
        check_timeout=args.check_timeout,
    )
    await browser.start()


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        print("\n⚠ Работа прервана пользователем")
PYTHON_SCRIPT_EOF
    chmod +x "$SCRIPT_PATH"
}

# ---------------------------------------------------------
# ОСНОВНАЯ ЛОГИКА
# ---------------------------------------------------------

# Проверяем, установлено ли уже
if [ -f "$SETUP_DONE" ] && [ -d "$VENV_DIR" ] && [ -f "$SCRIPT_PATH" ]; then
    echo -e "${GREEN}✓ Окружение уже настроено${NC}"
    # Обновляем скрипт на случай если изменился
    write_python_script
else
    first_time_setup
fi

# Запускаем браузер
echo -e "${BLUE}🚀 Запускаю Airtable Proxy Browser...${NC}"
echo ""

"$VENV_DIR/bin/python" "$SCRIPT_PATH" "$@"

# Когда браузер закроется
echo ""
echo -e "${YELLOW}👋 Браузер закрыт. Окно можно закрыть.${NC}"
echo ""
read -n 1 -s -r -p "Нажмите любую клавишу для выхода..."

