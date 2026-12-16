# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "metanorma/document/cli"
require "metanorma/document/site/collection_loader"

RSpec.describe Metanorma::Document::Site::StreamBuilder do
  let(:directory) { File.expand_path("../../../fixtures/site", __dir__) }
  let(:input) { File.join(directory, "collection.xml") }
  let(:loader) { Metanorma::Document::Site::CollectionLoader }
  let(:out) { Dir.mktmpdir("site") }

  around do |example|
    epoch = ENV.fetch("SOURCE_DATE_EPOCH", nil)
    ENV["SOURCE_DATE_EPOCH"] = "0"
    example.run
  ensure
    ENV["SOURCE_DATE_EPOCH"] = epoch
  end

  after { FileUtils.remove_entry(out) }

  def options(folder, jobs: 1)
    Metanorma::Document::CLI::ToSiteOptions.new(input: input, output: folder,
                                                jobs: jobs)
  end

  def files(folder)
    Dir.glob("**/*", base: folder).select { |f| File.file?(File.join(folder, f)) }
      .sort.to_h { |f| [f, File.binread(File.join(folder, f))] }
  end

  it "writes the pages and report the all-in-memory builder writes" do
    whole = File.join(out, "whole")
    source = loader.load(options(whole))
    Metanorma::Document::Site::Builder
      .new(source.collection, documents: source.documents,
                              directories: source.directories,
                              files: source.files, title: source.title,
                              root: source.root)
      .build(whole)
    loader.build(options(File.join(out, "streamed"), jobs: 2))

    expect(files(File.join(out, "streamed"))).to eq(files(whole))
  end

  it "parses no member in the process that holds the index" do
    skip "needs fork" unless described_class.fork?
    allow(loader).to receive(:parse).and_call_original

    expect(loader.build(options(out)).pages).to eq(19)
    expect(loader).not_to have_received(:parse)
  end

  it "raises what reading a member raised" do
    allow(loader).to receive(:parse).and_raise(ArgumentError, "bad member")

    expect { loader.build(options(out)) }
      .to raise_error(ArgumentError, "bad member")
  end
end
