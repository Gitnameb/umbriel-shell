# Ideas that were not used

Things that were good but did not make it, kept in case they are useful to anyone. The drawings are SVG, so they can be opened, taken apart and changed.

## Fog

Fog is a cloud on the ground, so its icon shows what it hides: buildings for the city and a tree for the forest. The one in use is the third of `4-higher.svg`, with the name `weather-fog` in `Glyph.qml`.
Each drawing is shown large and, under it, at the size of the bar.

- [Simpler](fog/1-simpler.svg): only a house and a tree. The first one also had a mountain.
- [City](fog/2-city.svg): a house looks more like a village, and buildings look more like a city.
- [Around](fog/3-around.svg): the fog goes behind and in front.
- [Higher](fog/4-higher.svg): it covers more of the buildings and the tree.
- [Blurred](fog/5-blurred.svg): as little can be seen in the fog. At the size of the bar only the fading ones look different. Blurring would need an effect, as `Glyph.qml` only draws plain fills.

## Freezing drizzle and rain

They fall as water and turn to ice on what they touch, so the ice is on the ground. The one in use is the fifth of `7-light.svg`, drawn by `Ice.qml`.

- [Ice](freezing-drizzle/1-ice.svg): flat, with a glint, cracked or with icicles. The cracked one looks like the ground.
- [See-through](freezing-drizzle/2-see-through.svg): so that it is not taken for the drops.
- [Gray](freezing-drizzle/3-gray.svg): ice has no color of its own.
- [Reflections](freezing-drizzle/4-reflections.svg): from edge to edge, and not all the same.
- [Liquid](freezing-drizzle/5-liquid.svg): with curves it looks like a puddle.
- [Glass](freezing-drizzle/6-glass.svg): with the edge of the panels.
- [Light](freezing-drizzle/7-light.svg): only on the side that faces it, and a little on the other corner.

## Categories of the applications

A [row of icons](categories/1-row.png) above the applications of the launcher to filter them: internet, games, multimedia… and others that each person could add,
with their name and icon. The [menu of each application](categories/2-menu.png) chose the ones it was in.
It worked, but typing a few letters is faster, and without it the launcher is simpler. The code is in the history, in the commit before
"Remove the categories of the launcher": `Categories.qml`, `AppCategories.qml`, `CategoriesPage.qml` and `CategoryPage.qml`.
