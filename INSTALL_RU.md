# Как поставить пакет (5 частей: графика, монстры, задания, умный ИИ, рентген)

Важно: код написан, но ни разу не запускался. В моей среде нет Luau, поэтому тесты
прогонит твой `scripts/check.sh`. Всё считается «Implemented / Not tested».

## Шаг 1. Файлы в репозиторий (5 минут)

1. Распакуй архив в корень репозитория THE LAST SIGNAL (там, где лежит `CLAUDE.md`).
2. Открой терминал в папке проекта и выполни `git status`.
   Должны появиться только НОВЫЕ файлы. Если git пишет `modified` у старого файла,
   остановись и напиши мне.
3. Открой своего ИИ-агента (Claude Code) и дай ему задание:
   «Выполни docs/AGENT_TASK.md». Он подключит модули к твоему коду и прогонит тесты.

## Шаг 2. Графика в Studio (10 минут, делаешь сам, код это не может)

1. Explorer → `Lighting` → Properties → `Technology` = `Future`.
2. Там же: `EnvironmentDiffuseScale` = 1, `EnvironmentSpecularScale` = 1, `GlobalShadows` включено.
3. Лампы: у неоновых блоков-ламп добавь внутрь `SurfaceLight` (Face = Bottom, Shadows = on,
   Brightness 1–2, Range 16). Неон оставь как «светящуюся колбу».
   Документация: https://create.roblox.com/docs/environment/lighting
4. Play → проходи между зонами: свет и туман должны плавно меняться за ~2,5 секунды.

## Шаг 3. Монстры в Studio (5 минут)

1. Нажми Play один раз и останови (чтобы Rojo синхронизировал DevTools), или просто
   убедись, что Rojo подключён.
2. View → Command Bar, вставь и нажми Enter:
   `require(game.ServerStorage.TLS_DevTools.MonsterRigBuilder).buildAll()`
3. В `ServerStorage` появится папка `TLS_MonsterModels` с четырьмя монстрами. Сохрани place.
4. Проверка: `require(game.ServerStorage.TLS_DevTools.MonsterRigBuilder).status()` пишет `OK`.
5. Анимации: скопируй монстра в `Workspace`, вкладка Avatar → Animation Editor → выбери его,
   сделай клип `Idle`, Publish to Roblox, ID вставь в `Config/MonsterAnimationConfig.luau`.
   Потом удали копию из `Workspace`. Пока ID пустые, работает старая процедурная анимация.
   Документация: https://create.roblox.com/docs/animation/editor

## Шаг 4. Проверка ИИ и рентгена (Play в Studio)

1. Play. В Output должно быть: `[TLS:Lighting] quality tier ...`,
   `[TLS:Director] Copy joined the board` (и остальные монстры).
2. Нажми **F7**: над монстрами появятся состояние, цель и последний приказ. Жёлтый шар это
   цель, красный это где монстр последний раз видел игрока, синий это последний шум.
3. Если COPY не появляется, в Output будет строка `[TLS:XRay] Copy not spawned: <причина>`.
   Пришли мне её.

## Шаг 5. Задания

`docs/OBJECTIVE_STORY_PASS_RU.csv`: все 55 заданий с причиной, предметом и реакцией монстров.
По колонке «предмет» строишь модели в Studio. Подсказки (`hint`) агент выведет в HUD.
