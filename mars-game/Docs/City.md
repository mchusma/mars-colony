# From Starship to city

[**Play**](https://colony-made-on-mars.vercel.app/) · [Research](progression.png) · [Buildings](buildings.png) · [Flight rules](../CityTests/README.md)

Tap the planet for the [illustrated guide](https://colony-made-on-mars.vercel.app/#guide). Tap the chart to zoom. Each landing site saves separately on this device. If two tabs share a city, **Continue here** switches to the latest save.

![Four stages of a single Arcadia settlement](journey.png)

[Landing](landing.png) · [First station](station.png) · [City lights](night.png)

Try layouts without a budget in the [early design study](Proposals.html). Reload to start fresh.

[Desktop](Proposals.png) · [Portrait](Proposals-phone.png) · [Landscape](Proposals-landscape.png) · [Industry](study-chips.png) · [Goal](study-goal.png)

## Getting around

Bury the Starship. Put a mine on orange ore and a pump near blue ice. Both work on ordinary ground at lower yields. A survey near gold recovers a sample and four research points in four powered months.

| Action | Gesture |
| --- | --- |
| Build | Pick a tool. Tap or drag to any open spot. |
| [Place a station](iphone-tunnel.png) | Drag to see which factories it serves. Release to build. |
| Move a building | Deselect the tool and drag the building. |
| Inspect or upgrade | Tap a building with no tool selected. |
| Undo | Use the back arrow soon after an edit. |
| Pan and zoom | Drag the land. Pinch or scroll to zoom. |
| Fit the city | Tap the four corners on the camera bar. |

![An autonomous car on the road and a shuttle in the tunnel between the ship and the first station](commute.png)

Every building gets a free road. Cars and shuttles drive themselves.

A [station](station.png) costs 8 alloy and 8 blocks. The first connects to the Starship. Move or remove a stop and the city reroutes the tunnels. Old cities keep their original tunnels.

With two crews, a factory in the ring can start two new products per month. Overlapping rings count once.

On a keyboard use WASD to pan, Q and E to turn, F to frame the city, + and − to zoom, and Escape to leave a tool.

## Materials

Tap the crate for [stocks and monthly changes](materials.png). Pick a building to see your stocks at the top and its cost above the tools.

Tap the leaf to check local production. A full warehouse can still depend on imports.

| Landing | Independence |
| --- | --- |
| [<img src="landing-output.png" alt="Blocks are the first local material" width="250">](landing-output.png) | [<img src="local-output.png" alt="Five materials and 500 goods produced locally" width="250">](local-output.png) |

| Material | Local source | Uses |
| --- | --- | --- |
| Alloy | Mines and refineries | Frames and filters |
| Blocks | Regolith from the ship and mines | Tunnels and shielding |
| Glass | Kiln, twice as productive near a mine | Solar arrays and farms |
| Polymers | Polymer plant, 2 surplus water per batch | Pressure seals and circuits |
| Rare metals | Deep mining on ore | Reactors and electronics |

## Made on Mars

Tap the crate or leaf, then **Made on Mars**. Search for a product or pick a line. Each line makes 25 goods in sequence. Tap a component to visit its supplier.

| 20 lines | Chip recipe | Habitat computers |
| --- | --- | --- |
| [<img src="goods.png" alt="Production halfway to independence" width="220">](goods.png) | [<img src="chips.png" alt="Chips need wafers and circuit boards" width="220">](chips.png) | [<img src="computer.png" alt="Local robot arms and navigation chips" width="220">](computer.png) |

Crews start products automatically. You get one crew per 12 residents, rounded up. A [first batch](first-batch.png) shows up above the factory. A checkmark celebrates the 25th product.

**Prioritize** gives a line and its suppliers first pick of crews and materials. Air filters always come first. Local production uses fresh output. Leftovers accumulate in storage for construction.

Earth sends air filters and chips separately. The other 498 goods travel as supplies. Even one missing product keeps the city dependent.

| Local equipment | Effect |
| --- | --- |
| Hand drills | 25% cheaper stations |
| Circuit boards and air filters | Chips last three times as long |
| Survey drones | New surveys take half as long, rounded up |
| Tunnel borers | Half-price stations, replacing the drill discount |

Amber marks stalled lines. Moving a kiln away from its mine halves glass output. In [this city](bottleneck.png), that stops chips, robotics and computers. Move it back to restart all three.

## Research

Pick any project to queue its prerequisites. The ship earns one point each month. Every eight people can staff a lab for another point, up to three labs.

![Eighteen technologies, including textiles, medicine and robotics](progression.png)

## Resupply

Tap **Launch** to [plan your cargo](cargo.png) while the city runs. The clock stops in month eight. Request cargo or pass. Launches are 26 months apart. Each trip takes six months.

| Earth support | 1 | 2 | 3 | 4 | 5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Credits | 60 | 80 | 100 | 120 | 140 |

[Send a sample](flights.png) or premiere a show to earn a level. Broadcast a harvest at two farms, a night in the park with 24 residents, or a rover rally with two markets and 36 residents. Each takes three powered months. Reruns keep Earth interested. Shortages and quiet periods while dependent on imports can cost support.

| Cargo | Credits | Local replacement |
| --- | ---: | --- |
| 8 settlers | 20 | Homes near a market or park |
| 40 alloy | 20 | Mines and refineries |
| 40 blocks | 10 | Ship and mines |
| 24 glass | 10 | Kiln |
| 18 polymers | 10 | Polymer plant |
| 8 rare metals | 20 | Deep mine on ore |
| 420 supplies | 10 | Water, food, oxygen and replacement parts |
| 12 months of air filters | 10 | A workshop and one alloy per month |
| 72 chips | 20 | Local boards and filters stretch 24 months to 72. A working chip line ends imports. |

Tap a material icon to choose its crate, then use + or −. Each selection keeps its own count. Safe windows can pass automatically after the first. Edit the draft or choose **Stop for next request** to take control.

## Independence

![Upgrades and single-level structures](buildings.png)

Pair mines with refineries and farms with pumps. Give homes a market, a park and space away from refineries to let them add floors.

Chips need 36 residents, silicon wafers and circuit boards. The first chip recipe uses eight spare water, one glass and one rare metal per month. Residents get water first.

Keep all [500 goods](all-local.png) in production and supply 120 residents through dust for 26 consecutive months. An incoming flight, a delivery or a shortfall resets the count. You can keep building after independence.

In [one playthrough](../CityTests/play.mjs), eight settlers opened a mine in month three. Three shipments and 18 technologies later, 132 residents celebrated independence in month 291.

Older saves keep their city, orders and previous victory in the menu. The new trial starts at zero. Settled cities receive a window of spare parts to adapt.

![Independence in Arcadia](independence.png)

[The same city on a phone](city-phone.png)
