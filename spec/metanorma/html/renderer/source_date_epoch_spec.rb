# frozen_string_literal: true

require "spec_helper"
require "metanorma/html/generator"
require "moxml"

# Reproducible builds: SOURCE_DATE_EPOCH pins the HTML footer timestamp so
# identical inputs yield byte-identical pages (metanorma-document#358).
RSpec.describe "HTML footer SOURCE_DATE_EPOCH" do
  let(:xml) do
    File.read(File.expand_path("../../../fixtures/iso/is/document-en.presentation.xml",
                               __dir__))
  end
  let(:doc) { Metanorma::Iso::Document::Root.from_xml(xml) }

  around do |example|
    prev = ENV.fetch("SOURCE_DATE_EPOCH", nil)
    example.run
  ensure
    prev.nil? ? ENV.delete("SOURCE_DATE_EPOCH") : ENV["SOURCE_DATE_EPOCH"] = prev
  end

  def footer_text(html)
    Moxml.new.parse_html(html)
      .at_xpath("//*[contains(concat(' ', normalize-space(@class), ' '), ' footer-text ')]")
      &.text.to_s
  end

  it "pins the footer timestamp in UTC when SOURCE_DATE_EPOCH is set" do
    ENV["SOURCE_DATE_EPOCH"] = "1700000000"
    html = Metanorma::Iso::Html::Renderer.new.generate_full_document(doc)
    expect(footer_text(html)).to include("2023-11-14 22:13")
  end

  it "produces byte-identical HTML across renders under the same SOURCE_DATE_EPOCH" do
    ENV["SOURCE_DATE_EPOCH"] = "1700000000"
    first = Metanorma::Iso::Html::Renderer.new.generate_full_document(doc)
    second = Metanorma::Iso::Html::Renderer.new.generate_full_document(doc)
    expect(first).to eq(second)
  end

  it "falls back to the live wall clock when SOURCE_DATE_EPOCH is unset or blank" do
    ENV.delete("SOURCE_DATE_EPOCH")
    today = Time.now.strftime("%Y-%m-%d")
    html = Metanorma::Iso::Html::Renderer.new.generate_full_document(doc)
    expect(footer_text(html)).to include(today)

    ENV["SOURCE_DATE_EPOCH"] = ""
    html_blank = Metanorma::Iso::Html::Renderer.new.generate_full_document(doc)
    expect(footer_text(html_blank)).to include(today)
  end
end
