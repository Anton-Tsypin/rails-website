# Website

Ruby 3.4.8, Rails 8.1, SQLite.

В текущей облачной среде перед работой выполните `source /workspace/.ruby/env`.
На другом компьютере установите Ruby указанной версии и выполните `bundle install`.

- Подготовка базы данных — `bin/rails db:prepare`
- Запуск локального сервера — `bin/rails server`
- Тесты — `bin/rails test`

Для облачного предпросмотра задайте CODEX_PREVIEW_HOST равным имени хоста без протокола и запустите `bin/rails server -b 0.0.0.0 -p 3000`.

В GitHub Codespaces выберите Code → Codespaces → Create codespace. После установки зависимостей откройте вкладку Ports и порт 3000. Оставьте доступ Private.
