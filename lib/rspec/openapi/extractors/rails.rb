# frozen_string_literal: true

# Extractor for rails
class << RSpec::OpenAPI::Extractors::Rails = Object.new
  INNERMOST_GROUP = /\([^()]*\)/.freeze
  DYNAMIC_SEGMENT = /[:*](\w+)/.freeze

  # @param [ActionDispatch::Request] request
  # @param [RSpec::Core::Example] example
  # @return [Hash]
  def request_attributes(request, example)
    # Reverse the destructive modification by Rails https://github.com/rails/rails/blob/v6.0.3.4/actionpack/lib/action_dispatch/journey/router.rb#L33-L41
    fixed_request = request.dup
    fixed_request.path_info = File.join(request.script_name, request.path_info) if request.script_name.present?

    route, path, left_out = find_rails_route(fixed_request)

    # find_rails_route yields nil, [route, nil] or [route, path, left_out]; a path
    # always comes with the route it was taken from.
    return RSpec::OpenAPI::Extractors::Rack.request_attributes(request, example) unless path

    attrs = SharedExtractor.attributes(example)
    # :controller and :action always exist. :format is added when routes is configured as such.
    # TODO: Use .except(:controller, :action, :format) when we drop support for Ruby 2.x
    raw_path_params = request.path_parameters
    raw_path_params = raw_path_params.slice(*(raw_path_params.keys - RSpec::OpenAPI.ignored_path_params - left_out))

    attrs.merge(
      path: path,
      path_params: raw_path_params,
      summary: attrs[:summary] || route.requirements[:action] || "#{request.method} #{path}",
      tags: attrs[:tags] || [route.requirements[:controller]&.classify].compact,
    )
  end

  # @param [RSpec::ExampleGroups::*] context
  def request_response(context)
    # Read @integration_session directly so user-defined let(:request)/let(:response)
    # don't shadow the real ActionDispatch objects we need for OpenAPI extraction.
    session = context.instance_variable_get(:@integration_session)
    return [session.request, session.response] if session

    [context.request, context.response]
  end

  private

  # @param [ActionDispatch::Request] request
  def find_rails_route(request, app: Rails.application, path_prefix: '')
    app.routes.router.recognize(request) do |route, _parameters|
      path, left_out = used_template(route, request)

      if route.app.matches?(request)
        if route.app.engine?
          route, path, left_out = find_rails_route(request, app: route.app.app, path_prefix: path)
          next if route.nil?
        end

        # Params are empty when it is Engine or Rack app.
        # In that case, we can't handle parameters in path.
        return [route, nil] if request.params.empty?

        return [route, path_prefix + path, left_out]
      end
    end

    nil
  end

  # OpenAPI has no optional path segment, and a path parameter needs a `{name}`
  # in the path. So the template is cut down to what this URL used: an optional
  # group the URL left out is dropped, and an ignored segment becomes its value.
  #
  # @return [Array(String, Array<Symbol>)] the template, and the dynamic segments dropped from it
  def used_template(route, request)
    template = route.path.spec.to_s.delete_suffix('(.:format)')
    match = route.path.match(request.path_info)
    return [template, []] unless match

    in_url = {}
    match.names.each_with_index { |name, index| in_url[name] = match[index + 1] }
    in_url.compact!

    left_out = []
    loop do
      resolved = template.gsub!(INNERMOST_GROUP) do |group|
        names = group.scan(DYNAMIC_SEGMENT).flatten
        next group[1..-2] if names.any? { |name| in_url.key?(name) }

        left_out.concat(names)
        ''
      end
      break unless resolved
    end

    ignored = RSpec::OpenAPI.ignored_path_params.map(&:to_s)
    template = template.gsub(DYNAMIC_SEGMENT) do |segment|
      name = Regexp.last_match(1)
      ignored.include?(name) ? in_url.fetch(name, segment) : segment
    end
    [template, left_out.map(&:to_sym)]
  end
end
