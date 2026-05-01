DEMO_SPRITES = $gtk.list_files('sprites').flat_map { |dir|
  $gtk.list_files("sprites/#{dir}").select { |f| f.end_with?('.png') }.map { |f| "sprites/#{dir}/#{f}" }
}.freeze

def _demo_rebuild(args, sprite_path)
  entry = DrSpritefx::EFFECTS[args.state.demo_effect_index]
  args.state.demo_sprite_path = sprite_path
  args.state.demo_box_obj     = true
  args.state.demo_box_ref     = GeckoBox.new(
    args, sprite_path, 540, 260, 200, 200,
    effects: [entry[:effect].call]
  )
end

def tick_effect_demo args
  entry = DrSpritefx::EFFECTS[args.state.demo_effect_index]

  unless args.state.demo_box_obj
    args.state.demo_sprite_path ||= DEMO_SPRITES.sample
    _demo_rebuild(args, args.state.demo_sprite_path)
  end

  kb = args.inputs.keyboard

  if kb.key_down.tab
    sprites = DEMO_SPRITES
    idx     = (sprites.index(args.state.demo_sprite_path) || -1)
    next_path = sprites[(idx + (kb.shift ? -1 : 1)) % sprites.length]
    _demo_rebuild(args, next_path)
  end

  box = args.state.demo_box_ref
  box.tick(args)

  g   = box.effects.first

  if g.respond_to?(:background)
    bg = g.background
    pad_x, pad_y = g.respond_to?(:padding) ? g.padding : [0, 0]
    args.outputs.solids << { x: box.x - pad_x, y: box.y - pad_y,
                             w: box.w + pad_x * 2, h: box.h + pad_y * 2, **bg }
  end

  box.render(args)
  mod = kb.shift ? -1 : 1

  g.options.each do |opt|
    key_sym = opt[:kbd].to_sym
    fired   = (opt[:type] == :bool || !opt[:held]) ? kb.key_down.send(key_sym) : kb.key_held.send(key_sym)
    next unless fired

    if opt[:type] == :bool
      states  = opt[:labels].keys.sort
      current = g.send(opt[:key])
      g.send(:"#{opt[:key]}=", states[(states.index(current).to_i + 1) % states.length])
    else
      current = g.send(opt[:key]) || opt[:min]
      updated = (current + mod * opt[:step]).clamp(opt[:min], opt[:max])
      g.send(:"#{opt[:key]}=", updated)
    end
  end

  g.reset if kb.key_down.r

  args.state.hints_visible = true if args.state.hints_visible.nil?
  args.state.hints_visible = !args.state.hints_visible if kb.key_down.h

  back_btn     = { x: 1120, y: 680, w: 140, h: 36 }
  back_hover   = args.inputs.mouse.point.inside_rect?(back_btn)
  back_clicked = back_hover && args.inputs.mouse.button_left

  if kb.key_down.escape || kb.key_down.q || back_clicked
    $recording.stop("replay_#{Kernel.tick_count}.txt") if $recording.is_recording?
    args.state.scene = :menu
  end

  rec_btn     = { x: 960, y: 680, w: 150, h: 36 }
  rec_hover   = args.inputs.mouse.point.inside_rect?(rec_btn)
  rec_clicked = rec_hover && args.inputs.mouse.button_left && args.inputs.mouse.button_left_down

  if rec_clicked
    if $recording.is_recording?
      $recording.stop("replay_#{Kernel.tick_count}.txt")
    else
      $recording.start(Kernel.tick_count)
    end
  end

  if kb.key_down.c
    lines = ["effect = #{g.class}.new"] + g.options.map { |opt|
      val = g.send(opt[:key])
      serialized = if val.nil?
                     'nil'
                   elsif opt[:type] == :bool
                     val.to_s
                   elsif opt[:fmt].respond_to?(:call)
                     opt[:fmt].call(val)
                   else
                     opt[:fmt] % val
                   end
      "effect.#{opt[:key]} = #{serialized}"
    }
    $gtk.ffi_misc.setclipboard(lines.join("\n"))
    args.state.copied_at = Kernel.tick_count
  end

  args.outputs.labels << { x: 640, y: 660, text: "dr-spritefx: #{entry[:name]}",
                            size_px: 28, anchor_x: 0.5, anchor_y: 0.5 }
  args.outputs.labels << { x: 640, y: 636, text: args.state.demo_sprite_path,
                            size_px: 14, anchor_x: 0.5, anchor_y: 0.5, r: 160, g: 160, b: 160 }

  opts   = g.options
  mid    = (opts.length / 2.0).ceil
  row_h  = 22
  base_y = 20

  [[opts[0...mid], 20], [opts[mid..], 260]].each do |col, x|
    col.each_with_index do |opt, idx|
      val  = g.send(opt[:key])
      disp = if val.nil?
               '--'
             elsif opt[:type] == :bool
               opt[:labels][val]
             elsif opt[:fmt].respond_to?(:call)
               opt[:fmt].call(val)
             else
               opt[:fmt] % val
             end
      text = "#{opt[:kbd]}  #{opt[:label]}: #{disp}"
      args.outputs.labels << { x: x, y: base_y + (col.length - 1 - idx) * row_h,
                                size_px: 14, text: text }
    end
  end

  hint_y = base_y + mid * row_h
  if args.state.hints_visible
    [
      'tab  next sprite  (shift: prev)',
      'r    reset',
      'c    copy code',
      'shift  reverse adjust',
      'h    hide hints',
    ].each_with_index do |text, i|
      args.outputs.labels << { x: 20, y: hint_y + i * row_h, size_px: 14, text: text }
    end
  else
    args.outputs.labels << { x: 20, y: hint_y, size_px: 14, text: 'h    show hints',
                              r: 100, g: 100, b: 140 }
  end

  btn_r = back_hover ? 20  : 10
  btn_g = back_hover ? 40  : 20
  btn_b = back_hover ? 160 : 60
  args.outputs.borders << back_btn.merge(r: btn_r, g: btn_g, b: btn_b)
  args.outputs.labels  << { x: back_btn[:x] + back_btn[:w] / 2,
                             y: back_btn[:y] + back_btn[:h] / 2,
                             text: '< back  (q)', size_px: 16, anchor_x: 0.5, anchor_y: 0.5,
                             r: btn_r, g: btn_g, b: btn_b }

  is_recording = $recording.is_recording?
  rec_r = is_recording ? 200 : (rec_hover ? 180 : 120)
  rec_g = is_recording ? 20  : (rec_hover ? 40  : 20)
  rec_b = is_recording ? 20  : (rec_hover ? 40  : 20)
  rec_label = is_recording ? '* stop rec' : 'o record'
  args.outputs.borders << rec_btn.merge(r: rec_r, g: rec_g, b: rec_b)
  args.outputs.labels  << { x: rec_btn[:x] + rec_btn[:w] / 2,
                             y: rec_btn[:y] + rec_btn[:h] / 2,
                             text: rec_label, size_px: 16, anchor_x: 0.5, anchor_y: 0.5,
                             r: rec_r, g: rec_g, b: rec_b }

  if args.state.copied_at && Kernel.tick_count - args.state.copied_at < 120
    args.outputs.labels << { x: 640, y: 612, size_px: 18, anchor_x: 0.5,
      text: 'copied to clipboard!', r: 100, g: 255, b: 100 }
  end
end
