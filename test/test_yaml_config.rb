# ~*~ encoding: utf-8 ~*~
require File.expand_path(File.join(File.dirname(__FILE__), 'helper'))
require 'gollum/yaml_config'
require 'json'
require 'open3'
require 'rbconfig'

context 'YAML config file' do
  setup do
    @dir = Dir.mktmpdir('gollum_yaml_config')
  end

  teardown do
    FileUtils.rm_rf(@dir)
  end

  def load_config(yaml)
    path = File.join(@dir, 'gollum.yml')
    File.write(path, yaml)
    Gollum::YAMLConfig.new(path)
  end

  test 'recognizes YAML files by their extension' do
    assert Gollum::YAMLConfig.yaml?('/wiki/.gollum.yml')
    assert Gollum::YAMLConfig.yaml?('gollum.yaml')
    refute Gollum::YAMLConfig.yaml?('config.rb')
    refute Gollum::YAMLConfig.yaml?('config')
  end

  test 'reads options for the server and for the wiki' do
    config = load_config(<<~YAML)
      host: 127.0.0.1
      port: 8080
      title: Zoë's wiki
      allow_editing: false
      math: mathjax
      sidebar: left
      default_keybinding: vim
      metadata:
        header_enum: decimal
    YAML

    assert_equal({ :bind => '127.0.0.1', :port => 8080 }, config.server_options)
    assert_equal({
      :title              => "Zoë's wiki",
      :allow_editing      => false,
      :math               => :mathjax,
      :sidebar            => :left,
      :default_keybinding => 'vim',
      :metadata           => { 'header_enum' => 'decimal' }
    }, config.wiki_options)
    assert_empty config.warnings
  end

  test 'accepts an empty file' do
    config = load_config("# nothing here yet\n")
    assert_empty config.server_options
    assert_empty config.wiki_options
  end

  test 'ignores unsafe options' do
    unsafe = Gollum::YAMLConfig::DISALLOWED_OPTIONS
    config = load_config(unsafe.map { |name| "#{name}: true\n" }.join + "emoji: true\n")

    assert_equal({ :emoji => true }, config.wiki_options)
    assert_equal unsafe.length, config.warnings.length
    assert_match(/ignoring 'css', .* for security reasons/, config.warnings.join("\n"))
  end

  test 'ignores unknown options' do
    config = load_config("emojis: true\n")
    assert_empty config.wiki_options
    assert_match(/unknown option 'emojis'/, config.warnings.first)
  end

  test 'rejects invalid values' do
    {
      "allow_editing: 'false'\n" => /'allow_editing' should be a boolean/,
      "port: http\n"             => /'port' should be an integer/,
      "math: latex\n"            => /'math' should be one of: mathjax, katex/,
      "- emoji\n"                => /expected a list of 'option: value' lines/,
      "title: 'unclosed\n"       => /could not load/,
      "title: !ruby/object:Object {}\n" => /could not load/
    }.each do |yaml, message|
      error = assert_raises(Gollum::YAMLConfig::Error) { load_config(yaml) }
      assert_match message, error.message
    end
  end

  test 'fails when the file does not exist' do
    assert_raises(Gollum::YAMLConfig::Error) { Gollum::YAMLConfig.new(File.join(@dir, 'missing.yml')) }
  end
end

context 'Config files on the command line' do
  # Starts bin/gollum in a separate process, but prints the options instead of
  # running the web server.
  RUN_GOLLUM = <<~RUBY
    require 'json'
    require 'gollum/app'
    def (Precious::App).run!(options)
      puts 'OPTIONS=' + JSON.generate(options.merge(wiki_options))
      puts 'LOADED_FILES=' + JSON.generate(loaded_files)
    end
    load ARGV.shift
  RUBY

  setup do
    @wiki = Dir.mktmpdir('gollum_wiki')
    @cwd  = Dir.mktmpdir('gollum_cwd')
  end

  teardown do
    FileUtils.rm_rf([@wiki, @cwd])
  end

  def gollum(*args)
    root = File.expand_path('..', File.dirname(__FILE__))
    @stdout, @stderr, @status = Open3.capture3(
      RbConfig.ruby, '-I', File.join(root, 'lib'), '-e', RUN_GOLLUM, File.join(root, 'bin', 'gollum'), *args,
      :chdir => @cwd
    )
    @loaded_files = JSON.parse(@stdout[/^LOADED_FILES=(.*)$/, 1] || '[]')
    json = @stdout[/^OPTIONS=(.*)$/, 1]
    json && JSON.parse(json, :symbolize_names => true)
  end

  test 'the command line overrides the YAML file, which overrides the defaults' do
    File.write(File.join(@cwd, 'wiki.yml'), <<~YAML)
      port: 8080
      allow_uploads: true
      per_page_uploads: true
      allow_editing: false
      ref: wiki
    YAML
    options = gollum('--config', 'wiki.yml', '--ref', 'docs', '--allow-uploads', 'dir', @wiki)

    assert_equal 8080, options[:port]
    assert_equal '0.0.0.0', options[:bind]
    assert_equal false, options[:allow_editing]
    assert_equal 'docs', options[:ref]
    assert_equal true, options[:allow_uploads]
    assert_equal false, options[:per_page_uploads]
    refute_match(/DEPRECATION/, @stderr)
  end

  test 'settings on the command line' do
    options = gollum('--host', 'localhost', '--port', '8080', '--ref', 'docs', '--bare', '--page-file-dir', 'pages',
      '--css', '--js', '--no-edit', '--critic-markup', '--h1-title', '--no-display-metadata', '--template-page',
      '--emoji', '--user-icons', 'gravatar', '--math', 'mathjax', @wiki)

    assert_equal({
      :bind             => 'localhost',
      :port             => 8080,
      :ref              => 'docs',
      :repo_is_bare     => true,
      :page_file_dir    => 'pages',
      :css              => true,
      :js               => true,
      :allow_editing    => false,
      :allow_uploads    => false,
      :critic_markup    => true,
      :h1_title         => true,
      :display_metadata => false,
      :template_page    => true,
      :emoji            => true,
      :user_icons       => 'gravatar',
      :math             => 'mathjax',
      :math_config      => 'math.config.js'
    }, options)
  end

  test '--config without a path loads .gollum.yml from the wiki and config.rb from the current directory' do
    File.write(File.join(@wiki, '.gollum.yml'), "title: From YAML\nemoji: true\ncss: true\n")
    File.write(File.join(@wiki, 'config.rb'), "raise 'should not be loaded'\n")
    File.write(File.join(@cwd, 'config.rb'), "Precious::App.set(:wiki_options, { title: 'From Ruby' })\n")
    options = gollum(@wiki, '--config')

    assert_equal 'From Ruby', options[:title]
    assert_equal true, options[:emoji]
    refute options.key?(:css)
    assert_match(/ignoring 'css'/, @stderr)
    assert_match(/Use of --config to load ruby config files is deprecated, use --load instead\./, @stderr)
  end

  test '--load loads Ruby files next to a YAML file' do
    File.write(File.join(@cwd, 'wiki.yml'), "h1_title: true\n")
    File.write(File.join(@cwd, 'one.rb'), "Precious::App.wiki_options[:one] = true\n")
    File.write(File.join(@cwd, 'two.rb'), "Precious::App.wiki_options[:two] = true\n")
    options = gollum('--config', 'wiki.yml', '--load', 'one.rb', '--load', File.join(@cwd, 'two.rb'), @wiki)

    assert_equal [true, true, true], options.values_at(:h1_title, :one, :two)
    refute_match(/DEPRECATION/, @stderr)
  end

  test 'blocks and warns about Ruby files that are loaded from the wiki' do
    FileUtils.mkdir_p(File.join(@wiki, 'docs'))
    ['one.rb', 'docs/two.rb', 'old.rb'].each { |file| File.write(File.join(@wiki, file), '') }
    File.write(File.join(@cwd, 'outside.rb'), '')
    File.symlink(File.join(@cwd, 'outside.rb'), File.join(@wiki, 'link.rb'))
    File.symlink(@wiki, File.join(@cwd, 'wiki'))

    gollum('--load', 'wiki/one', '--load', File.join(@wiki, 'docs/two.rb'), '--load', 'wiki/link.rb',
      '--config', 'wiki/old.rb', '--page-file-dir', 'docs', @wiki)
    assert_equal ['docs/two.rb', 'link.rb', 'old.rb', 'one.rb', 'two.rb'], @loaded_files.sort
    assert_match(/loaded from your wiki: .*old\.rb, .*one\.rb, .*two\.rb, .*link\.rb$/, @stderr)
    assert_match(/Place them in \.gitignore/, @stderr)

    gollum('--load', 'outside.rb', @wiki)
    assert_equal [], @loaded_files
    refute_match(/loaded from your wiki/, @stderr)
  end

  test 'stops when the YAML file is invalid' do
    File.write(File.join(@cwd, 'wiki.yml'), "allow_editing: maybe\n")

    assert_nil gollum('--config', 'wiki.yml', @wiki)
    refute @status.success?
    assert_match(/'allow_editing' should be a boolean/, @stderr)
  end
end
