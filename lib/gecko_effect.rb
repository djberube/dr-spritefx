# GeckoEffect — base class for all status effects in the dr-spritefx pipeline.
#
# Provides:
#   - default `padding` implementation returning [0, 0]
#   - `_setup_rt` helper for initialising a render target each tick

class GeckoEffect
  def padding
    [0, 0]
  end

  private

  def _setup_rt(args, dest, w, h)
    rt = args.outputs[dest]
    rt.w = w
    rt.h = h
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear
    rt
  end
end
