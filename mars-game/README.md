# Colony

## Build a city

[**Play now**](https://colony-made-on-mars.vercel.app/) · [City guide](Docs/City.md) · [Tech tree](Docs/progression.png) · [Buildings](Docs/buildings.png) · [Production](Docs/City.md#made-on-mars)

Place buildings and tunnel stations. The city lays roads, connects stations and runs every vehicle. Broadcasts and samples earn a bigger launch budget. Time runs until a supply request needs your decision.

On iPhone, open the [game](https://colony-made-on-mars.vercel.app/) in Safari and choose **Share → Add to Home Screen**. Launch it once online. You can also open a downloaded [City.html](Colony/City.html) or choose **Build a city** in the iOS app. Each installation keeps its own saves, one per landing site.

Tap the crate, then **Made on Mars**. Five materials feed 20 production lines. Bring all 500 goods online, from air filters to habitat computers, and keep 120 residents supplied through 26 months without imports.

![A playthrough from a buried Starship to an independent settlement](Docs/journey.png)

[City tests](https://github.com/mchusma/mars-colony/actions/workflows/city.yml) play a complete city in Chrome and exercise the touch controls in WebKit. The camera reuses scenery while you move. Cars and tunnel shuttles animate at up to 30 fps and respect Reduce Motion. [Motion checks](CityTests/README.md) use CPU throttling. Frame rates on older physical devices still need measurement.

<details>
<summary>Small phone performance in Chrome</summary>

[This run](https://github.com/mchusma/mars-colony/actions/runs/52072133027) used a 375 × 667 viewport, 750 × 1334 canvas and 4× CPU slowdown. Times between animation frames are in milliseconds. Lower is faster.

| Action | Frames | Median | 95th percentile | Slowest |
| --- | ---: | ---: | ---: | ---: |
| Pan across the valley | 180 | 18.8 | 26.3 | 32.0 |
| Zoom | 48 | 16.7 | 17.4 | 17.5 |
| Finish zooming | 38 | 17.0 | 25.4 | 29.3 |
| Fit and rotate | 65 | 16.8 | 28.6 | 37.4 |
| Place and undo | 36 | 16.7 | 23.5 | 24.5 |
| Pan past 397 buildings | 120 | 17.2 | 21.7 | 23.7 |
| Large city edit | 36 | 17.0 | 52.6 | 59.4 |
| Production and cargo | 52 | 16.9 | 36.0 | 58.2 |

The first five rows use the [city after independence](Docs/city-phone.png). The next two use 397 buildings, including 30 stations. The last opens [production](Docs/goods.png), advances a month as a dust front clears and edits a resupply request. Large edits and menus can still hitch. Runner load, GPU and screen size affect the results.

</details>

### Hosting

[City.html](Colony/City.html) contains the game, its WebP artwork and touch controls. For an installable site, serve that file as `index.html` alongside the contents of [CitySite](CitySite/) at the root of a dedicated HTTPS origin. The service worker saves the game for offline use and checks for updates in the background. Reopen the game to load a downloaded update.

## Land here

The separate iPhone and iPad campaign is set in the *After the Singularity* timeline. It opens with the first Starship landing in November 2031. You win with a million residents, every need made on Mars, and 26 months with the port to Earth closed. After that, the ships leave from Mars.

Open `Colony.xcodeproj` in Xcode 16 or later and run on iOS 17 or later. Set your own team and bundle identifier to run on a device.

The game works offline. A single colony is saved locally. Starting a new one replaces it after confirmation.

![Town book illustrations at landing and at one million residents](Docs/skyline.png)

## How the campaign plays

- **The launch is your turn.** The planets line up every 26 months. The clock stops while you choose what the Starships carry, plus one special load out of three. The fleet lands six months later and the city keeps running in between.
- **Five real landing sites.** Four are candidate Starship sites in the north, and Meridiani Planum is the hard one. Water, iron, sunlight and terrain differ.
- **Learn your way to independence.** There are 18 technologies, each marked by how proven it is today.
- **Connect the colony.** Build next to a pad or run a corridor out from it. Green diamonds connect immediately. Amber deposits still need a corridor. Use the scope on a well or refinery to find the nearest usable deposit.
- **Open the town book.** Try a solar field east of the landing pad and a corridor south of it. Both touch the corridor, counting corners. Tap the book, choose the arrival deck, then tap a green diamond. Each of the six landmarks lifts the morale target by two while connected. Clearing one leaves the corridor in place. A green dot on the book marks a project you can build. The illustrated skyline reflects the site and the landmarks you have built. Revisit opening days in Stories, along with the panoramic illustrations for the landing, the first crew and the millionth resident.
- **Frame a view.** The camera pauses the calendar. Pan, turn and zoom, try different times of day, and tap Done to restore the original light and speed.
- **Buildings grow.** Outpost, town, district, city. Population and technology unlock each step.
- **Starships grow too.** V3 lands 100 tonnes, V4 lands 200 from 2034, and an 18 meter wide Starship lands 800 from 2060.

Before the port closes, the town checks whether births could outpace local supplies. The estimate assumes full morale and current housing capacity. Closing the port turns back any incoming fleet.

One finger builds while a tool is held and moves the map otherwise. Two fingers move, zoom and turn it.

## Campaign layout

- `Colony/Engine`: the rules, with no graphics.
- `Colony/Art` and `CityScene.swift`: the land, the models and the light. Every model is generated in code.
- `Colony/UI`: the interface. `Look.swift` holds the colors, type and mission patches.
- `Colony/Sound.swift`: effects and music, synthesized as the game runs.
- `Colony/Game.swift`: connects them and keeps the clock.

## Campaign performance and device checks

The normal target is 60 fps. Devices below 5 GiB of memory and devices starting in Low Power Mode use simpler meshes, fewer shadow samples and a lighter terrain shader. This compact mode targets 30 fps and caps 3D rendering at roughly 950,000 pixels. Low Power Mode or serious thermal pressure during play also lowers the frame target, resolution and shadow quality, and turns off multisampling, HDR and bloom. SwiftUI stays at the display’s native scale.

Audio starts off the main thread. A serial queue synthesizes sounds, with an 8 MiB cost target for the note cache. Muting or leaving the game cancels pending playback. Dragging batches geometry updates and skips per-building animations.

During play, the map samples the time between rendered frames. If at least 10% run late in two consecutive one-second windows, it reduces the pixel budget in steps to 75% and then 50%. Twenty clean windows restore one step. A long pause resets the observation window so returning from a sheet or another app does not count as sustained load.

In a Debug copy, use `-compact` to force the reduced settings and `-stats` to see SceneKit statistics. For device verification, compare a fresh landing with a million-person save. Pan and rotate at both zoom limits, draw corridors through a dense district, and watch a fleet land at dusk. Check frame times, peak memory and heat on the oldest supported hardware. The targets are unverified on physical devices.

## Test tools

[Colony on GitHub Actions](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml) runs three jobs in parallel on GitHub-hosted runners. Use the Linux job for fast rules feedback. It runs `swift test -c release` against the same engine as the app, including ten scripted campaigns across five sites. The Mac jobs check the unsigned release size and play the app in an iPhone simulator. Download `tested-simulator-app` for the exact debug app, `touch-screenshots` for the UI tests, and `screenshots` for grown colonies on iPhone and iPad. Simulator memory figures and frame times do not establish physical device performance.

[Browser preview](https://github.com/mchusma/mars-colony/actions/workflows/web.yml) is a separate Linux job. It runs the Swift engine ahead of time and embeds a small tree of outcomes in one offline HTML file. Chrome taps through five sites, both construction orders, three cargo splits and all three special loads per window. Download the `first-landing` artifact and open `first-landing.html` to try the opening. This preview ends at the first resupply. The full campaign, SwiftUI controls and SceneKit renderer run in the iOS app.

### Additional tools

- `Tools/check.sh`: rule tests, and a scripted player that has to win at every site.
- `Tools/ui.sh Tools/play.swift`: runs the real controller through a launch, a landing and a save. It writes a save file, so set `CFFIXED_USER_HOME` to an empty folder first.
- `Tools/ui.sh Tools/screens.swift <folder>`: draws the interface.
- `UITests` checks the first visible landing, [station placement](Docs/iphone-tunnel.png), materials, [production](Docs/chips.png), [resupply](Docs/cargo.png) and save recovery on iPhone. Campaign tests cover the arrival deck, scenic controls and repeated taps. Each test uses a separate temporary save.
- `Tools/preview.sh Tools/sheet.swift <out.png> 0 4 0`: draws a sheet of models.

## License

Colony is available under the [MIT License](../LICENSE).

## Credits

The app icon and three chapter illustrations were generated for Colony with OpenAI image generation. The skyline in the town book is drawn in SwiftUI from the current settlement.

The Mars map uses the public-domain [Viking MDIM 2.1 color mosaic](https://commons.wikimedia.org/wiki/File:Mars_Viking_MDIM21_ClrMosaic_1km.jpg) by NASA and USGS, via Wikimedia Commons.
