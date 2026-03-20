ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "ostruct"

module TestStubHelpers
  def with_stubbed_method(target, method_name, return_value = nil, implementation: nil)
    replacement = implementation || proc { |*| return_value }
    eigenclass = class << target; self; end
    method_defined = eigenclass.method_defined?(method_name) || eigenclass.private_method_defined?(method_name)
    original_method = target.method(method_name) if method_defined

    eigenclass.send(:define_method, method_name, &replacement)
    yield
  ensure
    if method_defined
      eigenclass.send(:define_method, method_name, original_method)
    else
      eigenclass.send(:remove_method, method_name)
    end
  end
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors, with: :threads)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    include TestStubHelpers
  end
end
