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

  def code_pre(body)
    page("<sourcecode id=\"sc\"><body>#{body}</body></sourcecode>").at_css("pre")
  end

  it "R4 prints a footnote inside source code as a marker, not as code" do
    doc = page("<sourcecode id=\"sc1\"><body>schema<fn reference=\"1\" id=\"fnS\">" \
               "<p>FOOTTEXT</p></fn> end</body></sourcecode>")
    pre = doc.at_css("pre").text

    expect(pre).to include("schema")
    expect(pre).to include("end")
    expect(pre).not_to include("FOOTTEXT")
    expect(doc.css("div.footnote").text).to include("FOOTTEXT")
  end

  it "R4 keeps the code line going after a footnote marker" do
    pre = code_pre("&lt;schema&gt;<fn reference=\"1\" id=\"fnsc\"><p>F</p></fn> tail")

    expect(pre.text).not_to include("\n tail")
  end

  it "R4 keeps an XML comment in a listing that also holds a footnote" do
    pre = code_pre("&lt;a&gt; <!-- CMT --><fn reference=\"1\" id=\"fnsc\"><p>F</p></fn> end")

    expect(pre.text).to include("<!-- CMT -->")
  end

  it "R4 keeps an xref's text in a listing, inside its link" do
    pre = code_pre("&lt;a&gt; <xref target=\"sc\">XREFTEXT</xref> end")

    expect(pre.at_css("a.xref").text).to eq("XREFTEXT")
  end

  it "R4 prints a labelled footnote in a listing as a marker, not as code" do
    pre = code_pre("&lt;schema/&gt; <fn reference=\"1\" id=\"f1\"><p id=\"fp\">FOOTTEXT</p>" \
                   "<fmt-fn-label>1</fmt-fn-label></fn> end")

    expect(pre.text).to include("schema")
    expect(pre.text).to include("end")
    expect(pre.text).not_to include("FOOTTEXT")
  end

  it "R4 keeps the code of a CDATA section next to a footnote" do
    pre = code_pre("<![CDATA[if (a < b) {}]]><fn reference=\"7\" id=\"fncd\"><p>F</p></fn> tail")

    expect(pre.text).to include("if (a < b) {}")
    expect(pre.text).to include("tail")
  end
end
