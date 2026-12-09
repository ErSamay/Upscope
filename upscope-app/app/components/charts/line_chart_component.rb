module Charts
  # Server-rendered SVG line chart, no JavaScript (spec 008). Points are [Time, value or nil]; a nil breaks the line.
  # The plot stretches to the width; labels are HTML around it so text never stretches.
  class LineChartComponent < ViewComponent::Base
    WIDTH = 800
    X_LABELS = 5

    def initialize(points:, range:, unit: :ms, height: 200)
      @points = points
      @range = range
      @unit = unit
      @height = height
      @scale = Scale.new(points.map(&:last), unit: unit)
    end

    def render?
      values.any?
    end

    attr_reader :height, :scale

    def segments
      @points.slice_when { |a, b| a.last.nil? || b.last.nil? }
             .map { |run| run.reject { |_time, value| value.nil? } }
             .reject(&:empty?)
             .map { |run| run.map { |time, value| [ Scale.x(time, @range, WIDTH), scale.y(value, height) ] } }
    end

    def polyline(coords)
      coords.map { |x, y| "#{x},#{y}" }.join(" ")
    end

    def area(coords)
      "#{coords.first[0]},#{height} #{polyline(coords)} #{coords.last[0]},#{height}"
    end

    def grid_lines
      scale.ticks.map { |tick| [ scale.y(tick, height), scale.label(tick) ] }
    end

    def x_labels
      step = (@range.end - @range.begin) / (X_LABELS - 1)
      format = (@range.end - @range.begin) <= 2.days ? "%H:%M" : "%b %-d"
      Array.new(X_LABELS) { |index| (@range.begin + (step * index)).in_time_zone.strftime(format) }
    end

    def aria_label
      t("charts.line.aria_label", average: scale.label(values.sum / values.size))
    end

    def view_box
      "0 0 #{WIDTH} #{height}"
    end

    private

    def values
      @values ||= @points.filter_map(&:last)
    end
  end
end
