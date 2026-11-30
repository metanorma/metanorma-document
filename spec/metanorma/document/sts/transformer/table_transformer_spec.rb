# frozen_string_literal: true

require "spec_helper"

RSpec.describe Metanorma::Document::Sts::Transformer::TableTransformer do
  let(:profile) do
    Metanorma::Document::Sts::Profile.new(
      name: :table_footnote_spec,
      reader_class: Metanorma::Iso::Document::Root,
    )
  end
  before { Metanorma::Document::Sts::Profiles.register(profile) }
  after { Metanorma::Document::Sts::Profiles.delete(profile.name) }

  let(:input_xml) do
    <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="iso">
        <bibdata type="standard">
          <title language="en" type="main">Table footnotes</title>
          <language>en</language>
        </bibdata>
        <sections>
          <clause id="scope"><title>Scope</title>
            <table id="table1"><tbody><tr><td>Value<fn reference="a" id="fn1"><p>First table note.</p></fn></td></tr></tbody></table>
          </clause>
        </sections>
      </metanorma>
    XML
  end
  let(:sts_xml) { Metanorma::Document::Sts.convert(input_xml, profile: profile) }
  let(:html) { Metanorma::Document::Sts::HtmlRenderer.render(sts_xml, profile: profile.name) }

  it "keeps the table footnote marker in the label, outside the paragraph" do
    doc = Nokogiri::XML(sts_xml).remove_namespaces!
    fn = doc.at_xpath("//table/tbody/tr/td/fn")

    expect(fn).not_to be_nil
    expect(fn.element_children.map(&:name)).to eq(%w[label p])
    expect(fn.at_xpath("label").text).to eq("a")
    expect(fn.at_xpath("p").text).to eq("First table note.")
  end

  it "renders the table cell marker from the footnote label" do
    doc = Nokogiri::HTML(html)

    expect(doc.at_css("tbody td sup.fn-label").text).to eq("a")
    expect(doc.at_css("tfoot .TableFootnote p").text).to eq("a First table note.")
  end

  it "preserves parity with the labelled table footnote" do
    mn_html = '<table><tbody><tr><td>Value<sup>a</sup></td></tr></tbody>' \
      '<tfoot><tr><td><div class="TableFootnote"><p><sup>a</sup> First table note.</p></div></td></tr></tfoot></table>'
    report = Metanorma::Document::Sts::ParityValidator.validate(mn_html: mn_html, sts_html: html)

    expect(report.to_h).to include(pass: true)
  end
end
