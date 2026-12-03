# frozen_string_literal: true

# A progress indicator for long-running rake tasks and jobs:
#
#   bar = ProgressBar.new(items.count)
#   items.each do |item|
#     process(item)
#     bar.increment!
#   end
#
# Redraws a single line when the output is a terminal; otherwise it prints one
# line for every ten percent, so that log files stay readable.
class ProgressBar
  WIDTH = 40

  attr_reader :count, :max

  def initialize(max = 100, output: $stderr)
    @max = [max.to_i, 0].max
    @count = 0
    @output = output
    @last_reported = nil
  end

  def increment!(by = 1)
    @count += by
    report
  end

  def percentage
    return 100 if max.zero?

    [(count * 100.0 / max).floor, 100].min
  end

  private

  def report
    if @output.tty?
      filled = WIDTH * percentage / 100
      @output.print "\r[#{'#' * filled}#{' ' * (WIDTH - filled)}] #{count}/#{max} (#{percentage}%)"
      @output.puts if count >= max
    elsif @last_reported != percentage / 10
      @last_reported = percentage / 10
      @output.puts "#{count}/#{max} (#{percentage}%)"
    end
  end
end
