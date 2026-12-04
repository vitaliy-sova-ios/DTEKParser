<p align="center">
  <img src="DTEK/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="104" alt="Іконка застосунку з календарем і блискавкою">
</p>

<h1 align="center">ДТЕК · Графіки відключень</h1>

<p align="center">
  Графік на сьогодні й завтра за адресою або чергою<br>
  для мереж ДТЕК у Дніпрі та області.
</p>

<p align="center"><strong>iOS</strong> · Swift · SwiftUI</p>

## Скриншоти

<p align="center">
  <a href="docs/screenshots/start.png"><img src="docs/screenshots/start.png" width="236" alt="Початковий екран з кнопками «Додати адресу» й «Обрати чергу»"></a>
  <a href="docs/screenshots/address.png"><img src="docs/screenshots/address.png" width="236" alt="Форма додавання адреси з полями населеного пункту, вулиці та номера будинку"></a>
  <a href="docs/screenshots/schedule.png"><img src="docs/screenshots/schedule.png" width="236" alt="Графік черги з перемикачем «Сьогодні / Завтра» та інтервалами зі світлом і без світла"></a>
</p>

## Як користуватися

- **За адресою.** Виберіть населений пункт, вулицю й будинок із підказок. Застосунок визначить чергу й збереже адресу.
- **За чергою.** Виберіть свою чергу зі списку. Під час наступного запуску застосунок відкриє графік збереженої адреси або черги. Якщо адрес кілька, покаже їх список.
- **Оновлення.** Графік показує інтервали зі світлом і без світла. За дозволом застосунок надсилає сповіщення, коли у фоновому режимі виявляє зміни.

## Збірка

Застосунок підтримує iOS 16.6 і новіші версії. Відкрийте [DTEK.xcodeproj](DTEK.xcodeproj) в Xcode 26 або новішому, оберіть схему **DTEK** та запустіть її на iPhone Simulator.

```bash
xcodebuild -project DTEK.xcodeproj -scheme DTEK \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## Джерела даних

- [ДТЕК Дніпровські електромережі](https://www.dtek-dnem.com.ua/ua/shutdowns) публікує графіки відключень.
- [YASNO](https://static.yasno.ua/dnipro/outages) надає підказки адрес і черги.
- [outage-data-ua](https://github.com/Baskerville42/outage-data-ua) використовується як резервне джерело графіків.
