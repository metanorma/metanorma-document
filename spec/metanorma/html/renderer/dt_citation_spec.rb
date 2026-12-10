# frozen_string_literal: true

require "spec_helper"

# A definition term can carry a citation, which presentation XML renders
# inside <semx> as <fmt-xref>. The dt model did not map <semx>, so the
# rendered citation was lost.
RSpec.describe "HTML renderer definition term with a citation" do
  let(:renderer) { Metanorma::Html::StandardRenderer.new }

  it "keeps the rendered citation in the term" do
    dl = Metanorma::Document::Components::Lists::DefinitionList.from_xml(
      "<dl xmlns='https://www.metanorma.org/ns/standoc' id='dl1'>" \
      "<dt>Widget code <eref type='inline' bibitemid='ref1' citeas='[9]' id='e1'/>" \
      "<semx element='eref' source='e1'><fmt-xref type='inline' target='ref1'>[4]</fmt-xref></semx></dt>" \
      "<dd><p id='p1'>Rules for widgets.</p></dd></dl>",
    )

    html = renderer.render_definition_list(dl)

    expect(html).to match(%r{<dt[^>]*>Widget code .*\[4\].*</dt>}m)
  end
end
