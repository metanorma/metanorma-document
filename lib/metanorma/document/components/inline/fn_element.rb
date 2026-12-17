# frozen_string_literal: true

module Metanorma
  module Document
    module Components
      module Inline
        class FnElement < Lutaml::Model::Serializable
          attribute :id, :string
          attribute :anchor, :string
          attribute :reference, :string
          attribute :hiddenref, :boolean
          attribute :target, :string
          attribute :semx_id, :string
          attribute :original_reference, :string
          attribute :p, "Metanorma::Document::Components::Paragraphs::ParagraphBlock",
                    collection: true
          attribute :ul, "Metanorma::Document::Components::Lists::UnorderedList",
                    collection: true
          attribute :ol, "Metanorma::Document::Components::Lists::OrderedList",
                    collection: true
          attribute :table, "Metanorma::Document::Components::Tables::TableBlock",
                    collection: true
          attribute :formula,
                    "Metanorma::Document::Components::AncillaryBlocks::FormulaBlock",
                    collection: true
          attribute :fmt_source,
                    "Metanorma::Document::Components::Inline::FmtSourceElement",
                    collection: true
          attribute :fmt_fn_label, "Metanorma::Document::Components::Inline::FmtFnLabelElement"

          # The order a footnote's blocks were written in, for the footnote
          # list. element_order stays empty: text extractors walk it, and a
          # footnote's body must not read as part of the heading holding it.
          def block_order
            @element_order
          end

          def element_order
            nil
          end

          xml do
            element "fn"
            ordered
            map_attribute "id", to: :id
            map_attribute "anchor", to: :anchor
            map_attribute "reference", to: :reference
            map_attribute "hiddenref", to: :hiddenref
            map_attribute "target", to: :target
            map_attribute "semx-id", to: :semx_id
            map_attribute "original-reference", to: :original_reference
            map_element "p", to: :p
            map_element "ul", to: :ul
            map_element "ol", to: :ol
            map_element "table", to: :table
            map_element "formula", to: :formula
            map_element "fmt-source", to: :fmt_source
            map_element "fmt-fn-label", to: :fmt_fn_label
          end
        end
      end
    end
  end
end
