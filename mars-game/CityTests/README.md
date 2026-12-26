# City checks

[City](https://github.com/mchusma/mars-colony/actions/workflows/city.yml) opens the offline game in Chrome and WebKit. [Colony](https://github.com/mchusma/mars-colony/actions/workflows/colony.yml) runs the same map inside iOS.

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
    City --> Free : 120 people and all needs local for 26 months
    Free --> Free : Next window passes
    Free --> Ask : Player requests a stop
    Ask --> Free : Independent city passes
```

The browser checks exercise the opening, reload, spending limit, flight, excess settlers, both kinds of pass, the independence trial and a manual stop after independence. The new game run starts with the standard ship. Only its clock is advanced. The separate forecast checks vary site, date, population, filters, chips and cargo. They compare the first shortage, population, supplies, filters and all six material balances against actual play.

Construction checks cover material shortages, tunnel extensions, crossings, upgrades, salvage and undo. Two earlier save formats keep their routes and flight orders. WebKit requests glass and polymers on the same flight and checks delivery after reloading.

The chart omits support changes, broadcast selection and resuming a delivery after independence. Those deliveries follow the same six-month rule. Time keeps running in menus and during flight. A mandatory request pauses the clock and cancels any unfinished gesture.

## Reading the motion report

Chrome reports intervals between animation frames with 4× CPU throttling. It repeats the same actions on a 1200 × 820 screen and a 375 × 667 phone at twice the pixel density. The short pan moves around town. The long pan crosses the edges of the cached ground. The zoom test measures movement and the return to full detail separately. Other checks turn the map, place and undo a building, change tools and pan across 397 structures. The log includes typical and slow frames. Physical phones still need device profiling.

The pixel check compares edits against a fresh drawing of each visible surface, including tunnels and buildings that cross the edge of the cache. It also interrupts a zoom with a pan and verifies that the final image uses the new camera position.
