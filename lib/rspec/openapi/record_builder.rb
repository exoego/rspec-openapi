# frozen_string_literal: true

require 'logger'
require 'action_dispatch'
require 'rspec/openapi/record'

class << RSpec::OpenAPI::RecordBuilder = Object.new
  # @param [RSpec::ExampleGroups::*] context
  # @param [RSpec::Core::Example] example
  # @return [RSpec::OpenAPI::Record,nil]
  def build(context, example:, extractor:)
    request, response = select_request_response(context, example, extractor)
    return if request.nil?
    return unless request_dispatched?(request)

    attributes = extractor.request_attributes(request, example)
    return if RSpec::OpenAPI.ignored_paths.any? { |ignored_path| attributes[:path].match?(ignored_path) }

    title = RSpec::OpenAPI.title.then { |t| t.is_a?(Proc) ? t.call(example) : t }
    build_record(title, request, response, attributes)
  end

  private

  def request_dispatched?(request)
    !request.path.to_s.empty?
  end

  def select_request_response(context, example, extractor)
    pattern = RSpec::OpenAPI::ExchangeRecorder.pattern_for(example)
    return extractor.request_response(context) unless pattern

    RSpec::OpenAPI::ExchangeRecorder.fetch(pattern) do |request|
      attributes = extractor.request_attributes(request, example)
      RSpec::OpenAPI::SchemaBuilder.path_key(attributes[:path], attributes[:path_params])
    end
  end

  def build_record(title, request, response, attributes)
    request_headers, response_headers = extract_headers(request, response)
    RSpec::OpenAPI::Record.new(
      title: title,
      http_method: request.method,
      query_params: request.query_parameters,
      request_params: raw_request_params(request),
      request_content_type: request.media_type,
      request_headers: request_headers,
      status: response.status,
      response_body: safe_parse_body(response, response.media_type),
      response_headers: response_headers,
      response_content_type: response.media_type,
      response_content_disposition: response.header['Content-Disposition'],
      example_enabled: RSpec::OpenAPI.enable_example,
      **attributes,
    ).freeze
  end

  def safe_parse_body(response, media_type)
    # Use raw body, because Nokogiri-parsed HTML are modified (new lines injection, meta injection, and so on) :(
    return response.body if media_type == 'text/html'
    # Keep streaming bodies raw so they can be split per item (see StreamParser).
    return response.body if RSpec::OpenAPI.sequential_media_type?(media_type)

    response.parsed_body
  rescue JSON::ParserError
    nil
  end

  def extract_headers(request, response)
    request_headers = RSpec::OpenAPI.request_headers.each_with_object([]) do |header, headers_arr|
      header_key = header.gsub('-', '_').upcase.to_sym

      header_value = request.get_header(['HTTP', header_key].join('_')) ||
                     request.get_header(header_key) ||
                     request.get_header(header_key.to_s)
      headers_arr << [header, header_value] if header_value
    end
    response_headers = RSpec::OpenAPI.response_headers.each_with_object([]) do |header, headers_arr|
      header_key = header
      header_value = response.headers[header_key]
      headers_arr << [header_key, header_value] if header_value
    end
    [request_headers, response_headers]
  end

  # workaround to get real request parameters
  # because ActionController::ParamsWrapper overwrites request_parameters
  def raw_request_params(request)
    original = request.delete_header('action_dispatch.request.request_parameters')
    unwrap_json_root(request.request_parameters)
  ensure
    request.set_header('action_dispatch.request.request_parameters', original)
  end

  # Rails' default JSON parser wraps a body that isn't a Hash - a top-level array,
  # string, number, and so on - as `{ _json: <body> }`, so `request_parameters`
  # stops reflecting what the client actually sent.
  # See ActionDispatch::Http::Parameters::DEFAULT_PARSERS
  def unwrap_json_root(params)
    return params unless params.is_a?(Hash) && params.size == 1

    key, value = params.first
    key.to_s == '_json' ? value : params
  end
end
