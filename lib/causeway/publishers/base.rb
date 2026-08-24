# frozen_string_literal: true

module Causeway
  module Publishers
    class Base
      def name
        raise NotImplementedError
      end

      # Returns { id:, url: } on success, { error: } on failure
      def post(text)
        raise NotImplementedError
      end
    end
  end
end
