# LcdStatusEffect — primary effect for GeckoBox
#
# Emulates LCD scanlines by drawing semitransparent dark lines over the
# sprite at a fixed interval.
#
# Row cycle per period: [clear_rows fully visible] [dim_rows half-dark] [line_height black]
#
# Two overlay modes:
#   rgb_pixels: 0 — plain scanlines only
#   rgb_pixels: 1 — per-column RGB sub-pixel overlay using multiply blend:
#                   column 0 keeps only R, column 1 keeps only G, column 2 keeps only B.
#                   Scanline bands are also applied.
#
# Multiply blending (blendmode_enum: 4): dest = dest * src/255.
# Scanlines use a grey rect to darken. RGB columns use a primary-colour rect
# so that the two non-primary channels are multiplied to zero.
#
# Implements the primary effect interface:
#   setup(args, w, h)
#   tick(args, source, dest)
#   options

class LcdStatusEffect < GeckoEffect
  attr_accessor :clear_rows, :dim_rows, :line_height, :darkness, :rgb_pixels, :rgb_opacity,
                :rgb_weight_r, :rgb_weight_g, :rgb_weight_b, :dark_bg, :pad,
                :vignette, :vignette_strength, :vignette_steps,
                :highlight, :highlight_offset, :highlight_width, :highlight_height,
                :highlight_taper, :highlight_strength, :highlight_steps

  def initialize
    reset
    @w = nil
    @h = nil
  end

  def reset
    @clear_rows  = 1    # fully unobscured rows per period
    @dim_rows    = 4    # partially darkened rows between clear and the dark line
    @line_height = 1    # height in pixels of the fully dark scanline
    @darkness    = 80   # 0 = no darkening, 255 = full black (multiply grey level)
    @rgb_pixels   = 1    # 0 = plain scanlines, 1 = RGB sub-pixel columns
    @rgb_opacity  = 70   # off-channel suppression strength (0=none, 255=full)
    @rgb_weight_r = 255  # multiply value for the R channel column (0-255)
    @rgb_weight_g = 255  # multiply value for the G channel column (0-255)
    @rgb_weight_b = 255  # multiply value for the B channel column (0-255)
    @dark_bg          = 1    # 0 = off, 1 = draw 33% grey background behind sprite
    @pad              = 32   # extra transparent border around the output (pixels)
    @vignette          = 1    # 0 = off, 1 = darken edges
    @vignette_strength = 94   # desired total edge darkness (0-255)
    @vignette_steps    = 8    # number of overlapping bands per edge
    @highlight          = 0   # 0 = off, 1 = draw monitor glare highlight
    @highlight_offset   = 4   # distance from canvas edge (pixels)
    @highlight_width    = 6   # thickness of the highlight bars (pixels)
    @highlight_taper    = 40  # how far the inner edge curves inward (% of bar length)
    @highlight_strength = 180 # desired total brightness (0-255)
    @highlight_steps    = 8   # number of overlapping white rects
  end

  def setup(args, w, h)
    @w = w.to_i
    @h = h.to_i
  end

  def padding
    [@pad, @pad]
  end

  def tick(args, source, dest)
    tw = @w + @pad * 2
    th = @h + @pad * 2
    rt = _setup_rt(args, dest, tw, th)

    if @dark_bg != 0
      rt.sprites << { x: 0, y: 0, w: tw, h: th, r: 84, g: 84, b: 84, a: 255, path: :pixel }
    end

    rt.sprites << { x: @pad, y: @pad, w: @w, h: @h, path: source }

    @clear_rows   ||= 2
    @dim_rows     ||= 1
    @rgb_opacity  ||= 255
    @rgb_weight_r     ||= 255
    @rgb_weight_g     ||= 255
    @rgb_weight_b     ||= 255
    @vignette           ||= 0
    @vignette_strength  ||= 200
    @vignette_steps     ||= 6
    @highlight          ||= 0
    @highlight_offset   ||= 4
    @highlight_width    ||= 6
    @highlight_taper    ||= 40
    @highlight_strength ||= 180
    @highlight_steps    ||= 8

    period = @clear_rows + @dim_rows + @line_height

    _draw_scanlines(rt, period, tw, th)
    _draw_rgb_columns(rt, tw, th) if @rgb_pixels != 0
    _draw_vignette(rt, tw, th)    if @vignette != 0
    _draw_highlight(rt, tw, th)   if @highlight != 0
  end

  def options
    [
      { key: :clear_rows,  label: 'clear rows',   kbd: 'g', min: 0,   max: 16,  step: 1,  fmt: '%d', held: false },
      { key: :dim_rows,    label: 'dim rows',      kbd: 'n', min: 0,   max: 16,  step: 1,  fmt: '%d', held: false },
      { key: :line_height, label: 'line height',   kbd: 'l', min: 1,   max: 8,   step: 1,  fmt: '%d', held: false },
      { key: :darkness,    label: 'darkness',      kbd: 'd', min: 0,   max: 255, step: 5,  fmt: '%d', held: true  },
      { key: :rgb_pixels,   label: 'rgb pixels',   kbd: 'x', min: 0,   max: 1,   step: 1,  fmt: '%d', held: false },
      { key: :rgb_opacity,  label: 'rgb opacity',  kbd: 'o', min: 0,   max: 255, step: 1,  fmt: '%d', held: true  },
      { key: :rgb_weight_r, label: 'rgb weight r', kbd: 'r', min: 0,   max: 255, step: 5,  fmt: '%d', held: true  },
      { key: :rgb_weight_g, label: 'rgb weight g', kbd: 'e', min: 0,   max: 255, step: 5,  fmt: '%d', held: true  },
      { key: :rgb_weight_b, label: 'rgb weight b', kbd: 'u', min: 0,   max: 255, step: 5,  fmt: '%d', held: true  },
      { key: :dark_bg,          label: 'dark bg',          kbd: 'b', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :pad,              label: 'padding',          kbd: 'p', min: 0,   max: 64,  step: 1,  fmt: '%d', held: false },
      { key: :vignette,          label: 'vignette',          kbd: 'v', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :vignette_strength, label: 'vignette strength', kbd: 's', min: 0,  max: 255, step: 1,  fmt: '%d', held: true  },
      { key: :vignette_steps,    label: 'vignette steps',    kbd: 't', min: 1,  max: 32,  step: 1,  fmt: '%d', held: false },
      { key: :highlight,          label: 'highlight',        kbd: 'h', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :highlight_offset,   label: 'highlight offset', kbd: 'j', min: 0,  max: 32,  step: 1,  fmt: '%d', held: true  },
      { key: :highlight_width,    label: 'highlight width',  kbd: 'w', min: 1,  max: 64,  step: 1,  fmt: '%d', held: true  },
      { key: :highlight_taper,    label: 'highlight taper',  kbd: 'f', min: 0,  max: 100, step: 1,  fmt: '%d', held: true  },
      { key: :highlight_strength, label: 'highlight str',    kbd: 'a', min: 0,  max: 255, step: 1,  fmt: '%d', held: true  },
      { key: :highlight_steps,    label: 'highlight steps',  kbd: 'z', min: 1,  max: 32,  step: 1,  fmt: '%d', held: false },
    ]
  end

  private

  def _draw_scanlines(rt, period, tw, th)
    dark_grey = (255 - @darkness).clamp(0, 255)
    # dim rows use half the darkness
    dim_grey  = (255 - @darkness / 2).clamp(0, 255)

    y = @clear_rows
    while y < th
      if @dim_rows > 0
        dh = [@dim_rows, th - y].min
        rt.sprites << {
          x: 0, y: y, w: tw, h: dh,
          r: dim_grey, g: dim_grey, b: dim_grey, a: 255,
          path: :pixel, blendmode_enum: 4
        }
      end

      y += @dim_rows
      next if y >= th

      draw_h = [@line_height, th - y].min
      rt.sprites << {
        x: 0, y: y, w: tw, h: draw_h,
        r: dark_grey, g: dark_grey, b: dark_grey, a: 255,
        path: :pixel, blendmode_enum: 4
      }

      y += @line_height + @clear_rows
    end
  end

  def _draw_vignette(rt, tw, th)
    steps = @vignette_steps.to_i
    band  = 2

    # vignette_strength is the desired total edge opacity (0-255).
    # Each pixel at the edge is covered by `steps` overlapping strips.
    # Solve for per-strip alpha so accumulated result equals vignette_strength:
    #   total = 1 - (1 - a)^steps  =>  a = 1 - (1 - total)^(1/steps)
    target = @vignette_strength.clamp(0, 255) / 255.0
    per_strip_a = (1.0 - (1.0 - target) ** (1.0 / steps))
    a = (per_strip_a * 255).round.clamp(0, 255)

    steps.times do |i|
      w = (steps - i) * band
      rt.sprites << { x: 0,      y: 0,      w: tw, h: w,  r: 0, g: 0, b: 0, a: a, path: :pixel }
      rt.sprites << { x: 0,      y: th - w, w: tw, h: w,  r: 0, g: 0, b: 0, a: a, path: :pixel }
      rt.sprites << { x: 0,      y: 0,      w: w,  h: th, r: 0, g: 0, b: 0, a: a, path: :pixel }
      rt.sprites << { x: tw - w, y: 0,      w: w,  h: th, r: 0, g: 0, b: 0, a: a, path: :pixel }
    end
  end

  def _draw_highlight(rt, tw, th)
    steps  = @highlight_steps.to_i
    str    = @highlight_strength.clamp(0, 255)
    off    = @highlight_offset
    bar_w  = @highlight_width
    taper  = @highlight_taper / 100.0

    steps.times do |i|
      # t in 0..1, exponentially spaced — most rects cluster near outer edge
      t = i/steps #(Math::E ** (i.to_f / steps) - 1) / (Math::E - 1)

      # brightness curve: transparent -> dark -> bright
      # use a sine over [0, pi] so it peaks at t~0.5, zero at both ends,
      # then add a sharp bright spike near t=0 (outer edge)
      mid   = Math.sin(t * Math::PI*1.0)           # 0..1..0 over the range
      spike = [1.0 - t * 4, 0.0].max          # bright only in outer ~25%
      brightness = (mid * 1.0 + spike * 0.0).clamp(0.0, 1.0)
      a = (brightness * (str)).round.clamp(0, 255)

      inset  = (bar_w * t).round
      shrink = taper * t

      cur_bar_w = [bar_w - inset, 1].max
      top_x  = off + (inset/2)
      top_y  = (th - cur_bar_w) - (inset/2.0) - off
      top_w  = [tw - off * 2 - (inset/2.0) - (tw * shrink * 0.5).round, 1].max
      left_x = off + (inset/2.0)
      left_y = off + (inset/2.0) + (th * shrink * 0.5).floor
      left_h = [th - off * 2 - inset - (th * shrink * 0.5).ceil, 1].max

      # top bar: cut the left end diagonally toward lower-right.
      # bottom row is full width; each row up loses one pixel from the left.
      cur_bar_w.times do |row|
        slice_x = top_x + (cur_bar_w - 1 - row)
        slice_w = [top_w - (cur_bar_w - 1 - row), 1].max
        rt.sprites << { x: slice_x, y: top_y + row, w: slice_w, h: 1, r: 255, g: 255, b: 255, a: a, path: :pixel }
      end

      # left bar: cut the top-right corner diagonally.
      # leftmost column starts at top; each column right starts one pixel lower.
      cur_bar_w.times do |col|
        slice_y = left_y + col
        slice_h = [left_h - col, 1].max
        rt.sprites << { x: left_x + col, y: slice_y - col, w: 1, h: slice_h, r: 255, g: 255, b: 255, a: a, path: :pixel }
      end
    end
  end

  def _draw_rgb_columns(rt, tw, th)
    # rgb_opacity controls how much the off-channels are suppressed.
    # At 255: off-channels are 0 (hard R/G/B separation).
    # At 0:   off-channels are 255 (white rect, multiply is a no-op).
    off = 255 - @rgb_opacity
    x = 0
    while x < tw
      case x % 3
      when 0 then r, g, b = @rgb_weight_r, off, off
      when 1 then r, g, b = off, @rgb_weight_g, off
      when 2 then r, g, b = off, off, @rgb_weight_b
      end
      rt.sprites << {
        x: x, y: 0, w: 1, h: th,
        r: r, g: g, b: b, a: 255,
        path: :pixel, blendmode_enum: 4
      }
      x += 1
    end
  end
end

DrSpritefx.register(name: 'LCD Effect', effect: -> { LcdStatusEffect.new })
