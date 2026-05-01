# ShineStatusEffect — a bar of light sweeping across the sprite.
#
# Technique: draw the source sprite, then stack N concentric bar rects with
# additive blending (blendmode_enum: 2). Every layer has the same alpha and
# color. The outermost layer is the full width; each inner layer is narrower
# by one step. The center gets hit by all N layers and is brightest; the edges
# are only hit by the outermost layer. Stacking does the falloff automatically
# with no per-pixel math.
#
# The bar is a rotated :pixel rect. Its center is placed by projecting the
# sweep position along the perpendicular-to-angle axis, then the rect is
# rotated in place. bar_long covers the bounding circle so the bar fully
# crosses the sprite at any angle.

class ShineStatusEffect
  attr_accessor :speed, :width, :angle, :brightness, :layer_count, :easing

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @speed       = 1.0
    @width       = 40
    @angle       = 30
    @brightness  = 40
    @layer_count = 8
    @easing      = 0
    @inner_bar_width = nil
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)

    @inner_bar_width ||= @width / 3.0
    rt = args.outputs[dest]
    rt.w = @w
    rt.h = @h
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source }

    cx       = @w / 2.0
    cy       = @h / 2.0
    span     = Math.sqrt(@w * @w + @h * @h)
    bar_long = span

    period   = (180.0 / @speed.clamp(0.01, 100)).round
    progress = GeckoEasing.ease(@easing, (Kernel.tick_count % period).to_f / period)
    bar_pos  = -span / 2.0 + span * progress

    # bar face is along `angle`; sweep is perpendicular to the face (angle+90)
    sweep_rad = (@angle) * Math::PI / 180.0
    perp_x    = Math.cos(sweep_rad)
    perp_y    = Math.sin(sweep_rad)
    bar_angle = @angle

    # center of bar in sprite space
    bx = cx + perp_x * bar_pos
    by = cy + perp_y * bar_pos

    step =(@width.to_f - @inner_bar_width) / @layer_count

    @layer_count.times do |li|
      layer_w = (@width - li * step) + (@inner_bar_width)
      next if layer_w < 1

      rt.sprites << {
        x:              bx - layer_w / 2.0,
        y:              by - bar_long / 2.0,
        w:              layer_w,
        h:              bar_long,
        angle:          bar_angle,
        r:              255,
        g:              255,
        b:              255,
        a:              (@brightness/@layer_count.to_f),
        path:           :pixel,
        blendmode_enum: 2
      }
    end
  end

  def padding
    [0, 0]
  end

  def options
    [
      { key: :speed,       label: 'speed',      kbd: 's', min: 0.1, max: 20.0,                           step: 0.1, fmt: '%.1f',   held: true  },
      { key: :angle,       label: 'angle',      kbd: 'a', min: 0,   max: 360,                            step: 1,   fmt: '%d',     held: true  },
      { key: :width,       label: 'width',      kbd: 'w', min: 1,   max: 300,                            step: 1,   fmt: '%d',     held: true  },
      { key: :brightness,  label: 'brightness', kbd: 'b', min: 0,   max: 255,                            step: 1,   fmt: '%d',     held: true  },
      { key: :layer_count, label: 'layers',     kbd: 'l', min: 1,   max: 64,                             step: 1,   fmt: '%d',     held: false },
      { key: :easing,      label: 'easing',     kbd: 'e', min: 0,   max: GeckoEasing.functions.length - 1,     step: 1,   fmt: ->(v) { GeckoEasing.functions[v.to_i].to_s }, held: false },
    ]
  end
end

DrSpritefx.register(name: 'Shine Effect', effect: -> { ShineStatusEffect.new })
