# POCO Optimizer 4.0

Утилита для POCO X7 на Windows 10/11 x64. Диагностика по USB, снимок настроек, локальное управление отдельными пакетами и добровольный обмен сводками через приватный репозиторий GitHub.

[Сайт и инструкция](https://deeod909.github.io/POCO-Optimizer/) · [Скачать Windows ZIP без ADB](https://github.com/deeod909/POCO-Optimizer/raw/main/downloads/POCO-Optimizer-4.0-lite.zip)

## Запуск

1. Распакуйте архив. Скачайте [SDK Platform-Tools для Windows](https://developer.android.com/tools/releases/platform-tools) и поместите папку platform-tools с adb.exe и DLL рядом с POCO-X7.exe. Если у вас полная сборка с ADB, пропустите этот шаг.
2. Подключите один POCO X7 с отладкой USB и разрешите доступ на доверенном компьютере.
3. Запустите POCO-X7.exe и выберите «Проверить USB и MSA». Для сбора локальных данных выберите «Снимок и аудит».
4. Для обмена прочитайте [инструкцию](app/README.txt). В Lite обмен отключён до настройки connect.json. Для диагностики без GitHub используйте локальный режим. Храните личные отчёты и токены вне публичного репозитория.

## Сборка

Скрипты PowerShell и WPF находятся в app. В Linux из каталога app выполните `python3 Source/build_launcher.py POCO-X7.exe` с установленными GNU binutils. Подписи издателя нет. Это независимый проект.

Отключение пакетов может нарушить работу телефона. Восстановление режима пакета требует доступа по USB. Полной резервной копии данных устройство не создаёт.
