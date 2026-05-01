# GlowStatusEffect — radiates a soft halo around the sprite's alpha shape.
#
# Technique: stamp the source sprite at decreasing alpha, shifted outward in
# evenly-spaced directions — inner rings use higher alpha than outer rings.
# Because the copies overlap near the sprite edge, that area accumulates more
# alpha than the fringe, producing a natural falloff. Each copy is drawn with
# r:0,g:0,b:0 to zero its color channels while keeping its alpha shape, then
# a single additive color rect covers the full target at the end to tint all
# accumulated alpha to the chosen glow color. The original sprite is drawn on
# top last so its detail is preserved.

class GlowStatusEffect
  attr_accessor :spread, :rings, :color_r, :color_g, :color_b, :alpha

  def initialize
    reset
  end

  def reset
    @spread  = 16
    @rings   = 4
    @color_r = 255
    @color_g = 255
    @color_b = 255
    @alpha   = 180
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    pad = @spread.to_i
    tw  = @w + pad * 2
    th  = @h + pad * 2

    rt = args.outputs[dest]
    rt.w = tw
    rt.h = th
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    rings = @rings.to_i.clamp(1, 16)
    dirs  = 8

    rings.times do |ring|
      ring_spread = ((ring + 1).to_f / rings * pad).round
      ring_alpha  = (@alpha * (1.0 - ring.to_f / rings)).round
      next if ring_alpha <= 0

      dirs.times do |di|
        angle = di.to_f / dirs * Math::PI * 2
        ox    = (Math.cos(angle) * ring_spread).round
        oy    = (Math.sin(angle) * ring_spread).round
        rt.sprites << { x: pad + ox, y: pad + oy, w: @w, h: @h,
                        path: source, r: 0, g: 0, b: 0, a: ring_alpha }
      end
    end

    rt.sprites << {
      x: 0, y: 0, w: tw, h: th,
      r: @color_r, g: @color_g, b: @color_b, a: 255,
      path: :pixel, blendmode_enum: 2
    }

    rt.sprites << { x: pad, y: pad, w: @w, h: @h, path: source }
  end

  def background
    lum = 0.2126 * @color_r + 0.7152 * @color_g + 0.0722 * @color_b
    v   = lum >= 128 ? 0 : 255
    { r: v, g: v, b: v }
  end

  def padding
    [@spread.to_i, @spread.to_i]
  end

  def options
    [
      { key: :spread,  label: 'spread',  kbd: 's', min: 1,   max: 60,  step: 1, fmt: '%d', held: true  },
      { key: :rings,   label: 'rings',   kbd: 'n', min: 1,   max: 16,  step: 1, fmt: '%d', held: false },
      { key: :alpha,   label: 'alpha',   kbd: 'l', min: 0,   max: 255, step: 5, fmt: '%d', held: true  },
      { key: :color_r, label: 'color r', kbd: 'x', min: 0,   max: 255, step: 5, fmt: '%d', held: true  },
      { key: :color_g, label: 'color g', kbd: 'y', min: 0,   max: 255, step: 5, fmt: '%d', held: true  },
      { key: :color_b, label: 'color b', kbd: 'z', min: 0,   max: 255, step: 5, fmt: '%d', held: true  },
    ]
  end
end

DrSpritefx.register(name: 'Glow Effect', effect: -> { GlowStatusEffect.new })
