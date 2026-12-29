# ~*~ encoding: utf-8 ~*~

module Gollum
  # The settings of Gollum. Settings can be set via the command line interface
  # or the YAML config file.
  module Settings
    # The keys are the names of the settings, as used in the `wiki_options`.
    #
    # :type   - The accepted value: a type, or an Array of the possible values.
    # :switch - The arguments for OptionParser#on, for settings that can also be
    #           set on the command line.
    ALL = {
      :host => {
        :type   => :string,
        :switch => ['-h', '--host [HOST]', 'Specify the hostname or IP address to listen on. Default: \'0.0.0.0\'.']
      },
      :port => {
        :type   => :integer,
        :switch => ['-p', '--port [PORT]', 'Specify the port to bind Gollum with. Default: \'4567\'.']
      },
      :load => {
        :type   => :string,
        :switch => ['-l', '--load FILE', 'Load a Ruby file, for example to define custom macros. Can be used more than once.']
      },
      :ref => {
        :type   => :string,
        :switch => ['-r', '--ref [REF]', 'Specify the branch to serve. Default: \'master\'.']
      },
      :repo_is_bare => {
        :type   => :boolean,
        :switch => ['--bare', 'Declare \'<git-repo>\' to be bare.']
      },
      :adapter => {
        :type   => :string,
        :switch => ['-a', '--adapter [ADAPTER]', 'Launch Gollum using a specific git adapter. Default: \'rugged\'.']
      },
      :base_path => {
        :type   => :string,
        :switch => ['-b', '--base-path [PATH]', 'Specify the leading portion of all Gollum URLs (path info). Default: \'/\'.',
                    'Example: setting this to \'/wiki\' will make the wiki accessible under \'http://localhost:4567/wiki/\'.']
      },
      :page_file_dir => {
        :type   => :string,
        :switch => ['--page-file-dir [PATH]', 'Specify the subdirectory for all pages. Default: repository root.',
                    'Example: setting this to \'pages\' will make Gollum serve only pages at \'<git-repo>/pages/*\'.']
      },
      :static_assets_path => {
        :type   => :string,
        :switch => ['--assets [PATH]', 'Set the path to look for stylesheets and javascript. Only used if environment is production/staging. Default: ./public/assets']
      },
      :css => {
        :type   => :boolean,
        :switch => ['--css', 'Inject custom CSS into each page. The \'<wiki-root>/custom.css\' file is used (must be committed).']
      },
      :js => {
        :type   => :boolean,
        :switch => ['--js', 'Inject custom JavaScript into each page. The \'<wiki-root>/custom.js\' file is used (must be committed).']
      },
      :allow_editing => {
        :type   => :boolean,
        :switch => ['--no-edit', 'Disable the feature of editing pages.']
      },
      :allow_uploads => {
        :type   => :boolean,
        :switch => ['--allow-uploads [MODE]', [:dir, :page], 'Enable file uploads.',
                    'If set to \'dir\', Gollum will store all uploads in the \'<git-repo>/uploads/\' directory.',
                    'If set to \'page\', Gollum will store uploads per page in \'<git-repo>/uploads/[pagename]\'.']
      },
      :per_page_uploads => { :type => :boolean },
      :math => {
        :type   => [:mathjax, :katex],
        :switch => ['--math [RENDERER]', [:mathjax, :katex], 'Enable rendering of mathematical equations.',
                    'Valid renderers: mathjax, katex. Default: katex.']
      },
      :math_config => { :type => :string },
      :critic_markup => {
        :type   => :boolean,
        :switch => ['--critic-markup', 'Enable support for annotations using CriticMarkup.']
      },
      :h1_title => {
        :type   => :boolean,
        :switch => ['--h1-title', 'Use the first \'<h1>\' as page title.']
      },
      :display_metadata => {
        :type   => :boolean,
        :switch => ['--no-display-metadata', 'Do not render metadata tables in pages.']
      },
      :user_icons => {
        :type   => ['gravatar', 'identicon', 'none'],
        :switch => ['--user-icons [MODE]', [:gravatar, :identicon], 'Use specific user-icons for history view.',
                    'Can be set to \'gravatar\' or \'identicon\'. Default: standard avatar.']
      },
      :template_dir => {
        :type   => :string,
        :switch => ['--template-dir [PATH]', 'Specify custom mustache template directory. Only overrides templates that exist in this directory.']
      },
      :template_page => {
        :type   => :boolean,
        :switch => ['--template-page', 'Use _Template.{ext} as a template for new pages.']
      },
      :emoji => {
        :type   => :boolean,
        :switch => ['--emoji', 'Parse and interpret emoji tags (e.g. :heart:) except when the leading colon is backslashed (e.g. \\:heart:).']
      },
      :static => {
        :type   => :boolean,
        :switch => ['--development-assets', 'For development purposes only. Use local instead of packaged assets.']
      },
      :case_insensitive_tag_lookup => { :type => :boolean },
      :default_keybinding          => { :type => ['default', 'vim', 'emacs'] },
      :filter_chain                => { :type => :list },
      :follow_renames              => { :type => :boolean },
      :global_tag_lookup           => { :type => :boolean },
      :hyphened_tag_lookup         => { :type => :boolean },
      :index_page                  => { :type => :string },
      :mermaid                     => { :type => :boolean },
      :metadata                    => { :type => :mapping },
      :pagination_count            => { :type => :integer },
      :redirects_enabled           => { :type => :boolean },
      :show_local_time             => { :type => :boolean },
      :sidebar                     => { :type => [:left, :right] },
      :title                       => { :type => :string },
      :universal_toc               => { :type => :boolean }
    }

    def self.type(name)
      ALL.fetch(name)[:type]
    end

    # Returns the Array of arguments for OptionParser#on.
    def self.switch(name)
      ALL.fetch(name).fetch(:switch)
    end
  end
end
