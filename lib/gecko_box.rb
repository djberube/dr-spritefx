# GeckoBox — sprite effect container
#
# Holds pre-processors, one or more status effects (render-target pipeline),
# and post-processors (sprite hash mutators, zero extra render targets).
#
# Usage:
#   box = GeckoBox.new(args, 'sprites/foo.png', x, y, w, h,
#                      pre: [FreezePreEffect.new],
#                      effects: [GlitchStatusEffect.new],
#                      post: [HueShiftPostEffect.new(30)])
#   box.tick(args)    # call every tick
#   box.render(args)  # outputs final sprite
#
# PreEffect interface:
#   tick(args, effect) -> false      block this tick (freeze last frame)
#                      -> true       proceed unchanged
#                      -> Hash       merge into effect attrs before ticking
#
# StatusEffect interface:
#   setup(args, w, h)
#   tick(args, source_target, dest_target)
#   padding -> [pad_x, pad_y]  (optional; extra canvas around the sprite, default [0,0])
#
# PostEffect interface:
#   process(sprite)     -> mutates the sprite hash in place

class GeckoBox
  attr_accessor :x, :y, :w, :h, :visible, :effects, :pre, :post

  def initialize(args, sprite_path, x, y, w, h, pre: [], effects: [], post: [])
    @x           = x
    @y           = y
    @w           = w
    @h           = h
    @visible     = true
    @pre         = pre
    @effects     = effects
    @post        = post

    safe = sprite_path.chars.map { |c|
      ('a'..'z').include?(c.downcase) || ('0'..'9').include?(c) ? c : '_'
    }.join
    @base_name = "gecko_box_#{safe}_#{object_id}"

    # Build the permanent base target from the source sprite
    args.outputs[@base_name].w = @w
    args.outputs[@base_name].h = @h
    args.outputs[@base_name].sprites << { x: 0, y: 0, w: @w, h: @h, path: sprite_path }

    # Assign chained target names and set up each effect
    @targets = []
    @effects.each_with_index do |effect, i|
      @targets << "#{@base_name}_fx#{i}"
      effect.setup(args, @w, @h)
    end
  end

  def tick(args)
    effect = @effects.first

    @pre.each do |pre|
      result = pre.tick(args, effect)
      return if result == false
      result.each { |k, v| effect.send(:"#{k}=", v) } if result.is_a?(Hash)
    end

    source = @base_name
    @effects.each_with_index do |fx, i|
      dest = @targets[i]
      fx.tick(args, source, dest)
      source = dest
    end
    @final_target = source
  end

  def render(args)
    return unless @visible

    last_effect = @effects.last
    pad_x, pad_y = last_effect.respond_to?(:padding) ? last_effect.padding : [0, 0]

    sprite = {
      x:    @x - pad_x,
      y:    @y - pad_y,
      w:    @w + pad_x * 2,
      h:    @h + pad_y * 2,
      path: @final_target
    }

    @post.each { |p| p.process(sprite) }

    args.outputs.sprites << sprite
  end
end
