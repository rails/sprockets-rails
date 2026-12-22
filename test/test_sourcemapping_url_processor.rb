require 'logger'
require 'minitest/autorun'
require 'sprockets/railtie'

Minitest::Test = MiniTest::Unit::TestCase unless defined?(Minitest::Test)
class TestSourceMappingUrlProcessor < Minitest::Test
  def setup
    @env = Sprockets::Environment.new
  end

  def test_successful
    @env.context_class.class_eval do
      def resolve(path, **kargs)
        "/assets/mapped.js.map"
      end

      def asset_path(path, options = {})
        "/assets/mapped-HEXGOESHERE.js.map"
      end
    end

    input = { environment: @env, data: "var mapped;\n//# sourceMappingURL=mapped.js.map", name: 'mapped', filename: 'mapped.js', metadata: {} }
    output = Sprockets::Rails::SourcemappingUrlProcessor.call(input)
    assert_equal({ data: "var mapped;\n//# sourceMappingURL=/assets/mapped-HEXGOESHERE.js.map\n//!\n" }, output)
  end

  def test_resolving_erroneously_without_map_extension
    @env.context_class.class_eval do
      def resolve(path, **kargs)
        "/assets/mapped.js"
      end
    end

    input = { environment: @env, data: "var mapped;\n//# sourceMappingURL=mapped.js.map", name: 'mapped', filename: 'mapped.js', metadata: {} }
    output = Sprockets::Rails::SourcemappingUrlProcessor.call(input)
    assert_equal({ data: "var mapped;\n" }, output)
  end

  def test_missing
    @env.context_class.class_eval do
      def resolve(path, **kargs)
        raise Sprockets::FileNotFound
      end
    end

    input = { environment: @env, data: "var mapped;\n//# sourceMappingURL=mappedNOT.js.map", name: 'mapped', filename: 'mapped.js', metadata: {} }
    output = Sprockets::Rails::SourcemappingUrlProcessor.call(input)
    assert_equal({ data: "var mapped;\n" }, output)
  end

  def test_ignores_inline_data_uri_source_maps
    @env.context_class.class_eval do
      def resolve(path, **kargs)
        raise "Unexpected resolve of #{path}"
      end
    end

    data = "var mapped;\n//# sourceMappingURL=data:application/json;charset=utf-8,{\"sources\":[\"mapped.js.map\"]}"
    input = { environment: @env, data: data, name: 'mapped', filename: 'mapped.js', metadata: {} }
    output = Sprockets::Rails::SourcemappingUrlProcessor.call(input)
    assert_equal({ data: data }, output)
  end

  def test_ignores_dot_map_in_source_url_after_inline_source_map
    @env.context_class.class_eval do
      def resolve(path, **kargs)
        raise "Unexpected resolve of #{path}"
      end
    end

    data = %q{var mapped = "//# sourceMappingURL=data:application/json;base64,AAAA\n//# sourceURL=webpack-internal:///node_modules/core-js/modules/es6.array.map.js\n";}
    input = { environment: @env, data: data, name: 'mapped', filename: 'mapped.js', metadata: {} }
    output = Sprockets::Rails::SourcemappingUrlProcessor.call(input)
    assert_equal({ data: data }, output)
  end
end
