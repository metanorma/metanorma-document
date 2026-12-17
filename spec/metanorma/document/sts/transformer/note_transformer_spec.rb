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
end
