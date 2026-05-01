# SwipeRevealStatusEffect — reveals or hides the sprite with a directional wipe.
#
# `enabled` is the target state (0 = fully hidden, 1 = fully visible).
# `@progress` is the internal animated value [0..1] that chases `enabled`.
#
# The visible region is a crop of the source render target. The cutoff advances
# from the leading edge inward (reveal) or outward (hide) based on `direction`.
# When `reverse` is 1, the wipe travels from the opposite side.

class SwipeRevealStatusEffect < GeckoEffect
  include GeckoProgressMixin
  attr_accessor :enabled, :duration, :direction, :reverse, :easing

  def initialize
    @w        = nil
    @h        = nil
    @progress = 0.0
    reset
  end

  def reset
    @enabled   = 0
    @duration  = 1.0
    @direction = 0
    @reverse   = 0
    @easing    = 0
    @progress  = 0.0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    _advance_progress

    rt = _setup_rt(args, dest, @w, @h)

    p = @progress

    return if p <= 0.0

    if p >= 1.0
      rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source }
      return
    end

    t = GeckoEasing.ease(@easing, 1.0 - p)
    t = 1.0 - t if @reverse == 1

    case @direction
    when 0 # right: reveal from left edge, hide toward right
      visible_w = (@w * (1.0 - t)).round.clamp(0, @w)
      return if visible_w == 0
      rt.sprites << {
        x: 0, y: 0, w: visible_w, h: @h,
        source_x: 0, source_y: 0, source_w: visible_w, source_h: @h,
        path: source
      }
    when 1 # left: reveal from right edge, hide toward left
      visible_w = (@w * (1.0 - t)).round.clamp(0, @w)
      return if visible_w == 0
      ox = @w - visible_w
      rt.sprites << {
        x: ox, y: 0, w: visible_w, h: @h,
        source_x: ox, source_y: 0, source_w: visible_w, source_h: @h,
        path: source
      }
    when 2 # up: reveal from bottom edge, hide toward top
      visible_h = (@h * (1.0 - t)).round.clamp(0, @h)
      return if visible_h == 0
      rt.sprites << {
        x: 0, y: 0, w: @w, h: visible_h,
        source_x: 0, source_y: 0, source_w: @w, source_h: visible_h,
        path: source
      }
    when 3 # down: reveal from top edge, hide toward bottom
      visible_h = (@h * (1.0 - t)).round.clamp(0, @h)
      return if visible_h == 0
      oy = @h - visible_h
      rt.sprites << {
        x: 0, y: oy, w: @w, h: visible_h,
        source_x: 0, source_y: oy, source_w: @w, source_h: visible_h,
        path: source
      }
    end
  end

  def options
    n   = GeckoEasing.functions.length - 1
    fmt = ->(v) { GeckoEasing.functions[v.to_i].to_s }
    [
      { key: :enabled,   label: 'enabled',      kbd: 'e', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :duration,  label: 'duration (s)',  kbd: 'u', min: 0.1, max: 10.0, step: 0.1, fmt: '%.1f', held: true },
      { key: :direction, label: 'direction',     kbd: 'd', type: :bool,
        labels: { 0 => 'right', 1 => 'left', 2 => 'up', 3 => 'down' } },
      { key: :reverse,   label: 'reverse',       kbd: 'r', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :easing,    label: 'easing',        kbd: 'a', min: 0, max: n, step: 1, fmt: fmt, held: false },
    ]
  end

  private

end

DrSpritefx.register(name: 'Swipe Reveal', effect: -> { SwipeRevealStatusEffect.new })
