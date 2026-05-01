# SpritefxScene — demonstrates dr-spritefx effects running inside a Zif::Scene.
#
# Compatibility approach:
#   GeckoBox and all StatusEffect classes are unchanged — they only need `args`.
#   We grab `args` from $gtk.args each tick, which is how ZIF scenes access it.
#   This means the same GeckoBox code runs identically in raw DR or under ZIF.

class SpritefxScene < Zif::Scene
  SPRITE     = 'sprites/player/p1_front.png'.freeze
  SW         = 66
  SH         = 92
  COLS       = 4
  ROWS       = 2
  MARGIN     = 40
  LABEL_H    = 20
  TITLE_H    = 50

  EFFECTS = [
    { name: 'Flash',   effect: -> { FlashStatusEffect.new   } },
    { name: 'Glow',    effect: -> { GlowStatusEffect.new    } },
    { name: 'Outline', effect: -> { OutlineStatusEffect.new } },
    { name: 'Shadow',  effect: -> { ShadowStatusEffect.new  } },
    { name: 'Pulse',   effect: -> { PulseStatusEffect.new   } },
    { name: 'Shine',   effect: -> { ShineStatusEffect.new   } },
    { name: 'Glitch',  effect: -> { GlitchStatusEffect.new  } },
    { name: 'Z-Spin',  effect: -> { ZSpinStatusEffect.new   } },
  ].freeze

  def prepare_scene(args = nil)
    args ||= $gtk.args
    @boxes = []

    cell_w = (1280 - MARGIN * 2) / COLS
    cell_h = (720 - TITLE_H - MARGIN * 2) / ROWS

    EFFECTS.each_with_index do |entry, i|
      col = i % COLS
      row = (i / COLS).floor

      fx    = entry[:effect].call
      extra = fx.respond_to?(:padding) ? fx.padding.max : 0

      # Center sprite within cell; row 0 is top so invert row for DR coords
      cell_x = MARGIN + col * cell_w
      cell_y = 720 - TITLE_H - ((row + 1) * cell_h)

      x = cell_x + ((cell_w - SW) / 2).floor
      y = cell_y + ((cell_h - LABEL_H - SH) / 2).floor + LABEL_H

      box = GeckoBox.new(args, SPRITE, x, y, SW, SH, effects: [fx])
      @boxes << { box: box, name: entry[:name] }
    end
  end

  def perform_tick
    args = $gtk.args

    $gtk.request_quit if args.inputs.keyboard.key_down.q

    args.outputs.background_color = [20, 20, 30]

    args.outputs.labels << {
      x: 640, y: 710,
      text: 'dr-spritefx  +  ZIF compatibility demo',
      alignment_enum: 1,
      r: 220, g: 220, b: 255, a: 255,
      size_enum: 2
    }

    @boxes.each do |entry|
      box = entry[:box]
      box.tick(args)
      box.render(args)

      fx    = box.effects.first
      extra = fx.respond_to?(:padding) ? fx.padding.max : 0

      args.outputs.labels << {
        x: box.x + (box.w / 2).floor + extra,
        y: box.y - 4,
        text: entry[:name],
        alignment_enum: 1,
        r: 200, g: 200, b: 200, a: 255,
        size_enum: -2
      }
    end

    nil
  end
end
