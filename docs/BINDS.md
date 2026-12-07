# PetsReborn — Data Bind System

Layout elements connect to live data through a `bind = {}` table declared inline on the element. `Utils.applyBinds()` reads the bind table every frame and updates the element accordingly.

---

## How Binds Work

Every element in a layout section can declare a `bind` table:

```lua
txt = {
    font = 'Grammara', size = 12,
    pos  = {0, 0},
    bind = {
        value   = 'pet.name',
        visible = 'pet.active',
    },
}
```

If `bind` is absent the element is created but never updated — it shows whatever was set at initialization (useful for purely static decorative elements).

Binds are read on the elements themselves (`txt`, `bar`, `img`, `bg`), not on the section that holds them: a `bind` placed directly on `hp`, `mp`, `tp` or `recast` is ignored. `petFrame.maneuvers` and `petFrame.statusEffects` are the exceptions — their modules read a section-level `bind` with `visible` / `visibleAnd` only (maneuvers: see below). Recast rows take no `bind`; they follow the `ui.showRecasts` setting.

---

## Bind Keys

### `visible` — show/hide the element

```lua
visible = 'tokenName'
```

Shows the element when `tokens[tokenName] == true`, hides it otherwise. The token must be a boolean.

```lua
bind = { visible = 'pet.active' }
```

---

### `visibleAnd` — secondary visibility condition

```lua
visibleAnd = 'tokenName'
```

ANDed with `visible`. Both must be true for the element to show. Either can be omitted independently.

```lua
bind = {
    visible    = 'target.active',
    visibleAnd = 'ui.showTargetBar',
}
```

---

### `value` — data source (uiText and uiBar)

```lua
value = 'tokenName'
```

Unified data key — behavior depends on element type:

**uiBar** — numeric token sets bar fill (0.0–1.0). Triggers animation tick.

```lua
bind = { value = 'pet.hppNorm' }
```

**uiText** — string/format token sets display text. Empty string if token is nil.

```lua
-- plain token
bind = { value = 'pet.hppPct' }

-- format string: if value contains '{', {tokenName} patterns are substituted from the token table
bind = { value = '{pet.tpStr} / 3000' }

-- mixed static + token
bind = { value = 'Lv.{pet.level}' }
```

---

### `color` — threshold color (uiText and uiBar)

```lua
color = 'threshold'
```

Unified color key — behavior depends on element type:

**uiBar** — sets bar fill color from the section's `thresholds` table using `value` as the normalized input.

**uiText** — sets text color from the section's `thresholds` table using `colorValue` (or `value`) as the normalized input.

```lua
-- bar
bind = {
    value = 'pet.hppNorm',
    color = 'threshold',
}

-- text
bind = {
    value      = 'pet.hppPct',
    color      = 'threshold',
    colorValue = 'pet.hppNorm',
}
```

---

### `colorValue` — normalized input for text threshold color

```lua
colorValue = 'tokenName'
```

The 0.0–1.0 token used when resolving `color = 'threshold'` on a uiText. Separates the display token (`value`) from the color source, e.g. display `'75%'` while color is driven by `0.75`.

If absent, falls back to the `value` token.

---

### `defaultColor` — optional fallback when above all thresholds (uiText only)

```lua
defaultColor = '#RRGGBBAA'
```

Hex color applied when `colorValue` is above all threshold entries (i.e. full health), so text
color is reset on recovery instead of staying at the last matched threshold color.

**Omit it on a uiText and the element's own `color` is used instead.** Prefer omitting: a
`defaultColor` equal to `color` is applied over the element every frame, which makes the
element's `color` unoverridable from the layout editor.

```lua
txt = {
    color = '#F0FFFFFF',            -- used above all thresholds, and editable
    bind  = {
        color      = 'threshold',
        colorValue = 'pet.hppNorm',
    },
}
```

Resolution order: matching threshold → `thresholds.default` → `bind.defaultColor` →
the element's layout `color`.

---

## Thresholds Table

Declared on the **section**, shared by all elements within it.

```lua
hp = {
    thresholds = {
        { below = 0.25, color = '#FC8182FF' },  -- red    hp < 25%
        { below = 0.50, color = '#F8BA80FF' },  -- orange hp < 50%
        { below = 0.75, color = '#F3F37CFF' },  -- yellow hp < 75%
    },
    bar = { bind = { value = 'pet.hppNorm', color = 'threshold' } },
    txt = { color = '#F0FFFFFF', bind = { value = 'pet.hppPct', color = 'threshold', colorValue = 'pet.hppNorm' } },
}
```

Thresholds are checked in order; first `value < below` wins. If none match, text falls back to
`thresholds.default`, then `bind.defaultColor`, then the element's own `color`.

---

## Element Support Matrix

| Bind key       | uiText | uiBar | uiImage | uiBackground |
|----------------|--------|-------|---------|--------------|
| `visible`      | ✓      | ✓     | ✓       | ✓            |
| `visibleAnd`   | ✓      | ✓     | ✓       | ✓            |
| `value`        | ✓      | ✓     | —       | —            |
| `color`        | ✓      | ✓     | —       | —            |
| `colorValue`   | ✓      | ✓     | —       | —            |
| `defaultColor` | optional | ✓   | —       | —            |

> **Note — img/bg dynamic binds:** `uiImage` and `uiBackground` support only `visible`/`visibleAnd`; path, color and opacity cannot be bound to tokens.

---

## Complete Example

```lua
hp = {
    anchor = 'name.bottom',
    pos    = {0, 0},
    thresholds = {
        { below = 0.25, color = '#FC8182FF' },
        { below = 0.50, color = '#F8BA80FF' },
        { below = 0.75, color = '#F3F37CFF' },
    },
    bar = {
        pos = {0, 0}, zOrder = 1, animSpeed = 0.2,
        imgBg  = { ... },
        imgBar = { ... },
        imgFg  = { ... },
        bind = {
            value   = 'pet.hppNorm',
            color   = 'threshold',
            visible = 'pet.active',
        },
    },
    txt = {
        font = 'Grammara', size = 10, align = 'right',
        pos  = {105, -1}, zOrder = 6,
        color = '#F0FFFFFF',
        bind = {
            value      = 'pet.hppPct',
            color      = 'threshold',
            colorValue = 'pet.hppNorm',
            visible    = 'pet.active',
        },
    },
    -- optional: standalone image overlay on this section
    img = {
        path = 'layouts/assets/ffxi/HpIcon.png',
        size = {12, 12}, pos = {-14, 1}, zOrder = 5,
        bind = { visible = 'pet.active' },
    },
},
```

---

## Maneuver Column Keys (`petFrame.maneuvers`)

`modules/maneuverRows.lua` reads this section directly, not through `Utils.applyBinds()`. `bind`
is the only true bind table in it -- every other key below is geometry or render behaviour owned
by the module, so the generic bind keys documented above do not apply to them.

### `bind` -- column visibility

```lua
bind = {
    visible    = 'pet.active',
    visibleAnd = 'ui.showManeuvers',
},
```

ANDed on top of the module's own gate, so a layout can narrow the column's visibility but never
widen it.

---

### `anchor`, `columnWidth`, `firstRowPos`, `rowHeight`, `step` -- column geometry

```lua
anchor      = {'name.y'},
columnWidth = 72,
firstRowPos = {-20, 5},
rowHeight   = 20,
-- step     = {32, 0},   -- optional; replaces rowHeight
```

`anchor` resolves through the position registry like any other section. The column origin is the
resolved anchor plus `firstRowPos`; row `i` sits at that origin plus `(i - 1) * step`. Without
`step`, it is `{0, rowHeight}`, a vertical column; `{x, 0}` lays the rows out as a horizontal strip.
`columnWidth` sets the docked column's extent and the frame's drag hit-rect; it does not set the
`background` panel width, which is authored in the slice sizes.

With **Detached** on (Automaton tab, Maneuvers), the column renders as its own draggable widget,
using these keys with the chosen variant merged over them (see Widget Variants below). Its
`background` panel spans the column's own rows instead of the frame's height.

`marginBottom` (optional) pads the reported column height past the last row.

---

### `iconSize`, `iconZOrder`, `iconActive`, `iconResidual` -- pip sprites

```lua
iconSize     = {16, 16},
iconZOrder   = 5,
iconActive   = 'layouts/assets/ffxi/pips/diamondFill-16.png',
iconResidual = 'layouts/assets/ffxi/pips/diamondLine-16.png',
```

Every pip in a row renders at `iconSize`. `iconResidual` draws pip 1 when the element has no
maneuver up; `iconActive` draws it otherwise and draws every pip past 1. Sprites are tinted
multiplicatively, so the source art must be white-scale to reach the element colour.

---

### `maxPips` -- how many pips a row may draw

```lua
maxPips = 3,
```

A layout capacity, not the game's cap. `data/maneuvers.lua` `MAX_ACTIVE` states what the game
permits; the two may differ. A `maxPips` past the end of `pipOffsets` clamps to the offsets that
exist.

---

### `pipOffsets` -- pip placement

```lua
pipOffsets = {
    { 0,  0},   -- 1: main pip, the only one drawn at count 0
    {-8, -8},   -- 2
    {-8,  8},   -- 3
},
```

Array of `{x, y}`; entry N is pip N's offset from the row origin. The module draws
`min(count, maxPips, #pipOffsets)` of them, always including pip 1. A cluster, a vertical line and
a horizontal run are all layout edits with no code change.

---

### `blink` -- expiry pulse

```lua
blink = {
    threshold  = 15,
    alphaFloor = 0.3,
    period     = 1,
},
```

`threshold` is the seconds remaining at which the pulse starts. `alphaFloor` is a 0-1 **multiplier**
on the element colour's authored alpha, not a hex alpha. `period` is seconds per full cycle.
Absent, or with a non-positive `period` or `threshold`, there is no pulsing. Only the last-drawn
pip of an element pulses; the percentage never does.

---

### `pctOffset`, `pctAlign` -- percentage placement

```lua
pctOffset = {-7, 0},
pctAlign  = 'right',
```

`pctOffset` is measured from pip 1, not from the row origin. `pctAlign` picks which edge of the
percentage lands on that point, and owns alignment for the element, so `txt.align` is not read.

---

### `pctFormat` -- percentage text

```lua
pctFormat = '%d%%',
```

`string.format` pattern taking the integer chance. Validated once at create and falls back to
the default above if `string.format` rejects it.

---

### `elementColors`, `thresholds` -- colour

```lua
elementColors = {
    '#F0603FFF',  -- 1 fire
    '#A6DCEEFF',  -- 2 ice
    -- ... 3 wind, 4 earth, 5 thunder, 6 water, 7 light, 8 dark
},
thresholds = {
    { below = 0.40, color = '#F0E6C8FF' },
    { below = 1.01, color = '#FFAE32FF' },   -- catch-all, not a `default` key
},
```

`elementColors` is indexed 1-8 in element order and is applied in both pip states.
`thresholds` colours the percentage and is keyed on `pet.maneuver[N].norm`.

Above the last band the ramp falls through to `txt.color`, so that key carries the top-end
colour and is editable in the layout editor. A `thresholds.default` key also works, but makes
the table a mixed array/dictionary, which selene's `mixed_table` rule rejects.

---

### `txt`, `recastTxt` -- fonts

```lua
txt       = { font = 'Segoe UI', size = 11, color = '#F0FFFFFF', zOrder = 6 },
recastTxt = {
    font          = 'Grammara',
    size          = 12,
    color         = '#F0FFFFFF',
    overloadColor = '#FF5A4BFF',
    pos           = {16, -22},
    zOrder        = 6,
},
```

`txt` is the per-row percentage font; it carries neither `pos` nor `align`. `recastTxt` is the
shared recast row above the pips, positioned by its own `pos` from the column origin.
`recastTxt.overloadColor` replaces `color` while Overload is up, when the row counts down Overload
instead of the maneuver recast.

---

### `background` -- optional column panel

```lua
background = {
    pos       = {-44, 0},
    imgTop    = { path = '...', size = {64, 6},  pos = {0, 0},  zOrder = 0 },
    imgMid    = { path = '...', size = {64, 18}, pos = {0, 6},  zOrder = 0 },
    imgBottom = { path = '...', size = {64, 6},  pos = {0, 24}, zOrder = 0 },
},
```

A 3-slice panel behind the pip rows, sized to the frame's height. All three slice tables are
required. `pos` moves the whole panel; the `pos` inside each slice is an offset within it.
`extraHeight` (optional) pads the panel's bottom edge past the frame's.

The vertical column's panel must carry **no** `sliceBorder`. Border values are texture pixels
scaled by `destH / nativeH`, so the frame's `{60, 60, 0, 0}` would exceed the narrow column's width
and drop the texture middle. A panel as wide as the frame or wider, such as the horizontal strip's,
can use it.

---

## Widget Variants (`<section>.detached`)

A section that can be shown as its own window (currently `petFrame.maneuvers`) may declare the
layouts it offers while detached. Each is a partial override under `detached.<id>`, merged over the
section's own keys with the same rules as `extends`: lists such as `pipOffsets` replace the base's
whole, maps merge key by key. The settings window lists the active style's variants as the
**Layout** choice under **Detached**, so a style adds one without code changes.

```lua
maneuvers = {
    -- base keys: the docked column
    detached = {
        vertical   = { _meta = { label = 'Vertical', order = 1 } },   -- empty = as docked
        horizontal = {
            _meta     = { label = 'Horizontal', order = 2 },
            anchor    = 'none',
            step      = {32, 0},
            pctAlign  = 'center',
            -- ...any other section key
        },
    },
}
```

- `_meta.label` is the name shown in the settings window; without it the id shows, capitalised.
- `_meta.order` sorts the list; variants without one follow, by id. The first is the default.
- The docked column never reads `detached`; the Layout choice is greyed out while docked, and not
  shown at all for a style with fewer than two variants.
- A style that `extends` another inherits its variants and can override a variant's keys, e.g.
  only `detached.horizontal.background` paths.
- `anchor = 'none'` places the variant from the widget's own origin instead of the frame's
  elements.
- The saved choice is kept when the active style lacks it; that style's first variant is used.

---

## Recast Row Keys (`petFrame.recast`)

### `timer` -- countdown font and colour

```lua
timer = {
    font        = 'Grammara',
    size        = 11,
    color       = '#F0F0F0FF',
    stroke      = '#062D5480',
    strokeWidth = 1,
    align       = 'right',
    pos         = {55, 5},
    zOrder      = 6,
},
```

The timer has no `bind`. `color` is the neutral countdown colour and is the only colour
`recastRows` reads from the layout.

The ready and warn colours are fixed in `modules/recastRows.lua` and are **not** layout keys,
and the timer takes no `thresholds` table — the ramp cannot express this timer's states, because
`pet.<slot>.norm` is `0` for every non-charge ability whether or not it is ready, so a
`below` entry would colour a full cooldown as ready. Readiness is taken from the
`pet.<slot>.ready` flag instead, and `norm` (fraction of the charge recast *remaining*) only
carries a real value for charge abilities.

| State | Colour | Source |
|-------|--------|--------|
| ready | green  | `COLOR_READY`, module constant |
| `norm > 0.70`: charge just spent (more than 70% of the charge recast remaining) | amber | `COLOR_WARN`, module constant |
| every other state, and heal-timer rows | `color` | layout |

Each pet type builds its own recast rows, so `color` is re-read per pet type.

### `charges` -- charge pips and count

```lua
charges = {
    pip = {
        path       = 'layouts/assets/ffxi/pip.png',
        size       = {11, 11},
        pos        = {110, 5},      -- first pip, from the row origin
        offset     = {10, 0},       -- step from one pip to the next
        color      = '#A0C8FFFF',   -- charge available
        colorEmpty = '#282848FF',   -- charge spent
        zOrder     = 5,
    },
    txt = {                         -- optional 'charges/max' count
        font = 'Grammara', size = 9, color = '#A0C8FFFF',
        align = 'right', pos = {175, 2}, zOrder = 6,
    },
},
```

Drawn only on the rows of charge abilities (`maxCharges > 0`; the jug pet's Ready). `pip` draws
one pip per charge, `txt` prints `charges/maxCharges`. Both sub-tables are optional, take no
`bind`, and position from the row origin like `txt` and `timer`. The shipped layouts use `pip`
only.

---

## Overload Label Keys (`petFrame.overload`)

```lua
overload = {
    pos          = {0, 0},
    raisedOffset = {0, -22},
    txt = {
        font = 'Penumbra Serif Std', size = 20, align = 'center',
        color = '#FF5A4BFF',
        pos   = {90, -30},   -- keep equal to special.txt.pos
        zOrder = 6,
        bind = {
            value   = 'pet.overloadLabel',
            visible = 'pet.overloadActive',
        },
    },
},
```

`raisedOffset` is applied only while `pet.specialActive`, lifting the label one line clear of the
2hr text so the two stack instead of overlapping. Absent means the label never leaves the 2hr slot.
Section extras (`img`/`bg`) move with the text.

**Invariant:** `overload.pos + txt.pos` must equal `special.pos + txt.pos`. Both elements resolve
from the same base, so moving one without the other makes them silently drift apart.

---

## Status Effect Keys (`petFrame.statusEffects`)

### `iconSet` -- icon folder

```lua
iconSet = 'XIView',
```

Optional; default `'XIView'`. Names a folder under `libs/status/icons/`; the shipped sets are
`XIView`, `HD`, `HD2` and `RadialArcana`. A name with no matching folder prints a chat warning
and falls back to `XIView`.
