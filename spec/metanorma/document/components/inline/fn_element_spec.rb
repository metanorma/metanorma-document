# frozen_string_literal: true

require "spec_helper"

RSpec.describe Metanorma::Document::Components::Inline::FnElement do
  let(:formula) do
    '<formula id="f1"><stem type="MathML">' \
      '<math xmlns="http://www.w3.org/1998/Math/MathML"><mi>BB</mi></math>' \
      "</stem></formula>"
  end
  let(:fn_xml) { %(<fn reference="1" id="fn1"><p>AA</p>#{formula}<p>CC</p></fn>) }

  def marker_order(xml)
    xml.scan(/AA|BB|CC/)
  end

  it "writes a footnote's blocks back in the order they were written" do
    xml = described_class.from_xml(fn_xml).to_xml

    expect(marker_order(xml)).to eq(%w[AA BB CC])
  end

  it "keeps that order for a footnote inside a paragraph" do
    para = Metanorma::Document::Components::Paragraphs::ParagraphBlock
      .from_xml(%(<p id="p1">text#{fn_xml}</p>))

    expect(marker_order(para.to_xml)).to eq(%w[AA BB CC])
  end

  it "gives the written block order to the renderers" do
    fn = described_class.from_xml(fn_xml)

    expect(Array(fn.block_order).map(&:name)).to eq(%w[p formula p])
  end
end
