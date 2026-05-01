# SilhouetteStatusEffect — replaces all visible pixels with a flat fill color, preserving alpha shape.
#
# Technique: draw the source sprite twice into the render target.
#   Pass 1 — draw with r:0, g:0, b:0 to black out all color channels while keeping alpha.
#   Pass 2 — draw a solid color rect with additive blending (blendmode_enum: 2).
#             Additive adds the fill color on top of the black, giving exactly the fill color
#             wherever the sprite is opaque and nothing where it is transparent.
#
# The result is a silhouette in any chosen color with the original sprite's alpha edges intact.

class SilhouetteStatusEffect
  attr_accessor :color_r, :color_g, :color_b

  def initialize
    reset
  end

  def reset
    @color_r = 255
    @color_g = 255
    @color_b = 255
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

    rt.sprites << { x: 0, y: 0, w: @w, h: @h, path: source, r: 0, g: 0, b: 0 }
    rt.sprites << {
      x:              0,
      y:              0,
      w:              @w,
      h:              @h,
      r:              @color_r,
      g:              @color_g,
      b:              @color_b,
      a:              255,
      path:           :pixel,
      blendmode_enum: 2
    }
  end

  def padding
    [0, 0]
  end

  def options
    [
      { key: :color_r, label: 'color r', kbd: 'x', min: 0, max: 255, step: 5, fmt: '%d', held: true },
      { key: :color_g, label: 'color g', kbd: 'y', min: 0, max: 255, step: 5, fmt: '%d', held: true },
      { key: :color_b, label: 'color b', kbd: 'z', min: 0, max: 255, step: 5, fmt: '%d', held: true },
    ]
  end
end

DrSpritefx.register(name: 'Silhouette Effect', effect: -> { SilhouetteStatusEffect.new })
