# Colony

[![Colony iOS and engine tests](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml)
[![City browser tests](https://github.com/mchusma/mars-colony/actions/workflows/city.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/city.yml)

Bury one Starship. Tunnel out to the ice. Grow a city that can let the next ship pass.

![One city from eight settlers to independence](../mars-game/Docs/journey.png)

[Research map](../mars-game/Docs/progression.png) · [Building costs](../mars-game/Docs/buildings.png) · [Six materials](../mars-game/Docs/City.md#materials) · [City guide](../mars-game/Docs/City.md)

## Play

- **Browser** — [Download City.html](https://raw.githubusercontent.com/mchusma/mars-colony/mars-game/mars-game/Colony/City.html) and open the saved file offline. The [City workflow](https://github.com/mchusma/mars-colony/actions/workflows/city.yml) also provides the game and map captures.
- **iPhone and iPad** — Pick a site and choose **Build a city**. **Land here** opens the separate million-resident campaign.
- **Simulator** — Unzip `tested-simulator-app` from [Colony](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml), then extract `Colony.zip`. Drag `Colony.app` onto a running simulator on an Apple silicon Mac.
- **Xcode** — Open [Colony.xcodeproj](../mars-game/Colony.xcodeproj) in Xcode 16 or later. Choose an iOS 17+ simulator, or set your team and bundle identifier for a device.

[Campaign guide](../mars-game/README.md) · [Campaign preview](https://github.com/mchusma/mars-colony/actions/workflows/web.yml) · [Landfall](../mars-game/Docs/Preview/landfall.jpg) · [Night view](../mars-game/Docs/Preview/night.jpg) · [iPad](../mars-game/Docs/Preview/ipad.jpg)

![The same valley with a million residents](../mars-game/Colony/million.jpg)

## Contribute

Include tests for [rule changes](../mars-game/Colony/Engine) and screenshots for UI changes. Bug reports are most helpful with the site, game date, device and steps to reproduce.

## License

Colony is available under the [MIT License](../LICENSE). See the [map credits](../mars-game/README.md#credits) for the public-domain Viking imagery.
