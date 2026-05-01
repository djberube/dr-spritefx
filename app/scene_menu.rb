DARK   = { r: 10,  g: 20,  b: 60  }
MID    = { r: 40,  g: 60,  b: 120 }
HOVER  = { r: 20,  g: 40,  b: 160 }
SUBTLE = { r: 80,  g: 90,  b: 130 }

MENU_ROW_H    = 36
MENU_TOP_Y    = 460
MENU_COL_W    = 320
MENU_MAX_ROWS = 10

def tick_menu args
  args.state.menu_cursor ||= 0

  kb    = args.inputs.keyboard
  mouse = args.inputs.mouse
  count = DrSpritefx::EFFECTS.length

  cols     = (count.to_f / MENU_MAX_ROWS).ceil.clamp(1, 4).to_i
  rows     = (count.to_f / cols).ceil.to_i
  col_w    = MENU_COL_W
  grid_w   = cols * col_w
  grid_x   = (1280 - grid_w) / 2

  def self.go_to_demo(args, idx)
    args.state.demo_effect_index = idx
    args.state.demo_box_obj = false
    args.state.demo_box_ref = nil
    args.state.scene = :demo
  end

  if kb.key_down.up
    args.state.menu_cursor = (args.state.menu_cursor - 1) % count
  end
  if kb.key_down.down
    args.state.menu_cursor = (args.state.menu_cursor + 1) % count
  end
  if kb.key_down.left
    args.state.menu_cursor = (args.state.menu_cursor - rows) % count
  end
  if kb.key_down.right
    args.state.menu_cursor = (args.state.menu_cursor + rows) % count
  end

  if kb.key_down.enter || kb.key_down.space
    go_to_demo(args, args.state.menu_cursor)
  end

  if kb.key_down.q || kb.key_down.escape
    $gtk.request_quit
  end

  args.outputs.labels << { x: 640, y: 660, text: 'dr-spritefx',
                            size_px: 48, anchor_x: 0.5, anchor_y: 0.5, **DARK }
  args.outputs.labels << { x: 640, y: 600, text: 'select an effect',
                            size_px: 18, anchor_x: 0.5, anchor_y: 0.5, **SUBTLE }

  DrSpritefx::EFFECTS.each_with_index do |entry, idx|
    col      = (idx / rows).floor
    row      = idx % rows
    cell_x   = grid_x + (col * col_w)
    cell_cx  = cell_x + (col_w / 2)
    row_y    = MENU_TOP_Y - row * MENU_ROW_H
    row_rect = { x: cell_x + 4, y: row_y - 14, w: col_w - 8, h: MENU_ROW_H - 4 }

    hovered  = mouse.point.inside_rect?(row_rect)
    selected = idx == args.state.menu_cursor

    args.state.menu_cursor = idx if hovered
    go_to_demo(args, idx) if hovered && mouse.button_left

    color = selected ? HOVER : (hovered ? MID : DARK)

    if selected
      args.outputs.solids  << row_rect.merge(r: 20, g: 40, b: 160, a: 30)
      args.outputs.borders << row_rect.merge(**HOVER, a: 80)
    end

    args.outputs.labels << {
      x: cell_x + 24, y: row_y,
      text: entry[:name],
      size_px: 20, anchor_x: 0.0, anchor_y: 0.5,
      **color
    }
    if selected
      args.outputs.labels << {
        x: cell_x + 8, y: row_y,
        text: '>',
        size_px: 20, anchor_x: 0.0, anchor_y: 0.5,
        **HOVER
      }
    end
  end

  cursor_label = "#{args.state.menu_cursor + 1} / #{count}"
  args.outputs.labels << { x: 640, y: 22, text: cursor_label,
                            size_px: 13, anchor_x: 0.5, anchor_y: 0.5, **SUBTLE, a: 120 }

  args.outputs.labels << { x: 640, y: 50, text: 'arrows  navigate    enter / click  select    q / esc  quit',
                            size_px: 14, anchor_x: 0.5, **SUBTLE }
end
