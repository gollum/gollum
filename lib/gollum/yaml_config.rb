# ~*~ encoding: utf-8 ~*~
require 'yaml'

module Gollum
  # Reads Gollum options from a YAML file. The names of the options are the
  # same as the names of the `wiki_options` in a Ruby config file, with the
  # addition of `host` and `port`.
  #
  # A YAML config file may be committed to the wiki that it configures. For that
  # reason only the options listed in OPTIONS are ever read from it.
  class YAMLConfig
    class Error < StandardError; end

    EXTENSIONS   = ['.yml', '.yaml']
    DEFAULT_FILE = '.gollum.yml'

    # The options that are supported in a YAML file, and the values they accept:
    # a type, or a list of the possible values.
    OPTIONS = {
      :host                        => :string,
      :port                        => :integer,
      :allow_editing               => :boolean,
      :allow_uploads               => :boolean,
      :base_path                   => :string,
      :case_insensitive_tag_lookup => :boolean,
      :critic_markup               => :boolean,
      :default_keybinding          => ['default', 'vim', 'emacs'],
      :display_metadata            => :boolean,
      :emoji                       => :boolean,
      :follow_renames              => :boolean,
      :global_tag_lookup           => :boolean,
      :h1_title                    => :boolean,
      :hyphened_tag_lookup         => :boolean,
      :index_page                  => :string,
      :math                        => [:mathjax, :katex],
      :mermaid                     => :boolean,
      :metadata                    => :mapping,
      :page_file_dir               => :string,
      :pagination_count            => :integer,
      :per_page_uploads            => :boolean,
      :redirects_enabled           => :boolean,
      :ref                         => :string,
      :repo_is_bare                => :boolean,
      :show_local_time             => :boolean,
      :sidebar                     => [:left, :right],
      :template_page               => :boolean,
      :title                       => :string,
      :universal_toc               => :boolean,
      :user_icons                  => ['gravatar', 'identicon', 'none']
    }

    # Options that can be used to run code on the server, or to inject code in
    # the pages of the wiki.
    UNSAFE_OPTIONS = [:adapter, :css, :filter_chain, :js, :load, :math_config,
                      :static, :static_assets_path, :template_dir]

    TYPES = {
      :boolean => ['a boolean', [TrueClass, FalseClass]],
      :integer => ['an integer', [Integer]],
      :mapping => ['a mapping', [Hash]],
      :string  => ['a string', [String]]
    }

    # The Array of String messages about options that have been ignored.
    attr_reader :warnings

    def self.yaml?(path)
      EXTENSIONS.include?(::File.extname(path).downcase)
    end

    # path - The String path to the YAML file.
    #
    # Raises Gollum::YAMLConfig::Error if the file can't be read, or if one of
    # the options has an invalid value.
    def initialize(path)
      @path     = path
      @warnings = []
      @values   = parse
    end

    # Returns a Hash with the options for the web server.
    def server_options
      options = {}
      options[:bind] = @values[:host] if @values.key?(:host)
      options[:port] = @values[:port] if @values.key?(:port)
      options
    end

    # Returns a Hash with the options for the wiki.
    def wiki_options
      @values.reject { |name, _| [:host, :port].include?(name) }
    end

    private

    def parse
      read.each_with_object({}) do |(key, value), values|
        name = key.to_s.to_sym
        if OPTIONS.key?(name)
          values[name] = validate(name, value)
        elsif UNSAFE_OPTIONS.include?(name)
          @warnings << "#{@path}: ignoring '#{name}', this option can't be set in a YAML file for security reasons."
        else
          @warnings << "#{@path}: ignoring unknown option '#{name}'."
        end
      end
    end

    def read
      contents = YAML.safe_load(::File.read(@path, :encoding => 'bom|utf-8')) || {}
      raise Error, "#{@path}: expected a list of 'option: value' lines." unless contents.is_a?(Hash)
      contents
    rescue SystemCallError, Psych::Exception => e
      raise Error, "could not load #{@path}: #{e.message}"
    end

    def validate(name, value)
      accepted = OPTIONS[name]
      if accepted.is_a?(Array)
        match = accepted.find { |candidate| candidate.to_s == value }
        raise Error, "#{@path}: '#{name}' should be one of: #{accepted.join(', ')}." if match.nil?
        match
      else
        description, classes = TYPES[accepted]
        raise Error, "#{@path}: '#{name}' should be #{description}." if classes.none? { |klass| value.is_a?(klass) }
        value
      end
    end
  end
end
