# ~*~ encoding: utf-8 ~*~
require File.expand_path(File.join(File.dirname(__FILE__), 'helper'))

context "Precious::Views::Editing" do
  include Rack::Test::Methods

  setup do
    @path = cloned_testpath('examples/revert.git')
    Precious::App.set(:gollum_path, @path)
    Precious::App.set(:wiki_options, {allow_editing: true, allow_uploads: true})
    @wiki = Gollum::Wiki.new(@path)
  end

  teardown do
    Precious::App.set(:wiki_options, {allow_editing: true, allow_uploads: true})
    Precious::App.set(:loaded_files, [])
    FileUtils.rm_rf(@path)
  end

  test 'creating pages is not blocked' do
    post '/gollum/create',
      content: 'abc',
      format: 'markdown',
      message: 'def',
      page: 'D'

    assert_equal last_response.status, 303

    refute_nil @wiki.page('D')
  end

  test 'creating pages is blocked' do
    Precious::App.set(:wiki_options, {allow_editing: false, allow_uploads: false})

    post '/gollum/create',
      content: 'abc',
      format: 'markdown',
      message: 'def',
      page: 'D'

    assert last_response.body.include? 'Forbidden. This wiki is set to no-edit mode.'

    refute last_response.ok?

    assert_nil @wiki.page('D')
  end

  test ".redirects.gollum file should not be accessible" do
    get '/.redirects.gollum'
    assert_match /Accessing this resource is not allowed/, last_response.body
  end

  test ".redirects.gollum file should not be editable" do
    get '/gollum/edit/.redirects.gollum'
    assert_match /Changing this resource is not allowed/, last_response.body
  end

  test "config files should not be accessible" do
    commit_file('.gollum.yml', 'title: secret')
    sha = commit_file('config.rb', '# secret')

    ['.gollum.yml', 'config.rb'].each do |file|
      ["/#{file}", "/#{file}?raw", "/#{file}/#{sha}", "/A/../#{file}", "/#{file.sub('.', '%2e')}", "/#{file.upcase}"].each do |url|
        get url
        assert_equal 403, last_response.status, url
        assert_match /Accessing this resource is not allowed/, last_response.body
        refute_match /secret/, last_response.body
      end
    end

    get "/gollum/commit/#{sha}"
    assert last_response.ok?
    refute_match /secret/, last_response.body

    get '/gollum/search?q=secret'
    assert last_response.ok?
    refute_match /config\.rb/, last_response.body
  end

  test "config files should not be editable" do
    ['.redirects.gollum', '.gollum.yml', 'config.rb', 'custom.css', 'custom.js', 'math.config.js'].each do |file|
      sha = commit_file(file, 'original')

      ['edit', 'create'].each do |action|
        get "/gollum/#{action}/#{file}"
        assert_equal 403, last_response.status, "GET #{action} #{file}"
      end
      ["edit/#{file}", "create/#{file}", "delete/#{file}", "delete/A/../#{file}", "delete//#{file}",
       "rename/#{file}", "revert/#{file}/#{sha}/#{sha}"].each do |action|
        post "/gollum/#{action}"
        assert_equal 403, last_response.status, "POST #{action}"
        assert_match /Changing this resource is not allowed/, last_response.body
      end

      assert_equal 'original', Gollum::Wiki.new(@path).file(file).raw_data
    end
  end

  test "Ruby files that were loaded from the wiki should not be accessible or editable" do
    sha = commit_file('lib/Macros.rb', '# secret')
    get '/lib/Macros.rb'
    assert last_response.ok?

    Precious::App.set(:loaded_files, ['lib/Macros.rb'])
    ['/lib/Macros.rb', "/lib/Macros.rb/#{sha}", '/A/../lib//macros.rb'].each do |url|
      get url
      assert_equal 403, last_response.status, url
    end
    ['edit/lib/Macros.rb', 'delete/lib/Macros.rb', 'rename/lib/Macros.rb', "revert/lib/Macros.rb/#{sha}/#{sha}"].each do |action|
      post "/gollum/#{action}"
      assert_equal 403, last_response.status, "POST #{action}"
    end

    get "/gollum/commit/#{sha}"
    assert last_response.ok?
    refute_match /secret/, last_response.body

    get '/gollum/search?q=secret'
    assert last_response.ok?
    refute_match /Macros\.rb/, last_response.body

    get '/Macros.rb'
    refute_equal 403, last_response.status
  end

  test "custom.css is accessible, and files with the name of a config file in a subdirectory are not blocked" do
    commit_file('docs/config.rb', '# example')

    get '/custom.css'
    assert last_response.ok?

    get '/docs/config.rb'
    assert_equal '# example', last_response.body

    post '/gollum/delete/docs/config.rb'
    assert last_response.ok?
    assert_nil Gollum::Wiki.new(@path).file('docs/config.rb')
  end

  test "frontend links for editing are not blocked" do
    get '/A'

    assert last_response.body.include? "Delete this Page"
    assert last_response.body.include? "New"
    assert last_response.body.include? "<span>Upload</span>"
    assert last_response.body.include? "Rename"
    assert last_response.body.include? "Edit"

    get '/gollum/overview'

    assert last_response.body.include? "New"

    get '/gollum/history/A'

    refute last_response.body.include? "Edit"

    get '/gollum/compare/A/fc665395..b26b791c'

    refute last_response.body.include? "Edit Page"

    assert last_response.body.include? "Revert Changes"
  end

  test "frontend links for editing blocked" do
    Precious::App.set(:wiki_options, {allow_editing: false, allow_uploads: false})

    get '/A'

    refute last_response.body.include? "Delete this Page"
    refute last_response.body.include? "<span>Upload</span>"
    refute last_response.body.include? "Rename"
    refute last_response.body.include? "Edit"
    refute last_response.body.include? "New"

    get '/gollum/overview'

    refute last_response.body.include? "New"

    get '/gollum/history/A'

    refute last_response.body.include? "Edit"

    get '/gollum/compare/A/fc665395..b26b791c'

    refute last_response.body.include? "Edit Page"
    refute last_response.body.include? "Revert Changes"
  end

  # Returns the SHA of the commit.
  def commit_file(path, contents)
    committer = Gollum::Committer.new(@wiki, message: "Add #{path}")
    committer.index.add(path, contents)
    committer.after_commit { committer.update_working_dir(path) }
    committer.commit
  end

  def app
    Precious::App
  end
end
