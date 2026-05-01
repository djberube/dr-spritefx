# SpritewriterStatusEffect — splits the sprite into a grid of cells. Each cell
# starts above the canvas at a randomised height and falls into its correct grid
# position. Cells land staggered so earlier columns (or rows) arrive first,
# giving a typewriter-like left-to-right (or top-to-bottom) write-on feel.
#
# `enabled` 0 = fully assembled, 1 = fully hidden / in flight.
# `@progress` chases `enabled` at 1/(duration*60) per tick.
#
# Each cell's local progress is derived from global progress offset by its
# stagger position. A cell is invisible while its local progress <= 0, lands
# (snaps to grid) once local progress >= 1, and travels during (0..1).
# The landing easing is applied per-cell so they can overshoot independently.

class SpritewriterStatusEffect < GeckoEffect
  include GeckoProgressMixin
  attr_accessor :enabled, :duration, :cols, :rows,
                :drop_height, :stagger, :easing, :scatter_seed

  def initialize
    @w        = nil
    @h        = nil
    @progress = 0.0
    @cells    = nil
    reset
  end

  def reset
    @enabled      = 0
    @duration     = 1.2
    @cols         = 6
    @rows         = 6
    @drop_height  = 200
    @stagger      = 0.6
    @easing       = 0
    @scatter_seed = 42
    @progress     = 0.0
    @cells        = nil
    @last_cols    = nil
    @last_rows    = nil
    @last_seed    = nil
  end

  def setup(_args, w, h)
    @w     = w
    @h     = h
    @cells = nil
  end

  def padding
    drop = @drop_height.to_i
    [0, drop]
  end

  def tick(args, source, dest)
    _advance_progress
    _ensure_cells

    pad_y = padding[1]
    cw    = @w
    ch    = @h + pad_y

    rt = _setup_rt(args, dest, cw, ch)

    p = @progress

    if p <= 0.0
      rt.sprites << { x: 0, y: pad_y, w: @w, h: @h, path: source }
      return
    end

    tile_w = @w.fdiv(@cols)
    tile_h = @h.fdiv(@rows)

    @cells.each do |cell|
      # Remap global progress into this cell's [0..1] window.
      # stagger_offset is in [0..@stagger], so the last cell finishes at 1.0.
      raw = (p - cell[:stagger_offset]) / (1.0 - @stagger)
      raw = raw.clamp(0.0, 1.0)

      # Reverse: progress 1 = hidden (cells in sky), progress 0 = assembled.
      # We want cells to fall INTO place as enabled goes 0→1, so invert raw.
      t_fall = 1.0 - raw

      src_x = cell[:col] * tile_w
      src_y = cell[:row] * tile_h
      src_w = tile_w.ceil
      src_h = tile_h.ceil

      grid_x = src_x
      grid_y = pad_y + src_y

      t_eased = GeckoEasing.ease(@easing, t_fall)
      # t_eased == 0 → cell at rest in grid; t_eased == 1 → cell at top of drop
      dy = (t_eased * @drop_height).round

      draw_y = grid_y + dy
      alpha  = (255 * (1.0 - t_eased * 0.8)).round.clamp(0, 255)

      next if raw <= 0.0  # cell hasn't started yet — invisible

      rt.sprites << {
        x:        grid_x,
        y:        draw_y,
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
      { key: :duration,     label: 'duration (s)', kbd: 'u', min: 0.1, max: 10.0, step: 0.1,  fmt: '%.1f', held: true  },
      { key: :cols,         label: 'columns',      kbd: 'c', min: 1,   max: 32,   step: 1,    fmt: '%d',   held: false },
      { key: :rows,         label: 'rows',         kbd: 'r', min: 1,   max: 32,   step: 1,    fmt: '%d',   held: false },
      { key: :drop_height,  label: 'drop height',  kbd: 'h', min: 10,  max: 600,  step: 10,   fmt: '%d',   held: true  },
      { key: :stagger,      label: 'stagger',      kbd: 'g', min: 0.0, max: 0.95, step: 0.05, fmt: '%.2f', held: true  },
      { key: :scatter_seed, label: 'seed',         kbd: 's', min: 0,   max: 999,  step: 1,    fmt: '%d',   held: false },
      { key: :easing,       label: 'easing',       kbd: 'a', min: 0,   max: n,    step: 1,    fmt: fmt,    held: false },
    ]
  end

  private

  def _ensure_cells
    return if @cells &&
              @last_cols == @cols &&
              @last_rows == @rows &&
              @last_seed == @scatter_seed

    rng    = Random.new(@scatter_seed)
    @cells = []
    total  = @cols * @rows

    # Assign each cell a stagger_offset in [0..@stagger] based on column
    # position plus a small random nudge so cells in the same column don't
    # land on exactly the same frame.
    @rows.times do |row|
      @cols.times do |col|
        col_t  = @cols > 1 ? col.to_f / (@cols - 1) : 0.0
        nudge  = (rng.rand - 0.5) * 0.08
        offset = (@stagger * (col_t + nudge)).clamp(0.0, @stagger)
        @cells << { col: col, row: row, stagger_offset: offset }
      end
    end

    @last_cols = @cols
    @last_rows = @rows
    @last_seed = @scatter_seed
  end
end

DrSpritefx.register(name: 'Spritewriter Effect', effect: -> { SpritewriterStatusEffect.new })
