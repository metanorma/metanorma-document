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

  def footnote_xml(mark, wrapper)
    fn = "<fn reference=\"1\" id=\"fn#{mark}\"><p>#{mark}BEFORE</p>" \
         "<formula id=\"f#{mark}\"><stem type=\"MathML\">" \
         "<math xmlns=\"http://www.w3.org/1998/Math/MathML\">" \
         "<mi>#{mark}FORMULA</mi></math></stem></formula>" \
         "<p>#{mark}AFTER</p></fn>"
    format(wrapper, fn)
  end

  it "R3 prints a formula inside a table footnote, in document order" do
    table = footnote_xml("T", "<table><tbody><tr><td>cell%s</td></tr></tbody></table>")

    expect(page(table).text).to match(/TBEFORE.*TFORMULA.*TAFTER/m)
  end

  it "R3 prints a formula in the inline footnote popup as well as the end list" do
    text = page(footnote_xml("P", "<p>para%s</p>")).text

    expect(text.scan("PFORMULA").size).to eq(text.scan("PBEFORE").size)
  end

  it "R4 prints a footnote inside source code as a footnote, not as code" do
    code = "<sourcecode id=\"sc\" lang=\"xml\"><body>&lt;schema&gt;" \
           "<fn reference=\"1\" id=\"fnsc\"><p>FOOTTEXT</p></fn></body></sourcecode>"

    pre = page(code).at_css("pre").text

    expect(pre).to include("schema")
    expect(pre).not_to include("FOOTTEXT")
  end

  it "R4 lists the source code footnote's text with the footnotes" do
    code = "<sourcecode id=\"sc\" lang=\"xml\"><body>&lt;schema&gt;" \
           "<fn reference=\"1\" id=\"fnsc\"><p>FOOTTEXT</p></fn></body></sourcecode>"

    expect(page(code).text).to include("FOOTTEXT")
  end
end
