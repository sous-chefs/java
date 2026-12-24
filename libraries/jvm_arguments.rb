# frozen_string_literal: true

module Java
  module Cookbook
    module JvmArguments
      def self.render(options)
        raise ArgumentError, 'Expected at least one JVM option' if options.empty?

        options.map do |option|
          unless option.is_a?(String) && option.start_with?('-') && !option.match?(/[[:cntrl:]]/)
            raise ArgumentError, 'Each JVM option must start with a dash and contain no control characters'
          end

          escaped = option.gsub(/["\\]/) { |character| "\\#{character}" }
          "\"#{escaped}\"\n"
        end.join
      end
    end
  end
end
