if $gtk.getenv('ZIFDEMO')
  require 'zifdemo/main.rb'
else
  require 'lib/easing.rb'
  require 'lib/dr_spritefx.rb'
  require 'lib/gecko_box.rb'
  require 'lib/gecko_effect.rb'
  require 'lib/gecko_progress_mixin.rb'
  require 'lib/freeze_pre_effect.rb'

  # Register effects — each file calls DrSpritefx.register on load
  require 'lib/gecko_effects/glitch_effect.rb'
  require 'lib/gecko_effects/flash_effect.rb'
  require 'lib/gecko_effects/outline_effect.rb'
  require 'lib/gecko_effects/silhouette_effect.rb'
  require 'lib/gecko_effects/shadow_effect.rb'
  require 'lib/gecko_effects/glow_effect.rb'
  require 'lib/gecko_effects/zspin_effect.rb'
  require 'lib/gecko_effects/shine_effect.rb'
  require 'lib/gecko_effects/pulse_effect.rb'
  require 'lib/gecko_effects/orbit_effect.rb'
  require 'lib/gecko_effects/shrink_out_effect.rb'
  require 'lib/gecko_effects/fall_to_pieces_effect.rb'
  require 'lib/gecko_effects/hwave_effect.rb'
  require 'lib/gecko_effects/vwave_effect.rb'
  require 'lib/gecko_effects/flyout_effect.rb'
  require 'lib/gecko_effects/tiltout_effect.rb'
  require 'lib/gecko_effects/swipe_reveal_effect.rb'
  require 'lib/gecko_effects/drop_reveal_effect.rb'
  require 'lib/gecko_effects/lcd_effect.rb'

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
