# dr-spritefx

A library of animated sprite effects for [DragonRuby Game Toolkit](https://dragonruby.org/), built around a composable render-target pipeline.

Each effect is self-contained, parameterized at runtime, and requires no external dependencies beyond DragonRuby itself. The included demo application lets you preview every effect, adjust its parameters interactively, and copy working Ruby code to the clipboard with a single keystroke.

---

## Effects

The library ships with 13 effects:

| Effect | Class | Description |
|---|---|---|
| **Flash** | `FlashStatusEffect` | Pulses between the sprite and a color-tinted overlay using additive blending |
| **Glitch** | `GlitchStatusEffect` | Chops the sprite into horizontal stripes and jitters them independently |
| **Glow** | `GlowStatusEffect` | Adds a soft colored halo around the sprite |
| **Outline** | `OutlineStatusEffect` | Draws a colored border around the sprite's alpha shape |
| **Shadow** | `ShadowStatusEffect` | Projects a dropped shadow beneath the sprite |
| **Silhouette** | `SilhouetteStatusEffect` | Fills the sprite's shape with a flat color |
| **Shine** | `ShineStatusEffect` | Sweeps a diagonal highlight band across the sprite |
| **Pulse** | `PulseStatusEffect` | Oscillates the sprite's scale |
| **Orbit** | `OrbitStatusEffect` | Moves a secondary sprite in a circular path around the main sprite |
| **Z-Spin** | `ZSpinStatusEffect` | Rotates the sprite continuously around its center |
| **H-Wave** | `HWaveStatusEffect` | Applies a horizontal sine-wave distortion |
| **V-Wave** | `VWaveStatusEffect` | Applies a vertical sine-wave distortion |
| **Shrink-Out** | `ShrinkOutStatusEffect` | TV-off style collapse: shrinks vertically to a line, then horizontally to a point |
| **Fall-to-Pieces** | `FallToPiecesStatusEffect` | Splits the sprite into a tile grid and launches tiles outward under gravity |

---

## Requirements

- DragonRuby Game Toolkit (any edition that supports render targets and `args.outputs[key]`)
- No gems, no external dependencies

---

## Installation

Copy the `lib/` directory into your DragonRuby project, then require the files you need in your `main.rb`:

```ruby
require 'lib/easing.rb'
require 'lib/dr_spritefx.rb'
require 'lib/gecko_box.rb'
require 'lib/freeze_pre_effect.rb'  # optional; include if you want frame-freeze support

# Require only the effects you intend to use
require 'lib/glitch_effect.rb'
require 'lib/flash_effect.rb'
require 'lib/outline_effect.rb'
# ... and so on
```

Each effect file calls `DrSpritefx.register` on load. Requiring a file is sufficient to make that effect available.

---

## Quick Start

```ruby
require 'lib/easing.rb'
require 'lib/dr_spritefx.rb'
require 'lib/gecko_box.rb'
require 'lib/glitch_effect.rb'

def tick args
  args.state.box ||= GeckoBox.new(
    args,
    'sprites/hero.png',  # source sprite path
    400, 300,            # x, y position
    64, 64,              # w, h dimensions
    effects: [GlitchStatusEffect.new]
  )

  args.state.box.tick(args)
  args.state.box.render(args)
end
```

Call `box.tick(args)` every tick to advance the effect, then `box.render(args)` to output the final sprite.

---

## Core Concepts

### GeckoBox

`GeckoBox` is the container that ties everything together. It holds a source sprite and a pipeline of effects, then renders the result each tick.

```ruby
box = GeckoBox.new(
  args,
  'sprites/foo.png',
  x, y, w, h,
  pre:     [FreezePreEffect.new],     # optional: pre-processors
  effects: [GlitchStatusEffect.new],  # one or more status effects
  post:    []                         # optional: post-processors
)
```

**Interfaces:**

- `box.tick(args)` — advances the effect pipeline. Call once per tick.
- `box.render(args)` — writes the final sprite to `args.outputs.sprites`. Call after `tick`.
- `box.effects` — array of status effect instances; you can read and write their attributes at any time.
- `box.visible` — set to `false` to skip rendering without stopping the pipeline.

### Status Effects

A status effect owns a render target. Each tick it reads from a source target (or the base sprite) and writes a transformed frame to a destination target. The result of the last effect in the chain is what `GeckoBox#render` outputs.

Every status effect implements:

```ruby
effect.setup(args, w, h)         # called once by GeckoBox on construction
effect.tick(args, source, dest)  # called every tick; source and dest are render-target keys
effect.options                   # array of parameter descriptors for the demo UI
effect.reset                     # restore default parameter values
```

Most effects also expose `effect.padding` — a `[pad_x, pad_y]` pair — when the effect canvas is larger than the source sprite (e.g. an outline that extends beyond the sprite's edges).

### Pre-Effects

A pre-effect runs before the status effect pipeline each tick. It can halt that tick entirely (returning `false`) or merge attribute overrides into the first status effect (returning a `Hash`).

`FreezePreEffect` is the built-in example: setting `freeze_pre.frozen = true` holds the last rendered frame without stopping other game logic.

```ruby
freeze = FreezePreEffect.new
box = GeckoBox.new(args, path, x, y, w, h, pre: [freeze], effects: [GlitchStatusEffect.new])

# Later, to freeze the animation:
freeze.frozen = true
```

### Easing

`GeckoEasing` is a standalone module with 30+ easing functions. Several effects — `ShrinkOutStatusEffect`, `FallToPiecesStatusEffect`, and others — accept an easing parameter as a `Symbol` (e.g. `:cubic_out`), a `String` (`'cubic_out'`), or an integer index.

```ruby
GeckoEasing.functions   # => [:linear, :quad_in, :quad_out, ...]
GeckoEasing.ease(:cubic_out, 0.5)  # => 0.875
```

Available easing families: linear, quad, cubic, quart, quint, sine, expo, circ, elastic, back, bounce, smooth\_step, smoother\_step — each in \_in, \_out, and \_in\_out variants where applicable.

---

## Effect Reference

### Flash Effect

Oscillates between the original sprite and a color-tinted overlay. The overlay uses additive blending so the sprite's detail is preserved — lighter areas brighten toward the chosen color, dark areas stay dark.

```ruby
effect = FlashStatusEffect.new
effect.speed   = 1.0    # oscillations per second
effect.ratio   = 0.5    # fraction of the cycle spent showing the tinted frame
effect.alpha   = 180    # maximum overlay opacity (0..255)
effect.color_r = 255    # overlay RGB
effect.color_g = 255
effect.color_b = 255
```

### Glitch Effect

Splits the sprite into horizontal stripes. At rest, stripes are aligned; a random glitch event fires on a stripe for a short duration, displacing it horizontally (and optionally vertically, rotationally, or by scale/alpha), before snapping it back.

```ruby
effect = GlitchStatusEffect.new
effect.stripe_count       = 16      # number of horizontal slices
effect.glitch_chance      = 0.02    # probability of a glitch firing per stripe per tick
effect.max_glitch_stripes = nil     # cap on simultaneous glitching stripes (nil = unlimited)
effect.speed              = 1.0     # jitter animation speed multiplier
effect.intensity          = 12      # max horizontal pixel offset (alias: jitter_x)
effect.jitter_y           = 0       # max vertical pixel offset
effect.jitter_rotation    = 0       # max rotation in degrees
effect.jitter_alpha       = 0       # max opacity reduction (0..255)
effect.jitter_scale       = 0       # max scale multiplier variance
```

### Outline Effect

Draws a colored border around the sprite's alpha silhouette. The border is approximated by drawing the silhouette shifted in `directions` evenly-spaced angles by `thickness` pixels, then compositing the original sprite on top.

```ruby
effect = OutlineStatusEffect.new
effect.color_r    = 255   # border color
effect.color_g    = 200
effect.color_b    = 0
effect.thickness  = 4     # border width in pixels
effect.directions = 8     # number of radial samples; more = rounder border
```

### Shadow Effect

Renders a configurable dropped shadow behind the sprite.

```ruby
effect = ShadowStatusEffect.new
effect.offset_x  = 6
effect.offset_y  = -6
effect.color_r   = 0
effect.color_g   = 0
effect.color_b   = 0
effect.alpha     = 120
```

### Silhouette Effect

Replaces the sprite's pixels with a flat color, preserving the alpha channel.

```ruby
effect = SilhouetteStatusEffect.new
effect.color_r = 255
effect.color_g = 255
effect.color_b = 255
effect.alpha   = 255
```

### Glow Effect

Adds a soft colored halo around the sprite using overlapping offset copies at reduced opacity.

```ruby
effect = GlowStatusEffect.new
effect.color_r = 255
effect.color_g = 180
effect.color_b = 60
effect.radius  = 8
effect.alpha   = 120
```

### Shine Effect

Sweeps a diagonal highlight band across the sprite on a repeating timer.

```ruby
effect = ShineStatusEffect.new
effect.speed   = 1.0    # sweeps per second
effect.width   = 40     # band width in pixels
effect.alpha   = 160    # band opacity
effect.angle   = 45     # band angle in degrees
```

### Pulse Effect

Oscillates the sprite's scale around 1.0, creating a breathing or heartbeat feel.

```ruby
effect = PulseStatusEffect.new
effect.speed     = 1.0    # pulses per second
effect.magnitude = 0.15   # scale deviation from 1.0
```

### Orbit Effect

Moves a secondary sprite in a circular path around the primary sprite.

```ruby
effect = OrbitStatusEffect.new
effect.speed   = 1.0    # orbits per second
effect.radius  = 32     # orbit radius in pixels
effect.path    = 'sprites/orb.png'
effect.orb_w   = 16
effect.orb_h   = 16
```

### Z-Spin Effect

Rotates the sprite continuously around its center.

```ruby
effect = ZSpinStatusEffect.new
effect.speed = 1.0    # full rotations per second
```

### H-Wave Effect

Applies a horizontal sine-wave distortion, shifting columns of pixels up and down.

```ruby
effect = HWaveStatusEffect.new
effect.speed     = 1.0    # wave cycles per second
effect.amplitude = 8      # max pixel displacement
effect.frequency = 2.0    # number of wave crests across the sprite height
```

### V-Wave Effect

Applies a vertical sine-wave distortion, shifting rows of pixels left and right.

```ruby
effect = VWaveStatusEffect.new
effect.speed     = 1.0
effect.amplitude = 8
effect.frequency = 2.0
```

### Shrink-Out Effect

A three-phase TV-off style transition: the sprite collapses vertically to a horizontal line, then horizontally to a point, then the point can fly off-screen. Progress is driven by the `enabled` attribute — set it to `1` to animate out, back to `0` to animate in.

```ruby
effect = ShrinkOutStatusEffect.new
effect.enabled         = 0        # 0 = fully visible, 1 = fully gone
effect.duration        = 1.0      # total animation time in seconds
effect.duration_v      = 0.4      # relative weight of the vertical-collapse phase
effect.duration_h      = 0.3      # relative weight of the horizontal-collapse phase
effect.duration_fly    = 0.8      # relative weight of the fly-off phase
effect.easing_v        = :linear  # easing for vertical phase (Symbol, String, or index)
effect.easing_h        = :linear
effect.easing_fly      = :linear
effect.exit_enabled    = 1        # 1 = fly off-screen after collapsing; 0 = stop at center
effect.exit_direction  = 0        # 0 = up, 1 = right, 2 = down, 3 = left
effect.line_thickness  = 3
effect.line_width      = 3
```

### Fall-to-Pieces Effect

Splits the sprite into a rectangular tile grid and launches each tile outward with a randomized velocity, then pulls them down under gravity until they fade out. Like `ShrinkOutStatusEffect`, progress is driven by the `enabled` attribute.

```ruby
effect = FallToPiecesStatusEffect.new
effect.enabled          = 0       # 0 = assembled, 1 = scattered
effect.duration         = 1.2     # seconds for the full animation
effect.cols             = 6       # horizontal tile count
effect.rows             = 6       # vertical tile count
effect.launch_speed     = 80      # initial outward velocity in pixels/second
effect.gravity          = 200     # downward acceleration in pixels/second²
effect.easing           = :linear # easing applied to overall progress
effect.scatter_seed     = 42      # RNG seed for tile trajectories (change for variety)
effect.duration_jitter  = 0.0     # per-tile duration randomness (0.0 = all tiles identical)
```

---

## Composing Effects

You can chain multiple status effects in a single `GeckoBox`. Each effect reads from the previous effect's render target:

```ruby
box = GeckoBox.new(
  args,
  'sprites/hero.png',
  x, y, w, h,
  effects: [
    SilhouetteStatusEffect.new,
    GlowStatusEffect.new
  ]
)
```

Here the silhouette pass runs first, and the glow pass adds a halo around the resulting flat-color shape.

---

## Demo Application

The `app/` directory contains a runnable demo. Launch it with DragonRuby from the project root:

```
./dragonruby .
```

**Menu navigation:**

| Key | Action |
|---|---|
| Arrows | Move cursor |
| Enter / click | Open effect |
| Q / Esc | Quit |

**Inside an effect demo:**

| Key | Action |
|---|---|
| Parameter keys | Listed on-screen per effect; hold shift to reverse |
| Tab | Cycle to next sprite |
| Shift + Tab | Cycle to previous sprite |
| R | Reset parameters to defaults |
| C | Copy current configuration as Ruby code to the clipboard |
| H | Toggle the keyboard hint overlay |
| Q / Esc | Return to menu |

Pressing **C** while viewing an effect copies ready-to-use Ruby code to the clipboard — for example:

```ruby
effect = GlitchStatusEffect.new
effect.intensity = 24
effect.stripe_count = 8
effect.glitch_chance = 0.050
effect.speed = 2.0
```

Paste that directly into your project and pass the configured instance to `GeckoBox`.

---

## Adding Custom Effects

A status effect is any object that implements these three methods:

```ruby
def setup(args, w, h)
  # Called once when GeckoBox is constructed.
  # Store w and h; allocate any per-effect state.
end

def tick(args, source, dest)
  # Called every tick.
  # source and dest are render-target name strings.
  # Write to args.outputs[dest]; read from args.outputs[source] via sprite path.
  rt = args.outputs[dest]
  rt.w = w
  rt.h = h
  rt.background_color = [0, 0, 0, 0]
  rt.sprites.clear
  rt.primitives.clear
  rt.sprites << { x: 0, y: 0, w: w, h: h, path: source }
end

def options
  # Return an empty array if you don't need demo-UI integration.
  []
end
```

If the effect expands the canvas beyond the sprite's original bounds, also implement:

```ruby
def padding
  [pad_x, pad_y]  # extra pixels on each side
end
```

To register a custom effect so the demo menu can find it:

```ruby
DrSpritefx.register(name: 'My Effect', effect: -> { MyEffect.new })
```

The `effect:` value must be a callable that returns a new instance each time — this is what the demo calls when constructing a fresh `GeckoBox` for the selected effect.

---

## License

The dr-spritefx Ruby source code (everything under `lib/` and `app/`) is released under [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) — no rights reserved. You may copy, modify, and incorporate it into any project, commercial or otherwise, without attribution.

DragonRuby Game Toolkit, sprites, fonts, and any other bundled assets remain under their original licenses. See `open-source-licenses.txt` for third-party asset details, and the DragonRuby license for the runtime.

---

## About

dr-spritefx is a project by [Durable Programming, LLC](https://durableprogramming.com).
