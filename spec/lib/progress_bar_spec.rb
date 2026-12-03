# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ProgressBar do
  let(:log) { StringIO.new }

  let(:terminal) do
    StringIO.new.tap do |io|
      def io.tty?
        true
      end
    end
  end

  describe '#percentage' do
    it 'is the share of the work that is done, rounded down' do
      bar = described_class.new(3, output: log)
      bar.increment!

      expect(bar.percentage).to eq(33)
    end

    it 'is never more than 100' do
      bar = described_class.new(2, output: log)
      bar.increment!(5)

      expect(bar.percentage).to eq(100)
    end

    it 'is 100 when there is nothing to do' do
      expect(described_class.new(0, output: log).percentage).to eq(100)
      expect(described_class.new(-3, output: log).max).to eq(0)
    end
  end

  describe '#increment!' do
    it 'counts one step, or as many as it is given' do
      bar = described_class.new(10, output: log)
      bar.increment!
      bar.increment!(4)

      expect(bar.count).to eq(5)
    end

    it 'writes a line for every ten percent when the output is not a terminal' do
      bar = described_class.new(40, output: log)
      40.times { bar.increment! }

      lines = log.string.lines.map(&:chomp)
      expect(lines.size).to eq(11)
      expect(lines.first).to eq('1/40 (2%)')
      expect(lines[1]).to eq('4/40 (10%)')
      expect(lines.last).to eq('40/40 (100%)')
    end

    it 'redraws one line when the output is a terminal, and ends it when done' do
      bar = described_class.new(4, output: terminal)
      4.times { bar.increment! }

      frames = terminal.string.split("\r").reject(&:empty?)
      expect(frames.size).to eq(4)
      expect(frames.first).to eq("[#{'#' * 10}#{' ' * 30}] 1/4 (25%)")
      expect(frames.last).to eq("[#{'#' * 40}] 4/4 (100%)\n")
    end

    it 'writes to the standard error stream by default' do
      expect { described_class.new(1).increment! }.to output("1/1 (100%)\n").to_stderr
    end
  end
end
