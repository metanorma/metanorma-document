# frozen_string_literal: true

require "pathname"

module Metanorma
  module Document
    module Site
      # The logo files a site configuration names. A relative path is an
      # asset of the site: it is resolved against the directory of the site
      # configuration and copied to the same relative path in the built site.
      # A web URL is left as written. The front page and the top bar of every
      # page then point at the copied file.
      class SiteAssets
        Asset = Struct.new(:path, :source, keyword_init: true)

        attr_reader :assets

        def initialize(site)
          @site = site
          @assets = {}
          collect(site&.brand&.logo)
          Array(site&.sponsors).each { |sponsor| collect(sponsor.logo) }
        end

        # The path to write for a configured logo: its path in the site for a
        # local file, the web URL unchanged, or nil when none is configured.
        def resolve(path)
          return nil if path.nil? || path.to_s.empty?
          return path if external?(path)

          local_path(path)
        end

        # Checks every local logo names a file beside the site configuration.
        def validate!
          @assets.each_value { |asset| source_of(asset) }
          self
        end

        # Copies every local logo into the site under its relative path.
        def copy(writer)
          validate!
          @assets.each_value do |asset|
            writer.copy(source_of(asset), asset.path)
          end
        end

        private

        def collect(path)
          return if path.nil? || path.to_s.empty? || external?(path)

          resolved = local_path(path)
          @assets[resolved] ||= Asset.new(path: resolved)
        end

        def source_of(asset)
          base = @site&.source_dir
          unless base
            raise ArgumentError,
                  "Site configuration has no source directory to resolve " \
                  "#{asset.path.inspect} from"
          end

          source = File.expand_path(asset.path, base)
          unless File.file?(source)
            raise ArgumentError, "Site asset not found: #{asset.path} " \
                                 "(expected #{source})"
          end

          source
        end

        def local_path(path)
          clean = Pathname.new(path.to_s).cleanpath.to_s
          if Pathname.new(clean).absolute? || clean == ".." ||
              clean.start_with?("../")
            raise ArgumentError,
                  "Site asset path must be relative to the site directory: " \
                  "#{path.inspect}"
          end

          clean
        end

        def external?(path)
          value = path.to_s
          value.start_with?("//") || value.match?(/\Ahttps?:/i)
        end
      end
    end
  end
end
