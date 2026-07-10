# PiggyVault

**PiggyVault** — це мобільний додаток для управління особистими фінансами, розроблений на базі Flutter. Додаток допомагає користувачам відстежувати витрати, планувати заощадження, управляти бюджетом та досягати фінансових цілей у зручний та інтуїтивний спосіб. Завдяки кросплатформній природі Flutter, PiggyVault працює на Android та iOS з єдиним кодовим базисом, забезпечуючи однаковий досвід на всіх пристроях.

---

## Зміст

- [Огляд проєкту](#огляд-проєкту)
- [Основний функціонал](#основний-функціонал)
- [Архітектура проєкту](#архітектура-проєкту)
- [Технологічний стек](#технологічний-стек)
- [Вимоги до середовища](#вимоги-до-середовища)
- [Встановлення та налаштування](#встановлення-та-налаштування)
- [Структура проєкту](#структура-проєкту)
- [Розробка та внесок](#розробка-та-внесок)
- [Тестування](#тестування)
- [Збірка та реліз](#збірка-та-реліз)
- [Ліцензія](#ліцензія)
- [Контакти](#контакти)

---

## Огляд проєкту

PiggyVault створений для вирішення поширеної проблеми — відсутності простого та надійного інструменту для повсякденного управління фінансами. Багато існуючих рішень або занадто складні у використанні, або містять надмірну рекламу, або вимагають платної підписки для базових функцій. PiggyVault пропонує альтернативу: чистий, швидкий і функціональний додаток, який зосереджений на тому, що дійсно важливо користувачу.

Основна філософія проєкту полягає у тому, що управління фінансами має бути простим і приємним. Замість перевантаженого інтерфейсу з десятками непотрібних функцій, PiggyVault зосереджується на ключових можливостях: запис транзакцій, аналіз витрат, встановлення фінансових цілей та візуалізація прогресу. Кожен елемент інтерфейсу продуманий для мінімізації кількості кроків, необхідних для виконання дії.

Додаток ідеально підходить для різних типів користувачів: студентів, які хочуть контролювати витрати на навчання, сімей, що планують бюджет на місяць, або підприємців, яким потрібен швидкий облік доходів і витрат. Гнучка система категорій та тегів дозволяє адаптувати додаток під індивідуальні потреби кожного користувача.

### Візуальна ідентичність

Назва "PiggyVault" поєднує два символи: **Piggy** (скарбничка) — традиційний символ заощадження та фінансової свідомості, та **Vault** (сейф) — символ безпеки та надійності. Разом вони відображають основні принципи додатка: допомога у заощадженні та забезпечення безпеки фінансових даних користувача. Візуальний дизайн додатка використовує м'які пастельні кольори з яскравими акцентами, що створює приємну атмосферу та мотивує до фінансової дисципліни.

---

## Основний функціонал

### Облік транзакцій

Серцем PiggyVault є система швидкого та зручного запису фінансових транзакцій. Користувач може додати нову транзакцію за кілька секунд: вказати суму, обрати категорію, додати нотатку та встановити дату. Додаток підтримує як доходи, так і витрати, дозволяючи вести повний фінансовий облік в одному місці. Для зручності передбачена можливість створення повторюваних транзакцій, що автоматично додаються у визначені дати — ідеально для щомісячних платежів за оренду, підписками або регулярних надходжень.

Кожна транзакція може бути доповнена тегами для детальнішої класифікації. Наприклад, витрату в ресторані можна позначити тегами "вихідні" та "зустріч з друзями", що дозволить згодом аналізувати витрати за різними критеріями. Система підтримує як попередньо встановлені категорії (їжа, транспорт, розваги, житло тощо), так і можливість створення власних користувацьких категорій з індивідуальними іконками та кольорами.

### Аналіз та статистика

PiggyVault надає потужний інструментарій для аналізу фінансових даних. Інтерактивні діаграми та графіки дозволяють візуально оцінити розподіл витрат за категоріями, динаміку доходів та витрат у часі, а також порівняти фінансові показники за різні періоди. Користувач може переглядати звіти за день, тиждень, місяць чи рік, вибираючи найзручніший період для аналізу.

Особливістю аналітичного модуля є функція розпізнавання патернів витрат. Додаток автоматично виявляє тенденції, такі як збільшення витрат на певну категорію або сезонні коливання доходів, та сповіщає користувача про виявлені закономірності. Це допомагає приймати обґрунтовані фінансові рішення та вчасно коригувати бюджет.

### Фінансові цілі

Одна з ключових функцій PiggyVault — система керування фінансовими цілями. Користувач може встановити ціль (наприклад, "відпустка", "новий ноутбук", " emergency fund") та визначити цільову суму і термін досягнення. Додаток автоматично розраховує необхідний щомісячний внесок та відстежує прогрес у реальному часі.

Візуальний прогрес-бар та повідомлення-нагадування мотивують користувача дотримуватися плану заощаджень. Крім того, система дозволяє створювати кілька одночасних цілей з пріоритезацією, що допомагає розподіляти наявні ресурси найефективніше. Додаток також пропонує розумні поради щодо оптимізації бюджету на основі аналізу поточних витрат користувача.

### Безпека даних

PiggyVault ставить безпеку фінансових даних користувача на перше місце. Усі дані шифруються за допомогою алгоритму AES-256 перед збереженням на пристрої. Для додаткового захисту передбачена біометрична аутентифікація (відбиток пальця або розпізнавання обличчя), а також можливість встановлення PIN-коду. У разі втрати пристрою користувач може віддалено знищити всі фінансові дані через веб-панель.

Опціональна хмарна синхронізація забезпечує резервне копіювання даних та доступ до фінансової інформації з різних пристроїв. Синхронізація виконується через захищене з'єднання з end-to-end шифруванням, що гарантує конфіденційність даних навіть на стороні сервера. Користувач має повний контроль над тим, які дані синхронізуються та як часто виконується резервне копіювання.

---

## Архітектура проєкту

PiggyVault побудований за принципами чистої архітектури (Clean Architecture), що забезпечує чітке розділення відповідальності між шарами додатка та полегшує тестування і масштабування. Архітектура складається з трьох основних шарів:

### Шар представлення (Presentation Layer)

Цей шар відповідає за відображення даних та взаємодію з користувачем. Він реалізований за допомогою патерну BLoC (Business Logic Component), який відокремлює бізнес-логіку від інтерфейсу. Кожен екран додатка має власний BLoC, що управляє станом та обробляє події користувача. Шар представлення не містить жодної бізнес-логіки і виключно відображає дані, отримані від шару домену.

UI-компоненти організовані у вигляді повторно використовуваних віджетів, що дозволяє зберігати консистентний вигляд додатка на всіх екранах. Дизайн-система включає визначену палітру кольорів, типографіку, набір іконок та стандартні компоненти (кнопки, поля вводу,卡片 тощо), що значно прискорює розробку нових екранів та забезпечує єдиний стиль.

### Шар домену (Domain Layer)

Доменний шар містить основну бізнес-логіку проєкту. Тут визначаються сутності (Entity), об'єкти значень (Value Object) та контракти для репозиторіїв. Цей шар не залежить від жодної зовнішньої бібліотеки чи фреймворку, що робить його максимально незалежним та легким для тестування. Вся бізнес-логіка реалізована у вигляді Use Cases (випадків використання), кожен з яких інкапсулює одну конкретну бізнес-операцію.

Такий підхід дозволяє легко модифікувати бізнес-логіку без впливу на інтерфейс чи рівень доступу до даних. Наприклад, зміна алгоритму розрахунку бюджету не вимагає жодних змін у коді UI або бази даних.

### Шар даних (Data Layer)

Шар даних відповідає за отримання, збереження та кешування інформації. Він реалізує інтерфейси репозиторіїв, визначені на рівні домену, та забезпечує взаємодію з локальною базою даних (SQLite через Drift/ORM) та віддаленим API (якщо використовується хмарна синхронізація). Шар даних містить моделі DTO (Data Transfer Object) та логіку конвертації між DTO та сутностями домену.

Керування станом даних здійснюється через патерн Repository, який абстрагує джерело даних від споживача. Це означає, що шар домену та представлення не знають, звідки приходять дані — з локальної бази, мережі або кешу. Такий підхід дозволяє легко змінювати джерело даних або додавати нові (наприклад, перехід з SQLite на Hive або додавання REST API клієнта) без модифікації інших шарів.

---

## Технологічний стек

| Компонент | Технологія | Опис |
|---|---|---|
| **Фреймворк** | Flutter 3.x | Кросплатформний UI-фреймворк від Google |
| **Мова** | Dart 3.x | Статично типізована мова програмування |
| **Управління станом** | flutter_bloc | Реалізація патерну BLoC/Cubit для управління станом |
| **Локальна БД** | Drift (SQLite) | Типобезпечний ORM для роботи з SQLite |
| **Хмарна синхронізація** | Firebase / Supabase | Опціональна синхронізація та аутентифікація |
| **Навігація** | GoRouter | Декларативна навігація з підтримкою глибоких посилань |
| **Діаграми** | fl_chart | Інтерактивні графіки для аналізу фінансів |
| **Локалізація** | intl | Підтримка багатомовності (українська, англійська) |
| **Безпека** | flutter_secure_storage | Безпечне зберігання токенів та ключів шифрування |
| **DI** | get_it + injectable | Внедрення залежностей |
| **Тестування** | mockito + integration_test | Юніт-тести, віджет-тести та інтеграційні тести |

---

## Вимоги до середовища

Для розробки та збірки PiggyVault необхідно налаштувати наступне середовище:

- **Flutter SDK**: версія 3.19.0 або вище
- **Dart SDK**: версія 3.3.0 або вище (входить до складу Flutter SDK)
- **Android Studio** або **VS Code** з встановленими розширеннями Flutter та Dart
- **Android SDK** (для збірки Android-версії): API рівень 21 (Android 5.0) або вище
- **Xcode** (для збірки iOS-версії): версія 15.0 або вище (лише на macOS)
- **CocoaPods** (для iOS-залежностей): версія 1.14 або вище
- **Git**: для версіонування коду

### Мінімальні вимоги до пристрою

- **Android**: версія 5.0 (API рівень 21) та вище
- **iOS**: версія 13.0 та вище
- **RAM**: мінімум 2 ГБ оперативної пам'яті
- **Місце на диску**: близько 30 МБ для встановлення додатка

---

## Встановлення та налаштування

### Клонування репозиторію

```bash
git clone https://github.com/your-username/piggyvault.git](https://github.com/fgr966779-rgb/save_quest.git
cd piggyvault
```

### Встановлення залежностей

```bash
flutter pub get
```

### Генерація коду

PiggyVault використовує code generation для ряду компонентів (Drift таблиці, DI реєстратори тощо):

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Налаштування змінних середовища

Створіть файл `.env` у кореневій директорії проєкту на основі прикладу:

```bash
cp .env.example .env
```

Відредагуйте `.env`, вказавши необхідні значення для Firebase конфігурації та інших сервісів.

### Запуск у режимі розробки

```bash
# Запуск на підключеному пристрої або емуляторі
flutter run

# Запуск у режимі профілювання
flutter run --profile

# Запуск з вибором конкретного пристрою
flutter run -d <device_id>
```

### Запуск з використанням FVM

Якщо проєкт використовує FVM (Flutter Version Management):

```bash
fvm use
fvm flutter pub get
fvm flutter run
```

---

## Структура проєкту

```
lib/
├── app/                          # Головна точка входу, конфігурація додатка
│   ├── app.dart                  # MaterialApp з налаштуваннями
│   ├── router.dart               # Конфігурація навігації (GoRouter)
│   └── di/                       # Реєстрація залежностей (get_it)
│
├── core/                         # Спільні утиліти та константи
│   ├── constants/                # Константи додатка (кольори, розміри)
│   ├── extensions/               # Розширення для стандартних типів
│   ├── theme/                    # Тема додатка (світла/темна)
│   ├── utils/                    # Утилітарні функції (форматування, валідація)
│   └── errors/                   # Визначення помилок та обробники
│
├── features/                     # Функціональні модулі додатка
│   ├── transactions/             # Модуль транзакцій
│   │   ├── data/                 # Репозиторії, моделі даних, джерела
│   │   ├── domain/               # Сутності, Use Cases, контракти
│   │   └── presentation/         # Екрани, віджети, BLoC
│   │
│   ├── categories/               # Модуль категорій
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── goals/                    # Модуль фінансових цілей
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── analytics/                # Модуль аналітики та статистики
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── settings/                 # Модуль налаштувань
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   └── auth/                     # Модуль аутентифікації
│       ├── data/
│       ├── domain/
│       └── presentation/
│
├── shared/                       # Спільні UI-компоненти
│   ├── widgets/                  # Повторно використовувані віджети
│   ├── models/                   # Спільні моделі даних
│   └── providers/                # Спільні провайдери стану
│
└── main.dart                     # Точка входу додатка
```

Кожен функціональний модуль (feature) є самодостатньою одиницею з власним шаром даних, домену та представлення. Такий підхід дозволяє розробникам працювати над різними модулями незалежно та полегшує пошук пов'язаного коду. Спільні компоненти винесені в директорію `shared/` та використовуються всіма модулями.

---

## Розробка та внесок

Ми вітаємо внески від спільноти! Будь-хто може допомогти покращити PiggyVault, незалежно від рівня досвіду. Нижче наведено базові рекомендації для контриб'юторів.

### Гілкова стратегія

Проєкт використовує Git Flow з деякими адаптаціями:

- `main` — стабільна гілка, містить лише перевірені та готові до релізу зміни
- `develop` — робоча гілка, де інтегруються всі нові функції
- `feature/<name>` — гілки для розробки нових функцій
- `bugfix/<name>` — гілки для виправлення помилок
- `hotfix/<name>` — термінові виправлення на основі `main`

### Процес внеску

1. Форкніть репозиторій та створіть гілку `feature/your-feature-name`
2. Впровадьте зміни, дотримуючись принципів Clean Architecture
3. Додайте юніт-тести для нової функціональності
4. Переконайтеся, що всі існуючі тести проходять успішно
5. Оновіть документацію (код-коментарі, README при необхідності)
6. Створіть Pull Request з детальним описом змін

### Стандарт кодування

- Дотримуйтесь [Official Dart Style Guide](https://dart.dev/guides/language/effective-dart/style)
- Використовуйте `dart format` та `dart analyze` перед комітом
- Назви файлів використовують `snake_case` (наприклад, `transaction_repository.dart`)
- Назви класів використовують `PascalCase`
- Приватні membri починаються з `_`
- Максимальна довжина рядка — 80 символів
- Кожен файл повинен мати header-коментар з описом призначення

---

## Тестування

PiggyVault має багаторівневу стратегію тестування, що забезпечує високу якість та надійність коду.

### Юніт-тести

Юніт-тести перевіряють окремі класи та функції в ізоляції. Вони зосереджені на бізнес-логіці (Use Cases, Entities) та утилітарних функціях. Для створення моків використовується бібліотека `mockito`.

```bash
# Запуск всіх юніт-тестів
flutter test

# Запуск тестів з покриттям
flutter test --coverage

# Запуск тестів конкретного файлу
flutter test test/features/transactions/domain/usecases/
```

### Віджет-тести

Віджет-тести перевіряють поведінку окремих UI-компонентів. Вони верифікують, що віджети правильно відображають дані та реагують на взаємодію користувача.

```bash
# Запуск віджет-тестів
flutter test test/features/transactions/presentation/widgets/
```

### Інтеграційні тести

Інтеграційні тести перевіряють роботу всього додатка в цілому, імітуючи реальні сценарії використання. Вони запускаються на реальному пристрої або емуляторі.

```bash
# Запуск інтеграційних тестів
flutter test integration_test/
```

### Покриття коду

Проєкт має на меті досягти мінімального покриття коду на рівні 80% для бізнес-логіки та 70% для шару представлення. Звіти про покриття генеруються автоматично при кожному Pull Request через CI/CD пайплайн.

---

## Збірка та реліз

### Android (APK)

```bash
flutter build apk --release
```

Згенерований файл знаходиться за шляхом `build/app/outputs/flutter-apk/app-release.apk`.

### Android (App Bundle)

```bash
flutter build appbundle --release
```

Рекомендований формат для публікації в Google Play Store. Файл: `build/app/outputs/bundle/release/app-release.aab`.

### iOS

```bash
flutter build ios --release
```

Після збірки відкрийте Xcode та виконайте архівування та розподіл через App Store Connect.

### Версіонування

PiggyVault використовує семантичне версіонування (SemVer): `MAJOR.MINOR.PATCH`. Номер версії визначається у файлі `pubspec.yaml` та оновлюється вручну перед кожним релізом. У майбутньому планується автоматизація цього процесу через CI/CD.

---

## Ліцензія

Цей проєкт ліцензовано відповідно до умов ліцензії MIT. Детальну інформацію дивіться у файлі [LICENSE](LICENSE).

---

## v1.0 Release Guide — Optional Feature Enablement

PiggyVault v1.0 ships with all optional features **OFF by default**.
The app is fully functional without any external setup. This section
describes how to enable optional features (Batch 14 dependencies,
Firebase Cloud Sync, SQLCipher encryption).

### Prerequisites

```bash
# 1. Verify Flutter SDK
flutter --version  # must be >= 3.27.0

# 2. Install dependencies
cd save_quest
flutter pub get

# 3. Regenerate Drift code (after any schema change)
dart run build_runner build --delete-conflicting-outputs

# 4. Verify code quality
dart analyze   # must show 0 errors
flutter test   # must show all tests passing
```

### Enable: Firebase Cloud Sync (Phase 4)

**When to enable:** You want cross-device sync via Firestore.

1. Create a Firebase project at https://console.firebase.google.com
2. Add Android app (package: `com.piggyvault.piggyvault`)
3. Download `google-services.json` → `android/app/`
4. Add iOS app → download `GoogleService-Info.plist` → `ios/Runner/`
5. Uncomment in `pubspec.yaml`:
   ```yaml
   cloud_firestore: ^5.4.0
   workmanager: ^0.5.2
   connectivity_plus: ^6.0.0
   ```
6. In `lib/core/sync/firestore_sync_adapter.dart`: uncomment imports + class body
7. In `lib/main.dart`: override `syncAdapterProvider` with `FirestoreSyncAdapter`
8. Firestore Security Rules:
   ```
   match /users/{uid}/{document=**} {
     allow read, write: if request.auth.uid == uid;
   }
   ```
9. `flutter pub get && flutter run`

**TODO (user):** Set up Firebase project + download config files.

### Enable: SQLCipher Encryption (Phase 5)

**When to enable:** You want AES-256 encrypted local database.

1. Uncomment in `pubspec.yaml`:
   ```yaml
   sqlcipher_flutter_libs: ^0.6.4
   flutter_secure_storage: ^9.2.2
   ```
2. In `lib/core/security/sqlcipher_encryption_service.dart`: uncomment class body
3. In `lib/core/security/flutter_secure_storage_service.dart`: uncomment class body
4. In `lib/main.dart`: replace `StubEncryptionService()` with `SqlcipherEncryptionService()`
5. In `lib/data/connection/connection_native.dart`: uncomment the SQLCipher `setup` block
6. `flutter pub get && flutter run`

**TODO (user):** No external setup needed — key is auto-generated in Keystore.

### Enable: Banking Integration (Batch 14, F35)

**When to enable:** You want to import transactions from Monobank/PrivatBank.

1. Uncomment in `pubspec.yaml`:
   ```yaml
   oauth2: ^2.0.2
   ```
2. **Monobank:** Get your personal API token at https://api.monobank.ua
3. **PrivatBank:** Register OAuth app at https://api.privatbank.ua (needs server-side proxy for client_secret)
4. In `lib/main.dart`: override `bankingServiceProvider` with `BankingService(datasource: MonobankDataSource(token: ...))`
5. Token is stored in `flutter_secure_storage` via `BankTokenKeys.forProvider()`

**TODO (user):** Obtain Monobank API token OR set up PrivatBank OAuth proxy.

**Security flow:**
- Monobank: User provides token in Settings → stored in Keystore → used per-request → never logged
- PrivatBank: OAuth2 PKCE flow → auth code exchanged via Cloud Functions proxy → token in Keystore

**Official API docs:**
- Monobank: https://api.monobank.ua/docs/
- PrivatBank: https://api.privatbank.ua/api-1.html

### Enable: AR Piggy Bank (Batch 14, F32)

**When to enable:** You want 3D AR piggy bank visualization.

1. Uncomment in `pubspec.yaml`:
   ```yaml
   lottie: ^3.1.2
   arcore_flutter_plugin: ^0.1.0  # Android
   arkit_plugin: ^1.1.0           # iOS
   ```
2. Android: Add to `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.CAMERA" />
   ```
3. iOS: Add to `ios/Runner/Info.plist`:
   ```xml
   <key>NSCameraUsageDescription</key>
   <string>Камера потрібна для AR-скарбнички</string>
   ```
4. **Fallback chain:** If AR unavailable → Lottie 2D animation → static image

**TODO (user):** Add 3D model asset (`.sfb` for Android, `.usdz` for iOS) or Lottie JSON.

### Enable: Voice Commands (Batch 11)

**When to enable:** You want speech-to-text voice commands.

1. Uncomment in `pubspec.yaml`:
   ```yaml
   speech_to_text: ^6.6.0
   flutter_tts: ^4.0.2
   ```
2. Android: Add to `AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.RECORD_AUDIO" />
   <uses-permission android:name="android.permission.INTERNET" />
   ```
3. iOS: Add to `Info.plist`:
   ```xml
   <key>NSSpeechRecognitionUsageDescription</key>
   <string>Розпізнавання голосу для команд</string>
   <key>NSMicrophoneUsageDescription</key>
   <string>Мікрофон для голосових команд</string>
   ```
4. Create `FlutterVoiceCommandService` implementing `IVoiceCommandService`

**TODO (user):** No external API keys needed — speech_to_text is on-device.

### Voice Commands Reference

Once Voice Commands are enabled, the following commands are supported:

**Savings commands:**
| Command | Action |
|---------|--------|
| "додай 500 на PS5" | Creates a 500₴ deposit to PS5 goal |
| "додай 1000,50 на монітор" | Creates deposit with decimal amount |
| "прогноз ціни PS5" | Shows AI price forecast for PS5 |
| "яка ціна PS5" | Alias for price forecast |
| "скільки я накопичив" | Reads total savings via TTS |
| "яка моя серія" | Reads current streak via TTS |
| "встанови ціль 25000 на PS5" | Updates PS5 target amount |
| "додай ціну 18500 для PS5" | Records price observation |
| "додай ціну 18500 для PS5 розетка" | Records price with store name |

**Debt Secretary commands (F25):**
| Command | Action |
|---------|--------|
| "запиши борг Максиму 500 гривень завтра" | Parses debt → shows confirmation sheet |
| "борг Олені 250 євро через 3 дні на каву" | Parses with EUR + note |
| "Сергій повинен 800 грн 15 серпня" | Parses with absolute date |
| "запиши борг Сергію 800" | Parses with defaults (UAH, +7 days) |

**Other commands:**
| Command | Action |
|---------|--------|
| "скасуй" / "стоп" | Cancels current voice session |
| "допомога" | Shows help with available commands |

### Enable: Seed Goals Quick Start (F16)

**When to enable:** Already enabled — no setup required!

F16 is a built-in feature with zero external dependencies. When the user
opens the app for the first time, the Welcome Screen shows a "Швидкий
старт" button that leads to `/quick-start`. There they can select from
8 pre-configured gaming goals (PS5 Slim, DualSense, Monitor, etc.) and
create them with one tap.

- No URLs, no scraping, no API keys
- Idempotent: safe to run multiple times
- Seeds initial PriceHistory entry per goal for PriceForecastService
- Custom goals still available via "Налаштувати цілі вручну"

---

## Final Build Checklist

Before building the first release APK/IPA:

```bash
# 1. Clean everything
flutter clean
rm -f android/app/build.gradle.bak  # remove old Groovy build file

# 2. Fresh dependencies
flutter pub get

# 3. Regenerate all code
dart run build_runner build --delete-conflicting-outputs

# 4. Full analysis
dart analyze
# Expected: 0 errors

# 5. Full test suite
flutter test
# Expected: All tests passing

# 6. Security audit (copy-paste these commands)
grep -rn "sk-or-v1-[a-zA-Z0-9]\{20,\}" lib/     # should return nothing
grep -rn "AIza[a-zA-Z0-9]\{35\}" lib/             # should return nothing
grep -rn "ghp_[a-zA-Z0-9]\{36\}" lib/             # should return nothing
grep -rn "password.*=.*['\"][a-zA-Z0-9]\{4,\}['\"]" lib/ | grep -v "controller\|hint\|Text\|label\|description\|system\|prompt\|//\|///\|placeholder\|example\|cyber\|vault"  # should return nothing
grep -rn "http://\|https://api\." lib/ | grep -v "openrouter\|monobank\|privatbank\|firebase\|piggyvault\.\|//"  # verify no unexpected API URLs

# 7. Android signing
cp android/key.properties.example android/key.properties
# Edit key.properties with your keystore path + passwords
# Generate keystore:
# keytool -genkey -v -keystore piggyvault.keystore -alias piggyvault -keyalg RSA -keysize 2048 -validity 10000

# 8. Build Android
flutter build apk --release --split-per-abi
flutter build appbundle --release

# 9. Build iOS (macOS only)
flutter build ipa --release --export-options-plist=ios/Runner/ExportOptions.plist
```

### TODO Items for User

- [ ] Generate release keystore (one-time)
- [ ] Fill in `android/key.properties`
- [ ] Configure iOS signing (Team ID + Provisioning Profile in `ExportOptions.plist`)
- [ ] (Optional) Set up Firebase project + download config files
- [ ] (Optional) Obtain Monobank API token
- [ ] (Optional) Add 3D model assets for AR Piggy Bank
- [ ] (Optional) Set up OpenRouter API key for AI Coach (user provides in Settings)
- [ ] (Optional) Add `speech_to_text` + `flutter_tts` to pubspec for Voice Commands
- [ ] Replace placeholder SPKI hashes in `certificate_pinning_service.dart`
- [ ] Configure GitHub Actions secrets for CI/CD
- [x] F16 Seed Goals — already enabled, no setup needed

---

## Контакти

Якщо у вас є питання, пропозиції або ви знайшли помилку — зв'яжіться з нами:

- **Email**: support@piggyvault.app
- **GitHub Issues**: [Створити Issue](https://github.com/your-username/piggyvault/issues)
- **Discord**: [Спільнота PiggyVault](https://discord.gg/piggyvault)
