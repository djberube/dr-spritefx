# PulseStatusEffect — rhythmic scale and brightness pulse.
#
# Technique: render the source sprite scaled from its center each tick.
# Scale oscillates between (1 - amount) and (1 + amount) on a sine wave.
# An additive brightness overlay is layered on top, synchronized to the
# same wave so the sprite brightens as it grows.

class PulseStatusEffect
  attr_accessor :speed, :amount, :brightness, :color_r, :color_g, :color_b, :easing

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @speed      = 1.0
    @amount     = 0.12
    @brightness = 60
    @color_r    = 255
    @color_g    = 255
    @color_b    = 255
    @easing     = 0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    pad_x = (@w * @amount.clamp(0.0, 1.0)).ceil
    pad_y = (@h * @amount.clamp(0.0, 1.0)).ceil

    rt = args.outputs[dest]
    rt.w = @w + pad_x * 2
    rt.h = @h + pad_y * 2
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    period = (120.0 / @speed.clamp(0.01, 100)).round
    t      = GeckoEasing.ease(@easing, (Kernel.tick_count % period).to_f / period)
    wave   = Math.sin(t * Math::PI * 2)
    scale  = 1.0 + wave * @amount.clamp(0.0, 1.0)

    sw = (@w * scale).round
    sh = (@h * scale).round
    sx = pad_x + (@w - sw) / 2
    sy = pad_y + (@h - sh) / 2

    rt.sprites << { x: sx, y: sy, w: sw, h: sh, path: source }

    glow_a = ((wave + 1) / 2.0 * @brightness).round.clamp(0, 255)
    if glow_a > 0
      rt.sprites << {
        x:              sx,
        y:              sy,
        w:              sw,
        h:              sh,
        r:              @color_r,
        g:              @color_g,
        b:              @color_b,
        a:              glow_a,
        path:           :pixel,
        blendmode_enum: 2
      }
    end
  end

  def padding
    pad_x = (@w  || 200) * @amount.clamp(0.0, 1.0)
    pad_y = (@h  || 200) * @amount.clamp(0.0, 1.0)
    [pad_x.ceil, pad_y.ceil]
  end

  def options
    [
      { key: :speed,      label: 'speed',      kbd: 's', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :amount,     label: 'amount',     kbd: 'a', min: 0.0, max: 1.0,  step: 0.01, fmt: '%.2f', held: true  },
      { key: :brightness, label: 'brightness', kbd: 'b', min: 0,   max: 255,  step: 5,   fmt: '%d',   held: true  },
      { key: :color_r,    label: 'color r',    kbd: 'x', min: 0,   max: 255,  step: 5,   fmt: '%d',   held: true  },
      { key: :color_g,    label: 'color g',    kbd: 'y', min: 0,   max: 255,  step: 5,   fmt: '%d',   held: true  },
      { key: :color_b,    label: 'color b',    kbd: 'z', min: 0,   max: 255,  step: 5,   fmt: '%d',   held: true  },
      { key: :easing,     label: 'easing',     kbd: 'e', min: 0,   max: GeckoEasing.functions.length - 1, step: 1, fmt: ->(v) { GeckoEasing.functions[v.to_i].to_s }, held: false },
    ]
  end
end

DrSpritefx.register(name: 'Pulse Effect', effect: -> { PulseStatusEffect.new })
