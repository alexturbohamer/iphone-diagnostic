# iPhone Diagnostic — нативное iOS-приложение

Нативное приложение (SwiftUI) для диагностики б/у iPhone. В отличие от веб-версии,
тестирует **каждый микрофон** и **каждую камеру** по-отдельности через нативные API,
а также реально срабатывает вибрацией и проверяет Face ID / Touch ID.

## Тесты

| Тест | API | Особенность |
|------|-----|-------------|
| Тач-скрин | UIKit `touchesMoved` | Настоящий multitouch (счётчик пальцев) |
| Дисплей | SwiftUI | 6 цветов, свайп, поиск битых пикселей |
| Динамик | `AVAudioEngine` | Тоны 200/1000/8000 Гц + стерео L/R |
| **Микрофоны** | `AVAudioSession.dataSources` | **Нижний / верхний / задний раздельно** |
| **Камеры** | `AVCaptureDevice.DiscoverySession` | **Каждый объектив: 1× / 0.5× / телефото / фронт** |
| Датчики | `CoreMotion` | Гироскоп + акселерометр, шарик |
| Прочее | `CoreHaptics`, `LAContext` | Реальная вибрация, проверка Face ID, инфо |

Итоговый отчёт — экспорт в JSON / текст через системный Share Sheet.

---

## Сборка (нужен Mac + Xcode)

### Вариант 1 — через XcodeGen (рекомендуется)

```bash
brew install xcodegen          # один раз
cd iphone-diagnostic-ios
xcodegen generate              # создаст iPhoneDiagnostic.xcodeproj
open iPhoneDiagnostic.xcodeproj
```

### Вариант 2 — вручную в Xcode

1. File → New → Project → iOS App (SwiftUI, имя `iPhoneDiagnostic`)
2. Удали авто-созданные файлы, перетащи папку `Sources/` в проект
3. В таргете подключи `Info.plist` (или перенеси ключи Usage Description)

---

## Подпись и запуск на устройстве

1. В Xcode выбери таргет **iPhoneDiagnostic → Signing & Capabilities**
2. Поставь галочку **Automatically manage signing**
3. В **Team** выбери свой Apple ID (бесплатный подойдёт)
4. Подключи iPhone по USB, выбери его как цель, нажми **▶ Run**

> Бесплатный Apple ID: подпись живёт 7 дней. Для личного инструмента —
> просто пере-запусти сборку из Xcode раз в неделю.

---

## Разрешения

При первом запуске система спросит доступ к камере, микрофону и датчикам движения —
тексты уже прописаны в `Sources/Info.plist`. Без них соответствующие тесты не запустятся.

---

## Структура

```
iphone-diagnostic-ios/
├── project.yml                    # конфиг XcodeGen
└── Sources/
    ├── Info.plist
    ├── DiagnosticApp.swift        # точка входа
    ├── ContentView.swift          # список тестов + навигация
    ├── ReportView.swift           # отчёт + Share Sheet
    ├── Models/
    │   └── DiagnosticState.swift  # состояние, JSON-отчёт
    ├── Components/
    │   └── TestChrome.swift       # общие элементы UI
    └── Tests/
        ├── TouchTestView.swift
        ├── DisplayTestView.swift
        ├── SpeakerTestView.swift
        ├── MicrophoneTestView.swift
        ├── CameraTestView.swift
        ├── SensorsTestView.swift
        └── ManualTestView.swift
```

---

## Заметки по физическим микрофонам

iOS отдаёт встроенный микрофон как порт `.builtInMic` с несколькими `dataSources`.
На большинстве iPhone это **Bottom / Front / Back**. Приложение перечисляет
их динамически — сколько устройство реально отдаёт, столько шагов и будет
(на части моделей источников может быть меньше трёх — это нормально).

Метод теста: техник зажимает два других микрофона пальцами, говорит у целевого,
слушает запись. Уровень сигнала показывается в реальном времени.
