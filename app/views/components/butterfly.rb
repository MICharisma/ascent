# frozen_string_literal: true

class Views::Components::Butterfly < Views::ApplicationView
  def view_template
    svg(class: "ascent-butterfly", viewbox: "0 0 100 82", aria: { hidden: true }) do |s|
      s.g(transform: "translate(50 0)") { wing s }
      s.g(transform: "translate(50 0) scale(-1 1)") { wing s }
      s.path(class: "feelers", d: "M50 31 Q48 17 39 12 M50 31 Q52 17 61 12")
      s.circle(cx: 50, cy: 29, r: 3.7)
      s.path(d: "M50 30 C41 34 48 47 47 55 Q50 79 53 55 C52 47 59 34 50 30Z")
    end
  end

  private

  def wing(s)
    s.g(class: "butterfly-wing") do
      s.path(d: "M0 43 C12 34 40 32 42 48 Q44 57 37 61 Q36 69 29 69 Q23 78 16 74 Q3 72 0 43Z")
      s.path(class: "hindwing", d: "M3 45 Q15 34 37 44 C46 55 25 68 18 68 Q9 65 3 45Z")
      s.path(class: "veins", d: "M4 47 Q16 57 16 69 M7 47 L28 65 M12 47 L39 55")
      s.path(d: "M1 43 C4 24 38 -1 47 5 C53 10 46 40 36 44 Q26 50 1 43Z")
      s.path(class: "forewing", d: "M3 41 Q15 17 34 13 Q40 19 35 36 C32 45 14 44 3 41Z")
      s.path(class: "veins", d: "M3 42 Q19 25 36 19 M7 42 L38 30 M14 35 L26 44 M21 21 L22 27")
      s.path(class: "spots", d: "M36 10l6 -2 -4 6Z M41 17l4 -4 -2 7Z M39 25l4 -3 -3 7Z")
      [ [ 44, 9 ], [ 44, 24 ], [ 40, 33 ], [ 35, 39 ], [ 38, 55 ], [ 33, 62 ], [ 26, 68 ], [ 19, 71 ] ].each do |x, y|
        s.circle(class: "spots", cx: x, cy: y, r: 1.45)
      end
    end
  end
end
