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

          # The listing as plain text, built from the text runs. Callouts
          # show as their literal `<1>` marker, as the legacy isodoc output
          # does. A footnote is not listing text and is left out. Any other
          # element (semx, xref, a highlight span) is presentation: its
          # text is kept.
          def decoded_content
            self.class.listing_text(self)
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
            when Lutaml::Model::Serializable then listing_text(child)
            else child.to_s
            end
          end
        end
      end
    end
  end
end
