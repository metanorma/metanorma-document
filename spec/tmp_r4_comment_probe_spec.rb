# frozen_string_literal: true

require "spec_helper"

RSpec.describe "R4 comment probe (throwaway)" do
  it "shows what lutaml-model keeps of a comment in a sourcecode body" do
    block = Metanorma::Document::Components::AncillaryBlocks::SourcecodeBlock
      .from_xml("<sourcecode><body>&lt;a&gt; <!-- comment --> tail</body></sourcecode>")
    body = block.body
    puts "lutaml-model #{Lutaml::Model::VERSION}"
    puts "element_order: #{body.element_order.map { |e| [e.node_type, e.name, e.text_content] }.inspect}"
    puts "each_mixed_content: #{body.each_mixed_content.to_a.inspect}"
    puts "to_xml: #{block.to_xml}"
  end
end
