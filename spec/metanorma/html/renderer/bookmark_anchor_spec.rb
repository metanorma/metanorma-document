# frozen_string_literal: true

require "spec_helper"
require "metanorma/html/generator"

# Point anchors and hyperlinked listings: presentation XML moves the
# bookmark's id into @anchor (keeping @id only as the internal uuid),
# sections carry their own anchors inside their titles' semx slices,
# and sourcecode listings link their xrefs inline. Dropping any of
# these leaves every xref into the target dangling.
RSpec.describe "bookmark anchors and hyperlinked listings" do
  let(:renderer) { Metanorma::Html::BaseRenderer.new }

  it "renders a bookmark's anchor as its id" do
    model = Metanorma::Document::Components::IdElements::Bookmark.from_xml(
      '<bookmark id="_u1" anchor="widget_schema.widget"/>',
    )
    html = renderer.render_bookmark(model)
    expect(html).to include('id="widget_schema.widget"')
    expect(html).not_to include('id="_u1"')
  end

  it "falls back to the bookmark id when no anchor is present" do
    model = Metanorma::Document::Components::IdElements::Bookmark.from_xml(
      '<bookmark id="plain-id"/>',
    )
    expect(renderer.render_bookmark(model)).to include('id="plain-id"')
  end

  it "renders the anchors a section title carries" do
    model = Metanorma::StandardDocument::Sections::ClauseSection.from_xml(<<~XML)
      <clause id="widget_schema">
        <title>widget_schema <bookmark id="_b" anchor="widget_schema.widget"/></title>
        <p id="p1">Body</p>
      </clause>
    XML
    html = Metanorma::Html::Renderers::SectionRenderer.new(renderer)
      .render_section_title(model, 1)
    aggregate_failures do
      expect(html).to include('id="widget_schema.widget"')
      expect(html).to include("widget_schema")
    end
  end

  it "links the xrefs a sourcecode listing carries" do
    model = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
      .from_xml(<<~XML)
                <sourcecode id="s1" lang="express"><body>ENTITY widget;
        (* -> <semx element="xref" source="_x"><fmt-xref target="widget_schema.widget">widget</fmt-xref></semx>);</body></sourcecode>
      XML
    html = renderer.render(model)
    aggregate_failures do
      expect(html).to include('href="#widget_schema.widget"')
      expect(html).to include(">widget</a>")
      expect(html).to include("ENTITY widget;")
    end
  end

  it "renders a whole document whose listing holds a bare xref" do
    fixture = File.expand_path(
      "../../../fixtures/iso/is/document-en.presentation.xml", __dir__
    )
    listing = '<sourcecode id="sc1"><body>FIRST</body></sourcecode>' \
              '<sourcecode id="sc2"><body>CODEX <xref target="sc1">REF</xref></body></sourcecode>'
    xml = File.read(fixture).sub(%r{(<clause id="[^"]*"[^>]*>)}) { "#{$1}#{listing}" }

    html = Metanorma::Html::Generator.generate(
      Metanorma::Iso::Document::Root.from_xml(xml),
    )

    expect(html).to include("CODEX")
  end

  it "keeps a plain listing's text escaped as before" do
    model = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
      .from_xml(<<~XML)
        <sourcecode id="s2" lang="express"><body>a &lt; b</body></sourcecode>
      XML
    html = renderer.render(model)
    aggregate_failures do
      expect(html).to include("a &lt; b")
      expect(html).not_to include("<semx")
    end
  end
end
