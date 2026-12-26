# Colony

[![Colony iOS and engine tests](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml)
[![Browser preview](https://github.com/mchusma/mars-colony/actions/workflows/web.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/web.yml)

An offline Mars city builder for iPhone and iPad. One ship, five landing sites and a million future neighbors.

![The first landing at dawn](../mars-game/Colony/landfall.jpg)

<p align="center">
  <img width="32%" src="../mars-game/Docs/Preview/title.jpg" alt="Pick a landing site on Mars">
  <img width="32%" src="../mars-game/Docs/Preview/build.jpg" alt="A new solar field beside the landing pad">
  <img width="32%" src="../mars-game/Docs/Preview/million.jpg" alt="A million people in Phlegra Montes">
</p>

## Play

- **Browser** — Unzip `first-landing` from [Browser preview](https://github.com/mchusma/mars-colony/actions/workflows/web.yml) and open `first-landing.html`. Play through the first resupply.
- **Simulator** — Unzip `tested-simulator-app` from [Colony](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml), then extract `Colony.zip`. Drag `Colony.app` onto a running simulator on an Apple silicon Mac.
- **Xcode** — Open [Colony.xcodeproj](../mars-game/Colony.xcodeproj) in Xcode 16 or later. Choose an iOS 17+ simulator, or set your team and bundle identifier for a device.

[Guide](../mars-game/README.md) · [Web preview screenshot](../mars-game/Docs/Preview/web.png) · [Landfall](../mars-game/Docs/Preview/landfall.jpg) · [Night view](../mars-game/Docs/Preview/night.jpg) · [iPad](../mars-game/Docs/Preview/ipad.jpg)

![The same valley with a million residents](../mars-game/Colony/million.jpg)

## Contribute

Include tests for [rule changes](../mars-game/Colony/Engine) and screenshots for UI changes. Bug reports are most helpful with the site, game date, device and steps to reproduce.

## License

Colony is available under the [MIT License](../LICENSE). See the [map credits](../mars-game/README.md#credits) for the public-domain Viking imagery.
