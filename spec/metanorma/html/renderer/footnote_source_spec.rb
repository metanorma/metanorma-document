# frozen_string_literal: true

require "nokogiri"
require "spec_helper"
require "metanorma/html/generator"

# A <fmt-source> beside the paragraph of a footnote was not in the footnote
# model, so the attribution was lost.
RSpec.describe "HTML renderer footnote source" do
  let(:page) do
    xml = <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation">
        <bibdata type="standard"><title language="en">T</title></bibdata>
        <sections><clause id="c1"><fmt-title>1</fmt-title>
          <p>Text<fn reference="2"><p>Body note.</p><fmt-source><semx element="source">(SOURCE: Sample Register 8)</semx></fmt-source></fn></p>
          <table id="t1"><tbody><tr><td>Cell<fn reference="1">
          <p>Footnote body.</p><fmt-source>(SOURCE: Sample Register 7)</fmt-source>
        </fn></td></tr></tbody></table></clause></sections>
      </metanorma>
    XML
    Nokogiri::HTML(
      Metanorma::Html::Generator.generate(
        Metanorma::Iso::Document::Root.from_xml(xml),
      ),
    )
  end

  it "shows the source in the popup and the end list of a body footnote" do
    [".fn-popup", ".footnotes"].each do |selector|
      expect(page.css(selector).text.gsub(/\s+/, " ")).to include("Body note. (SOURCE: Sample Register 8)")
    end
  end

  it "shows the source under the table with the footnote" do
    expect(page.css(".TableFootnote").text).to include("(SOURCE: Sample Register 7)")
  end
end
