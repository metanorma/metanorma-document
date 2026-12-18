# frozen_string_literal: true

module Metanorma
  module Document
    module Components
      module AncillaryBlocks
        # The <body> of a <sourcecode>: the listing's text runs, mixed with
        # the inline elements a listing can hold — callouts, footnotes,
        # semx/xref/fmt-xref cross-references (hyperlinked schemas),
        # bookmarks, highlight spans. Read it with `each_mixed_content`.
        class SourcecodeBody < Lutaml::Model::Serializable
          include Metanorma::Document::Components::Inline::Vocabulary

          attribute :callout,
                    Metanorma::Document::Components::ReferenceElements::Callout,
                    collection: true
          attribute :fmt_xref,
                    Metanorma::Document::Components::Inline::FmtXrefElement,
                    collection: true

          xml do
            # Type-only (embedded) model: SourcecodeBlock carries the
            # <body> tag through its own `map_element "body"` mapping.
            mixed_content
            map_content to: :text
            map_element "callout", to: :callout
            map_element "fmt-xref", to: :fmt_xref
            Metanorma::Document::Components::Inline::Vocabulary::VocabularyXmlMapping
              .apply_inline_mappings(self)
          end

          # A comment node of the listing, as each_body_node yields it.
          Comment = Struct.new(:text)

          # lutaml-model (0.12.14) keeps a CDATA section of the body in
          # element_order but leaves its text out of the `text` runs. On
          # to_xml the runs are matched to element_order's text and CDATA
          # entries by position, so the CDATA text was written as "" (or
          # shifted). This puts the CDATA text into the runs, in order,
          # the first time they are read, so the listing text survives;
          # to_xml writes it as escaped text, not as a CDATA section.
          module CdataRuns
            def text
              runs = super
              return runs if @cdata_runs_merged || element_order.nil?

              @cdata_runs_merged = true
              return runs unless element_order.any?(&:cdata?)

              self.text = element_order
                .select { |el| el.text? || el.cdata? }
                .map { |el| el.text_content.to_s }
            end
          end
          prepend CdataRuns

          # The listing as plain text, built from the text runs. Callouts
          # show as their literal `<1>` marker, as the legacy isodoc output
          # does. A footnote is not listing text and is left out. Any other
          # element (semx, xref, a highlight span) is presentation: its
          # text is kept. XML comments in the listing stay literal
          # ("<!-- ... -->").
          def decoded_content
            parts = []
            each_body_node do |node|
              parts << if node.is_a?(Comment)
                         "<!--#{node.text}-->"
                       else
                         self.class.listing_part(node)
                       end
            end
            parts.join
          end

          # Every footnote in the listing, in the order written: those
          # directly in the body and those nested in a presentation
          # element (a semx, span or xref). decoded_content leaves them
          # all out of the listing text, so a consumer that writes the
          # listing as text needs them to keep the footnote text.
          def footnotes
            found = []
            each_body_node { |node| self.class.collect_footnotes(node, found) }
            found
          end

          def self.collect_footnotes(node, found)
            case node
            when Metanorma::Document::Components::Inline::FnElement
              found << node
            when Lutaml::Model::Serializable
              node.each_mixed_content { |child| collect_footnotes(child, found) }
            end
          end

          def self.listing_text(node)
            parts = []
            node.each_mixed_content do |child|
              parts << listing_part(child)
            end
            parts.join
          end

          def self.listing_part(child)
            case child
            when String then child
            when Metanorma::Document::Components::ReferenceElements::Callout
              "<#{Array(child.text).join}>"
            when Metanorma::Document::Components::Inline::FnElement then ""
            when Lutaml::Model::Serializable then element_text(child)
            else child.to_s
            end
          end

          # A presentation element's text: its mixed runs (semx, spans),
          # or, for an element without them (xref, concept), the plain
          # text the model-walking extractor gives.
          def self.element_text(child)
            text = listing_text(child)
            return text unless text.empty?

            Metanorma::Document::PlainText::EXTRACTOR
              .extract_plain_text(child, strip: false).to_s
          end

          # The one exception to the CLAUDE.md rule "use each_mixed_content
          # for mixed content": each_mixed_content in lutaml-model
          # (lib/lutaml/xml/serialization/instance_methods.rb:167-175 in
          # 0.8.175) yields only text and element nodes, so it drops the
          # listing's XML comments, although element_order keeps them and
          # to_xml writes them back. This walk reads element_order once, in
          # order, and yields text, the mapped elements (taken from the
          # typed collections as each_mixed_content does) and comments, so
          # nothing between the elements is lost. It goes away, in favour of
          # each_mixed_content, once lutaml-model yields comment nodes
          # (upstream issue: "each_mixed_content should yield comment nodes
          # (they are already in element_order and to_xml writes them back)").
          # The HTML code renderer walks the body with it too, so comments
          # stay in the rendered listing.
          def each_body_node
            return enum_for(:each_body_node) unless block_given?

            return unless element_order

            attr_for = body_element_attributes
            taken = ::Hash.new(0)
            element_order.each do |el|
              if el.text? || el.cdata?
                text = el.text_content
                yield text unless text.nil? || text.empty?
              elsif el.comment?
                yield Comment.new(el.text_content.to_s)
              elsif el.element? && (name = attr_for[el.name.to_s])
                item = Array(public_send(name))[taken[name]]
                taken[name] += 1
                yield item unless item.nil?
              end
            end
          end

          private

          def body_element_attributes
            self.class.mappings_for(:xml).mapping_elements_hash
              .values.flatten.to_h { |rule| [rule.name.to_s, rule.to] }
          end
        end
      end
    end
  end
end
