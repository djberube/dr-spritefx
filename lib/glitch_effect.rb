# GlitchStatusEffect — primary effect for GeckoBox
#
# Chops a sprite into horizontal stripes. Stripes sit still by default;
# a random glitch event triggers jitter on a stripe for a short duration
# before it snaps back to rest.
#
# Implements the primary effect interface:
#   setup(args, w, h)
#   tick(args, source, dest)
#   source_rect(w, h)
#
# Jitter params (all are max magnitudes; actual value randomised per glitch event):
#   jitter_x        / intensity  — horizontal pixel offset (sine-wave)
#   jitter_y                     — vertical pixel offset (sine-wave)
#   jitter_rotation              — rotation in degrees
#   jitter_alpha                 — opacity reduction (0..255)
#   jitter_scale                 — scale multiplier variance (e.g. 0.2 → scale in 0.8..1.2)

class GlitchStatusEffect
  attr_accessor :stripe_count, :speed, :glitch_chance, :max_glitch_stripes,
                :jitter_x, :jitter_y, :jitter_rotation, :jitter_alpha, :jitter_scale

  def intensity;       @jitter_x;       end
  def intensity=(v);   @jitter_x = v;   end

  def initialize
    reset
    @w             = nil
    @h             = nil
    @stripe_phases = []
    @stripe_speeds = []
    @stripe_glitch_ttl = []
    @stripe_jitter     = []
  end

  def reset
    @stripe_count       = 16
    @speed              = 1.0
    @glitch_chance      = 0.02
    @max_glitch_stripes = nil
    @jitter_x           = 12
    @jitter_y           = 0
    @jitter_rotation    = 0
    @jitter_alpha       = 0
    @jitter_scale       = 0
  end

  def setup(args, w, h)
    @w = w
    @h = h
    @stripe_phases     = Array.new(@stripe_count) { rand * Math::PI * 2 }
    @stripe_speeds     = Array.new(@stripe_count) { 0.5 + rand * 1.5 }
    @stripe_glitch_ttl = Array.new(@stripe_count, 0)
    @stripe_jitter     = Array.new(@stripe_count) { _zero_jitter }
  end

  def tick(args, source, dest)
    t = Kernel.tick_count

    while @stripe_phases.length < @stripe_count
      @stripe_phases     << rand * Math::PI * 2
      @stripe_speeds     << 0.5 + rand * 1.5
      @stripe_glitch_ttl << 0
      @stripe_jitter     << _zero_jitter
    end

    limit  = (@max_glitch_stripes.nil? || @max_glitch_stripes < 0) ? nil : @max_glitch_stripes
    active = limit && @stripe_glitch_ttl.count { |ttl| ttl > 0 }

    @stripe_count.times do |i|
      if rand < @glitch_chance && (limit.nil? || active < limit)
        @stripe_phases[i]     = rand * Math::PI * 2
        @stripe_speeds[i]     = 0.5 + rand * 2.5
        @stripe_glitch_ttl[i] = 10 + rand(20)
        @stripe_jitter[i]     = _random_jitter
        active += 1 if limit
      end
      @stripe_glitch_ttl[i] = (@stripe_glitch_ttl[i] - 1).clamp(0, 999)
    end

    pad_x = @jitter_x.to_i
    pad_y = @jitter_y.to_i
    target_w = @w + pad_x * 2
    target_h = @h + pad_y * 2

    rt = args.outputs[dest]
    rt.w = target_w
    rt.h = target_h
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    stripe_h = @h.fdiv(@stripe_count)

    @stripe_count.times do |i|
      glitching = @stripe_glitch_ttl[i] > 0
      jitter    = @stripe_jitter[i]

      if glitching
        phase    = @stripe_phases[i] + t * 0.05 * @speed * @stripe_speeds[i]
        offset_x = (Math.sin(phase) * @jitter_x).round
        offset_y = (Math.cos(phase) * jitter[:y]).round
        angle    = jitter[:angle]
        a        = (255 - jitter[:alpha]).clamp(0, 255)
        scale    = 1.0 + jitter[:scale]
      else
        offset_x = 0
        offset_y = 0
        angle    = 0
        a        = 255
        scale    = 1.0
      end

      draw_h = (stripe_h * scale).ceil

      rt.sprites << {
        x:        pad_x + offset_x,
        y:        pad_y + i * stripe_h + offset_y,
        w:        @w,
        h:        draw_h,
        angle:    angle,
        a:        a,
        source_x: 0,
        source_y: i * stripe_h,
        source_w: @w,
        source_h: stripe_h.ceil,
        path:     source
      }
    end
  end

  def padding
    [@jitter_x.to_i, @jitter_y.to_i]
  end

  def options
    [
      { key: :intensity,          label: 'jitter x',      kbd: 'i', min: 0,    max: 80,  step: 2,    fmt: '%d',    held: true  },
      { key: :jitter_y,           label: 'jitter y',      kbd: 'y', min: 0,    max: 80,  step: 2,    fmt: '%d',    held: true  },
      { key: :jitter_rotation,    label: 'rotation',      kbd: 'o', min: 0,    max: 180, step: 1,    fmt: '%d',    held: true  },
      { key: :jitter_alpha,       label: 'alpha jitter',  kbd: 'a', min: 0,    max: 255, step: 5,    fmt: '%d',    held: true  },
      { key: :jitter_scale,       label: 'scale jitter',  kbd: 'z', min: 0.0,  max: 2.0, step: 0.05, fmt: '%.2f', held: true  },
      { key: :stripe_count,       label: 'stripes',       kbd: 's', min: 2,    max: 64,  step: 1,    fmt: '%d',    held: false },
      { key: :glitch_chance,      label: 'glitch chance', kbd: 'g', min: 0.0,  max: 1.0, step: 0.01, fmt: '%.3f', held: true  },
      { key: :speed,              label: 'speed',         kbd: 'p', min: 0.0,  max: 10,  step: 0.1,  fmt: '%.1f', held: true  },
      { key: :max_glitch_stripes, label: 'max glitching', kbd: 'm', min: -1,   max: 64,  step: 1,    fmt: '%d',    held: false },
    ]
  end

  private

  def _zero_jitter
    { y: 0, angle: 0, alpha: 0, scale: 0 }
  end

  def _random_jitter
    {
      y:     rand * @jitter_y.to_f * _sign,
      angle: rand * @jitter_rotation.to_f * _sign,
      alpha: rand * @jitter_alpha.to_f,
      scale: rand * @jitter_scale.to_f * _sign,
    }
  end

  def _sign
    rand(2) == 0 ? 1 : -1
  end
end

DrSpritefx.register(name: 'Glitch Effect', effect: -> { GlitchStatusEffect.new })
