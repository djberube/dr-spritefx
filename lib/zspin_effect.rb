# ZSpinStatusEffect — retro z-axis spin using stripe scaling and mirroring.
#
# direction 0 (vertical axis): horizontal stripes, each scaled in width by cos(phase).
# direction 1 (horizontal axis): vertical stripes, each scaled in height by cos(phase).
# When cos is negative the stripe is flipped, producing the back-face seen in
# retro coin/card spins. wave_amount staggers each stripe's phase so the spin
# ripples across the sprite rather than all stripes flipping simultaneously.

class ZSpinStatusEffect
  attr_accessor :stripe_count, :speed, :wave_amount, :direction

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @stripe_count = 16
    @speed        = 2.0
    @wave_amount  = 0.0
    @direction    = 0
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

    base_angle = Kernel.tick_count * @speed * 0.02

    if @direction == 0
      _tick_vertical_axis(rt, source, base_angle)
    else
      _tick_horizontal_axis(rt, source, base_angle)
    end
  end

  def padding
    [0, 0]
  end

  def options
    [
      { key: :speed,        label: 'speed',     kbd: 's', min: 0.1, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :stripe_count, label: 'stripes',   kbd: 'n', min: 1,   max: 64,   step: 1,   fmt: '%d',   held: false },
      { key: :wave_amount,  label: 'wave',      kbd: 'w', min: 0.0, max: 20.0, step: 0.1, fmt: '%.1f', held: true  },
      { key: :direction, label: 'axis', kbd: 'd', type: :bool, labels: { 0 => 'vertical', 1 => 'horizontal' } },
    ]
  end

  private

  def _tick_vertical_axis(rt, source, base_angle)
    stripe_h = @h.fdiv(@stripe_count)

    @stripe_count.times do |i|
      wave_offset = (i.to_f / @stripe_count) * @wave_amount
      cos_val     = Math.cos(base_angle + wave_offset)
      scaled_w    = (@w * cos_val.abs).round
      next if scaled_w < 1

      rt.sprites << {
        x:                 (@w - scaled_w) / 2,
        y:                 i * stripe_h,
        w:                 scaled_w,
        h:                 stripe_h.ceil,
        source_x:          0,
        source_y:          i * stripe_h,
        source_w:          @w,
        source_h:          stripe_h.ceil,
        flip_horizontally: cos_val < 0,
        path:              source
      }
    end
  end

  def _tick_horizontal_axis(rt, source, base_angle)
    stripe_w = @w.fdiv(@stripe_count)

    @stripe_count.times do |i|
      wave_offset = (i.to_f / @stripe_count) * @wave_amount
      cos_val     = Math.cos(base_angle + wave_offset)
      scaled_h    = (@h * cos_val.abs).round
      next if scaled_h < 1

      rt.sprites << {
        x:               i * stripe_w,
        y:               (@h - scaled_h) / 2,
        w:               stripe_w.ceil,
        h:               scaled_h,
        source_x:        i * stripe_w,
        source_y:        0,
        source_w:        stripe_w.ceil,
        source_h:        @h,
        flip_vertically: cos_val < 0,
        path:            source
      }
    end
  end
end

DrSpritefx.register(name: 'Z-Spin Effect', effect: -> { ZSpinStatusEffect.new })
