# TiltOutStatusEffect — end-over-end tumble that recedes into the background.
#
# The sprite is a flat rectangle rotating around its center axis in 3D.
# Each stripe's top and bottom edges are projected independently using a
# perspective divide (focal length `fov`), so near-facing stripes are taller
# on screen than far-facing ones — the keystone effect. Stripe screen positions
# are derived from projected edge pairs so there are never gaps or overlaps.
# overall_scale shrinks the whole result to simulate receding into the distance.
#
# `enabled` drives the animation: 0 = idle, 1 = play through once and hold.
# `@progress` [0..1] advances over `duration` seconds.

class TiltoutStatusEffect < GeckoEffect
  include GeckoProgressMixin
  attr_accessor :enabled, :duration, :rotations, :final_scale,
                :stripe_count, :direction, :fade_start, :fov

  def initialize
    @w = nil
    @h = nil
    @progress = 0.0
    reset
  end

  def reset
    @enabled      = 0
    @duration     = 1.2
    @rotations    = 2
    @final_scale  = 0.0
    @stripe_count = 16
    @direction    = 0     # 0 = tumble over horizontal axis, 1 = over vertical axis
    @fade_start   = 0.6
    @fov          = 400.0 # perspective focal length in pixels; higher = flatter
    @progress     = 0.0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    _advance_progress

    rt = _setup_rt(args, dest, @w, @h)

    p = @progress

    if p <= 0.0
      rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source }
      return
    end

    # Overall scale shrinks from 1.0 → final_scale as progress goes 0 → 1
    overall_scale = 1.0 + (@final_scale - 1.0) * p

    # Alpha fades after fade_start
    fs    = @fade_start.to_f.clamp(0.0, 1.0)
    alpha = if p < fs
              255
            else
              fade_t = (p - fs) / [1.0 - fs, 0.0001].max
              (255 * (1.0 - fade_t)).round.clamp(0, 255)
            end

    # Rotation phase: p drives rotations full cycles (each cycle = 2π)
    base_angle = p * @rotations * Math::PI * 2.0

    if @direction == 0
      _draw_horizontal_axis(rt, source, base_angle, overall_scale, alpha)
    else
      _draw_vertical_axis(rt, source, base_angle, overall_scale, alpha)
    end
  end

  def options
    [
      { key: :enabled,      label: 'enabled',        kbd: 'e', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :duration,     label: 'duration (s)',   kbd: 'u', min: 0.1, max: 10.0, step: 0.1,  fmt: '%.1f', held: true  },
      { key: :rotations,    label: 'rotations',      kbd: 'r', min: 1,   max: 10,   step: 1,    fmt: '%d',   held: false },
      { key: :final_scale,  label: 'final scale',    kbd: 'z', min: 0.0, max: 1.0,  step: 0.05, fmt: '%.2f', held: true  },
      { key: :stripe_count, label: 'stripes',        kbd: 'n', min: 2,   max: 64,   step: 1,    fmt: '%d',   held: false },
      { key: :fade_start,   label: 'fade start',     kbd: 'f', min: 0.0,  max: 1.0,    step: 0.05, fmt: '%.2f', held: true  },
      { key: :fov,          label: 'fov',            kbd: 'v', min: 50.0, max: 2000.0, step: 25.0, fmt: '%.0f', held: true  },
      { key: :direction,    label: 'axis',           kbd: 'd', type: :bool, labels: { 0 => 'horizontal', 1 => 'vertical' } },
    ]
  end

  private

  # Tumble end-over-end around the horizontal axis (top/bottom spin away).
  #
  # Each stripe has a top edge and bottom edge in 3D. We rotate both around
  # the X axis: the y-coordinate projects forward/back as sin(angle), and the
  # z-depth as cos(angle). Both edges are perspective-projected independently,
  # giving the keystone: the near face appears taller than the far face.
  # Screen positions come from the projected edges directly, so stripes are
  # always contiguous with no gaps.
  def _draw_horizontal_axis(rt, source, base_angle, overall_scale, alpha)
    stripe_src_h = @h.fdiv(@stripe_count)
    cos_val      = Math.cos(base_angle)
    sin_val      = Math.sin(base_angle)
    center_x     = @w / 2.0
    center_y     = @h / 2.0
    # Precompute projected screen-y for every stripe edge so adjacent stripes
    # share exact pixel boundaries — no gaps, no overlaps.
    fov    = @fov
    edge_y = (@stripe_count + 1).times.map { |i|
      y3d   = i * stripe_src_h - @h / 2.0
      sy    = y3d * cos_val          # screen-y shrinks as card tilts (foreshortening)
      z3d   = y3d * sin_val          # depth grows as card tilts toward/away viewer
      depth = [fov + z3d, 1.0].max
      center_y + (sy * fov / depth) * overall_scale
    }

    sorted = (@stripe_count).times.map { |i|
      y_a    = edge_y[i]
      y_b    = edge_y[i + 1]
      # Depth at stripe center drives per-stripe width (keystone)
      y3d_c  = (i + 0.5) * stripe_src_h - @h / 2.0
      z3d_c  = y3d_c * sin_val
      depth_c = [fov + z3d_c, 1.0].max
      sw     = (@w * (fov / depth_c) * overall_scale).round
      { src_i: i, y_lo: [y_a, y_b].min, y_hi: [y_a, y_b].max, sw: sw }
    }.sort_by { |s| s[:y_lo] }

    prev_pixel_y = nil
    sorted.each do |s|
      span     = s[:y_hi] - s[:y_lo]
      screen_h = span.round
      next if screen_h < 1

      pixel_y      = prev_pixel_y || s[:y_lo].round
      prev_pixel_y = pixel_y + screen_h
      stripe_w     = [s[:sw], 1].max

      rt.sprites << {
        x:               (center_x - stripe_w / 2.0).round,
        y:               pixel_y,
        w:               stripe_w,
        h:               screen_h,
        a:               alpha,
        source_x:        0,
        source_y:        s[:src_i] * stripe_src_h,
        source_w:        @w,
        source_h:        stripe_src_h.ceil,
        flip_vertically: cos_val < 0,
        path:            source
      }
    end
  end

  # Tumble end-over-end around the vertical axis (left/right spin away).
  def _draw_vertical_axis(rt, source, base_angle, overall_scale, alpha)
    stripe_src_w = @w.fdiv(@stripe_count)
    cos_val      = Math.cos(base_angle)
    sin_val      = Math.sin(base_angle)
    center_x     = @w / 2.0
    center_y     = @h / 2.0
    fov    = @fov
    edge_x = (@stripe_count + 1).times.map { |i|
      x3d   = i * stripe_src_w - @w / 2.0
      sx    = x3d * cos_val
      z3d   = x3d * sin_val
      depth = [fov + z3d, 1.0].max
      center_x + (sx * fov / depth) * overall_scale
    }

    sorted = (@stripe_count).times.map { |i|
      x_a    = edge_x[i]
      x_b    = edge_x[i + 1]
      x3d_c  = (i + 0.5) * stripe_src_w - @w / 2.0
      z3d_c  = x3d_c * sin_val
      depth_c = [fov + z3d_c, 1.0].max
      sh     = (@h * (fov / depth_c) * overall_scale).round
      { src_i: i, x_lo: [x_a, x_b].min, x_hi: [x_a, x_b].max, sh: sh }
    }.sort_by { |s| s[:x_lo] }

    prev_pixel_x = nil
    sorted.each do |s|
      span     = s[:x_hi] - s[:x_lo]
      screen_w = span.round
      next if screen_w < 1

      pixel_x      = prev_pixel_x || s[:x_lo].round
      prev_pixel_x = pixel_x + screen_w
      stripe_h     = [s[:sh], 1].max

      rt.sprites << {
        x:                  pixel_x,
        y:                  (center_y - stripe_h / 2.0).round,
        w:                  screen_w,
        h:                  stripe_h,
        a:                  alpha,
        source_x:           s[:src_i] * stripe_src_w,
        source_y:           0,
        source_w:           stripe_src_w.ceil,
        source_h:           @h,
        flip_horizontally:  cos_val < 0,
        path:               source
      }
    end
  end

end

DrSpritefx.register(name: 'Tilt-Out Effect', effect: -> { TiltoutStatusEffect.new })
