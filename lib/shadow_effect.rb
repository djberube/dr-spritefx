# ShadowStatusEffect — casts a drop shadow behind the sprite.
#
# Technique: draw the source sprite's silhouette at an offset (angle + distance),
# tinted to the shadow color. The same two-pass silhouette used by SilhouetteStatusEffect
# works here: draw with r:0,g:0,b:0 to zero color channels while keeping alpha,
# then add the shadow color via additive blending. The original sprite is then
# drawn on top at the center position.
#
# `softness` stacks additional silhouette copies with decreasing alpha around the
# primary shadow to approximate a soft, blurred edge without pixel-level sampling.
# More copies produce a smoother penumbra at a proportional draw-call cost.

class ShadowStatusEffect
  attr_accessor :distance, :angle, :color_r, :color_g, :color_b, :alpha, :softness

  def initialize
    reset
  end

  def reset
    @distance = 12
    @angle    = 225
    @color_r  = 0
    @color_g  = 0
    @color_b  = 0
    @alpha    = 160
    @softness = 3
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    pad = @distance.to_i + @softness.to_i
    tw  = @w + pad * 2
    th  = @h + pad * 2

    rt = args.outputs[dest]
    rt.w = tw
    rt.h = th
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    rad = @angle * Math::PI / 180.0
    ox  = (Math.cos(rad) * @distance).round
    oy  = (Math.sin(rad) * @distance).round

    soft = @softness.to_i.clamp(0, 12)

    if soft == 0
      rt.sprites << { x: pad + ox, y: pad + oy, w: @w, h: @h, path: source, r: 0, g: 0, b: 0 }
      rt.sprites << {
        x: pad + ox, y: pad + oy, w: @w, h: @h,
        r: @color_r, g: @color_g, b: @color_b, a: @alpha,
        path: :pixel, blendmode_enum: 2
      }
    else
      (soft + 1).times do |ring|
        ring_alpha = (@alpha * (1.0 - ring.to_f / (soft + 1))).round
        next if ring_alpha <= 0

        spread = ring
        dirs   = ring == 0 ? 1 : 8
        dirs.times do |di|
          a2  = di.to_f / dirs * Math::PI * 2
          sx  = spread == 0 ? 0 : (Math.cos(a2) * spread).round
          sy  = spread == 0 ? 0 : (Math.sin(a2) * spread).round
          rt.sprites << { x: pad + ox + sx, y: pad + oy + sy, w: @w, h: @h,
                          path: source, r: 0, g: 0, b: 0 }
          rt.sprites << {
            x: pad + ox + sx, y: pad + oy + sy, w: @w, h: @h,
            r: @color_r, g: @color_g, b: @color_b, a: ring_alpha,
            path: :pixel, blendmode_enum: 2
          }
        end
      end
    end

    rt.sprites << { x: pad, y: pad, w: @w, h: @h, path: source }
  end

  def padding
    pad = @distance.to_i + @softness.to_i
    [pad, pad]
  end

  def options
    [
      { key: :distance, label: 'distance', kbd: 'd', min: 0,   max: 60,  step: 1,   fmt: '%d',   held: true  },
      { key: :angle,    label: 'angle',    kbd: 'a', min: 0,   max: 360, step: 1,   fmt: '%d',   held: true  },
      { key: :alpha,    label: 'alpha',    kbd: 'l', min: 0,   max: 255, step: 5,   fmt: '%d',   held: true  },
      { key: :softness, label: 'softness', kbd: 'f', min: 0,   max: 12,  step: 1,   fmt: '%d',   held: false },
      { key: :color_r,  label: 'color r',  kbd: 'x', min: 0,   max: 255, step: 5,   fmt: '%d',   held: true  },
      { key: :color_g,  label: 'color g',  kbd: 'y', min: 0,   max: 255, step: 5,   fmt: '%d',   held: true  },
      { key: :color_b,  label: 'color b',  kbd: 'z', min: 0,   max: 255, step: 5,   fmt: '%d',   held: true  },
    ]
  end
end

DrSpritefx.register(name: 'Shadow Effect', effect: -> { ShadowStatusEffect.new })
