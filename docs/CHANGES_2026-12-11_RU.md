# Доработки от 11.12.2026

Базовая ветка: `hoplite/katane-c6d07c95` (коммит `3af7205 mini update`).

## 1. Локализация реально заработала (главное)

**Что было сломано.** В игре 8 файлов `LocalizationTable_*.csv`, но в рантайме они не
использовались вообще — игра всегда показывала английский:

- `LocalizationManager.Init` никто не вызывал (Loader грузит только Services/Systems/Controllers);
- `tableAssetIds` в `LocalizationConfig` пустые — таблицы в Creator Dashboard не опубликованы;
- серверная часть `Init` делала `require(ReplicatedStorage.Services.NetService)` — такого пути
  нет (NetService лежит в ServerScriptService), а события `SetLanguage` нет в `Shared/Net`;
- даже в CSV не хватало ~63 ключей на язык: **все документы (весь сюжет) и кейпад были только
  на английском**; русского языка не было совсем.

**Что сделано.**

- `Config/Translations/<lang>.luau` — переводы вшиты в игру как Luau-модули (генерируются из CSV).
  Работают без загрузки таблиц в Creator Dashboard.
- `LocalizationManager`: сначала ищет перевод во вшитых модулях; язык игрока определяется по
  атрибуту `TLS_Locale`, затем по языку аккаунта Roblox (`Player.LocaleId`), иначе английский.
  Убран битый `require`. Починен `applyParams` (падал, если в значении параметра был `%`).
- Новый `Services/LocaleService.luau` — при входе игрока определяет язык и ставит `TLS_Locale`
  (HUD и ObjectiveService уже на него подписаны).
- **Добавлен русский язык** (`LocalizationTable_ru.csv`, все 499 строк, включая документы).
- Дозаполнены недостающие строки в de/es/fr/ja/ko/pt/zh — теперь 499/499 в каждом.
- Убран захардкоженный английский: титульная карточка интро, финальная карточка, кнопка
  «KEEP EXPLORING», «CLOSE [X]» в документах, панель управления фонариком. Добавлено 13 ключей.
- `ClientTranslator` предзагружал 7 несуществующих ключей `radio.*` → заменены на реальные `radio_ui.*`.
- `tools/export_catalog.luau` + `tools/build_translations.py` — пересборка переводов;
  `LocalizationTable_en.csv` теперь генерируется из `TranslationCatalog.luau` (там не хватало 19 ключей).
- `tests/translations.luau` — 15 968 проверок: все ключи на месте, плейсхолдеры `{...}` не потеряны.

Как обновлять переводы после правки каталога:

```bash
luau tools/export_catalog.luau > build/catalog.json
python3 tools/build_translations.py      # покажет, каких ключей не хватает в каждом языке
stylua src/ReplicatedStorage/Config/Translations
```

## 2. Баланс Вардена

Тест `tests/warden.luau` падал (3 проверки): на стадиях Hostile (20) и FinalPursuit (21) Варден
бегал **не медленнее спринта игрока** (20) — от него было невозможно оторваться по прямой.

- Hostile: 20 → **19**, FinalPursuit: 21 → **19.5** (как у THE COPY).
- Проверка «Dormant и Aware никогда не преследуют» устарела: в конфиге осознанно включено
  преследование с Aware («патрулирует с начала миссии»). Тест приведён к дизайну: не преследует
  только Dormant.

Почему это не заметили: `scripts/check.sh` не запускал тесты crawler/listener/warden. Добавлены.

## 3. Selene: 9 ошибок → 0

- `Documents.luau`: `translate()` вызывался с лишним 4-м аргументом.
- 8 мест с одинаковыми ветками `if/elseif` (CopyAI, WardenAI/Body, SliceDirector,
  AtmosphereController, HudController) — объединены, поведение не менялось.

## Проверено

- Все 13 наборов юнит-тестов зелёные (`run, map, copy, props, doors, zone_lighting, monster_rigs,
  monster_director, monster_debug, crawler, listener, warden, translations`).
- StyLua — чисто, Selene — 0 ошибок, `rojo build` — собирается.
- luau-lsp: новых ошибок типов 0, исправлено 4 старых.

## Не проверено

- **В Roblox Studio не запускалось** — нужен плейтест: интро/финал/документы на русском, лог
  `[TLS:Server] ... started: 7 services, 16 systems`.

## Осталось (не трогал)

- `scripts/check.sh` всё равно не пройдёт целиком: у Selene 61 предупреждение (он выходит с кодом 1),
  у luau-lsp ~380 старых ошибок типов.
- Интеграционные тесты (`animation`, `audio`, `localization`, `integration`) не запускаются в Luau CLI:
  моки, заданные глобалами в `run_integration.luau`, не видны внутри `require`-модулей.
- Внутриигрового выбора языка нет: `LanguageSelector` ссылается на несуществующий
  `LanguageSelectorController`, события `SetLanguage` нет в `Shared/Net`.
- Документы отстают от кода: `GLOBAL_TASK_TRACKER.md` пишет «Stage 9 не начат», хотя DoorSystem
  уже есть; тест карты показывает layout v8 со 150 комнатами, а документы — 64.
- В корне репо закоммичены бинарные сборки (`build.rbxmx`, `out.rbxmx`, `output.rbxlx`,
  `test.rbxlx`, …, ~2,5 МБ), в `src/` лежит `AudioConfig.luau.bak`.
- В русском переводе фамилии оставлены латиницей («Д-р Hale») — при желании заменить на «Хейл».
