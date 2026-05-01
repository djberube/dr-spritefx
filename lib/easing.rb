module GeckoEasing
  # All functions accept t in [0, 1] and return a value in [0, 1].

  BACK_C1 = 1.70158
  BACK_C2 = BACK_C1 * 1.525
  BACK_C3 = BACK_C1 + 1

  DISPATCH = {
    linear:         ->(t) { t },
    quad_in:        ->(t) { t * t },
    quad_out:       ->(t) { t * (2 - t) },
    quad_in_out:    ->(t) { t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t },
    cubic_in:       ->(t) { t * t * t },
    cubic_out:      ->(t) { t1 = t - 1; t1 * t1 * t1 + 1 },
    cubic_in_out:   ->(t) { t < 0.5 ? 4 * t * t * t : (t - 1) * (2 * t - 2) * (2 * t - 2) + 1 },
    quart_in:       ->(t) { t * t * t * t },
    quart_out:      ->(t) { t1 = t - 1; 1 - t1 * t1 * t1 * t1 },
    quart_in_out:   ->(t) { t < 0.5 ? 8 * t * t * t * t : 1 - 8 * (t-1)*(t-1)*(t-1)*(t-1) },
    quint_in:       ->(t) { t * t * t * t * t },
    quint_out:      ->(t) { t1 = t - 1; t1 * t1 * t1 * t1 * t1 + 1 },
    quint_in_out:   ->(t) { t < 0.5 ? 16 * t * t * t * t * t : 1 + 16 * (t-1)*(t-1)*(t-1)*(t-1)*(t-1) },
    sine_in:        ->(t) { 1 - Math.cos(t * Math::PI / 2) },
    sine_out:       ->(t) { Math.sin(t * Math::PI / 2) },
    sine_in_out:    ->(t) { -(Math.cos(Math::PI * t) - 1) / 2 },
    expo_in:        ->(t) { t == 0 ? 0 : 2 ** (10 * t - 10) },
    expo_out:       ->(t) { t == 1 ? 1 : 1 - 2 ** (-10 * t) },
    expo_in_out:    ->(t) {
      next 0 if t == 0
      next 1 if t == 1
      t < 0.5 ? 2 ** (20 * t - 10) / 2 : (2 - 2 ** (-20 * t + 10)) / 2
    },
    circ_in:        ->(t) { 1 - Math.sqrt(1 - t * t) },
    circ_out:       ->(t) { Math.sqrt(1 - (t - 1) * (t - 1)) },
    circ_in_out:    ->(t) { t < 0.5 ? (1 - Math.sqrt(1 - 4*t*t)) / 2 : (Math.sqrt(1 - (-2*t+2)**2) + 1) / 2 },
    elastic_in:     ->(t) {
      next 0 if t == 0
      next 1 if t == 1
      -(2 ** (10 * t - 10)) * Math.sin((t * 10 - 10.75) * (2 * Math::PI) / 3)
    },
    elastic_out:    ->(t) {
      next 0 if t == 0
      next 1 if t == 1
      2 ** (-10 * t) * Math.sin((t * 10 - 0.75) * (2 * Math::PI) / 3) + 1
    },
    elastic_in_out: ->(t) {
      next 0 if t == 0
      next 1 if t == 1
      if t < 0.5
        -(2 ** (20 * t - 10) * Math.sin((20 * t - 11.125) * (2 * Math::PI) / 4.5)) / 2
      else
        2 ** (-20 * t + 10) * Math.sin((20 * t - 11.125) * (2 * Math::PI) / 4.5) / 2 + 1
      end
    },
    back_in:        ->(t) { BACK_C3 * t * t * t - BACK_C1 * t * t },
    back_out:       ->(t) { t1 = t - 1; BACK_C3 * t1 * t1 * t1 + BACK_C1 * t1 * t1 + 1 },
    back_in_out:    ->(t) {
      if t < 0.5
        (2 * t) ** 2 * ((BACK_C2 + 1) * 2 * t - BACK_C2) / 2
      else
        ((2 * t - 2) ** 2 * ((BACK_C2 + 1) * (2 * t - 2) + BACK_C2) + 2) / 2
      end
    },
    bounce_out:     ->(t) {
      n1 = 7.5625; d1 = 2.75
      if    t < 1 / d1   then n1 * t * t
      elsif t < 2 / d1   then t -= 1.5  / d1; n1 * t * t + 0.75
      elsif t < 2.5 / d1 then t -= 2.25 / d1; n1 * t * t + 0.9375
      else                     t -= 2.625/ d1; n1 * t * t + 0.984375
      end
    },
    bounce_in:      ->(t) { 1 - DISPATCH[:bounce_out].call(1 - t) },
    bounce_in_out:  ->(t) {
      t < 0.5 ? (1 - DISPATCH[:bounce_out].call(1 - 2 * t)) / 2
              : (1 + DISPATCH[:bounce_out].call(2 * t - 1)) / 2
    },
    smooth_step:    ->(t) { t * t * (3 - 2 * t) },
    smoother_step:  ->(t) { t * t * t * (t * (6 * t - 15) + 10) },
  }.freeze

  METHODS = DISPATCH.keys.freeze

  def self.functions
    METHODS
  end

  def self.parse(value)
    case value
    when Symbol
      raise ArgumentError, "unknown easing: #{value}" unless DISPATCH.key?(value)
      value
    when String
      sym = value.to_sym
      raise ArgumentError, "unknown easing: #{value}" unless DISPATCH.key?(sym)
      sym
    when Integer, Float
      i = value.to_i
      raise ArgumentError, "easing index #{i} out of range (0..#{METHODS.length - 1})" unless i >= 0 && i < METHODS.length
      METHODS[i]
    else
      raise ArgumentError, "expected Symbol, String, or Integer, got #{value.class}"
    end
  end

  def self.ease(name, t)
    DISPATCH[parse(name)].call(t)
  end

  DISPATCH.each do |name, fn|
    define_singleton_method(name) { |t| fn.call(t) }
  end
end
