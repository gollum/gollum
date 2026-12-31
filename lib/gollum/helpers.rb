# ~*~ encoding: utf-8 ~*~
require 'gemojione'

module Precious
  module FileHelpers
    # Files in the root of the wiki that can't be read or changed in the web interface.
    HIDDEN_FILES    = ['.redirects.gollum', '.gollum.yml', 'config.rb']
    # Files in the root of the wiki that can be read, but not changed.
    READ_ONLY_FILES = ['custom.css', 'custom.js', 'math.config.css', 'math.config.js']

    # Finds out where a file on disk is located in the wiki.
    #
    # file          - The String path to the file.
    # wiki_path     - The String path to the wiki.
    # page_file_dir - The String directory in the wiki that contains the pages, if any.
    #
    # Returns an Array with the path from the root of the wiki, and the path from the
    # page_file_dir if the file is in there. Empty if the file is not in the wiki.
    def self.paths_in_wiki(file, wiki_path, page_file_dir = nil)
      root = ::File.realpath(wiki_path)
      # A file in the wiki can be a symlink to a file elsewhere, and the other way around.
      locations = [::File.join(::File.realpath(::File.dirname(file)), ::File.basename(file)), ::File.realpath(file)]
      paths = locations.uniq.filter_map { |location| location.delete_prefix("#{root}/") if location.start_with?("#{root}/") }

      page_file_dir = Pathname.new("/#{page_file_dir}").cleanpath.to_s.delete_prefix('/')
      unless page_file_dir.empty?
        paths += paths.filter_map { |path| path.delete_prefix("#{page_file_dir}/") if path.start_with?("#{page_file_dir}/") }
      end
      paths
    end

    def hidden_file?(path)
      path = path_from_root(path)
      HIDDEN_FILES.include?(path) || Precious::App.loaded_files.any? { |file| path_from_root(file) == path }
    end

    def read_only_file?(path)
      hidden_file?(path) || READ_ONLY_FILES.include?(path_from_root(path))
    end

    private

    # Sanitizes a given path, so that it can be compared with the lists above.
    #
    # @example
    #   Given:   "docs/..//Config.rb"
    #   Returns: "config.rb"
    def path_from_root(path)
      Pathname.new("/#{path}").cleanpath.to_s.sub(%r{\A/+}, '').downcase
    end
  end

  module Helpers
    include FileHelpers

    EMOJI_PATHNAME = Pathname.new(Gemojione.images_path).freeze

    def find_per_page_upload_subdir(referer, host_with_port, base_path)
      base = base_path ? remove_leading_and_trailing_slashes(base_path) : ''
      dir = referer.match(/^https?:\/\/#{host_with_port}\/#{base}\/?(.*)/)[1]
      
      # remove gollum/* subpath if necessary
      dir.sub!(/^gollum\/[-\w]+\//, '')
      # remove file extension
      dir.sub!(/#{::File.extname(dir)}$/, '')
      # revert escaped whitespaces
      dir.gsub!(/%20/, ' ')
      
      return ::File.join('uploads', dir)
    end

    def sanitize_empty_params(param)
      [nil, ''].include?(param) ? nil : param
    end

    def strip_page_name(name)
      # Check if name already has a format extension, and if so, strip it.
      Gollum::Page.valid_extension?(name) ? Gollum::Page.strip_filename(name) : name
    end
    
    def remove_leading_and_trailing_slashes(str)
      str.sub(%r{^(/+)}, '').sub(%r{/+$}, '')
    end
    
    # https://stackoverflow.com/questions/65423458/ruby-2-7-says-uri-escape-is-obsolete-what-replaces-it/65462786#65462786
    # Encode URI while leaving slashes intact
    def encodeURI(uri)
      encodeURIComponent(uri).gsub('%2F', '/')
    end

    # Remove all slashes from the start of string.
    # Remove all double slashes
    def clean_url(url)
      return url if url.nil?
      url.gsub('%2F', '/').gsub(%r{/{2,}}, '/').gsub(%r{^/}, '')
    end

    def forbid(msg = "Forbidden. This wiki is set to no-edit mode.")
      @message = msg
      status 403
      halt mustache :error
    end

    def not_found(msg = nil)
      @message = msg || "The requested page does not exist."
      status 404
      return mustache :error
    end
    
    def not_found_proc
      not_found_msg = 'Not found.'
      Proc.new {[404, {'Content-Type' => 'text/html', 'Content-Length' => not_found_msg.length.to_s}, [not_found_msg]]}
    end
    
    def emoji(name)
      if emoji = Gemojione.index.find_by_name(name)
        IO.read(EMOJI_PATHNAME.join("#{emoji['unicode'].downcase}.png"))
      else
        fail ArgumentError, "emoji `#{name}' not found"
      end
    end
  end
end
