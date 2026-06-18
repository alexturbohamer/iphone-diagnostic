# Сборка и установка с Windows (без своего Mac)

Маршрут: **GitHub Actions** собирает неподписанный `.ipa` на облачном Mac →
ты качаешь его на Windows → **Sideloadly** ставит на iPhone, подписывая твоим
бесплатным Apple ID.

---

## Шаг 1. Залить проект на GitHub

1. Создай аккаунт на https://github.com (если нет)
2. Создай новый репозиторий, например `iphone-diagnostic`
3. Залей содержимое папки `iphone-diagnostic-ios` так, чтобы **в корне репозитория**
   лежали `project.yml`, папка `Sources/` и `.github/`.

Через GitHub Desktop (проще всего на Windows):
- Скачай https://desktop.github.com
- File → Add Local Repository → выбери папку `iphone-diagnostic-ios`
- Publish repository

Или через командную строку (если установлен git):
```bash
cd iphone-diagnostic-ios
git init
git add .
git commit -m "iPhone diagnostic app"
git branch -M main
git remote add origin https://github.com/ТВОЙ_ЛОГИН/iphone-diagnostic.git
git push -u origin main
```

---

## Шаг 2. Дождаться сборки

1. Открой репозиторий на github.com → вкладка **Actions**
2. Workflow **«Build unsigned IPA»** запустится сам после push
   (или нажми **Run workflow** вручную)
3. Жди ~3–5 минут, пока статус не станет зелёным ✓
4. Внизу страницы запуска, в разделе **Artifacts**, скачай
   **iPhoneDiagnostic-ipa** (это zip — внутри `iPhoneDiagnostic.ipa`)
5. Распакуй zip → получишь `iPhoneDiagnostic.ipa`

---

## Шаг 3. Установить через Sideloadly

1. Скачай Sideloadly: https://sideloadly.io (есть версия под Windows)
2. Установи и запусти
3. Подключи iPhone к ПК по USB (разреши «Доверять» на телефоне)
4. В Sideloadly:
   - перетащи `iPhoneDiagnostic.ipa` в окно
   - в поле **Apple ID** введи свой (подойдёт бесплатный)
   - нажми **Start**
5. Sideloadly попросит пароль Apple ID (или app-specific password, если включена 2FA)
6. Дождись «Done» — приложение появится на главном экране iPhone

---

## Шаг 4. Доверить разработчика на iPhone

Первый запуск даст ошибку «Untrusted Developer». Исправь:

**Настройки → Основные → VPN и управление устройством →**
выбери свой Apple ID → **Доверять**

Теперь приложение запускается.

---

## Важно про бесплатный Apple ID

- Подпись живёт **7 дней**, потом приложение перестанет открываться
- Лечится за 2 минуты: снова прогони Sideloadly с тем же `.ipa`
  (пере-подписать). Перебилдить в GitHub заново не нужно — `.ipa` тот же.
- Лимит: до 3 приложений на бесплатном аккаунте одновременно

---

## Если сборка в Actions упала

- Открой упавший запуск → лог шага **Build (no signing)**
- Скопируй красную ошибку и пришли мне — поправлю код
- Часто причина — версия Xcode на раннере; в workflow можно поменять
  `Xcode_16.app` на доступную (список: https://github.com/actions/runner-images)
