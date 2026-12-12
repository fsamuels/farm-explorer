# What's new

The highlights of Farm Explorer, newest first. For the full technical history, see
[docs/project/decisions.md](docs/project/decisions.md).

This file is shown in the game's What's New dialog (the C key), so write it for
players. Every release block is a `## Date: Title` heading, then a one-line
`> summary` (at most 140 characters), then `- ` bullets. After editing it, run
`cd project && godot --headless -s ../tools/build_release_notes.gd` and commit the
regenerated `project/scripts/release_data.gd`; `tests/test_release_notes.gd`
fails if the two disagree.

## December 12: Moon phases, lights at night, a compass and capture mode
> Real moon phases, lights at night, a compass that shows which way you face, and capture mode (X) to mark what to build next.
- **Moon phases.** The moon now has tonight's real phase: a thin crescent low in the west after sunset, a half moon high at dusk, a full moon rising as the sun sets. It rises about 50 minutes later each day, and a pale moon can hang in the daytime sky.
- **Darker nights at new moon.** A crescent gives less light than a full moon and washes out fewer stars, so the Milky Way shows best around the new moon.
- **Moon button.** In the sky menu (G) the Moon button now steps through tonight's phase, always full and no moon.
- **Windows glow.** As it gets dark, the House's and the Shop's windows glow warm yellow.
- **Porch lights.** Lanterns by the doors of the House and Sally's House, and barn lights over the garage, Shop and Back Barn doors, come on at dusk and go off at sunrise. They come on in a dark storm too.
- **Compass strip.** A heading bar across the top of the screen shows north, south, east and west and the exact bearing you face, walking or driving.
- **Capture mode (X).** Walk the farm and mark what you'd like built or fixed: a spot and the way you face, a path you walk (Q drops each point, or one every few feet by itself), an area, or the thing under the crosshair. Type a note for each, and each gets a screenshot.
- **Measured for you.** The panel shows each path's points and length in feet. Saving adds every leg's length and direction, the area inside, and where it is in words, like "12 ft W of Back Barn NW corner".
- **Ready to paste.** Leaving capture mode saves it all in a folder on your computer and copies a write-up to the clipboard, ready to paste into a chat with an AI. 7 opens the folder.

## December 4: Fruit picking bins
> Two off-white fruit picking bins, the big square kind used for apples, each with a 5 ft post and a black hay bag.
- **Two picking bins.** Big square plastic bins, the kind used for apples, stand exactly where the drone photo shows them, each turned to match.
- **Hay bags.** Each has a 5 ft post beside it. A black bag holding a full 90 lb bale leans against the top of the post at about 45 degrees, reaching down into the bin, and is strapped to the bin's far inside wall.

## December 3: Four seasons
> Press U to move through spring, summer, autumn and winter: the ground, leaves, fog and snow change, and leaves drift down.
- **Four seasons (U).** Press U to glide to the next season, or pick one in the sky menu (G). There is a Year button there too that lets the seasons turn by themselves, about a minute each.
- **Ground and hills.** The grass greens up in spring, turns golden brown in autumn and goes cool and dull in winter. The distant hills follow, with snow on the mountains in winter.
- **Leaves.** New pale green leaves in spring, gold, yellow and red in autumn, then bare branches in winter. Birches go gold, willows yellow and cherries red. Leaves drop out a few at a time as the year turns.
- **Falling leaves.** Orange and gold leaves tumble down around you in autumn, and pale blossom petals in spring.
- **Winter fog and snow.** Winter brings a mist over the farm and patchy snow that stays on the ground and roofs. Autumn mornings have a light haze.
- **Summer is how it was.** The game starts in summer, looking just as before.

## December 3: A truer pond, willows, a cherry tree, paddock gates and a weather station tour
> The pond follows its real shoreline, willows ring it, a cherry tree grows by the barn, gates open the paddocks and V starts a weather tour.
- **A truer pond.** The pond's outline now follows the shoreline in the drone photos: a round bowl at the east end, a thin winding channel, and a big lobe in the middle. It is smaller than it was. The fountain, the willows and the ditch's pipe moved to match.
- **A wall of willows.** Hundreds of tall, slim willows crowd the banks round most of the pond, one to four deep, just like in the drone photos. You can walk through them to the water.
- **Big willows.** A dozen big, bushy Pacific willows stand among them, most of them in a tall row across the middle of the pond.
- **Russian olives.** Silvery grey-green trees along the south bank of the long east arm and at the far east end.
- **Odd ones out.** A dark conifer, a tree in orange fall colour and a dead snag at the west end, a few bare shrubs, and a dark-leaved willow at the east end.
- **Room to paddle.** The kayaks' spot is kept clear, and no tree stands out in the open water.
- **The barn in view.** The trees on the pond's south-east bank are cleared so you can see the barn from the House, and the trees at the far east end stand back from the driveway.
- **A Rainier cherry.** A 15 ft cherry tree, hung with yellow and red cherries, now grows in the strip of grass south of the barn.
- **Paddock gates.** Three new swinging gates in the fence along the west side of the back paddocks: north, a wide middle one and south. Press E to open or close them.
- **Weather station tour (V).** Five spots, best first: the front lawn east of the House, then the West, East, Northwest and South pastures. Each says why it works and what holds it back: trees, buildings, Wi-Fi range and horses.
- **A station at each stop.** A pole with a tripod, the white radiation shield, a rain gauge, a solar panel, and wind cups and a vane that turn with the wind. A tall beam and a label mark it from far off.
- **It runs itself.** Every 20 seconds you're taken to the next spot, standing a few steps from the station. Walk and look around as much as you like.
- **Or take the wheel.** Right arrow goes on, left arrow goes back, down arrow pauses, and V or Esc ends the tour. The Things to Do card (H) has a button for it too.

## November 28: A fountain in the pond
> A floating fountain now plays in the pond where the ditch comes in, with five spray patterns and coloured lights you can change.
- **Where it is.** Out in the open water off the pipe where the ditch empties into the pond. It floats on the water and rises and falls with the pond.
- **Five spray patterns.** A tall geyser, a crown, three tiers, low arches, and a dancing routine that chases round the ring, swells, takes turns and ends in a tall finale.
- **Lights.** A lamp under each jet lights the water. Pick white, warm, red, amber, green, aqua, blue, purple or rainbow, and steady, pulse, chase, colour wheel, twinkle or follow the water. There are three brightness steps.
- **On, off or Auto.** On Auto, the lights come on after sunset and go off before sunrise.
- **Needs water.** The pump only runs once the pond has water over it. Open the weir or pick a pond level in the sky menu.
- **In the sky menu.** Press G and use the new Fountain section to switch the pump and choose the patterns, colours and lights.

## November 26: A cartoon workshop in the garage
> The garage is now a cluttered mad-scientist workshop, drawn like a cartoon with thick black outlines.
- **A long workbench wall.** Navy cabinets with a door hanging open, a pegboard of gears and spools, a big corkboard of notes joined by red-pinned string, a wall clock and a mountain calendar, and on the counter a pickle, flasks on tripods, a parts cabinet and a radio.
- **Odds and ends.** Two gas cylinders, a work table with a vise, a utility sink, metal shelves with a "TIME TRAVEL STUFF" box, an eyeball, a spiked mace and a crown, a washer and dryer, a shovel and a broom.
- **Cartoon look.** Every prop has a thick black outline. There are heavy beams, fluorescent lights, puddles and a stray sock on the floor.
- **Still clear.** The stairs down to the shelter, the two garage doors and the door to the house are all kept clear.

## November 26: The House's front porch and garage doors
> The front of the House now has its covered porch and more windows, and the garage has its two doors, like the photos.
- **A covered porch.** White posts hold up a shallow shingle roof over a porch the length of the front, with two steps down to the front door.
- **More windows.** The front wall gets the windows the real one has, either side of the door, on the same pale blue siding as the back.
- **Two garage doors.** The garage's north end has two ribbed roll-up doors; press E at one to roll it up. A strip of concrete runs out in front of them.
## November 26: An old Russian olive forest
> North of the House and its back yard, the Russian olives are now a thick old forest of tall trees with young ones growing up between.
- **Old-growth olives.** Along the north side by the House the scattered trees are now a deep stand of about seventy, most of them big old 20 to 25 foot trees, with younger ones coming up underneath. From the back yard they make a solid wall of crooked trunks and silvery leaves.
- **Still thick to the east.** The band toward the round corral is a little denser too, and the west end is unchanged.

## November 26: Thirty back-yard ideas under open sky
> Thirty new back-yard ideas to step through with O, and not one puts a roof over the hot tub, so you can soak under the stars.
- **Thirty ideas.** Stand in the back yard and press O to step through them, best fit first, with the five just-for-fun ones still at the end.
- **Open sky over the tub.** Every roof, pavilion and gazebo stops short of the water. The idea with a roof over the tub is gone.
- **New ideas.** A stargazing deck with loungers, a fire beside the tub, a bar facing the tub, a run-in shed, a winter windbreak, a sauna a step from the tub, a cold plunge and shower, a dark-sky yard with a hammock, and more.
- **Fuller yards.** Each idea now fills the whole yard: a vegetable garden, a greenhouse or a firewood and propane corner by the garage; Adirondack chairs round a fire ring, cornhole, horseshoes or hay bales on the lawn; a long table, picnic tables or a pergola in the middle; and loungers, a towel line or a hammock to the south. Every tub has a towel post, step lights and a side table.

## November 26: Inside the House
> The House now has real rooms inside: a kitchen, dining area and living room. The bomb shelter's trap door has moved to the garage.
- **Kitchen.** In through the back slider, the kitchen is on your left: oak cabinets on green walls, a black stove and fridge, a sink under the window, a peninsula with a stool and a brown-and-beige tile floor.
- **Dining and living.** The dining table and chairs stand on the right, under a navy accent wall. The living room is ahead and to the left, with a sofa, futon, rug, cedar chest and TV, all on wood floors with yellow walls.
- **Front door.** The front door is slate blue now, with glass panels either side and more windows along the front wall.
- **Pantry and garage.** A small pantry off the north side of the kitchen has shelves and a door into the garage.
- **Shelter hatch moved.** The trap door to the bomb shelter is now in the garage floor. A short tunnel leads under the House to the same blast door and rooms.

## November 25: The back-yard trees, corrected
> The tall back-yard trees now look like your poplars: grey-brown furrowed trunks and broad green leaves, not white birch bark.
- **Poplar-style trees.** The seven tall trees in the back yard were built with white birch bark. They now have thick, furrowed grey-brown trunks that flare at the base, bare lower trunks, a narrower crown and broad heart-shaped leaves.

## November 25: Russian olive trees
> Old silvery Russian olive trees now line the farm's north side, thin at the west end and thick toward the round corral.
- **Russian olives.** About thirty trees, 15 to 25 feet tall, with several crooked stems, dark rough bark and silvery-green leaves, stand along the north side of the farm where they show in the aerial imagery. You can walk under the branches but not through the trunks.

## November 25: Birches and a shed in the back yard
> Seven tall white birches and a little grey shed with a red door now stand in the back yard, leaving the south-west view open.
- **Birch trees.** Seven paper birches, about forty feet tall, with white bark, dark scars and small yellow-green leaves. Four stand in a line in the middle-west of the back yard and three more in a line just west of them. You can walk under the branches but not through the trunks.
- **A view to the wind farm.** The trees close off the north-west of the yard and leave a gap to the south-west.
- **The little shed.** A small weathered shed with a shingled roof and a red door stands in the yard's north-west corner, with a low deck in front you can walk up onto. It is closed up for now, so you can't go inside.

## November 25: Controller support
> Play with a gamepad: sticks to move and look, buttons for doors, torch, sky menu and map, so it works on a TV.
- **Play with a controller.** Plug in or pair an Xbox, PlayStation or similar gamepad. Left stick moves (a light push is a slow walk) and drives, right stick looks, A jumps, X opens doors and gets in and out of cars, and the right trigger burns with the torch. Y opens the sky menu, Start opens Things to do, and Back opens the map. Press the right stick to see every button. B closes a menu, and the D-pad and A work the menus.

## November 25: A bigger bomb shelter
> The shelter under the House now runs under the back yard: nine rooms, including a mess hall well away from where you sleep.
- **A long corridor.** Past the blast door the corridor now runs west under the back yard, with a yellow name plate over every door.
- **Nine rooms.** Command room, pantry, armory and munitions store on one side; mess hall, medical bay, bathroom, bunk room and utility room on the other.
- **No more sleeping where you eat.** The kitchen moved out of the bunk room into a mess hall with long tables; the bunk room now has four bunks and lockers.
- **Command room.** A wall of screens over a console, a lit map table and a radio rack.
- **Armory.** The gun rack moved here from the munitions store, with a pistol board, a workbench and a safe.
- **Get in the hot tub.** In the back-yard ideas, look at the hot tub's water and press E: you strip to your underwear, hop in and sit looking west. L changes the lights, J turns the jets on (bubbles and more steam), E gets you out. Try it at night for the stars.
- **Hot tub skies.** In the tub, K steps through four scenes: a clear night, night with light snow falling round the tub, night with the aurora, and sunset.
- **Back yard ideas, take two.** Fifteen ideas now, best fit first: ten practical ones and five just for fun. The hot tub stays by its plug in a deck, some with a deck from the master bedroom's slider, each with a counter, the Traeger and a fire table under a roof.
- **The game no longer grabs your mouse at launch.** Click or press a key to take control; Esc still lets go.

## November 24: A better Cub Cadet
> The Cub Cadet UTV is now a detailed Polaris Ranger EV in yellow and black, with a working dump bed.
- **A new Cub Cadet.** The Front Barn's UTV has a much more detailed body: fenders, a roll cage, seats, a dash and a steering wheel, headlamps and a proper cargo box, still in Cub Cadet yellow and black. It drives the same, and B still tips the bed.

## November 24: Things to do
> Start with a list of things to try, press H for buttons that take you to each one, and watch the stars fill in.
- **Back yard ideas.** Walk up to the House's back deck and press O to try 23 ideas for a new back yard, from a simple hot-tub patio to a Roman bathhouse. Shift+O goes back.
- **Back yard ideas.** Walk up to the House's back deck and press O to try 53 ideas for a new back yard, from a simple hot-tub patio to a Roman bathhouse. Shift+O goes back.
- **New kinds of back yard.** A ranch corral with a chuckwagon, a games lawn with bocce, an outdoor cinema, a glasshouse lounge, a shipping-container spa, a Viking longhouse and more.
- **Different layouts.** Five ideas move the hot tub and everything else round the yard: by the slider, out on the lawn, at the garage end, under the willows, or at the end of a long walk.
- **Room for a sauna.** Twelve of the simpler ideas leave a gravel pad marked SAUNA HERE, with a power post, so a sauna can be added later.
- **What's in them.** Every idea has a hot tub sunk into a deck by the plug on the south wing, a covered place to sit round a fire table and an outdoor kitchen. Many have a sauna. A card names each one and lists what is in it.
- **The garage's back door.** The garage now has its door onto the back yard, by the deck. Press E to open it and walk inside.
- **A smaller pond with an overflow.** The pond's north bank on the west side is cut back along a new, wavy shoreline, so the pond is a little smaller there. When the pond is full and water is still coming in, it now spills out of its west tip into an overflow channel. It runs through a culvert under the fenced track, then curves away south-west to the back of the property. It only runs while the pond is spilling, and dries up after.
- **Swim fast.** Hold Ctrl while you swim to cross the pond at a fast crawl, about four times your normal stroke. It is the same key as the super sprint, and Shift still slows you down.
- **Water from the inlet pipe.** While the ditch is running, water now pours out of the pipe where it reaches the pond and falls down the bank into the water.
- **The House's back yard.** The House, its garage and its south wing now wear pale blue lap siding, like the real one. Round the back (the west side) a concrete pad runs the length of the House and along the garage, with the air conditioner on it, and on it sits a low wooden deck with two steps along its front and end. The map has a new Back Yard spot to teleport to.
- **Willows in the back yard.** Seven big willows, about 20 m tall and not quite in line, stand in a bed of brown mulch inside the chicken run: a row along the south fence behind the coop that turns and runs north up the west side toward the house. Their leaves hang in long strands you can walk under.
- **Sliding glass doors.** Two patio sliders open onto the deck, one into the House's big room and one into the south wing, which you can now walk into. Walk up the steps and press E to slide one open. The back wall has its four windows too.
- **Back Barn.** Its big doors now start open (E still closes them), and the Back Barn spot on the map drops you just east of it, facing the west door. The House's south wing is part of the House on the map: clicking it takes you to the House, and it has no name of its own.
- **Music.** A strong, upbeat tune now plays a few seconds after the game starts. Press P to turn it off and on.
- **Music, off to start with.** An upbeat, driving techno track is there when you want it. The bottom bar has a P — Music button that shows whether it is on: click it or press P, and [ and ] change the volume.
- **A bigger, deeper pond.** The pond is wider where it runs under the trees, most of all at the north-east end, and now reaches well up the north bank there. It is also a little deeper, with a flatter bottom and steeper sides.
- **A list to start with.** When the game starts, a small picture list of things to try shows in the top left instead of the controls. It tucks away after about two seconds of moving, or when you press another key. The controls are still on F1.
- **A Things to Do card.** Press H (it pauses the game) for the full card: burn the ditch, open the weir, go for a paddle, drive the Cub Cadet and take a car for a drive, each with a little picture and a row of stars that fill in as you go.
- **Take me there.** Each one has a button that puts you at the propane tank, the weir's hand wheel, the kayaks, the Cub Cadet or the cars, facing the right way. It is switched off while you are in a vehicle.
- **Ticks as you go.** Each one gets a green tick when you do it, with a small message, and the ticks are kept for next time.
- **Fill the pond.** The paddle has a button that fills the pond so a kayak floats without waiting for the weir to run.
- **Start over.** A button at the bottom of the card (press it twice) clears the ticks, grows the ditch grass back and shuts the weir, so you can do it all again.
## November 24: Chicken coop
> A red-and-tan chicken coop now stands near the house, in a new fenced yard, with a silver roof and its door on the house side.
- **A new chicken coop.** A walk-in coop with a tan roosting house and window at one end, a white nest box, wire-mesh runs in a red frame and a silver galvanized steel roof that slopes down to the back stands south of the house, squared to its south wall. Its door is open and faces the house.
- **A new fenced yard.** A fence now runs from the south side of the house out round the coop and back to the back-yard fence. The old stretch of back-yard fence that ran past the coop is gone. A gate at its north-west corner lets you in.
- **The chickens live here now.** The hens and the rooster roam the yard and the back yard by day, go into the coop through its door at a quarter to six (before the ducks are put away), and come out again at half past seven, an hour after the ducks.

## November 24: Burn the ditch
> Burn the dry grass along the irrigation ditch with a propane torch, south to north with the wind, then open the weir to run the water.
- **A real fire.** Light the tall, dry bunch grass in the ditch and the strip between it and the road, and it spreads with the wind: fast downwind, slowly against it, faster uphill. Flames lean over, smoke rises and blows away, embers drift ahead, the grass blackens to stubble and the ground scorches. It crackles and roars, and lights up the dusk.
- **The usual wind.** It blows from the south-west toward the north-east, steady with gusts and the odd shift. A readout on the left shows the wind, how much propane the torch has left, and how much of the strip you have burned.
- **The propane torch.** Press 1 to take it out, hold the left mouse button to burn, 1 again to put it away. The tank lasts a couple of minutes; refill it at the propane tank by the road at the south end. Press E at the tank to start the quest.
- **Quest: Burn the Ditch.** Burn the ditch and the strip, keep the fire out of the field beyond the road, then open the weir. If it gets across the line you lose points, and after a while the fire department puts it out.
- **Weather and water.** Rain and snow stop a fire and put one out, and a ditch with water in it will not burn, so shut the weir first. The sky menu (G) has a Fire row to regrow the grass, refill the torch and change the wind.
- **Where the grass is.** The grass is thicker, and it stays off the road, off the driveway (so the fire stops at it and you light it again on the far side) off the pasture side of the fence, and east of the strip's edge, so the ground between the strip and the road stays bare. It also stops at the south fence, so none grows on the gravel road beyond.
- **Finding the keys.** The F1 help lists the torch keys, the bottom bar has a 1 — Torch hint, and the burn readout always says what to press.
- **Just a start.** The hose and rake are still to come, and the east-west ditch to the pond does not burn yet.

## November 24: Bedtime for the birds
> The ducks and geese come into their pen at sunset and go inside their house at dusk, and T no longer stops a running clock.
- **Evening in the pen.** A little after sunset the ducks and geese leave the pond and field and gather in the pen in front of their house.
- **Bedtime.** A little after dusk they file through the doorway into the house, and stay there all night until just after sunrise, when they come out to wander and swim again.
- **In by the opening, not over the fence.** The birds go in and out of the pen only through the opening between the house and the fence, which is wider now: its post stands just short of the water tanks. Out and about, they walk round the pen instead of across it.
- **T keeps the clock going.** If the clock is running, pressing T to jump to the next time of day no longer stops it.

## November 24: Duck and geese house
> The duck and geese house is built with its pen and gates, there's a second kayak, and the minimap's coordinates are big and click to copy.
- **The house.** A small wood-and-tin shed stands by the pond: 16 feet long with its long side facing the pen, boards below and chain link above, tin walls, a roof sloping down to the back and sawdust underfoot. You can walk in through the open bay at the north end of its front.
- **Its pen.** White-line fences run from just past the house's south-east corner to the south-east corner of the pen, then up to the Back Barn pen, and a second fence runs nearly north from the house's west side to the middle of the Back Barn. A gate on the pen's north-east corner opens into a small alley, and a second, parallel gate at its far end opens into the Back Barn pen; both hang on their eastern posts. The fences now close in the duck pen (with the willows north of it) and the Back Barn pen. There is a gap about 4 feet wide between the fence and the house.
- **Water tanks.** Two grey tanks, one bigger, sit side by side by the fence, where they show in the aerial photo.
- **Big coordinates.** The minimap's X and Z readout is much larger. With the mouse free (Esc), click it to copy the spot and which way you face to the clipboard.
- **Teleports.** The Back Barn point now drops you facing the duck house, and there is a new Front Pond point on the map.
- **Two kayaks.** The kayak on the pond's east bank is green now, and a yellow one lies beside it, so two can paddle at once.
- **Just a start.** The house's size is a guess, the other pen fences are still to come, and the ducks and geese do not live there yet.

## November 24: Swimming and a kayak
> You can swim freestyle in a bigger pond that now reaches the trees all round, and there is a kayak on its east bank to paddle.
- **Swimming.** Wade into the pond until the water is over your chest and you start to swim: you float at the surface and swim freestyle, arms alternating, legs kicking, body rolling with each stroke. Shift slows you down; you can't jump out of deep water. Walk to the shallows and you stand up again.
- **A bigger pond.** The pond is about half as big again, out to the trees on the west and south and wider on the open north side. It holds more water, so it takes the same time to fill but is more to swim in.
- **A kayak.** An orange kayak sits on the east bank of the pond. Press E to get in, W/S to paddle, A/D to steer and Space to brake. Drag it into the water first, or fill the pond from the sky menu (G).
- **Paddle and bobbing.** The paddle swings as you move and the kayak bobs on the water. It runs aground in the shallows and only crawls on dry land.
- **Just a start.** The kayak shows no person in it yet, and there is no paddle boat or splash sound.

## November 24: The clock runs
> The sky clock now starts running at Day, so the sun moves and the day turns to night on its own.
- **Time passes.** The game opens at Day (about 1 PM) with the clock already running: the sun crosses the sky, sunset and dusk arrive, then night and dawn. A full day takes 20 minutes.
- **Same controls.** Y still pauses and restarts the clock, T jumps to the next time of day and stops it, and the sky menu (G) works as before.

## November 24: Drive the roads
> The real roads for three miles around the farm are driveable, over real hills, asphalt or gravel, and the farm is open all round.
- **The road is open.** The fence across Lowden-Gardena Road and the wall of trees around the farm are gone. Drive out of the driveway and keep going.
- **Real roads.** Lowden-Gardena Road, McDonald Road and about 55 other named roads out to 3 miles are laid on the real ground and lined up with the aerial photo, with edge lines, centre lines and gravel verges. Roads on the map that have no road under them in the photo are left out.
- **Gravel and asphalt.** Roads the aerial photo shows as paved get edge and centre lines; the rest are narrower gravel roads with two worn tracks and no markings. Gravel is a best guess where the photo is unclear.
- **Real hills.** The ground out there follows the real land, and cars lean into slopes and hold their speed on them. The farm itself stays level.
- **The map goes wide.** The map (M) and minimap show the aerial photo of the whole area, so you can see where the roads go. It still opens on the farm.
- **Teleports land on the ground.** Double-clicking a building, car or pasture spot on the map no longer drops you underground when the land there is higher.
- **The edge of the world.** An invisible wall stops you 3.5 miles out from the farm; the distant mountains carry on past it.

## November 24: The UTV is back
> The Cub Cadet UTV no longer drops through the ground when the game starts; it is parked in the Front Barn again.
- **UTV fixed.** Since the ditch and pond went in, the UTV fell out of the world at startup.
  It now stays on the barn floor where it belongs.

## November 24: Water controls, swimming birds and a hidden bunker
> The sky menu (G) runs the weir, ditch and pond; ducks and geese swim; and a trap door in the House leads down to a bomb shelter.
- **The House opens up.** Its front door on the east side opens (E) into one big white room.
- **A trap door.** A wooden trap door in the white room's floor lifts to show concrete stairs going down.
- **A bomb shelter.** At the foot of the stairs a steel blast door opens onto a corridor with three rooms: a munitions store with ammo racks, a gun rack and crates; a bunk room with a kitchenette; and a utility room with a generator, water tanks and air filters.
- **Water row in the sky menu.** Open or shut the weir, fill or drain the ditch, set the pond empty, half or full, and speed the water up (x5 or x20) so you don't have to wait.
- **Toasts.** Short notices fade in at the top of the screen. The first two: "The pond is full" and "The pond is empty".
- **Swimming birds.** Once the pond has water, the ducks and geese head for it and float about on it, then walk out again if it dries.

## November 24: A calmer What's New
> The What's New list is smaller, easier to skim, and tucks the details away until you want them.
- **Skim first.** Each update shows its headline, with a short bold line per change and the extra detail in smaller, dimmer text.
- **Details on request.** Only the newest update starts open; older ones fold up, and "Show details" opens them.
- **Right-sized.** The dialog no longer fills the whole window.

## November 24: Water in the ditch and pond
> Open the weir (E) and water runs down the ditch and fills the pond. Rain tops them up; shut the weir and it slowly drains.
- **A working weir.** Walk up to the weir in the north-east corner and press E to open or shut its gate. The wheel turns and the gate slides up.
- **Water you can watch.** It runs the length of the ditch, through the pipes, and fills the pond from the deepest part first. Fills take a few minutes.
- **Rain.** Rain adds water to the pond and leaves puddles in the ditch, which dry up afterwards.
- **Pipe ends.** The driveway culvert and the pipe into the pond now have concrete mouths.
- **Still dry to start.** The weir starts shut, so the pond and ditch begin empty. You can't swim yet; you walk on the bottom.

## November 24: A ditch and a pond
> The farm's irrigation ditch and the pond are now cut into the ground. Both are dry for now; you can walk down into them.
- **The ditch.** It starts at the weir by the road in the north-east corner, runs south beside the road, goes under the driveway, then west along the south fence and through the track team paddock.
- **The pond.** A long pond with three lobes stretches from beside the dirt arena out past the Back Barn, with sloping banks you can walk down.
- **Pipes underground.** The ditch goes under the driveway and into the pond through buried pipes.
- **Fence posts and animals** follow the ground, so a post in the ditch stands on its floor and the geese walk down the bank.

## November 23: Cars on the map
> The map (M) now shows the TR6, BMW and Cub Cadet UTV; double-click one to jump to it.
- **Driveable vehicles on the map.** The Triumph TR6, BMW 2002tii and Cub Cadet 550 show
  as orange cars with their names, pointing the way they face and moving when they do.
- **Jump to a car.** Double-click one to land beside it, ready to press E and get in.

## November 23: Map teleports in the pastures
> Double-click a named marker in the back pastures on the map (M) to jump there, just like a building.
- **Pasture teleports on the map.** Five spots in the back pastures now show as
  blue diamonds with names on the full map. Double-click one to go there, as you can with
  any building.
- **No more glowing pads.** The pads and pillars of light are gone; the spots are
  invisible in the world and only exist on the map.

## November 23: A real UTV
> The Front Barn's Cub Cadet UTV is now a detailed side-by-side with a roll cage, still with a dump bed.
- **A proper utility vehicle.** The yellow-and-black Cub Cadet 550 is now a full
  side-by-side with a roll cage and chunky tyres, in place of the boxy stand-in.
- **Same dump bed.** Press B while driving to tip the yellow bed up or back down,
  slowing down first as before.

## November 23: A readable News window
> The What's New window (C) now has much larger text and resizes itself to fit your window.
- **Much bigger text.** The News window's writing is about twice the size it was.
- **Fits any window.** It shrinks to fit a small window and grows to fill a big one,
  so it is always whole on screen.

## November 23: A tidier screen
> One hint bar along the bottom, a HUD that scales on big screens, a resizable minimap, and hints that fade when you're idle.
- **One hint bar.** Map, Sky, News and Help hints now sit together in a dark bar along the bottom instead of scattered over the minimap.
- **Fits big screens.** Text and panels grow on large and high-resolution windows so they stay easy to read.
- **Resize the minimap.** Press Tab to cycle it between medium, large and small.
- **Cleaner view.** The hint bar fades away after a few quiet seconds and comes back when you press a key or click.
- **Matching dialogs.** The Sky, News and Map panels now share one look.

## November 23: Mountains on the horizon
> The Blue Mountains now rise in the east and the wind-farm ridges in the west, with turbines that spin and blink red at night.
- **The land beyond the fence.** Real hills and plains reach out 80 km in every direction, built from USGS elevation data. They shift against the farm as you walk.
- **The Blue Mountains.** Snow-streaked ridges with dark forest on top, 35 to 65 km east, drawn a little taller than life so they stand out.
- **Wind turbines.** About 1,100 turbines stand where they really are, most of them on the Stateline ridge to the west and south-west. Their blades turn, and at night some flash red in time with each other.
- **Seasons.** Pick Summer or Winter in the sky menu (G). Winter puts snow on the mountains, and falling snow always brings winter.

## November 23: Easier to see
> The map, sky and news hints now stand out in bright daylight, and the controls help gets out of your way sooner.
- **Readable by day.** The M / G / C hints, the location line under the minimap, the F1 hint and the clock now sit on a soft dark backing instead of floating on the sky.
- **Help clears itself.** The controls panel hides after about five seconds of walking or driving. Press F1 to bring it back.

## November 23: Faster around the farm
> Hold Ctrl to super sprint, and glowing transport pads in the back pastures send you around the farm.
- **Super sprint.** Hold Ctrl while you move to run about three times as fast as
  normal. Shift still slows you to a walk.
- **Transport pads.** Five glowing blue pads in the back pastures, west and south of
  the Back Barn. Look at a pillar of light and press E to be sent to the next pad;
  the last one sends you back to the Back Barn.

## November 23: What's New
> The game now shows its own changelog and size: press C, or click the star under the minimap.
- **A What's New window.** Press C (or click "C — News" under the minimap) to see
  what changed in each release, newest first, with a one-line headline for each.
- **By the numbers.** The same window shows how big the game is: lines of code,
  scenes, 3D models, images, vehicles, decisions logged and commits.

## November 23: A UTV in the barn
> A yellow Cub Cadet 550 UTV you can drive, with a dump bed, now lives in the Front Barn.
- **A yellow Cub Cadet 550.** It's parked in the Front Barn's middle aisle, facing the
  big north opening. Press E to get in, then drive it like the cars: W / S gas and
  brake, A / D steer, Space handbrake. It's slower and tighter than the cars, with
  an open cab, headlights and a little single-cylinder engine note.
- **A dump bed.** Press B while driving to tip the bed up or back down. Slow down
  first, and you can only crawl while it's raised.

## November 23: Fixes
> The property lines now slope the right way, and the Starlink train looks better.
- **Property lines.** The north-west and south-west corners of the property line
  now slope the right way and join up with their neighbours; they had been drawn
  as mirror images.
- **A better Starlink train.** Longer, with each light a little dimmer.

## November 23: Front Barn stalls and fences
> The Front Barn's stalls, roof and neighbouring fences now match the photo.
- **Hay staircase.** The hay pile moved to the back (south) of the Front Barn and now
  climbs like a staircase, up to four bales high, leaving the middle aisle clear.
- **A solid south wall.** The stall on the Front Barn's south-east corner now has a
  siding wall with a blue metal bottom across its south end, like the west side.
- **The south stall is closed in,** and the Front Barn's roof now reads as a middle
  section with a side section each side, about a foot lower, as in the photo.
- **Open stalls.** The stall walls are now four spaced boards instead of solid
  walls, so you can see through them like in the photo.
- **Fences meet the barn.** Three fences that stopped just short of the Front Barn
  now join it.

## November 22: The Front Barn, as it really is
> The Front Barn was rebuilt to look like the real one, and the map teleports you to its north side.
- **A barn that looks like the real one.** The Front Barn now has a tall middle with
  a low roof and a lower wing on each side, tan vertical siding, a big open middle
  bay, red roof trim and wood posts. Only the tack-room end is closed in, with a
  blue metal skirt along the bottom. The siding and posts are generated textures,
  not a photo laid over the walls.
- **Teleport to the north side.** Double-clicking the Front Barn on the map now puts
  you in front of the big opening on its north side, as in the photo, instead of at
  the south end.

## November 21: Weather, sky, cars and open doors
> Real weather, a night sky with a moon and planets, a sky menu, drivable cars and walk-in buildings.
- **A better night.** A full moon now rises and sets, lights the night and washes
  out the dimmer stars while it is high; the sky menu can turn it off for darker
  skies. Shooting stars can be turned off or turned up to a shower, and
  constellation names only show at night. The names button now controls both the
  names and the lines.
- **Look closely.** Something is hiding in the night sky. Try typing a word in the
  sky menu.
- **Tidier screen.** The controls panel tucks itself away when you press any key
  other than a moving one, and the sky menu's Clear button now sits top centre.
- **The Back Barn opens up.** It now has the Shop's blue metal walls and a big
  sliding barn door on its east and west sides.
- **Step inside.** Sally's House and the Front Barn are now enterable. The barn has
  three stalls, a tack room and a stack of hay, and the Shop has working doors.
- **Tidier property lines.** The north-west edge now follows the road instead of
  running out into the field beyond it, and the south-west corner is cut back with a
  straight line. Both are stand-ins until there is more drone imagery.
- **A real pole barn.** The Front Barn is now open on its north, south and east
  sides, with posts at the corners, so you can walk straight in and see across the
  farm from inside. The tack room has the only door, with a cubby on each side of it.
- **Take the wheel.** Drive the Triumph TR6 and the BMW 2002 tii, with engine
  sound, a speedometer and a view from the driver's seat.
- **A real night sky.** Stars, the Milky Way, constellation lines you can label,
  and the northern lights.
- **Weather that changes the world.** Fog, rain, snow, thunderstorms and rainbows,
  with wet ground, puddles and snow that settles.
- **Wildfire smoke.** Smoke haze and heavy smoke turn the light orange and drop a
  little ash.
- **Look up.** A sun by day, a moon at night, Venus, Mars, Jupiter and Saturn where
  they really are, and the occasional shooting star.
- **Pick your sky.** A new sky menu (G) sets the time of day and the weather
  directly, and a clock can run the day for you.
- **Easier to use.** A clearer "press E" prompt, and a clock readout in the corner.

## November 20: Meet the explorer
> You now appear in the game as a character, with a full map and a time of day.
- **You're in the game.** A player character you can walk around as, with a
  third-person view and a controls overlay.
- **A map of the whole ranch.** A full-screen map with labeled buildings and a
  coordinate grid.
- **Time of day.** Sunrise, day, sunset, dusk, night and dawn, plus rain, snow and
  dawn weather.
- **Camera control.** Keyboard camera keys and mouse-wheel zoom.

## September–October: The ranch takes shape
> Fences, aerial imagery, buildings, animals, cars and a web version of the ranch.
- **Fences and gates.** Pastures, barn lots, the round pen, the track and the
  gates between them, all traced from the real property.
- **Aerial imagery.** The ground is textured from drone photos of the ranch, and
  the buildings were lined up to match.
- **More buildings.** Sally's House, sheds, lean-tos, the pump house and the
  shipping container.
- **Animals.** Horses, chickens, ducks and a coyote.
- **Cars.** A parked Triumph TR6 and a BMW 2002 tii in Sally's driveway.
- **A minimap and a bigger window.**
- **Play it in your browser.** A web version you can play on itch.io.

## September 14: The first version
> A walkable 3D model of Reign Cloud Ranch built from the real parcel and satellite imagery.
- A walkable 3D model of Reign Cloud Ranch in Touchet, WA, built from the real
  parcel boundary and satellite imagery.
