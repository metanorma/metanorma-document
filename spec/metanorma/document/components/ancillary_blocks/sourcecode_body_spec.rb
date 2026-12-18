# frozen_string_literal: true

require "spec_helper"

RSpec.describe Metanorma::Document::Components::AncillaryBlocks::SourcecodeBody do
  # SourcecodeBody is a type-only model: it declares no element and is
  # embedded through SourcecodeBlock's `map_element "body"`. lutaml-model
  # rejects direct root-level serialization of type-only models with
  # TypeOnlyMappingError, so every spec here drives the class through its
  # real parent — the same path the render layer takes.
  let(:sourcecode_xml) do
    <<~XML
      <sourcecode id="_src" lang="ruby">
        <body>#{body_inner}</body>
      </sourcecode>
    XML
  end

  let(:body_inner) { "&lt;standard&gt; plain" }

  def parse_body
    Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
      .from_xml(sourcecode_xml).body
  end

  describe "#decoded_content" do
    it "decodes XML entities in the markup-encoded content" do
      body = parse_body

      expect(body.decoded_content).to eq("<standard> plain")
    end

    it "decodes numeric character references like named entities" do
      body = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(
          "<sourcecode><body>&#x3c;standard&#x3e; plain</body></sourcecode>",
        ).body

      expect(body.decoded_content).to eq("<standard> plain")
    end

    it "keeps XML comments as literal text" do
      body = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(
          "<sourcecode><body>&lt;a&gt; <!-- comment --> tail</body>" \
          "</sourcecode>",
        ).body

      expect(body.decoded_content).to include("<!-- comment -->")
    end
  end

  describe "callouts" do
    def decoded(body_xml)
      Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml("<sourcecode><body>#{body_xml}</body></sourcecode>")
        .body.decoded_content
    end

    it "shows a callout element as its literal marker" do
      expect(decoded('puts 1 <callout target="a">1</callout>'))
        .to eq("puts 1 <1>")
    end

    it "leaves callout-looking text in a comment unchanged" do
      body = '<!-- <callout target="x">1</callout> --> ok'

      expect(decoded(body)).to eq(body)
    end

    it "keeps the text of an xref in the listing" do
      expect(decoded('a <xref target="t">XR</xref> b')).to eq("a XR b")
    end

    it "keeps the text of a concept in the listing" do
      expect(decoded("a <concept><refterm>RT</refterm></concept> b"))
        .to eq("a RT b")
    end

    it "writes a callout back with its number once" do
      xml = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml('<sourcecode><body>x <callout target="c">1</callout></body></sourcecode>')
        .to_xml

      expect(xml).to include('<callout target="c">1</callout>')
    end

    it "does not touch escaped callout markup" do
      expect(decoded("&lt;callout target=\"x\"&gt;1&lt;/callout&gt;"))
        .to eq('<callout target="x">1</callout>')
    end
  end

  describe "typed mixed content" do
    let(:body_inner) do
      '&lt;a&gt; <callout target="c">1</callout> <xref target="t">T</xref>'
    end

    it "reads the listing's elements into typed collections" do
      body = parse_body

      expect([body.callout.size, body.xref.first.target]).to eq([1, "t"])
    end

    it "yields the text runs and elements in order" do
      kinds = parse_body.each_mixed_content.map { |c| c.class.name.split("::").last }

      expect(kinds).to eq(%w[String Callout String XrefElement])
    end
  end

  describe "footnotes (R4)" do
    let(:body_inner) do
      '&lt;schema&gt;<fn reference="1" id="fnsc"><p>FOOTTEXT</p></fn> tail'
    end

    it "reads a footnote in the listing as a footnote element" do
      expect(parse_body.fn.first.p.first.to_xml).to include("FOOTTEXT")
    end

    it "leaves the footnote text out of the listing text when asked" do
      expect(parse_body.decoded_content(footnotes: false)).to eq("<schema> tail")
    end

    it "lists footnotes nested in a semx as well as direct ones, in written order" do
      body = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml('<sourcecode><body>a<fn reference="1" id="f1"><p>ONE</p></fn> ' \
                  '<semx element="x" source="y">N<fn reference="2" id="f2"><p>TWO</p></fn></semx> ' \
                  "b</body></sourcecode>")
        .body

      expect(body.footnotes.map(&:id)).to eq(%w[f1 f2])
      expect(body.decoded_content(footnotes: false)).to eq("a N b")
    end
  end

  describe "#content" do
    # Released callers (metanorma-oiml 0.1.15) unescape this string.
    let(:body_inner) { "a &lt; b &amp;amp; c" }

    it "gives the listing text escaped, as the raw capture did" do
      expect(CGI.unescapeHTML(parse_body.content)).to eq("a < b &amp; c")
    end
  end

  describe "CDATA sections" do
    def block(body_xml)
      Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml("<sourcecode><body>#{body_xml}</body></sourcecode>")
    end

    it "keeps a listing that is only a CDATA section" do
      expect(block("<![CDATA[<raw>&]]>").body.decoded_content).to eq("<raw>&")
    end

    it "keeps a CDATA section between text runs, in order" do
      expect(block("a <![CDATA[<raw>&]]> b").body.decoded_content)
        .to eq("a <raw>& b")
    end

    it "writes the CDATA text back on to_xml" do
      reparsed = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(block("<![CDATA[<raw>&]]>").to_xml)

      expect(reparsed.body.decoded_content).to eq("<raw>&")
    end

    it "writes CDATA text back next to a callout" do
      xml = block('<![CDATA[<raw>&]]> <callout target="c">1</callout>').to_xml

      expect(xml).to include("&lt;raw&gt;&amp; <callout")
    end

    it "keeps a CDATA section inside a text run" do
      expect(block("x<![CDATA[<y>]]>z").body.decoded_content).to eq("x<y>z")
    end

    it "yields the CDATA text before a footnote in the listing" do
      nodes = block('<![CDATA[if (a < b) {}]]><fn reference="7"><p>F</p></fn> tail')
        .body.each_body_node.to_a

      expect(nodes.first).to eq("if (a < b) {}")
      expect(nodes.last).to eq(" tail")
    end
  end

  describe "stem in a listing" do
    it "writes the stem's math text back on to_xml" do
      xml = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml('<sourcecode id="s"><body>a <stem type="AsciiMath">x+1</stem> b</body></sourcecode>')
        .to_xml

      expect(xml).to include('<body>a <stem type="AsciiMath">x+1</stem> b</body>')
    end
  end

  describe "roundtrip" do
    it "round-trips the markup-encoded form without double-escaping" do
      block = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(sourcecode_xml)

      xml = block.to_xml

      expect(xml).to include("&lt;standard&gt;")
      expect(xml).not_to include("&amp;lt;")
      expect(xml).to include('id="_src"')
      expect(xml).to include('lang="ruby"')
    end

    it "re-parses its own output to the same decoded content" do
      block = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(sourcecode_xml)
      reparsed = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
        .from_xml(block.to_xml)

      expect(reparsed.body.decoded_content)
        .to eq(parse_body.decoded_content)
    end
  end

  describe "type-only contract" do
    it "rejects direct root-level parsing with TypeOnlyMappingError" do
      expect do
        described_class.from_xml("<body>plain</body>")
      end.to raise_error(Lutaml::Model::TypeOnlyMappingError)
    end

    it "rejects direct root-level serialization with TypeOnlyMappingError" do
      body = parse_body

      expect do
        body.to_xml
      end.to raise_error(Lutaml::Model::TypeOnlyMappingError)
    end
  end
end
