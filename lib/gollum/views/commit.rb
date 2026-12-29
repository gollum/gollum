require_relative 'compare.rb'

module Precious
  module Views
    class Commit < Compare

      attr_reader :version

      def title
        "Changes in #{@version[0..6]}: #{message}"
      end

      def author
        @commit.author.name
      end

      def authored_date
        @commit.authored_date
      end
      
      def datetime
        authored_date.utc.iso8601
      end

      def message
        @commit.message
      end

      def files
        files = @diff.force_encoding(Encoding::UTF_8).scan(%r{
          ^diff\ --git\         # diff start
          .+?                   # diff body
          (?=^diff\ --git|\Z)   # scan until next diff or string
        }sxmu)

        files.map do |diff|
          match = diff.match(%r{^diff --git (")?[ab]/(.+)(?(1)") (")?[ab]/(.+)(?(3)")})
          path = match[2]
          path = match[4] if path.nil?
          path = unquote_path(path) if match[1]

          {
            path: path,
            lines: lines(diff)
          }
        end
      end

      private

      ESCAPED_CHARS = {
        'a' => "\a", 'b' => "\b", 't' => "\t", 'n' => "\n", 'v' => "\v", 'f' => "\f", 'r' => "\r"
      }.freeze

      # Git quotes paths with special or non-ASCII characters in the diff header, escaping their bytes.
      def unquote_path(path)
        unquoted = path.b.gsub(/\\([0-7]{3}|.)/n) do
          escaped = $1
          escaped.length == 3 ? escaped.oct.chr : ESCAPED_CHARS.fetch(escaped, escaped)
        end
        unquoted.force_encoding(Encoding::UTF_8).scrub
      end
    end
  end
end
