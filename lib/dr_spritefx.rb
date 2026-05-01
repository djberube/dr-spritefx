module DrSpritefx
  EFFECTS = [] unless const_defined?(:EFFECTS)

  def self.register(name:, effect:)
    EFFECTS << { name: name, effect: effect } unless EFFECTS.any? { |e| e[:name] == name }
  end
end
