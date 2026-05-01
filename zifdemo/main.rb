# zifdemo/main.rb — sprite effects demo running inside a Zif::Scene
#
# Demonstrates that GeckoBox/dr-spritefx works inside ZIF without modification.
# The only compatibility shim is SpritefxScene, which subclasses Zif::Scene and
# accesses args via $gtk.args — the standard ZIF convention.
#
# Launch via: ZIFDEMO=1 steam-run ./dragonruby mygame  (or use run_zifdemo.sh)

require 'vendor/dragonruby-zif/lib/require.rb'

require 'lib/easing.rb'
require 'lib/dr_spritefx.rb'
require 'lib/gecko_box.rb'

require 'lib/flash_effect.rb'
require 'lib/glow_effect.rb'
require 'lib/outline_effect.rb'
require 'lib/shadow_effect.rb'
require 'lib/pulse_effect.rb'
require 'lib/shine_effect.rb'
require 'lib/glitch_effect.rb'
require 'lib/zspin_effect.rb'

require 'zifdemo/spritefx_scene.rb'

class ZifDemo < Zif::Game
  def initialize
    super
    @scene = SpritefxScene.new
  end
end

def tick(args)
  if args.tick_count == 2
    $game = ZifDemo.new
    $game.scene.prepare_scene
  end

  $game&.args = args
  $game&.perform_tick
end
