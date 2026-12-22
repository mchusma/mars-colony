# Colony (working title)

A Mars city builder for iPhone and iPad, set in the *After the Singularity* timeline. It opens with the first Starship landing in November 2031. You win with a million residents, every need made on Mars, and 26 months with the port to Earth closed. After that, the ships leave from Mars.

Open `Colony.xcodeproj` in Xcode 16 or later and run on iOS 17 or later. Set your own team and bundle identifier to run on a device.

The Release build is under 4 MB. Every push builds it, plays the opening with real touches in an iPhone simulator, and takes pictures of grown colonies on an iPhone and an iPad.

**Not checked yet:** frame rate in the largest cities and how the music sounds, which need a real device.

## How it plays

- **The launch is your turn.** The planets line up every 26 months. The clock stops while you choose what the Starships carry, plus one special load out of three. The fleet lands six months later and the city keeps running in between.
- **Five real landing sites.** Four are candidate Starship sites in the north, and Meridiani Planum is the hard one. Water, iron, sunlight and terrain differ.
- **Learn your way to independence.** There are 18 technologies, each marked by how proven it is today.
- **Corridors are the roads.** A building works only when it touches a corridor that leads to a landing pad. Some buildings work better side by side.
- **Buildings grow.** Outpost, town, district, city. Population and technology unlock each step.
- **Starships grow too.** V3 lands 100 tonnes, V4 lands 200 from 2034, and an 18 meter wide Starship lands 800 from 2060.

One finger builds while a tool is held and moves the map otherwise. Two fingers move, zoom and turn it.

## Layout

- `Colony/Engine`: the rules, with no graphics.
- `Colony/Art` and `CityScene.swift`: the land, the models and the light. Every model is generated in code.
- `Colony/UI`: the interface. `Look.swift` holds the colors, type and mission patches.
- `Colony/Sound.swift`: effects and music, synthesized as the game runs.
- `Colony/Game.swift`: connects them and keeps the clock.

## Light checks, without building the app

- `Tools/check.sh`: rule tests, and a scripted player that has to win at every site.
- `Tools/ui.sh Tools/play.swift`: runs the real controller through a launch, a landing and a save. It writes a save file, so set `CFFIXED_USER_HOME` to an empty folder first.
- `Tools/ui.sh Tools/screens.swift <folder>`: draws the interface.
- `UITests` plays the opening by touch. It runs in the cloud build.
- `Tools/preview.sh Tools/sheet.swift <out.png> 0 4 0`: draws a sheet of models.

The Mars map is the Viking MDIM 2.1 color mosaic (NASA/USGS), public domain, from Wikimedia Commons.
