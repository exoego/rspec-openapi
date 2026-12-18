# frozen_string_literal: true

# Records like the ones the RSpec and Minitest hooks collect from the request
# specs of a JSON API: CRUD endpoints over a few resources, with lists, nested
# objects, nullable fields, error responses and several examples per endpoint.
# The data is fixed, so every run builds the same documents.
module Fixtures
  RESOURCES = ['users', 'posts', 'comments', 'orders', 'products', 'invoices', 'teams', 'projects'].freeze
  READ_ONLY_KEYS = ['id', 'created_at', 'updated_at'].freeze
  READ_ONLY = ->(key) { READ_ONLY_KEYS.include?(key) }
  FORMATS = ->(key) { key.end_with?('_at') ? 'date-time' : nil }

  class << self
    def records
      @records ||= RESOURCES.flat_map { |resource| resource_records(resource) }.freeze
    end

    private

    def resource_records(resource)
      tag = resource.capitalize.delete_suffix('s')
      collection = "/v1/#{resource}"
      member = "#{collection}/:id"
      [
        record(resource, tag, 'GET', collection, 'index', 'returns a page', 200,
               query_params: { 'page' => '2', 'per_page' => Bodies::ITEMS_PER_PAGE.to_s, 'sort' => '-created_at' },
               response_body: Bodies.page(resource),),
        record(resource, tag, 'GET', collection, 'index', 'filters by status', 200,
               query_params: { 'status' => 'active', 'tags' => ['new', 'sale'] },
               response_body: Bodies.page(resource, size: 3),),
        record(resource, tag, 'GET', member, 'show', 'returns the item', 200,
               path_params: { id: '1' }, response_body: Bodies.item(resource, 1),),
        record(resource, tag, 'GET', member, 'show', 'returns not found', 404,
               path_params: { id: '0' }, response_body: Bodies.error('not_found'),),
        record(resource, tag, 'POST', collection, 'create', 'creates an item', 201,
               request_params: Bodies.payload(resource), response_body: Bodies.item(resource, 7),),
        record(resource, tag, 'POST', collection, 'create', 'rejects an invalid item', 422,
               request_params: Bodies.payload(resource).merge('name' => ''), response_body: Bodies.error('invalid'),),
        record(resource, tag, 'PATCH', member, 'update', 'updates an item', 200,
               path_params: { id: '1' }, request_params: { 'name' => 'renamed', 'status' => 'archived' },
               response_body: Bodies.item(resource, 1),),
        record(resource, tag, 'DELETE', member, 'destroy', 'deletes an item', 204,
               path_params: { id: '1' }, response_body: nil, response_content_type: nil,),
      ]
    end

    def record(resource, tag, http_method, path, action, description, status, # rubocop:disable Metrics/ParameterLists
               path_params: {}, query_params: {}, request_params: {}, response_body: nil,
               response_content_type: 'application/json')
      RSpec::OpenAPI::Record.new(
        title: 'Benchmark API',
        http_method: http_method,
        path: path,
        path_params: path_params,
        query_params: query_params,
        request_params: request_params,
        required_request_params: [],
        request_content_type: request_params.empty? ? nil : 'application/json',
        request_headers: [['Authorization', 'Bearer token']],
        summary: "#{resource} ##{action}",
        tags: [tag],
        formats: FORMATS,
        response_read_only: READ_ONLY,
        request_read_only: READ_ONLY,
        description: description,
        example_key: description.tr(' ', '_'),
        example_name: description,
        example_enabled: true,
        request_example_mode: :single,
        response_example_mode: :single,
        status: status,
        response_body: response_body,
        response_headers: [['X-Request-Id', 'b3c1e0d2']],
        response_content_type: response_content_type,
      ).freeze
    end
  end

  # JSON bodies, with the string keys a parsed body has.
  module Bodies
    ITEMS_PER_PAGE = 10

    module_function

    def page(resource, size: ITEMS_PER_PAGE)
      {
        'data' => Array.new(size) { |index| item(resource, index + 1) },
        'meta' => { 'page' => 2, 'per_page' => size, 'total' => 125, 'next_cursor' => nil },
      }
    end

    def item(resource, id)
      {
        'id' => id,
        'name' => "#{resource} #{id}",
        'status' => id.even? ? 'active' : 'archived',
        'score' => id * 1.5,
        'published' => id.odd?,
        'description' => (id % 3).zero? ? nil : 'Lorem ipsum dolor sit amet',
        'tags' => ['new', 'sale'].first(id % 3),
        'owner' => { 'id' => id + 100, 'name' => 'Alice', 'email' => 'alice@example.com', 'avatar_url' => nil },
        'line_items' => Array.new(2) do |index|
          { 'sku' => "SKU-#{id}-#{index}", 'quantity' => index + 1, 'price' => 9.99, 'discount' => nil }
        end,
        'settings' => { 'notifications' => { 'email' => true, 'push' => false }, 'locale' => 'en' },
        'created_at' => '2024-01-01T00:00:00Z',
        'updated_at' => '2024-01-02T00:00:00Z',
      }
    end

    def payload(resource)
      {
        'name' => "new #{resource}",
        'status' => 'active',
        'tags' => ['new'],
        'owner_id' => 101,
        'settings' => { 'notifications' => { 'email' => true, 'push' => true }, 'locale' => 'fr' },
        'line_items' => [{ 'sku' => 'SKU-1', 'quantity' => 2 }],
      }
    end

    def error(code)
      { 'error' => { 'code' => code, 'message' => 'Something went wrong', 'details' => [{ 'field' => 'name' }] } }
    end
  end
end
