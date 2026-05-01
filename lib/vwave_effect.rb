# VWaveStatusEffect — slices the sprite into thin vertical stripes and offsets
# each one by a sine wave that travels across the sprite over time.
#
# Two independent waves are summed:
#   wave_y  — vertical displacement (shimmer up/down)
#   wave_x  — horizontal displacement (ripple left/right)
#
# The X wave displaces each stripe's left and right edges independently so that
# adjacent stripes always share an edge — no gaps or seams at any amplitude.
# Each stripe's drawn width equals the distance between its displaced edges,
# keeping the source crop fixed so pixels compress/stretch to fill seamlessly.

class VWaveStatusEffect
  attr_accessor :stripe_count,
                :amplitude_y, :amplitude_x,
                :frequency_y, :frequency_x,
                :speed, :wave_x_direction

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @stripe_count      = 64
    @amplitude_y       = 12
    @amplitude_x       = 0
    @frequency_y       = 2.0
    @frequency_x       = 2.0
    @speed             = 2.0
    @wave_x_direction  = 0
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
    stripe_w = @w.fdiv(@stripe_count)
    x_dir    = @wave_x_direction == 0 ? 1 : -1
    amp_x    = @amplitude_x.to_f
    amp_y    = @amplitude_y.to_f

    # Pre-compute the displaced X position for every stripe edge (0..stripe_count).
    # Edge i sits at source_x = i * stripe_w; its displaced position is that
    # plus the X-wave offset evaluated at that fractional width.
    edges = Array.new(@stripe_count + 1) { |i|
      t     = i.to_f / @stripe_count
      src_x = i * stripe_w
      if amp_x > 0
        x_arg = t * @frequency_x * Math::PI * 2 - phase * x_dir
        src_x + Math.sin(x_arg) * amp_x
      else
        src_x
      end
    }

    @stripe_count.times do |i|
      t        = i.to_f / @stripe_count
      wave_arg = t * @frequency_y * Math::PI * 2 - phase
      off_y    = (Math.sin(wave_arg) * amp_y).round

      left_x = edges[i]
      right_x = edges[i + 1]
      draw_w  = right_x - left_x
      next if draw_w < 0.5

      src_x = i * stripe_w
      src_w = stripe_w

      rt.sprites << {
        x:        pad_x + left_x,
        y:        pad_y + off_y,
        w:        draw_w,
        h:        @h,
        source_x: src_x,
        source_y: 0,
        source_w: src_w,
        source_h: @h,
        path:     source
      }
    end
  end

  def options
    [
      { key: :amplitude_y,      label: 'amplitude y',   kbd: 'y', min: 0,   max: 120,  step: 1,   fmt: '%d',   held: true  },
      { key: :amplitude_x,      label: 'amplitude x',   kbd: 'x', min: 0,   max: 60,   step: 1,   fmt: '%d',   held: true  },
      { key: :frequency_y,      label: 'frequency y',   kbd: 'f', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :frequency_x,      label: 'frequency x',   kbd: 'q', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :speed,            label: 'speed',         kbd: 's', min: 0.0, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :stripe_count,     label: 'stripes',       kbd: 'n', min: 2,   max: 256,  step: 2,   fmt: '%d',   held: false },
      { key: :wave_x_direction, label: 'x direction',   kbd: 'd', type: :bool, labels: { 0 => 'right', 1 => 'left' } },
    ]
  end
end

DrSpritefx.register(name: 'V-Wave Effect', effect: -> { VWaveStatusEffect.new })
