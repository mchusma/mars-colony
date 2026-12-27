# City checks

[City](https://github.com/mchusma/mars-colony/actions/workflows/city.yml) opens the offline game in Chrome and WebKit. [Colony](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml) runs the same map inside iOS.

The [offline check](offline.mjs) opens a city with a missing icon and places a station in Chrome and WebKit. It checks recovery from a server error, a background update, an unchanged version and a fully offline reload. All seven images must load. After a round trip to Glacier without a connection, the station, tunnel, road and remaining alloy must match the saved city in Arcadia.

It also opens Arcadia in two tabs. Closing the older tab and moving play back to it must both preserve the newer solar array and stations.

## Flight rules

```mermaid
stateDiagram-v2
    state "City running" as City
    state "Request resupply" as Ask
    state "Ship inbound" as Ship
    state "Independent city" as Free
    [*] --> City : Bury Starship
    City --> Ask : Month eight
    City --> Ask : Window opens [imports or manual stop]
    City --> City : Safe window passes
    Ask --> Ask : Reload or try to dismiss
    Ask --> Ask : Draft over budget [request disabled]
    Ask --> City : Pass
    Ask --> Ship : Request within budget
    Ship --> City : Land six months later
    Ship --> City : Land with too few beds [excess settlers return]
    City --> Free : 120 people, 500 goods and all needs local for 26 months
    Free --> Free : Next window passes
    Free --> Ask : Player requests a stop
    Ask --> Free : Independent city passes
```

The browser checks exercise the opening, reload, spending limit, flight, excess settlers, both kinds of pass, the independence trial and a manual stop after independence. The new game run starts with the standard ship. Only its clock is advanced. The 144 forecast checks vary site, date, population, filters, chips and cargo. They compare shortages, population, supplies, filters, chips, all five material balances, fractional output and tooling against actual play.

Construction checks cover free roads, automatic tunnels, moving stations, overlapping service areas, upgrades, salvage and undo. A two-building scene checks that both vehicles move on screen without input. The 397-building test includes 30 stations and limits visible traffic to 14 vehicles. Three earlier save formats migrate to version 4. WebKit requests glass and polymers on the same flight and checks delivery and production priority after reloading.

The chart omits support changes, broadcast selection and resuming a delivery after independence. Those deliveries follow the same six-month rule. Time keeps running in menus and during flight. A mandatory request pauses the clock and cancels any unfinished gesture.

The flight check makes a supply ship land as a sample leaves. It looks for a ship on each side of the pad and skips past the animation to catch lingering exhaust. It also checks that the same resource buttons stay under a finger as stocks change. Under Reduce Motion, deliveries still arrive without animating the ship.

## Production and independence

```mermaid
stateDiagram-v2
    state "Imported parts" as Imports
    state "Waiting for a crew" as Queue
    state "Local production" as Making
    state "Paused" as Paused
    state "500 goods" as All
    state "26 months without imports" as Trial
    state "Request resupply" as Window
    state "Independent" as Win
    [*] --> Imports
    Imports --> Queue : Player connects a facility and its suppliers
    Queue --> Making : Crew starts a design [power and inputs available]
    Making --> Queue : Next design waits for a crew
    Making --> Paused : Power, plant, part or material lost
    Paused --> Making : Player restores supply
    Making --> All : Last design starts
    All --> Trial : Month ends [120 residents, dust covered, no ship]
    Trial --> All : Ship requested or arrives
    Trial --> All : Needs fall short through dust
    Trial --> Paused : A line stops
    Trial --> Win : Month 26 ends
    Trial --> Window : Month 26 ends on a manual stop
    Window --> Win : Player answers the request
    Win --> Win : Keep building
```

The tests check a one-crew priority change, 499 versus 500 active products, an interruption in month 26, a simultaneous launch decision and a saved celebration. The chart combines the 20 production queues and omits partial batches. The engine keeps material amounts in hundredths until whole units reach the warehouse.

The catalog check requires 500 unique names, positive material bills and components supplied by earlier lines. Every priority order must preserve those dependencies. Air filters and chips have separate reserves. For other missing goods the monthly supplies charge is `ceil(missing × residents / (498 × 8))`.

## Reading the motion report

Chrome reports intervals between animation frames with 4× CPU throttling. It repeats camera moves and city edits on a 1200 × 820 screen and a 375 × 667 phone at twice the pixel density. The short pan moves around town. The long pan crosses the edges of the cached ground. The zoom test measures movement and the return to full detail separately. Other checks turn the map, place and undo a building, change tools and edit a city of 397 structures.

The phone also visits a half-finished settlement, opens the production grid, advances a month, inspects chips and switches between two cargo types. The log separates time spent handling each action from frame intervals and map painting. Physical phones still need device profiling.

The pixel check compares edits against a fresh drawing of each visible surface, including roads, tunnels and buildings that cross the edge of the cache. It also interrupts a zoom with a pan and verifies that the final image uses the new camera position. A dust front must cover the viewport and clear again without replacing the cached map.
