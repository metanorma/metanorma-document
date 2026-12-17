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

  it "R3 prints a footnote's list and paragraph in written order in the popup and the footnote list" do
    fn = "<p>para<fn reference=\"1\" id=\"fnL\"><ul><li><p>LISTITEM</p></li></ul>" \
         "<p>AFTERLIST</p></fn></p>"
    doc = page(fn)

    expect(doc.text.scan(/LISTITEM|AFTERLIST/))
      .to eq(%w[LISTITEM AFTERLIST LISTITEM AFTERLIST])
    expect(doc.css("div.footnote").text).to match(/LISTITEM.*AFTERLIST/m)
  end

  it "R3 prints every block type inside a footnote, in written order" do
    fn = "<p>para<fn reference=\"1\" id=\"fnX\"><p>XXBEFORE</p>" \
         "<note id=\"xn\"><p>XXNOTE</p></note>" \
         "<dl id=\"xd\"><dt>XXDLT</dt><dd><p>XXDL</p></dd></dl>" \
         "<sourcecode id=\"xs\"><body>XXCODE</body></sourcecode>" \
         "<example id=\"xe\"><p>XXEX</p></example>" \
         "<quote id=\"xq\"><p>XXQUOTE</p></quote>" \
         "<p>XXAFTER</p></fn></p>"
    order = %w[XXBEFORE XXNOTE XXDLT XXDL XXCODE XXEX XXQUOTE XXAFTER]
    doc = page(fn)

    expect(doc.css("span.fn-popup").text.scan(Regexp.union(order))).to eq(order)
    expect(doc.css("div.footnote").text.scan(Regexp.union(order))).to eq(order)
  end

  it "R5 keeps math as math in an example's name" do
    math = "<math xmlns=\"http://www.w3.org/1998/Math/MathML\"><mi>&#x3B8;</mi></math>"
    example = "<example id=\"ex5\"><fmt-name>Line in " \
              "<stem id=\"s5\" type=\"MathML\">#{math}<asciimath>theta</asciimath></stem>" \
              "<fmt-stem type=\"MathML\"><semx element=\"stem\" source=\"s5\">#{math}" \
              "</semx></fmt-stem></fmt-name><p>EXBODY</p></example>"

    label = page(example).css("#ex5 .example-label").first

    expect(label.text).to include("Line in")
    expect(label.text).to include("θ")
    expect(label.text).not_to include("theta")
  end

  it "R5 still prints a plain example name as an escaped label" do
    example = "<example id=\"ex5b\"><fmt-name>EXAMPLE 1 &amp; 2</fmt-name>" \
              "<p>EXBODY</p></example>"

    label = page(example).css("#ex5b .example-label").first

    expect(label.text).to eq("EXAMPLE 1 & 2")
    expect(page(example).text).to include("EXBODY")
  end
end
