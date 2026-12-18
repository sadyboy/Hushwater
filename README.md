# Hushwater

iOS 16+, Swift 5, SpriteKit, без внешних библиотек. Весь текст в игре на английском.

## Запуск
1. Открыть `Hushwater.xcodeproj` в Xcode 15 или новее.
2. Target Hushwater → Signing & Capabilities: выбрать команду и заменить `com.example.hushwater` на свой bundle ID.
3. Выбрать iPhone и нажать Run.

## Где что лежит
- `App` — запуск, делегаты, контроллер со `SKView`
- `Core/Catalog.swift` — рыбы, удочки, здания, задания, уроки, значки. Баланс и тексты меняются здесь
- `Core/Store.swift` — прогресс в UserDefaults
- `UI` — кнопки, прокрутка, переход-волна, фигурки из нарезанных частей, анимации уроков
- `Scenes` — экраны
- `Assets.xcassets` — нарезанные PNG @2x и @3x. Рыба: `f_` тело, `t_` хвост, `p_` плавник. Рыбак: `an_body`, `an_head`, `an_arm`, `hat_1…4`, `rod_1…5`
- `Fonts` — Caprasimo и Bricolage Grotesque, лицензия SIL OFL (файлы лицензий рядом)
- `Sounds` — звуки синтезированы для этого проекта
