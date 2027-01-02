# Buildmode

`/datum/buildmode` is given to a client by `togglebuildmode()` and takes its clicks for as long as it lasts. What those do is up to
its `mode`, one of the tools in `submodes`. With the Fallout 13 terminal the tools are picked and set in its BUILD window
(`code/_onclick/hud/f13_hud/f13_build.dm`), and closing that leaves build mode. Without it, there are buttons in the corner of the screen.

## Tools

| Tool | Left click | Right click | Middle click, or alt and left |
| --- | --- | --- | --- |
| PLACE (`advanced`) | Places the picked type | Removes what is clicked | Picks the type of what is clicked |
| WALLS (`basic`) | Ground, plating, floor, wall, reinforced wall. With ctrl a window, with alt an airlock | Takes it down again, or deletes the thing | |
| COPY | Places a copy | Picks what to copy | Same as right |
| AREAS (`area_edit`) | Adds the tile to the picked area | Picks the area | Same as right |
| VARIABLE (`varedit`) | Sets the variable | Resets it | Takes the value of what is clicked |
| THROW (`throwing`) | Throws it there | Picks what to throw | Same as right |
| EXPLODE (`boom`) | Explodes there | | |
| GENERATE (`mapgen`) | Two corners, then runs the picked generator between them | Calls it off | |

PLACE and AREAS can also be used on a line, a box or (PLACE) the outline of a box. Two clicks with the same button do it, and the
other button calls it off. In those shapes the right button of PLACE clears all tiles, of the kinds of things that are switched on.

## Making a tool

Override `use_on()` for one tile and `use_region()` if it has `shapes`, `pick_up()` if something can be picked, and `put_page()` and
`page_act()` for its part of the window. Anything that can be undone goes through `BM.begin()` and then `place()`, `remove()`,
`scrape()`, `paint()` or one of the `note_` procs, which write down how to undo it. What was deleted comes back as a new one of its
type. Players, and things with players in them, are never deleted. Use `BM.tell()` to say how it went.
