# frozen_string_literal: true

module Metanorma
  module Html
    module Drops
      class ExampleDrop < BlockElementDrop
        LABEL_CLASS = "example-label"
        private_constant :LABEL_CLASS

        def self.from_model(example, renderer:)
          id = renderer.safe_attr(example, :id)
          fmt_name = Array(renderer.safe_attr(example, :fmt_name)).first
          label_html = if fmt_name && math_in_name?(fmt_name)
                         renderer.render_inline_element(fmt_name).to_s
                       else
                         renderer.escape_html(
                           renderer.fmt_name_text(example) ||
                             renderer.extract_block_label(example, "EXAMPLE"),
                         )
                       end

          content_html = renderer.render_full_block_children(
            example,
            first_paragraph_label: label_html,
            first_paragraph_label_class: LABEL_CLASS,
          ) || ""

          new(
            id: id,
            label_html: label_html,
            content_html: content_html,
            css_class: "example",
          )
        end

        # Plain text would print math as its AsciiMath words, so only a
        # name that holds math is rendered as inline markup.
        def self.math_in_name?(fmt_name)
          [Array(fmt_name.stem), Array(fmt_name.fmt_stem)].any?(&:any?)
        end
        private_class_method :math_in_name?
      end
    end
  end
end
