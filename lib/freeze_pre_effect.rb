# FreezePreEffect — blocks the status effect pipeline, holding the last rendered frame.
#
# When frozen, GeckoBox#tick returns early and no status effect runs, leaving
# the render target unchanged from the previous tick.

class FreezePreEffect
  attr_accessor :frozen

  def initialize
    @frozen = false
  end

  def tick(_args, _effect)
    !@frozen
  end
end
