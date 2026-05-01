# FlashStatusEffect — animates between the original sprite and a color-tinted version
#
# The tinted frame draws the source sprite normally, then layers a solid rect
# of the chosen color using additive blending (blendmode_enum: 2). Additive
# blend adds the overlay's RGB to whatever is already in the buffer, so white
# areas blow out to the color while dark areas stay dark — a natural flash
# without replacing the sprite's detail.

class FlashStatusEffect
  attr_accessor :ratio, :speed, :alpha, :color_r, :color_g, :color_b

  def initialize
    reset
  end

  def reset
    @ratio   = 0.5
    @speed   = 1.0
    @alpha   = 180
    @color_r = 255
    @color_g = 255
    @color_b = 255
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    rt = args.outputs[dest]
    rt.w = @w
    rt.h = @h
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source }

    overlay_a = _overlay_alpha
    return if overlay_a <= 0

    rt.sprites << {
      x:              0,
      y:              0,
      w:              @w,
      h:              @h,
      r:              @color_r,
      g:              @color_g,
      b:              @color_b,
      a:              overlay_a,
      path:           :pixel,
      blendmode_enum: 2
    }
  end

  def padding
    [0, 0]
  end

  def options
    [
      { key: :speed,   label: 'speed',   kbd: 's', min: 0.1, max: 20.0, step: 0.1,  fmt: '%.1f', held: true  },
      { key: :ratio,   label: 'ratio',   kbd: 't', min: 0.0, max: 1.0,  step: 0.05, fmt: '%.2f', held: true  },
      { key: :alpha,   label: 'alpha',   kbd: 'a', min: 0,   max: 255,  step: 5,    fmt: '%d',   held: true  },
      { key: :color_r, label: 'color r', kbd: 'x', min: 0,   max: 255,  step: 5,    fmt: '%d',   held: true  },
      { key: :color_g, label: 'color g', kbd: 'y', min: 0,   max: 255,  step: 5,    fmt: '%d',   held: true  },
      { key: :color_b, label: 'color b', kbd: 'z', min: 0,   max: 255,  step: 5,    fmt: '%d',   held: true  },
    ]
  end

  private

  def _overlay_alpha
    period    = (60.0 / @speed.clamp(0.001, 1000)).round
    phase     = Kernel.tick_count % period
    threshold = (period * @ratio.clamp(0.0, 1.0)).round
    return 0 if phase >= threshold

    t   = phase.to_f / threshold
    env = Math.sin(t * Math::PI)
    (@alpha * env).round.clamp(0, 255)
  end
end

DrSpritefx.register(name: 'Flash Effect', effect: -> { FlashStatusEffect.new })
