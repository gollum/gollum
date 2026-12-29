# ~*~ encoding: utf-8 ~*~
require 'yaml'
require 'gollum/settings'

module Gollum
  # Reads Gollum options from a YAML file. The names of the options are the
  # same as the names of the `wiki_options` in a Ruby config file, with the
  # addition of `host` and `port`.
  #
  # A YAML config file may be committed to the wiki that it configures. For that
  # reason the options listed in DISALLOWED_OPTIONS are never read from it.
  class YAMLConfig
    class Error < StandardError; end

    EXTENSIONS   = ['.yml', '.yaml']
    DEFAULT_FILE = '.gollum.yml'

    # Options that can be used to run code on the server, or to inject code in
    # the pages of the wiki. All other settings can be set in a YAML file.
    DISALLOWED_OPTIONS = [:adapter, :css, :filter_chain, :js, :load, :math_config,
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
        if DISALLOWED_OPTIONS.include?(name)
          @warnings << "#{@path}: ignoring '#{name}', this option can't be set in a YAML file for security reasons."
        elsif Settings::ALL.key?(name)
          values[name] = validate(name, value)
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
      accepted = Settings.type(name)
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
