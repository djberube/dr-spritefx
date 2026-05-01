# ShrinkOutStatusEffect — TV-off style shrink: collapses vertically to a line,
# then horizontally to a pixel, then optionally flies off screen as a vertical line.
#
# `enabled` is the target state (0 = fully visible, 1 = fully gone).
# `@progress` is the internal animated value [0..1] that chases `enabled`.
#
# `duration` is total animation time in seconds. Each phase_duration_* param is
# also in seconds; their sum need not equal `duration` — they are relative weights
# that get normalized. Progress advances by 1/(duration*60) per tick at 60fps.
#
# Phase boundaries are computed each tick from the three duration weights.
# Reverse (progress 1→0) mirrors each phase symmetrically.

class ShrinkOutStatusEffect
  attr_accessor :enabled, :duration,
                :duration_v, :duration_h, :duration_fly,
                :easing_v, :easing_h, :easing_fly,
                :exit_enabled, :exit_direction,
                :line_thickness, :line_width

  def initialize
    @w         = nil
    @h         = nil
    @progress  = 0.0
    @going_out = false
    reset
  end

  def reset
    @enabled        = 0
    @duration       = 1.0
    @duration_v     = 0.4
    @duration_h     = 0.3
    @duration_fly   = 0.8
    @easing_v       = 0
    @easing_h       = 0
    @easing_fly     = 0
    @exit_enabled   = 1
    @exit_direction = 0
    @line_thickness = 3
    @line_width     = 3
    @progress       = 0.0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    _advance_progress

    rt = args.outputs[dest]
    rt.w = @w
    rt.h = @h
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    p = @progress

    if p <= 0.0
      rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source }
      return
    end

    return if p >= 1.0 && @exit_enabled == 0

    b1, b2 = _phase_boundaries

    if p < b1
      t      = GeckoEasing.ease(@easing_v, p / b1)
      draw_h = [(@h * (1.0 - t)).round, 1].max
      draw_y = (@h - draw_h) / 2
      rt.sprites << {
        x: 0, y: draw_y, w: @w, h: draw_h,
        source_x: 0, source_y: draw_y, source_w: @w, source_h: draw_h,
        path: source
      }

    elsif p < b2
      t      = GeckoEasing.ease(@easing_h, (p - b1) / (b2 - b1))
      draw_w = [(@w + (@line_width - @w) * t).round, @line_width].max
      draw_x = (@w - draw_w) / 2
      mid_sy = (@h - @line_thickness) / 2
      rt.sprites << {
        x: draw_x, y: mid_sy, w: draw_w, h: @line_thickness,
        source_x: draw_x, source_y: mid_sy, source_w: draw_w, source_h: @line_thickness,
        path: source
      }

    else
      if @exit_enabled == 1
        raw = (p - b2) / (1.0 - b2)
        # fly-out: offset grows 0→travel as raw 0→1
        # fly-in:  offset shrinks travel→0 as raw 1→0, so ease raw directly (same curve, reversed motion)
        t   = GeckoEasing.ease(@easing_fly, raw)
        mid_x  = (@w - @line_width) / 2
        travel = @h * 2
        offset = (travel * t).round
        dy = @exit_direction == 0 ? @h / 2 + offset : @h / 2 - offset
        rt.sprites << {
          x: mid_x, y: dy, w: @line_width, h: @h,
          source_x: mid_x, source_y: 0, source_w: @line_width, source_h: @h,
          path: source
        }
      end
    end
  end

  def padding
    [0, 0]
  end

  def options
    n   = GeckoEasing.functions.length - 1
    fmt = ->(v) { GeckoEasing.functions[v.to_i].to_s }
    [
      { key: :enabled,        label: 'enabled',        kbd: 'e', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :duration,       label: 'duration (s)',   kbd: 'u', min: 0.1, max: 10.0, step: 0.1,   fmt: '%.1f', held: true },
      { key: :duration_v,     label: 'weight vertical', kbd: 'v', min: 0.1, max: 10.0, step: 0.1,   fmt: '%.1f', held: true },
      { key: :duration_h,     label: 'weight horiz',   kbd: 'h', min: 0.1, max: 10.0, step: 0.1,   fmt: '%.1f', held: true },
      { key: :duration_fly,   label: 'weight fly',     kbd: 'y', min: 0.1, max: 10.0, step: 0.1,   fmt: '%.1f', held: true },
      { key: :easing_v,       label: 'easing vert',    kbd: 'a', min: 0, max: n, step: 1, fmt: fmt, held: false },
      { key: :easing_h,       label: 'easing horiz',   kbd: 'z', min: 0, max: n, step: 1, fmt: fmt, held: false },
      { key: :easing_fly,     label: 'easing fly',     kbd: 'f', min: 0, max: n, step: 1, fmt: fmt, held: false },
      { key: :line_thickness, label: 'line thickness', kbd: 't', min: 1, max: 20, step: 1, fmt: '%d', held: true },
      { key: :line_width,     label: 'line width',     kbd: 'w', min: 1, max: 20, step: 1, fmt: '%d', held: true },
      { key: :exit_enabled,   label: 'fly-off',        kbd: 'x', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :exit_direction, label: 'fly dir',        kbd: 'd', type: :bool, labels: { 0 => 'up',  1 => 'down' } },
    ]
  end

  private

  def _phase_boundaries
    total = @duration_v + @duration_h + @duration_fly
    total = 1.0 if total <= 0
    b1 = @duration_v / total
    b2 = b1 + @duration_h / total
    [b1, b2]
  end

  def _advance_progress
    target = @enabled.to_i == 0 ? 0.0 : 1.0
    step   = 1.0 / ([@duration, 0.001].max * 60.0)
    if @progress < target
      @going_out = true
      @progress  = [@progress + step, target].min
    elsif @progress > target
      @going_out = false
      @progress  = [@progress - step, target].max
    end
  end
end

DrSpritefx.register(name: 'Shrink-Out Effect', effect: -> { ShrinkOutStatusEffect.new })
