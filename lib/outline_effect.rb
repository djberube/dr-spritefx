# OutlineStatusEffect — draws a colored border around the sprite's alpha shape.
#
# Technique: draw the source sprite's silhouette shifted in N evenly-spaced
# directions by `thickness` pixels, then draw the original sprite centered on
# top. Because render targets cannot be sampled pixel-by-pixel, the dilation
# is approximated by overlapping offset copies. More directions produce a
# rounder border; fewer produce a faceted one. 8 directions is a good default.
#
# Each shifted copy is drawn with r:0,g:0,b:0 first (zeroing color channels
# while preserving alpha), then a solid color rect is added via additive
# blending (blendmode_enum: 2) to tint the accumulated alpha to the chosen
# outline color.

class OutlineStatusEffect
  attr_accessor :color_r, :color_g, :color_b, :thickness, :directions

  def initialize
    reset
  end

  def reset
    @color_r    = 255
    @color_g    = 200
    @color_b    = 0
    @thickness  = 4
    @directions = 8
  end

  def setup(_args, w, h)
    @w = w
    @h = h
  end

  def tick(args, source, dest)
    pad = @thickness.to_i
    tw  = @w + pad * 2
    th  = @h + pad * 2

    rt = args.outputs[dest]
    rt.w = tw
    rt.h = th
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    n = @directions.to_i.clamp(4, 32)
    n.times do |i|
      angle = (i.to_f / n) * Math::PI * 2
      ox    = (Math.cos(angle) * pad).round
      oy    = (Math.sin(angle) * pad).round
      rt.sprites << { x: pad + ox, y: pad + oy, w: @w, h: @h, path: source, r: 0, g: 0, b: 0 }
    end

    rt.sprites << {
      x:              0,
      y:              0,
      w:              tw,
      h:              th,
      r:              @color_r,
      g:              @color_g,
      b:              @color_b,
      a:              255,
      path:           :pixel,
      blendmode_enum: 2
    }

    rt.sprites << { x: pad, y: pad, w: @w, h: @h, path: source }
  end

  def padding
    [@thickness.to_i, @thickness.to_i]
  end

  def options
    [
      { key: :thickness,  label: 'thickness',  kbd: 't', min: 1,   max: 30,  step: 1, fmt: '%d',   held: true  },
      { key: :directions, label: 'directions', kbd: 'd', min: 4,   max: 32,  step: 1, fmt: '%d',   held: false },
      { key: :color_r,    label: 'color r',    kbd: 'x', min: 0,   max: 255, step: 5, fmt: '%d',   held: true  },
      { key: :color_g,    label: 'color g',    kbd: 'y', min: 0,   max: 255, step: 5, fmt: '%d',   held: true  },
      { key: :color_b,    label: 'color b',    kbd: 'z', min: 0,   max: 255, step: 5, fmt: '%d',   held: true  },
    ]
  end
end

DrSpritefx.register(name: 'Outline Effect', effect: -> { OutlineStatusEffect.new })
