# HWaveStatusEffect — slices the sprite into thin horizontal stripes and offsets
# each one by a sine wave that travels down the sprite over time.
#
# Two independent waves are summed:
#   wave_x  — horizontal displacement (shimmer left/right)
#   wave_y  — vertical displacement (ripple up/down)
#
# The Y wave displaces each stripe's top and bottom edges independently so that
# adjacent stripes always share an edge — no gaps or seams at any amplitude.
# Each stripe's drawn height equals the distance between its displaced edges,
# keeping the source crop fixed so pixels compress/stretch to fill seamlessly.

class HWaveStatusEffect
  attr_accessor :stripe_count,
                :amplitude_x, :amplitude_y,
                :frequency_x, :frequency_y,
                :speed, :wave_y_direction

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @stripe_count      = 64
    @amplitude_x       = 12
    @amplitude_y       = 0
    @frequency_x       = 2.0
    @frequency_y       = 2.0
    @speed             = 2.0
    @wave_y_direction  = 0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def padding
    [@amplitude_x.to_i, @amplitude_y.to_i]
  end

  def tick(args, source, dest)
    pad_x = @amplitude_x.to_i
    pad_y = @amplitude_y.to_i
    tw    = @w + pad_x * 2
    th    = @h + pad_y * 2

    rt = args.outputs[dest]
    rt.w = tw
    rt.h = th
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    phase    = Kernel.tick_count * @speed * 0.03
    stripe_h = @h.fdiv(@stripe_count)
    y_dir    = @wave_y_direction == 0 ? 1 : -1
    amp_y    = @amplitude_y.to_f
    amp_x    = @amplitude_x.to_f

    # Pre-compute the displaced Y position for every stripe edge (0..stripe_count).
    # Edge i sits at source_y = i * stripe_h; its displaced position is that
    # plus the Y-wave offset evaluated at that fractional height.
    edges = Array.new(@stripe_count + 1) { |i|
      t     = i.to_f / @stripe_count
      src_y = i * stripe_h
      if amp_y > 0
        y_arg = t * @frequency_y * Math::PI * 2 - phase * y_dir
        src_y + Math.sin(y_arg) * amp_y
      else
        src_y
      end
    }

    @stripe_count.times do |i|
      t        = i.to_f / @stripe_count
      wave_arg = t * @frequency_x * Math::PI * 2 - phase
      off_x    = (Math.sin(wave_arg) * amp_x).round

      top_y  = edges[i]
      bot_y  = edges[i + 1]
      draw_h = bot_y - top_y
      next if draw_h < 0.5

      src_y = i * stripe_h
      src_h = stripe_h

      rt.sprites << {
        x:        pad_x + off_x,
        y:        pad_y + top_y,
        w:        @w,
        h:        draw_h,
        source_x: 0,
        source_y: src_y,
        source_w: @w,
        source_h: src_h,
        path:     source
      }
    end
  end

  def options
    [
      { key: :amplitude_x,      label: 'amplitude x',   kbd: 'x', min: 0,   max: 120,  step: 1,   fmt: '%d',   held: true  },
      { key: :amplitude_y,      label: 'amplitude y',   kbd: 'y', min: 0,   max: 60,   step: 1,   fmt: '%d',   held: true  },
      { key: :frequency_x,      label: 'frequency x',   kbd: 'f', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :frequency_y,      label: 'frequency y',   kbd: 'q', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :speed,            label: 'speed',         kbd: 's', min: 0.0, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :stripe_count,     label: 'stripes',       kbd: 'n', min: 2,   max: 256,  step: 2,   fmt: '%d',   held: false },
      { key: :wave_y_direction, label: 'y direction',   kbd: 'd', type: :bool, labels: { 0 => 'down', 1 => 'up' } },
    ]
  end
end

DrSpritefx.register(name: 'H-Wave Effect', effect: -> { HWaveStatusEffect.new })
