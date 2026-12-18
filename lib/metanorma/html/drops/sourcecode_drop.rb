# frozen_string_literal: true

module Metanorma
  module Html
    module Drops
      class SourcecodeDrop < BlockElementDrop
        attr_reader :lang, :name_html, :code_html, :annotations_html

        def initialize(id: nil, lang: nil, name_html: nil, code_html: nil,
css_class: nil, annotations_html: nil)
          @id = id
          @lang = lang
          @name_html = name_html
          @code_html = code_html
          @css_class = css_class
          @annotations_html = annotations_html
        end

        def self.from_model(sc, renderer:)
          id = renderer.safe_attr(sc, :id)
          lang = renderer.safe_attr(sc, :lang)

          name_html = if renderer.safe_attr(sc, :fmt_name) || sc.name
                        renderer.render_inline_element(
                          renderer.safe_attr(sc, :fmt_name) || sc.name,
                        )
                      end

          code_text = if sc.body
                        sc.body.decoded_content
                      elsif sc.content
                        Array(sc.content).join
                      else
                        ""
                      end

          warn_unread_elements(sc.body, renderer)

          code_html = if embedded_elements?(sc.body)
                        renderer.render_code_body_html(sc.body, lang: lang)
                      else
                        XmlHighlighter.highlight(code_text, lang: lang)
                      end

          new(
            id: id,
            lang: lang,
            name_html: name_html,
            code_html: code_html,
            css_class: "sourcecode",
            annotations_html: annotations_key_html(sc, renderer),
          )
        end

        # Document elements a listing can carry among its code:
        # cross-references, bookmarks and footnotes, at any depth. A body
        # holding one is walked run by run; any other body is highlighted
        # as one text.
        EMBEDDED_ELEMENTS = [
          Metanorma::Document::Components::Inline::SemxElement,
          Metanorma::Document::Components::Inline::XrefElement,
          Metanorma::Document::Components::Inline::FmtXrefElement,
          Metanorma::Document::Components::Inline::FnElement,
          Metanorma::Document::Components::IdElements::Bookmark,
        ].freeze

        def self.embedded_elements?(node)
          return false unless node.is_a?(Lutaml::Model::Serializable)

          found = false
          node.each_mixed_content do |child|
            found ||= EMBEDDED_ELEMENTS.any? { |type| child.is_a?(type) } ||
              embedded_elements?(child)
          end
          found
        end

        def self.warn_unread_elements(body, renderer)
          body&.unread_elements&.each do |parent, child|
            renderer.record_render_warning(
              "<#{child}> in <#{parent}> of a source listing is not read",
            )
          end
        end

        # Callout annotations render as a Key definition list under the
        # code, like the native isodoc figdl block. Callouts are numbered
        # in document order.
        def self.annotations_key_html(sc, renderer)
          annotations = Array(renderer.safe_attr(sc, :callout_annotations))
          return nil if annotations.empty?

          rows = annotations.each_with_index.map do |ann, i|
            dd = Array(ann.p).map { |para| renderer.render_paragraph(para) }.join
            %(<dt><span class="c">#{i + 1}</span></dt><dd>#{dd}</dd>)
          end
          rows.join
        end
      end
    end
  end
end
