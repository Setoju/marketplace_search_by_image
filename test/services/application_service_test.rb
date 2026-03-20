require "test_helper"

class ApplicationServiceTest < ActiveSupport::TestCase
  class EchoService < ApplicationService
    def initialize(value:)
      @value = value
    end

    def call
      @value
    end
  end

  test ".call delegates to instance #call" do
    assert_equal "ok", EchoService.call(value: "ok")
  end
end
