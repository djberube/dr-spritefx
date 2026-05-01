# FallToPiecesStatusEffect — splits the sprite into a grid of tiles, each launched
# outward with a configurable velocity, then pulled down by gravity until they land
# at the bottom of the sprite box and fade out.
#
# `enabled` is the target state (0 = fully visible, 1 = fully gone).
# `@progress` is the internal animated value [0..1] that chases `enabled`.
#
# Phase 1 (0→b1): tiles launch outward and fall under gravity, fading to 0.
# Phase 2 (b1→1): tiles have fully faded; sprite is gone.
#
# Reverse (1→0): progress retreats 1→0 through the same phases symmetrically,
# fading tiles back in and drawing them back to their grid positions.

class FallToPiecesStatusEffect
  attr_accessor :enabled, :duration,
                :cols, :rows,
                :launch_speed, :gravity,
                :easing, :scatter_seed,
                :duration_jitter

  TILE_CACHE_KEY = :fall_to_pieces_tiles

  def initialize
    @w        = nil
    @h        = nil
    @progress = 0.0
    @tiles    = nil
    reset
  end

  def reset
    @enabled      = 0
    @duration     = 1.2
    @cols         = 6
    @rows         = 6
    @launch_speed = 80
    @gravity      = 200
    @easing       = 0
    @scatter_seed    = 42
    @duration_jitter = 0.0
    @progress        = 0.0
    @tiles        = nil
    @last_cols    = nil
    @last_rows    = nil
    @last_seed    = nil
    @last_jitter  = nil
    @last_enabled = 0
    @active_seed  = nil
  end

  def setup(_args, w, h)
    @w = w
    @h = h
    @tiles = nil
  end

  def padding
    # Extra space for tiles flying outward horizontally and upward initially
    pad = [(@launch_speed * @duration * 1.5).to_i, @h].max
    [pad, pad]
  end

  def tick(args, source, dest)
    _advance_progress
    _ensure_tiles

    pad_x = padding[0]
    pad_y = padding[1]
    tw    = @w + pad_x * 2
    th    = @h + pad_y * 2

    rt = args.outputs[dest]
    rt.w = tw
    rt.h = th
    rt.background_color = [0, 0, 0, 0]
    rt.sprites.clear
    rt.primitives.clear

    p = @progress

    if p <= 0.0
      rt.sprites << { x: pad_x, y: pad_y, w: @w, h: @h, path: source }
      return
    end

    t_ease = GeckoEasing.ease(@easing, p)

    tile_w = @w.fdiv(@cols)
    tile_h = @h.fdiv(@rows)

    @tiles.each do |tile|
      col = tile[:col]
      row = tile[:row]

      # Source crop for this tile in the original sprite
      src_x = col * tile_w
      src_y = row * tile_h
      src_w = tile_w.ceil
      src_h = tile_h.ceil

      # Grid position (bottom-left origin) with padding offset
      grid_x = pad_x + src_x
      grid_y = pad_y + src_y

      # Physics: position is integrated analytically.
      # velocity is outward launch + gravity accumulating downward over t_ease time.
      # We use t_ease as a 0..1 time proxy scaled to @duration seconds.
      time_s   = t_ease * @duration
      vx       = tile[:vx]
      vy       = tile[:vy]

      dx = vx * time_s
      dy = vy * time_s - 0.5 * @gravity * time_s * time_s

      # Clamp so tiles don't fall below the sprite box floor (y=0 in padded space = pad_y in sprite space)
      floor_y = pad_y   # tiles land at the original sprite bottom in padded space
      dest_x  = (grid_x + dx).round
      dest_y  = [grid_y + dy, floor_y].max.round

      fade_start = tile[:fade_start]
      if t_ease < fade_start
        alpha = 255
      else
        fade_t = (t_ease - fade_start) / (1.0 - fade_start)
        alpha  = (255 * (1.0 - fade_t)).round.clamp(0, 255)
      end

      rt.sprites << {
        x:        dest_x,
        y:        dest_y,
        w:        src_w,
        h:        src_h,
        a:        alpha,
        source_x: src_x,
        source_y: src_y,
        source_w: src_w,
        source_h: src_h,
        path:     source
      }
    end
  end

  def options
    n   = GeckoEasing.functions.length - 1
    fmt = ->(v) { GeckoEasing.functions[v.to_i].to_s }
    [
      { key: :enabled,      label: 'enabled',      kbd: 'e', type: :bool, labels: { 0 => 'off', 1 => 'on' } },
      { key: :duration,     label: 'duration (s)', kbd: 'u', min: 0.1, max: 10.0, step: 0.1, fmt: '%.1f', held: true },
      { key: :cols,         label: 'columns',      kbd: 'c', min: 1, max: 32, step: 1, fmt: '%d', held: false },
      { key: :rows,         label: 'rows',         kbd: 'r', min: 1, max: 32, step: 1, fmt: '%d', held: false },
      { key: :launch_speed, label: 'launch speed', kbd: 'l', min: 0, max: 500, step: 10, fmt: '%d', held: true },
      { key: :gravity,      label: 'gravity',      kbd: 'g', min: 0, max: 2000, step: 50, fmt: '%d', held: true },
      { key: :easing,       label: 'easing',       kbd: 'a', min: 0, max: n, step: 1, fmt: fmt, held: false },
      { key: :scatter_seed,    label: 'seed',          kbd: 's', min: 0,   max: 999, step: 1,   fmt: '%d',  held: false },
      { key: :duration_jitter, label: 'linger jitter', kbd: 'j', min: 0.0, max: 1.0, step: 0.05, fmt: '%.2f', held: false },
    ]
  end

  private

  def _advance_progress
    target      = @enabled.to_i == 0 ? 0.0 : 1.0
    prev_target = @last_enabled.to_i == 0 ? 0.0 : 1.0

    if target == 1.0 && prev_target == 0.0
      @tiles       = nil
      @active_seed = @scatter_seed + rand(10_000)
    end
    @last_enabled = @enabled

    step = 1.0 / ([@duration, 0.001].max * 60.0)
    if @progress < target
      @progress = [@progress + step, target].min
    elsif @progress > target
      @progress = [@progress - step, target].max
    end
  end

  def _ensure_tiles
    seed = @active_seed || @scatter_seed
    return if @tiles &&
              @last_cols    == @cols &&
              @last_rows    == @rows &&
              @last_seed    == seed &&
              @last_jitter  == @duration_jitter

    rng        = Random.new(seed)
    @tiles     = []
    tile_w     = @w.fdiv(@cols)
    tile_h     = @h.fdiv(@rows)
    cx         = @w / 2.0
    cy         = @h / 2.0

    @rows.times do |row|
      @cols.times do |col|
        # Center of this tile
        tx = col * tile_w + tile_w / 2.0
        ty = row * tile_h + tile_h / 2.0

        # Direction from sprite center to tile center, with a small random spread
        dx = tx - cx
        dy = ty - cy
        dist = Math.sqrt(dx * dx + dy * dy)

        if dist < 0.001
          angle = rng.rand * Math::PI * 2
        else
          base_angle = Math.atan2(dy, dx)
          spread     = (rng.rand - 0.5) * (Math::PI / 3.0)
          angle      = base_angle + spread
        end

        speed      = @launch_speed * (0.6 + rng.rand * 0.8)
        vx         = Math.cos(angle) * speed
        vy         = Math.sin(angle) * speed
        fade_start = 0.6 + rng.rand * @duration_jitter * 0.4

        @tiles << { col: col, row: row, vx: vx, vy: vy, fade_start: fade_start }
      end
    end

    @last_cols   = @cols
    @last_rows   = @rows
    @last_seed   = seed
    @last_jitter = @duration_jitter
  end
end

DrSpritefx.register(name: 'Fall-to-Pieces Effect', effect: -> { FallToPiecesStatusEffect.new })
