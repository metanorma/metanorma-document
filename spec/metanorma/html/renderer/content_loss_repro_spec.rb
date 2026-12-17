# frozen_string_literal: true

# One minimal case per content-loss root cause. Every example fails until
# the cause is fixed.
require "nokogiri"
require "spec_helper"
require "metanorma/html/generator"
require "metanorma/html/standard_renderer"

RSpec.describe "Content loss reproductions" do
  # Nokogiri reads only the generated HTML, never the document XML.
  def page(content)
    fixture = File.expand_path(
      "../../../fixtures/iso/is/document-en.presentation.xml", __dir__
    )
    xml = File.read(fixture).sub(%r{(<clause id="[^"]*"[^>]*>)}) { "#{$1}#{content}" }
    doc = Nokogiri::HTML(Metanorma::Html::Generator.generate(
                           Metanorma::Iso::Document::Root.from_xml(xml),
                         ))
    doc.css("script, style").remove
    doc
  end

  it "R2 prints the source line inside a semx in a table cell" do
    table = "<table><tbody><tr><td><semx element=\"description\" source=\"s\">" \
            "<p>body</p><fmt-source>(SOURCELINE)</fmt-source></semx></td></tr></tbody></table>"

    html = page(table).text

    expect(html).to include("body")
    expect(html).to include("SOURCELINE")
  end
end
