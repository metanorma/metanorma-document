# frozen_string_literal: true

require "spec_helper"

# Change markup inside a paragraph (<add>, <del>) carries text. The
# renderer had no handler for either element, so the text was dropped.
RSpec.describe "HTML renderer change markup" do
  let(:renderer) { Metanorma::Html::StandardRenderer.new }

  it "keeps added and deleted text, marked as isodoc marks it" do
    para = Metanorma::Document::Components::Paragraphs::ParagraphBlock.from_xml(
      "<p xmlns='https://www.metanorma.org/ns/standoc' id='p1'>Widgets " \
      "<add>and <em>new</em> gadgets</add> turn<del> slowly</del>.</p>",
    )

    html = renderer.render_paragraph(para)

    expect(html)
      .to include('<span class="addition">and <em>new</em> gadgets</span>')
    expect(html).to include('<span class="deletion"> slowly</span>')
  end
end
