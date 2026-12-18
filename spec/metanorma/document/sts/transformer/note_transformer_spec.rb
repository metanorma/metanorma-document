# frozen_string_literal: true

require "spec_helper"

RSpec.describe Metanorma::Document::Sts::Transformer::NoteTransformer do
  let(:profile) do
    Metanorma::Document::Sts::Profile.new(
      name: :note_spec,
      reader_class: Metanorma::Iso::Document::Root,
    )
  end
  let(:input_xml) do
    <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="iso">
        <bibdata type="standard">
          <title language="en" type="main">Examples</title>
          <language>en</language>
        </bibdata>
        <sections>
          <clause id="scope"><title>Scope</title>
            <p>The JSON object is shown in <xref target="example-a-1"/>.</p>
            <example id="ex_json" anchor="example-a-1">
              <p>The fully expanded JSON object.</p>
            </example>
            <example>
              <p>An unanchored example.</p>
            </example>
          </clause>
        </sections>
      </metanorma>
    XML
  end
  let(:sts_xml) { Metanorma::Document::Sts.convert(input_xml, profile: profile) }
  let(:schema) do
    path = File.join(Gem.loaded_specs.fetch("sts").full_gem_path,
                     "reference-docs/NISO-STS-extended-1-2-MathML3-XSD",
                     "NISO-STS-extended-1-mathml3.xsd")
    Moxml.new.xsd_file(path)
  end

  it "emits the anchored example's generated id" do
    expect(sts_xml).to include('<non-normative-example id="ex_json">')
  end

  it "leaves unanchored examples without an id" do
    expect(sts_xml.scan("<non-normative-example>").length).to eq(1)
    expect(sts_xml.scan("<non-normative-example id=").length).to eq(1)
  end

  it "keeps the xref resolvable under the XSD's ID/IDREF integrity" do
    errors = schema.validate(sts_xml)
    expect(errors).to be_empty
  end

  context "with a footnote in a source listing" do
    let(:input_xml) do
      <<~XML
        <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="iso">
          <bibdata type="standard">
            <title language="en" type="main">Listing</title>
            <language>en</language>
          </bibdata>
          <sections>
            <clause id="scope"><title>Scope</title>
              <sourcecode id="sc" lang="xml"><body>&lt;schema&gt;<fn reference="1" id="fnsc"><p>FOOTTEXT</p></fn> tail</body></sourcecode>
            </clause>
          </sections>
        </metanorma>
      XML
    end

    it "keeps the listing text without the footnote text" do
      expect(sts_xml).to include("&lt;schema&gt; tail</preformat>").or include("&lt;schema&gt; tail<fn")
    end

    it "keeps the footnote text as a footnote of the preformat" do
      expect(sts_xml).to match(%r{<preformat id="sc">.*<fn id="fnsc">.*FOOTTEXT.*</fn>.*</preformat>}m)
    end

    it "stays valid against the NISO STS schema" do
      expect(schema.validate(sts_xml)).to be_empty
    end
  end

  def listing_doc(body)
    <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="iso">
        <bibdata type="standard">
          <title language="en" type="main">Listing</title>
          <language>en</language>
        </bibdata>
        <sections>
          <clause id="scope"><title>Scope</title>
            <sourcecode id="sc" lang="xml"><body>#{body}</body></sourcecode>
          </clause>
        </sections>
      </metanorma>
    XML
  end

  context "with a listing footnote that holds a list and a table, no paragraph" do
    let(:input_xml) do
      listing_doc("&lt;schema&gt;<fn reference=\"1\" id=\"fnsc\">" \
                  "<ul id=\"fl\"><li><p>LISTONE</p></li><li><p>LISTTWO</p></li></ul>" \
                  "<table id=\"ft\"><tbody><tr><td>TABLECELL</td></tr></tbody></table>" \
                  "</fn> tail")
    end

    it "keeps every block's text, in written order, as paragraphs of the footnote" do
      fn = sts_xml[%r{<fn id="fnsc">.*?</fn>}m]

      expect(fn).not_to be_nil
      expect(fn.scan(/LISTONE|LISTTWO|TABLECELL/)).to eq(%w[LISTONE LISTTWO TABLECELL])
      expect(fn.scan("<p>").length).to eq(3)
    end

    it "stays valid against the NISO STS schema" do
      expect(schema.validate(sts_xml)).to be_empty
    end
  end

  context "with a listing footnote nested inside a semx" do
    let(:input_xml) do
      listing_doc("&lt;a&gt; <semx element=\"x\" source=\"y\">NAME" \
                  "<fn reference=\"1\" id=\"fnsemx\"><p>NESTEDFOOT</p></fn></semx> tail")
    end

    it "keeps the semx text in the listing and the footnote text as a footnote" do
      expect(sts_xml).to include("NAME tail")
      expect(sts_xml).to match(%r{<preformat id="sc">.*<fn id="fnsemx">.*NESTEDFOOT.*</fn>.*</preformat>}m)
    end
  end
end
