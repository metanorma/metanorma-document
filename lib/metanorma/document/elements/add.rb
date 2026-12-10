# frozen_string_literal: true

module Metanorma
  module Document
    module Elements
      class Add < Metanorma::Document::Components::TextElements::TextElement
        attribute :semx_id, :string
        attribute :original_id, :string
        # Change markup holds running text with inline formatting.
        attribute :text, :string, collection: true
        attribute :em, "Metanorma::Document::Components::Inline::EmRawElement",
                  collection: true
        attribute :strong,
                  "Metanorma::Document::Components::Inline::StrongRawElement",
                  collection: true
        attribute :sub, "Metanorma::Document::Components::Inline::SubElement",
                  collection: true
        attribute :sup, "Metanorma::Document::Components::Inline::SupElement",
                  collection: true
        attribute :tt, "Metanorma::Document::Components::Inline::TtElement",
                  collection: true
        xml do
          element "add"
          mixed_content
          map_content to: :text
          map_element "em", to: :em
          map_element "strong", to: :strong
          map_element "sub", to: :sub
          map_element "sup", to: :sup
          map_element "tt", to: :tt

          map_attribute "semx-id", to: :semx_id
          map_attribute "original-id", to: :original_id
        end
      end
    end
  end
end
