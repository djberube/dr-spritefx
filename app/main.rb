if $gtk.getenv('ZIFDEMO')
  require 'zifdemo/main.rb'
else
  require 'lib/easing.rb'
  require 'lib/dr_spritefx.rb'
  require 'lib/gecko_box.rb'
  require 'lib/freeze_pre_effect.rb'

  # Register effects — each file calls DrSpritefx.register on load
  require 'lib/glitch_effect.rb'
  require 'lib/flash_effect.rb'
  require 'lib/outline_effect.rb'
  require 'lib/silhouette_effect.rb'
  require 'lib/shadow_effect.rb'
  require 'lib/glow_effect.rb'
  require 'lib/zspin_effect.rb'
  require 'lib/shine_effect.rb'
  require 'lib/pulse_effect.rb'
  require 'lib/orbit_effect.rb'
  require 'lib/shrink_out_effect.rb'
  require 'lib/fall_to_pieces_effect.rb'
  require 'lib/hwave_effect.rb'
  require 'lib/vwave_effect.rb'

  require 'app/scene_menu.rb'
  require 'app/scene_effect_demo.rb'

  def tick args
    args.state.scene ||= :menu
    case args.state.scene
    when :menu  then tick_menu(args)
    when :demo  then tick_effect_demo(args)
    end
  end
end
