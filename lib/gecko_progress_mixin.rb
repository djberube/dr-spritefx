# Shared progress-chasing logic for duration-based status effects.
# Including classes must expose @progress, @enabled, and @duration.
#
# Optional override: define _on_target_change(prev_target, new_target) in the
# including class to be notified when the enabled target flips direction.
module GeckoProgressMixin
  private

  def _advance_progress
    target      = @enabled.to_i == 0 ? 0.0 : 1.0
    prev_target = @last_progress_target || target
    if target != prev_target && respond_to?(:_on_target_change, true)
      _on_target_change(prev_target, target)
    end
    @last_progress_target = target

    step = 1.0 / ([@duration, 0.001].max * 60.0)
    if @progress < target
      @progress = [@progress + step, target].min
    elsif @progress > target
      @progress = [@progress - step, target].max
    end
  end

end
