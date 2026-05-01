# OrbitStatusEffect — copies the sprite N times and rotates the copies in a circle
# around the original sprite's center.
#
# scale = 1.0 means each copy is exactly large enough to touch (but not
# overlap) its neighbours: diameter = chord between adjacent positions =
# 2 * radius * sin(π / count). scale = 2.0 is twice that size, etc.
#
# The render target expands by the full orbit reach so no clipping occurs.

class OrbitStatusEffect
  attr_accessor :count, :speed, :radius, :scale, :offset, :show_center, :rotation, :rotation_offset

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @count       = 3
    @speed       = 1.0
    @radius      = 0.8
    @scale       = 0.75
    @offset      = 0.0
    @show_center = 1
    @rotation        = 0
    @rotation_offset = 0
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    pad = _pad

    rt = args.outputs[dest]
    rt.w = @w + pad * 2
    rt.h = @h + pad * 2
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    rt.sprites << { x: pad, y: pad, w: @w, h: @h, path: source } if @show_center == 1

    cx     = pad + @w / 2.0
    cy     = pad + @h / 2.0
    half   = Math.sqrt(@w * @w + @h * @h) / 2.0
    radius = half * @radius.clamp(0.0, 4.0)

    cw, ch = _copy_size(radius)

    base_angle = Kernel.tick_count * @speed * 0.02 + @offset * Math::PI / 180.0

    @count.to_i.times do |i|
      angle = base_angle + (i.to_f / @count) * Math::PI * 2
      ox    = cx + Math.cos(angle) * radius
      oy    = cy + Math.sin(angle) * radius

      orbit_deg    = angle * 180.0 / Math::PI
      sprite_angle = case @rotation
                     when 1 then orbit_deg + 90.0
                     when 2 then orbit_deg - 90.0
                     else 0
                     end + @rotation_offset

      rt.sprites << {
        x:              ox - cw / 2.0,
        y:              oy - ch / 2.0,
        w:              cw,
        h:              ch,
        angle:          sprite_angle,
        angle_anchor_x: 0.5,
        angle_anchor_y: 0.5,
        path:           source
      }
    end
  end

  def padding
    [_pad, _pad]
  end

  def options
    [
      { key: :speed,       label: 'speed',         kbd: 's', min: -20.0, max: 20.0,  step: 0.1,  fmt: '%.1f', held: true  },
      { key: :count,       label: 'count',          kbd: 'n', min: 1,     max: 16,    step: 1,    fmt: '%d',   held: false },
      { key: :radius,      label: 'radius',         kbd: 'r', min: 0.0,   max: 4.0,   step: 0.05, fmt: '%.2f', held: true  },
      { key: :scale,       label: 'scale',          kbd: 'z', min: 0.01,  max: 4.0,   step: 0.01, fmt: '%.2f', held: true  },
      { key: :offset,      label: 'offset',         kbd: 'o', min: 0.0,   max: 360.0, step: 1.0,  fmt: '%.0f', held: true  },
      { key: :show_center, label: 'center sprite',  kbd: 'c', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :rotation,        label: 'rotation',    kbd: 't', type: :bool, labels: { 0 => 'up', 1 => 'toward', 2 => 'away' } },
      { key: :rotation_offset, label: 'rot offset',  kbd: 'f', min: -180.0, max: 180.0, step: 1.0, fmt: '%.0f', held: true },
    ]
  end

  private

  def _copy_size(radius)
    n      = @count.to_i.clamp(1, 64)
    # chord between adjacent positions; for n=1 use full diameter
    chord  = n > 1 ? 2.0 * radius * Math.sin(Math::PI / n) : radius * 2.0
    base   = chord
    scaled = base * @scale.clamp(0.01, 4.0)
    aspect = (@w || 200).to_f / (@h || 200).to_f
    if aspect >= 1.0
      cw = scaled
      ch = scaled / aspect
    else
      ch = scaled
      cw = scaled * aspect
    end
    [cw.round, ch.round]
  end

  def _pad
    w      = @w || 200
    h      = @h || 200
    half   = Math.sqrt(w * w + h * h) / 2.0
    radius = half * @radius.clamp(0.0, 4.0)
    cw, ch = _copy_size(radius)
    (radius + [cw, ch].max / 2.0).ceil
  end
end

DrSpritefx.register(name: 'Orbit Effect', effect: -> { OrbitStatusEffect.new })
