# Colony

[![Colony iOS and engine tests](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml)
[![Browser preview](https://github.com/mchusma/mars-colony/actions/workflows/web.yml/badge.svg)](https://github.com/mchusma/mars-colony/actions/workflows/web.yml)

Land one ship on Mars. Build the place a million people will call home.

Colony is an offline city builder for iPhone and iPad. Every 26 months the planets line up. Choose what to send, then live with that decision for six months before the fleet comes down. Run a corridor to the ice, hang a market over a junction, or save enough material for the first flight out of town.

![The first landing at dawn](../mars-game/Colony/landfall.jpg)

## Try it

- **In a browser** — Download `first-landing` from a successful [Browser preview run](https://github.com/mchusma/mars-colony/actions/workflows/web.yml), unzip it and open `first-landing.html`. Play from touchdown to the first resupply ship. All five landing sites work offline.
- **On iPhone or iPad** — Open [Colony.xcodeproj](../mars-game/Colony.xcodeproj) in Xcode 16 or later. Choose the Colony scheme and an iOS 17 or later simulator. To run on a device, set your signing team and bundle identifier.
- **In Simulator without building** — Download `tested-simulator-app` from a successful [Colony run](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml). Unzip the artifact and its inner archive, then drag `Colony.app` onto a running iPhone or iPad simulator on an Apple silicon Mac.

The [player and developer guide](../mars-game/README.md) covers controls, landmarks, save behavior, performance and tests.

![The same valley with a million residents](../mars-game/Colony/million.jpg)

## Contribute

The rules live in [Colony/Engine](../mars-game/Colony/Engine). The iOS app and the browser preview use the same Swift files. Start with a small change, add a test for any rule you change, and include a screenshot for visible changes. For gameplay bugs, include the landing site, in-game date and the steps that led there. For frame drops, include the device, iOS version and approximate city size.

Pull requests run the relevant checks on GitHub-hosted Linux and macOS runners.

## License

Colony is available under the [MIT License](../LICENSE). See the [map credits](../mars-game/README.md#credits) for the public-domain Viking imagery.
