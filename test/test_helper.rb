# frozen_string_literal: true
require 'test/unit'

class StubEmbedder
  VECTOR_SIZE = 768

  attr_reader :last_input

  def embed(text)
    @last_input = text
    Array.new(VECTOR_SIZE, 0.0)
  end
end
