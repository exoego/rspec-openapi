# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'schema builder spec' do
  def path_items_schema(paths)
    record = RSpec::OpenAPI::Record.new(
      http_method: 'GET', path: '/nodes', path_params: {}, query_params: {}, request_headers: [],
      status: 200, response_body: { nodes: paths.map { |path| { path: path } } }, response_headers: [],
      response_content_type: 'application/json', response_example_mode: :none,
    )
    schema = RSpec::OpenAPI::SchemaBuilder.build(record)
    schema.dig(:paths, :'/nodes', :get, :responses, :'200', :content, :'application/json', :schema,
               :properties, :nodes, :items, :properties, :path, :items,)
  end

  describe 'additionalProperties on objects merged across sibling array items' do
    def meta_schema(additional_properties)
      record = RSpec::OpenAPI::Record.new(
        http_method: 'GET', path: '/products', path_params: {}, query_params: {}, request_headers: [],
        status: 200, response_body: { products: [{ meta: { a: 1 } }, { meta: { b: 'x' } }] }, response_headers: [],
        response_content_type: 'application/json', response_example_mode: :none,
        response_additional_properties: additional_properties,
      )
      schema = RSpec::OpenAPI::SchemaBuilder.build(record)
      schema.dig(:paths, :'/products', :get, :responses, :'200', :content, :'application/json', :schema,
                 :properties, :products, :items, :properties, :meta,)
    end

    it 'keeps a boolean additionalProperties on the merged object' do
      expect(meta_schema({ 'products.meta' => false })).to eq(
        type: 'object',
        properties: { a: { type: 'integer', nullable: true }, b: { type: 'string', nullable: true } },
        required: [],
        additionalProperties: false,
      )
    end

    it 'keeps a dictionary schema without inventing empty properties' do
      expect(meta_schema({ 'products.meta' => { type: 'string' } }))
        .to eq(type: 'object', additionalProperties: { type: 'string' })
    end
  end

  describe 'arrays merged across sibling items' do
    it 'keeps the type first when a nullable array merges across siblings' do
      rows = [{ list: [{ c: [1] }, { c: nil }] }, { list: [{ c: [2] }, { c: nil }] }]
      record = RSpec::OpenAPI::Record.new(
        http_method: 'GET', path: '/products', path_params: {}, query_params: {}, request_headers: [],
        status: 200, response_headers: [], response_content_type: 'application/json',
        response_example_mode: :none, response_body: { rows: rows },
      )
      c = RSpec::OpenAPI::SchemaBuilder.build(record).dig(
        :paths, :'/products', :get, :responses, :'200', :content, :'application/json', :schema,
        :properties, :rows, :items, :properties, :list, :items, :properties, :c,
      )

      expect(c.keys).to eq([:type, :items, :nullable])
    end
  end

  describe 'enum on an array of scalars' do
    def build(**attributes)
      record = RSpec::OpenAPI::Record.new(
        http_method: 'GET', path: '/products', path_params: {}, query_params: {}, request_headers: [],
        status: 200, response_body: {}, response_headers: [], required_request_params: [],
        response_content_type: 'application/json', response_example_mode: :none, **attributes,
      )
      RSpec::OpenAPI::SchemaBuilder.build(record).dig(:paths, :'/products', :get)
    end

    it 'puts a request enum on the items of an array query param, not on the array' do
      operation = build(query_params: { 'sort' => ['-name'] }, request_enum: { 'sort' => ['name', '-name'] })

      expect(operation[:parameters].first[:schema])
        .to eq(type: 'array', items: { type: 'string', enum: ['name', '-name'] })
    end

    it 'puts a response enum on the items of an array property, not on the array' do
      operation = build(response_body: { tags: ['new'] }, response_enum: { 'tags' => ['new', 'sale'] })

      expect(operation.dig(:responses, :'200', :content, :'application/json', :schema, :properties, :tags))
        .to eq(type: 'array', items: { type: 'string', enum: ['new', 'sale'] })
    end
  end

  describe 'numeric query params' do
    def parameters(query_params)
      record = RSpec::OpenAPI::Record.new(
        http_method: 'GET', path: '/products', path_params: {}, query_params: query_params, request_headers: [],
        status: 200, response_body: {}, response_headers: [], required_request_params: [],
        response_content_type: 'application/json', response_example_mode: :none, example_enabled: true,
      )
      RSpec::OpenAPI::SchemaBuilder.build(record).dig(:paths, :'/products', :get, :parameters)
    end

    it 'reads a leading zero as a decimal integer, not an octal one' do
      expect(parameters({ 'page' => '010' }).first.slice(:schema, :example))
        .to eq(schema: { type: 'integer' }, example: 10)
    end

    it 'keeps a hexadecimal or binary literal as a string' do
      expect(parameters({ 'code' => '0x1A', 'flags' => '0b11' }).map { |param| param.slice(:schema, :example) })
        .to eq([{ schema: { type: 'string' }, example: '0x1A' }, { schema: { type: 'string' }, example: '0b11' }])
    end
  end

  describe 'enum on a null' do
    def response_schema(response_body, response_enum)
      record = RSpec::OpenAPI::Record.new(
        http_method: 'GET', path: '/products', path_params: {}, query_params: {}, request_headers: [],
        status: 200, response_body: response_body, response_headers: [], required_request_params: [],
        response_content_type: 'application/json', response_example_mode: :none, response_enum: response_enum,
      )
      RSpec::OpenAPI::SchemaBuilder.build(record).dig(
        :paths, :'/products', :get, :responses, :'200', :content, :'application/json', :schema, :properties,
      )
    end

    it 'keeps the declared enum when the property is null' do
      expect(response_schema({ color: nil }, { 'color' => ['success', 'error'] })[:color])
        .to eq(nullable: true, enum: ['success', 'error'])
    end

    it 'keeps the declared enum when every array item records null' do
      schema = response_schema({ items: [{ color: nil }, { color: nil }] }, { 'items.color' => ['success', 'error'] })

      expect(schema.dig(:items, :items, :properties, :color)).to eq(nullable: true, enum: ['success', 'error'])
    end

    it 'takes the enum of the string an array item records beside a null' do
      schema = response_schema({ items: [{ color: nil }, { color: 'error' }] },
                               { 'items.color' => ['success', 'error'] })

      expect(schema.dig(:items, :items, :properties, :color))
        .to eq(type: 'string', enum: ['success', 'error'], nullable: true)
    end
  end

  describe 'arrays merged across sibling array items when one already has a oneOf' do
    it 'keeps the oneOf instead of taking the first variation' do
      expect(path_items_schema([['user', 'details'], ['billing', true]]))
        .to eq(oneOf: [{ type: 'boolean' }, { type: 'string' }])
    end

    it 'widens integer alternatives when a number alternative is present' do
      expect(path_items_schema([[1, 'x'], [2.5]]))
        .to eq(oneOf: [{ type: 'number', format: 'float' }, { type: 'string' }])
    end

    it 'keeps nullable when a merged variation is nullable' do
      expect(path_items_schema([['user', nil], ['billing', true]]))
        .to eq(oneOf: [{ type: 'boolean' }, { type: 'string' }], nullable: true)
    end

    it 'keeps nullable carried only by an integer variation that a number widens away' do
      expect(path_items_schema([[1, nil], [2.5], ['a', true]]))
        .to eq(oneOf: [{ type: 'boolean' }, { type: 'number', format: 'float' }, { type: 'string' }], nullable: true)
    end

    it 'merges object alternatives into one' do
      expect(path_items_schema([[{ a: 1 }, true], [{ b: 'x' }]])).to eq(
        oneOf: [
          { type: 'boolean' },
          {
            type: 'object',
            properties: { a: { type: 'integer', nullable: true }, b: { type: 'string', nullable: true } },
            required: [],
          },
        ],
      )
    end

    it 'merges array alternatives into one so a recorded array matches exactly one' do
      expect(path_items_schema([[[1], true], [[2.5]]]))
        .to eq(oneOf: [{ type: 'array', items: { type: 'number', format: 'float' } }, { type: 'boolean' }])
    end

    it 'keeps nullable on the items of merged array alternatives' do
      expect(path_items_schema([[[1, nil], true], [['s']]])).to eq(
        oneOf: [
          { type: 'array', items: { oneOf: [{ type: 'integer' }, { type: 'string' }], nullable: true } },
          { type: 'boolean' },
        ],
      )
    end

    it 'merges an existing oneOf property across sibling objects without overlapping alternatives' do
      expect(path_items_schema([[{ v: 1 }, { v: 'a' }], [{ v: 2.5 }]]).dig(:properties, :v))
        .to eq(oneOf: [{ type: 'number', format: 'float' }, { type: 'string' }])
    end
  end

  describe 'nullable scalar arrays merged across sibling array items' do
    it 'keeps nullable when a number widens away the nullable integer' do
      expect(path_items_schema([[1, nil], [2.5]])).to eq(type: 'number', format: 'float', nullable: true)
    end

    it 'keeps nullable whichever sibling carries it' do
      expect(path_items_schema([['a'], ['b', nil]])).to eq(type: 'string', nullable: true)
      expect(path_items_schema([['b', nil], ['a']])).to eq(type: 'string', nullable: true)
    end

    it 'keeps nullable when divergent types become a oneOf' do
      expect(path_items_schema([['a', nil], [true]]))
        .to eq(oneOf: [{ type: 'boolean' }, { type: 'string' }], nullable: true)
    end
  end
end
