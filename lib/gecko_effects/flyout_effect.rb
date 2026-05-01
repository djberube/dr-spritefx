# FlyoutStatusEffect — flings the sprite along a parabolic arc (as if thrown and falling
# under gravity) while scaling it toward the foreground (scale > 1) or background (scale < 1).
#
# `enabled` is the target state (0 = fully visible, 1 = fully gone).
# `@progress` is the internal animated value [0..1] that chases `enabled`.
#
# travel_x / travel_y are the net endpoint offsets from the sprite's resting position.
# arc_height adds an extra parabolic lift at the midpoint (always upward), making the
# motion feel like an object thrown and falling under gravity.
# scale_target > 1 = fly toward the foreground; < 1 = fly into the background.
# fade_start (0..1) controls when alpha begins fading to transparent.
# spin (deg/s) — when >0 the sprite eases up to this rotation rate as progress advances
#   and eases back to 0 as it retreats; @current_angle accumulates each frame so the
#   rotation continues smoothly rather than resetting.

class FlyoutStatusEffect < GeckoEffect
  include GeckoProgressMixin
  attr_accessor :enabled, :duration,
                :travel_x, :travel_y, :arc_height,
                :scale_target, :fade_start,
                :easing, :spin

  def initialize
    @w             = nil
    @h             = nil
    @progress      = 0.0
    @current_angle = 0.0
    reset
  end

  def reset
    @enabled       = 0
    @duration      = 0.8
    @travel_x      = 120     # net horizontal displacement (pixels, positive = right)
    @travel_y      = -60     # net vertical displacement (pixels, positive = up)
    @arc_height    = 80      # extra lift at arc apex (pixels, always upward)
    @scale_target  = 2.0     # >1 = foreground zoom-in; <1 = background zoom-out
    @fade_start    = 0.55    # progress fraction at which alpha starts fading
    @easing        = 0
    @spin          = 0       # deg/s at peak; 0 = no rotation
    @progress      = 0.0
    @current_angle = 0.0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def padding
    max_scale = [@scale_target.abs, 1.0].max
    extra_w   = (@w  * max_scale / 2.0 + @travel_x.abs + @arc_height).ceil
    extra_h   = (@h * max_scale / 2.0 + @travel_y.abs + @arc_height).ceil
    [extra_w, extra_h]
  end

  def tick(args, source, dest)
    _advance_progress

    pad_x = padding[0]
    pad_y = padding[1]
    tw    = @w + pad_x * 2
    th    = @h + pad_y * 2

    rt = _setup_rt(args, dest, tw, th)

    p = @progress

    if p <= 0.0
      @current_angle = 0.0
      rt.sprites << { x: pad_x, y: pad_y, w: @w, h: @h, path: source }
      return
    end

    t = GeckoEasing.ease(@easing, p)

    # Spin: accumulate angle at (spin_target * t) deg/s, scaled to per-frame
    if @spin != 0
      @current_angle += @spin * t / 60.0
    end

    # Linear displacement toward the endpoint
    dx = @travel_x * t
    dy = @travel_y * t

    # Parabolic arc: lifts the sprite above the straight-line path at the midpoint.
    # 4*t*(1-t) peaks at 1.0 when t=0.5 and is 0 at t=0 and t=1.
    arc_y = @arc_height * 4.0 * t * (1.0 - t)

    # Scale: lerp 1.0 → scale_target
    scale = 1.0 + (@scale_target - 1.0) * t

    # Alpha: full opacity until fade_start, then linear fade to 0
    fs = @fade_start.to_f.clamp(0.0, 1.0)
    alpha = if t < fs
              255
            else
              fade_t = (t - fs) / [1.0 - fs, 0.0001].max
              (255 * (1.0 - fade_t)).round.clamp(0, 255)
            end

    # Center of the sprite in the padded canvas
    cx = pad_x + @w / 2.0
    cy = pad_y + @h / 2.0

    draw_w = (@w * scale).round
    draw_h = (@h * scale).round
    draw_x = (cx + dx - draw_w / 2.0).round
    draw_y = (cy + dy + arc_y - draw_h / 2.0).round

    rt.sprites << {
      x:     draw_x,
      y:     draw_y,
      w:     draw_w,
      h:     draw_h,
      a:     alpha,
      angle: @current_angle,
      path:  source
    }
  end

  def options
    n   = GeckoEasing.functions.length - 1
    fmt = ->(v) { GeckoEasing.functions[v.to_i].to_s }
    [
      { key: :enabled,      label: 'enabled',         kbd: 'e', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :duration,     label: 'duration (s)',    kbd: 'u', min: 0.1, max: 10.0, step: 0.1,  fmt: '%.1f', held: true },
      { key: :travel_x,     label: 'travel x (px)',   kbd: 'x', min: -400, max: 400, step: 10,   fmt: '%d',   held: true },
      { key: :travel_y,     label: 'travel y (px)',   kbd: 'y', min: -400, max: 400, step: 10,   fmt: '%d',   held: true },
      { key: :arc_height,   label: 'arc height (px)', kbd: 'h', min: 0,   max: 400,  step: 5,    fmt: '%d',   held: true },
      { key: :scale_target, label: 'scale target',    kbd: 's', min: 0.0, max: 8.0,  step: 0.1,  fmt: '%.1f', held: true },
      { key: :fade_start,   label: 'fade start',      kbd: 'f', min: 0.0, max: 1.0,  step: 0.05, fmt: '%.2f', held: true },
      { key: :easing,       label: 'easing',          kbd: 'a', min: 0,   max: n,    step: 1,    fmt: fmt,    held: false },
      { key: :spin,         label: 'spin (deg/s)',    kbd: 'n', min: -720, max: 720,  step: 15,   fmt: '%d',   held: true  },
    ]
  end

  private

end

DrSpritefx.register(name: 'Fly-Out Effect', effect: -> { FlyoutStatusEffect.new })
