# rspec-openapi [![Gem Version](https://badge.fury.io/rb/rspec-openapi.svg)](https://rubygems.org/gems/rspec-openapi) [![test](https://github.com/exoego/rspec-openapi/actions/workflows/test.yml/badge.svg)](https://github.com/exoego/rspec-openapi/actions/workflows/test.yml) [![codecov](https://codecov.io/gh/exoego/rspec-openapi/branch/master/graph/badge.svg?token=egYm6AlxkD)](https://codecov.io/gh/exoego/rspec-openapi) [![Ruby-toolbox](https://img.shields.io/badge/ruby-toolbox-a61414?cacheSeconds=31536000)](https://www.ruby-toolbox.com/projects/rspec-openapi) [![DeepWiki](https://img.shields.io/badge/See_on-DeepWiki-blue)](https://deepwiki.com/exoego/rspec-openapi) [![CodSpeed](https://img.shields.io/endpoint?url=https://codspeed.io/badge.json)](https://app.codspeed.io/exoego/rspec-openapi?utm_source=badge)

Generate OpenAPI schema from RSpec request specs.

## What's this?

There are some gems which generate OpenAPI specs from RSpec request specs.
However, they require a special DSL specific to these gems, and we can't reuse existing request specs as they are.

Unlike such [existing gems](#links), rspec-openapi can generate OpenAPI specs from request specs without requiring any
special DSL.
Furthermore, rspec-openapi keeps manual modifications when it merges automated changes to OpenAPI specs
in case we can't generate everything from request specs.

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'rspec-openapi', group: :test
```

## Usage

Run rspec with OPENAPI=1 to generate `doc/openapi.yaml` for your request specs.

```bash
$ OPENAPI=1 bundle exec rspec
```

### Example

Let's say you
have [a request spec](https://github.com/exoego/rspec-openapi/blob/24e5c567c2e90945c7a41f19f71634ac028cc314/spec/requests/rails_spec.rb#L38)
like this:

```rb
RSpec.describe 'Tables', type: :request do
  describe '#index' do
    it 'returns a list of tables' do
      get '/tables', params: { page: '1', per: '10' }, headers: { authorization: 'k0kubun' }
      expect(response.status).to eq(200)
    end

    it 'does not return tables if unauthorized' do
      get '/tables'
      expect(response.status).to eq(401)
    end
  end

  # ...
end
```

If you run the spec with `OPENAPI=1`,

```
OPENAPI=1 bundle exec rspec spec/requests/tables_spec.rb
```

It will generate [`doc/openapi.yaml` file](./spec/rails/doc/openapi.yaml) like:

```yml
openapi: 3.0.3
info:
  title: rspec-openapi
paths:
  "/tables":
    get:
      summary: index
      tags:
        - Table
      parameters:
        - name: page
          in: query
          schema:
            type: integer
          example: 1
        - name: per
          in: query
          schema:
            type: integer
          example: 10
      responses:
        '200':
          description: returns a list of tables
          content:
            application/json:
              schema:
                type: array
                items:
                  type: object
                  properties:
                    id:
                      type: integer
                    name:
                      type: string
                    # ...
```

and the schema file can be used as an input of [Swagger UI](https://github.com/swagger-api/swagger-ui)
or [Redoc](https://github.com/Redocly/redoc).

![Redoc example](./spec/apps/rails/doc/screenshot.png)

### Configuration

The following configurations are optional.

```rb
require 'rspec/openapi'

# Change the path to generate schema from `doc/openapi.yaml`
RSpec::OpenAPI.path = 'doc/schema.yaml'

# Change the output type to JSON
RSpec::OpenAPI.path = 'doc/schema.json'

# Or emit the same schema in multiple formats from a single run by passing an array.
# The output format of each file is still chosen by its extension (`.json` -> JSON, otherwise YAML).
RSpec::OpenAPI.path = ['doc/openapi.yaml', 'doc/openapi.json']

# Or generate multiple partial schema files, given an RSpec example
RSpec::OpenAPI.path = -> (example) {
  case example.file_path
  when %r[spec/requests/api/v1/] then 'doc/openapi/v1.yaml'
  when %r[spec/requests/api/v2/] then 'doc/openapi/v2.yaml'
  else 'doc/openapi.yaml'
  end
}

# The two can be combined: a proc may also return an array to fan a partial schema out to multiple formats.
RSpec::OpenAPI.path = -> (example) {
  base = example.file_path.match?(%r[spec/requests/api/v2/]) ? 'doc/openapi/v2' : 'doc/openapi'
  ["#{base}.yaml", "#{base}.json"]
}

# Change the default title of the generated schema
RSpec::OpenAPI.title = 'OpenAPI Documentation'

# Or generate individual titles for your partial schema files, given an RSpec example
RSpec::OpenAPI.title = -> (example) {
  case example.file_path
  when %r[spec/requests/api/v1/] then 'API v1 Documentation'
  when %r[spec/requests/api/v2/] then 'API v2 Documentation'
  else 'OpenAPI Documentation'
  end
}

# Disable generating `example` globally
RSpec::OpenAPI.enable_example = false

# Customize example name generation (used for multiple examples)
RSpec::OpenAPI.example_name_builder = -> (example) { example.description }

# Disable generating example summaries for `examples`
RSpec::OpenAPI.enable_example_summary = false

# Change `info.version`
RSpec::OpenAPI.application_version = '1.0.0'

# Change the target OpenAPI version (defaults to '3.2.0').
# Use a 3.0.x string to keep the previous output, or a 3.1.x string.
RSpec::OpenAPI.openapi_version = '3.0.3'

# Set the info header details
RSpec::OpenAPI.info = {
  description: 'My beautiful API',
  license: {
    'name': 'Apache 2.0',
    'url': 'https://www.apache.org/licenses/LICENSE-2.0.html'
  }
}

# Set request `headers` - generate parameters with headers for a request
RSpec::OpenAPI.request_headers = %w[X-Authorization-Token]

# Set response `headers` - generate parameters with headers for a response
RSpec::OpenAPI.response_headers = %w[X-Cursor]

# Set `servers` - generate servers of a schema file
RSpec::OpenAPI.servers = [{ url: 'http://localhost:3000' }]

# Set `security_schemes` - generate security schemes
RSpec::OpenAPI.security_schemes = {
  'MyToken' => {
    description: 'Authenticate API requests via a JWT',
    type: 'http',
    scheme: 'bearer',
    bearerFormat: 'JWT',
  },
}

# Set root-level `tags` definitions, emitted verbatim.
#
# OpenAPI 3.2+: Structured fields such as `summary`, `parent` and `kind` are allowed.
RSpec::OpenAPI.root_tags = [
  { name: 'Users', summary: 'User management', kind: 'nav' },
  { name: 'Admin', parent: 'Users' },
]

# Generate a comment on top of a schema file
RSpec::OpenAPI.comment = <<~EOS
  This file is auto-generated by rspec-openapi https://github.com/k0kubun/rspec-openapi

  When you write a spec in spec/requests, running the spec with `OPENAPI=1 rspec` will
  update this file automatically. You can also manually edit this file.
EOS

# Generate a custom description, given an RSpec example
RSpec::OpenAPI.description_builder = -> (example) { example.description }

# Generate a custom summary, given an RSpec example
# This example uses the summary from the example_group.
# NOTE: a fixed `dig` only reaches one specific depth. `summary` declared on an
# ancestor group is already inherited automatically (see "Inheritance of
# `openapi:` metadata"), so a builder is only needed for fully custom logic.
RSpec::OpenAPI.summary_builder = ->(example) { example.metadata.dig(:example_group, :openapi, :summary) }

# Generate a custom tags, given an RSpec example
# This example uses the tags from the parent_example_group.
# NOTE: `dig(:example_group, :parent_example_group, ...)` only matches tags
# declared exactly two levels up; it won't find tags on deeper ancestors. Rely
# on the built-in inheritance unless you need custom resolution.
RSpec::OpenAPI.tags_builder = -> (example) { example.metadata.dig(:example_group, :parent_example_group, :openapi, :tags) }

# Configure custom format for specific properties
# This example assigns 'date-time' format to properties with names ending in '_at'
RSpec::OpenAPI.formats_builder = ->(_example, key) { key.end_with?('_at') ? 'date-time' : nil }

# Mark server-assigned properties as `readOnly`. Off by default.
# A builder of your own gets the RSpec example and a property name. See "Can I mark `id` and timestamps as `readOnly`?" below.
RSpec::OpenAPI.read_only_builder = RSpec::OpenAPI::DEFAULT_READ_ONLY_BUILDER

# Change the example type(s) that will generate schema
RSpec::OpenAPI.example_types = %i[request]

# Configure which path params to ignore
# :controller and :action always exist. :format is added when routes is configured as such.
RSpec::OpenAPI.ignored_path_params = %i[controller action format]

# Configure which paths to ignore.
# You can exclude some specs via `openapi: false`.
# But, in a complex API usage scenario, you may need to include spec itself, but exclude some private paths.
# In that case, you can specify the paths to ignore.
# String or Regexp is acceptable.
RSpec::OpenAPI.ignored_paths = ["/admin/full/path/", Regexp.new("^/_internal/")]

# Whether a run adds and updates without removing anything. `nil` (default) lets each run decide,
# see "Can I run a subset of specs?" below. `true` or `false` forces it, as does `OPENAPI_PARTIAL_UPDATE=1` or `=0`.
RSpec::OpenAPI.partial_update = nil

# Your custom post-processing hook (like unrandomizing IDs)
RSpec::OpenAPI.post_process_hook = -> (path, records, spec) do
  RSpec::OpenAPI::HashHelper.matched_paths(spec, 'paths.*.*.responses.*.content.*.*.*.id').each do |paths|
    spec.dig(*paths[0..-2]).merge!(id: '123')
  end
end
```

### OpenAPI version

The generated `openapi` version defaults to `3.2.0` (the latest). OpenAPI 3.1+ is aligned with
JSON Schema 2020-12, so nullable values are expressed via the type array instead of the `nullable` keyword.

```yaml
# 3.0 (set RSpec::OpenAPI.openapi_version = '3.0.x')
name:
  type: string
  nullable: true
```

```yaml
# 3.1 (set RSpec::OpenAPI.openapi_version = '3.1.x')
# 3.2 (set RSpec::OpenAPI.openapi_version = '3.2.x')
name:
  type:
  - string
  - null
```

- Set `RSpec::OpenAPI.openapi_version` to a `3.0.x` string to keep the previous `nullable: true` output.
- A `3.1.x` string produces the same schema shapes as the default `3.2.0`; they differ only in the reported
  version and the 3.2-only constructs described below (`query` / `additionalOperations` / `itemSchema`).

Upgrade note: an existing file is read regardless of its version, so the first `OPENAPI=1` run after upgrading
rewrites it to the new default (e.g. `3.0.3` -> `3.2.0`, `nullable: true` -> a `null` type). Pin
`RSpec::OpenAPI.openapi_version = '3.0.3'` to opt out.

### Supported OpenAPI features

| Feature |  OpenAPI 3.0.x   | 3.1.x | 3.2.x (default) |
|---|:----------------:|:---:|:---:|
| Core generation (paths / schemas / examples) |        ✓         | ✓ | ✓ |
| Null representation | `nullable: true` | type array `[..., 'null']` | type array `[..., 'null']` |
| Structured root tags (`summary` / `parent` / `kind`) |    name only     | name only | ✓ |
| `query` field (QUERY method) |        —         | — | ✓ |
| `additionalOperations` (non-standard verbs: COPY, MOVE, …) |        —         | — | ✓ |
| Streaming `itemSchema` (jsonl / ndjson / json-seq / SSE) |        —         | — | ✓ |

### Can I use rspec-openapi with `$ref` to minimize duplication of schema?

Yes, rspec-openapi v0.7.0+ supports [`$ref` mechanism](https://swagger.io/docs/specification/using-ref/) and generates
schemas under `#/components/schemas` with some manual steps.

1. First, generate plain OpenAPI file.
2. Then, manually replace the duplications with `$ref`.

```yaml
paths:
  "/users":
    get:
      responses:
        '200':
          content:
            application/json:
              schema:
                type: array
                items:
                  $ref: "#/components/schemas/User"
  "/users/{id}":
    get:
      responses:
        '200':
          content:
            application/json:
              schema:
                $ref: "#/components/schemas/User"
# Note) #/components/schemas is not needed to be defined.
```

3. Then, re-run rspec-openapi. It will generate `#/components/schemas` with the referenced schema (`User` for example)
   newly-generated or updated.

```yaml
paths:
  "/users":
    get:
      responses:
        '200':
          content:
            application/json:
              schema:
                type: array
                items:
                  $ref: "#/components/schemas/User"
  "/users/{id}":
    get:
      responses:
        '200':
          content:
            application/json:
              schema:
                $ref: "#/components/schemas/User"
components:
  schemas:
    User:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        role:
          type: array
          items:
            type: string
```

rspec-openapi also supports `$ref` in `properties` of schemas. Example)

```yaml
paths:
  "/locations":
    get:
      responses:
        '200':
          content:
            application/json:
              schema:
                type: array
                items:
                  $ref: "#/components/schemas/Location"
components:
  schemas:
    Location:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        Coordinate:
          "$ref": "#/components/schemas/Coordinate"
    Coordinate:
      type: object
      properties:
        lat:
          type: string
        lon:
          type: string
```

Note that automatic `schemas` update feature is still new and may not work in complex scenario.
If you find a room for improvement, open an issue.

### Can I mark `id` and timestamps as `readOnly`?

Yes, with `read_only_builder`. It is off by default.

```rb
RSpec::OpenAPI.read_only_builder = RSpec::OpenAPI::DEFAULT_READ_ONLY_BUILDER
```

`DEFAULT_READ_ONLY_BUILDER` picks the names in `DEFAULT_READ_ONLY_KEYS`: `id`, `uuid`, `created_at`
and `updated_at`. Foreign keys such as `user_id` are not in it, since clients usually send them. A
builder of your own gets the RSpec example and a property name, and may return `true` for any name.
The names can also be listed per example, as whole names or patterns.

```rb
describe 'GET /posts', openapi: { read_only: ['id', /_count\z/] } do
  # `read_only: false` turns it off for an example, and `read_only: true` hands it back to the builder.
end
```

A property the builder picks gets `readOnly: true` in response schemas. Keep in mind what that
means. A client should not send the property (OpenAPI 3.0), or the server may ignore or reject it
(3.1 and later). So a request that sends the property says the opposite, and the request wins.
That holds under `read_only: false` too, which only stops an example from marking.
In a schema shared by a request and a response through `$ref`, the component then keeps
`readOnly: false`. That explicit `false` lets partial runs (see "Can I run a subset of specs?"
below), such as `parallel_tests` workers, agree whichever order they run in. A full run decides
it anew. Inline request schemas never carry `readOnly`.

### How can I add information which can't be generated from RSpec?

rspec-openapi tries to preserve manual modifications as much as possible when generating specs.
You can directly edit `doc/openapi.yaml` as you like without spoiling the automatic generation capability.

### Can I run a subset of specs?

Yes. A run over part of the suite adds and updates what it records and removes nothing.
It prints a notice when it updates the file this way.

```bash
$ OPENAPI=1 bundle exec rspec spec/requests/tables_spec.rb
```

A run counts as partial in two cases.

- The examples are narrowed, by `-e`, `--tag`, a line number, `--only-failures` or a leftover `fit`.
  An exclusion such as `--tag ~slow` does not count.
- A spec file next to one that recorded a request was left out. So `rspec spec/requests/tables_spec.rb`
  is partial, while `rspec spec/requests` and `rspec spec/requests/*_spec.rb` are not.

Every other run also removes the paths, operations, parameters and properties it did not record.
This is how removed endpoints disappear from the file, so run all specs for that.

A `parallel_tests` worker sees only part of the files, so it never removes anything, whichever files it got.
rspec-openapi knows a worker by the `TEST_ENV_NUMBER` variable that `parallel_tests` sets.
Run the suite in one process when stale entries should go.

Set `RSpec::OpenAPI.partial_update` to `true` or `false`, or `OPENAPI_PARTIAL_UPDATE=1` or `=0`, to force one mode.
Minitest has no run information to decide from. It removes nothing in a `parallel_tests` worker or when the
option is `true`, and removes stale entries otherwise.

### Can I exclude specific specs from OpenAPI generation?

Yes, you can specify `openapi: false` to disable the automatic generation.

```rb
RSpec.describe '/resources', type: :request, openapi: false do
  # ...
end

# or

RSpec.describe '/resources', type: :request do
  it 'returns a resource', openapi: false do
    # ...
  end
end
```

### How can I keep the generated file stable across runs?

rspec-openapi sorts `paths`, HTTP methods, response status codes, content types and the names of `examples`.
So the structure of the file does not depend on the order in which RSpec runs your tests.

The values inside `example` are different. They are copied from the real requests and responses
in your tests. Anything random in your app or test data shows up as a diff on every run.
Common sources are Faker, `SecureRandom`, `Time.now` and auto-increment IDs.

One option is to make the values stable in your test setup. This is plain RSpec configuration
and is not specific to rspec-openapi. For example:

```rb
if ENV['OPENAPI']
  seed = ENV.fetch('OPENAPI_SEED', 1234).to_i
  srand(seed)
  Faker::Config.random = Random.new(seed) if defined?(Faker)

  RSpec.configure do |config|
    config.include ActiveSupport::Testing::TimeHelpers

    config.around do |example|
      travel_to(Time.zone.local(2024, 1, 1, 12, 0, 0)) { example.run }
    end
  end
end
```

The other option is to keep the random values out of the file. Set `RSpec::OpenAPI.enable_example = false`
to drop `example` everywhere, use `example_mode: :none` on the noisy tests only, or rewrite the values
in `RSpec::OpenAPI.post_process_hook`. See [Configuration](#configuration) for both.

One more thing to know. When several tests hit the same endpoint in the default `:single` mode,
the `example` comes from the test that ran last. With `config.order = :random` the winner changes
from run to run. Run with `--order defined` while generating the file, or switch those tests to
`example_mode: :multiple` so that each test writes its own named example.
See [Multiple Examples Mode](#multiple-examples-mode).

## Customizations

Some examples' attributes can be overwritten via RSpec metadata options. Example:

```rb
  describe 'GET /api/v1/posts', openapi: {
  summary: 'list all posts',
  description: 'list all posts ordered by pub_date',
  tags: %w[v1 posts],
  required_request_params: %w[limit],
  security: [{ "MyToken" => [] }],
} do
  # ...
end
```

**NOTE**: `description` key will override also the one provided by `RSpec::OpenAPI.description_builder` method.

### Inheritance of `openapi:` metadata

`openapi:` metadata is inherited from the surrounding `describe`/`context` groups down to each
example, at any nesting depth. Inner levels override outer ones key by key, so a nested group only
needs to declare the keys it wants to change:

```rb
describe 'GET /tables', openapi: { summary: 'Get a list of tables', tags: %w[Table] } do
  context 'with pagination', openapi: { example_mode: :multiple } do
    # This example inherits summary: 'Get a list of tables' and tags: ['Table']
    # from the outer describe, and adds example_mode: :multiple.
    it { get '/tables', params: { page: 1 } }
  end
end
```

The merge happens at the top level of the `openapi:` hash. Scalar keys (`summary`, `operation_id`,
…) follow last-wins, and a nested level that re-declares a structured key (`tags`, `security`,
`enum`, …) replaces the inherited value for that key rather than deep-merging it.

### Selecting which request to document (`request_pattern`)

By default rspec-openapi documents the *last* request/response exchange issued in an example.
When a single example performs several requests on the same path (for example a `DELETE`
followed by a `GET` that asserts the resource is gone), that trailing request would otherwise
overwrite the operation you actually want to document.

Use the `request_pattern` metadata to pick the exchange explicitly. Its value is a
`"<HTTP method> <path>"` string, where the path may use `{param}` placeholders:

```rb
describe 'Deleting a widget',
         openapi: { summary: 'Delete a widget', request_pattern: 'DELETE /widgets/{id}' } do
  it 'deletes the widget and verifies it is gone' do
    delete '/widgets/1'
    expect(response.status).to eq(200)

    # Without request_pattern this trailing GET would become the documented
    # exchange; the selector keeps the DELETE above as the operation instead.
    get '/widgets/1?missing=1'
    expect(response.status).to eq(404)
  end
end
```

- Each `{param}` placeholder matches a single path segment independently, so multi-segment
  templates such as `'DELETE /orgs/{org_id}/members/{user_id}'` work as expected.
- When several requests match the pattern, the last one wins.
- It works for both Rails (`ActionDispatch::IntegrationTest`) and `Rack::Test`-based specs
  (e.g. Roda, Hanami).
- If the pattern can't be parsed, or no request issued in the example matches it, generation
  fails fast with a message listing the requests that were actually recorded.

### Enum Support

You can specify enum values for string properties that should have a fixed set of allowed values. Since enums cannot be
reliably inferred from test data, you can define them via the `enum` metadata option:

```rb
it 'returns user status', openapi: {
  enum: {
    'status' => %w[active inactive suspended],
  },
} do
  get '/users/1'
  expect(response.status).to eq(200)
end
```

This generates:

```yaml
schema:
  type: object
  properties:
    status:
      type: string
      enum:
        - active
        - inactive
        - suspended
```

#### Nested Paths

For nested objects, use dot notation to specify the path:

```rb
it 'returns user with role', openapi: {
  enum: {
    'status' => %w[active inactive],
    'user.role' => %w[admin user guest],
  },
} do
  get '/teams/1'
  # Response: { "status": "active", "user": { "name": "John", "role": "admin" } }
  expect(response.status).to eq(200)
end
```

#### Array Items

For properties inside array items, use the array property name followed by the item property:

```rb
it 'returns items with status', openapi: {
  enum: {
    'items.status' => %w[pending completed failed],
    'items.priority' => %w[high medium low],
  },
} do
  get '/tasks'
  # Response: { "items": [{ "id": 1, "status": "pending", "priority": "high" }] }
  expect(response.status).to eq(200)
end
```

For an array of strings, use the array's own name. The enum is applied to its items, so this also works for a
repeated query parameter such as `sort[]`, which Rack parses into a `sort` array:

```rb
it 'sorts tasks', openapi: {
  request_enum: {
    'sort' => %w[name -name created_at -created_at],
  },
} do
  get '/tasks', params: { sort: ['-created_at'] }
  # Parameter schema: { type: array, items: { type: string, enum: [name, -name, created_at, -created_at] } }
  expect(response.status).to eq(200)
end
```

The parameter is recorded as `sort`, without the brackets. A client generated from the document sends it the OpenAPI
default way, `sort=name&sort=-name`, and Rack reads that as the last value alone. Make the client send
`sort[]=name&sort[]=-name`.

rspec-openapi 0.36.0 and earlier also put the enum on the array itself. Merging keeps keys the new schema doesn't set, so
a schema file generated by one of those versions keeps that array-level `enum`. Delete it once, or regenerate the file
from scratch.

#### Request vs Response Enums

By default, `enum` applies to both request and response bodies. If you need different enum values for request and
response, use `request_enum` and `response_enum`:

```rb
it 'creates a task', openapi: {
  request_enum: {
    'action' => %w[create update delete],
  },
  response_enum: {
    'status' => %w[pending processing completed],
  },
} do
  post '/tasks', params: { action: 'create', name: 'New Task' }
  expect(response.status).to eq(201)
end
```

When a value with an enum is also recorded as `null`, the enum gets `null` too. A null type or `nullable: true`
does not allow a value the enum leaves out.

### Dynamic-key Object Support (`additionalProperties`)

When an endpoint returns (or accepts) an object whose keys are not part of its
schema — for example a permissions map `{ "can_edit": true, "can_delete": false }`
where new permissions can appear without an API change — rspec-openapi would
otherwise capture the test response literally and emit each observed key as a
fixed property. You can override this with the `additional_properties` metadata,
which replaces the captured `properties` / `required` of the matched object with
[`additionalProperties`](https://swagger.io/docs/specification/data-models/dictionaries/).

Keys are dot-notation paths (the same scheme as `enum`); the empty string `''`
targets the body root.

```rb
it 'returns a permission map', openapi: {
  additional_properties: { 'data' => { type: 'boolean' } },
} do
  get '/api/v1/permissions'
  # Response: { "data": { "can_edit": true, "can_delete": false } }
  expect(response.status).to eq(200)
end
```

This generates:

```yaml
schema:
  type: object
  properties:
    data:
      type: object
      additionalProperties:
        type: boolean
  required:
    - data
```

#### Root-level dynamic keys

When the entire body is a dynamic dict, use `''` as the path:

```rb
it 'lists organisation memberships', openapi: {
  additional_properties: { '' => { type: 'boolean' } },
} do
  get '/api/v1/organisations/acme/check_memberships'
  # Response: { "user-hash-a": true, "user-hash-b": false }
  expect(response.status).to eq(200)
end
```

```yaml
schema:
  type: object
  additionalProperties:
    type: boolean
```

#### Schemas referenced via `$ref`

The value of `additionalProperties` can be any schema, including a `$ref`:

```rb
it 'returns tags by id', openapi: {
  additional_properties: { '' => { '$ref' => '#/components/schemas/Tag' } },
} do
  get '/tags'
  expect(response.status).to eq(200)
end
```

```yaml
schema:
  type: object
  additionalProperties:
    $ref: '#/components/schemas/Tag'
```

#### Request vs Response

`additional_properties` applies to both request and response by default. Use
`request_additional_properties` / `response_additional_properties` to scope to
one side:

```rb
it 'records arbitrary metrics', openapi: {
  request_additional_properties: { '' => { type: 'integer' } },
} do
  post '/metrics', params: { 'page_views' => 100, 'signups' => 5 }
  expect(response.status).to eq(201)
end
```

#### Forbidding extras with `false` (or `true`)

Attaching `additionalProperties: false` forbid dynamic keys while `: true` (default)
explicitly allow those.
This is useful mostly for the `false` case, to prevent unexpected extras:

```rb
it 'returns a closed object', openapi: {
  additional_properties: { '' => false },
} do
  get '/api/v1/profile'
  # Response: { "id": 1, "name": "alice" }
  expect(response.status).to eq(200)
end
```

```yaml
schema:
  type: object
  properties:
    id: { type: integer }
    name: { type: string }
  required: [ id, name ]
  additionalProperties: false
```

#### Hybrid objects (known keys + dynamic keys)

When an object has both a fixed shape and dynamic keys, use `hybrid_additional_properties`
(`request_hybrid_additional_properties` and `response_hybrid_additional_properties` to scope
to one side). Captured properties stay; the supplied schema is attached as `additionalProperties`.

At the root (whole body is the hybrid object):

```rb
it 'returns an item with custom attributes', openapi: {
  hybrid_additional_properties: { '' => { type: 'string' } },
} do
  get '/api/v1/items/42'
  # Response: { "id": 42, "attr_color": "red", "attr_size": "large" }
  expect(response.status).to eq(200)
end
```

```yaml
schema:
  type: object
  properties:
    id: { type: integer }
    attr_color: { type: string }
    attr_size: { type: string }
  required: [ id, attr_color, attr_size ]
  additionalProperties:
    type: string
```

#### Notes on behavior

- A hash schema in `additional_properties` fully replaces the captured
  `properties` / `required` at the matched node. To keep observed properties
  alongside `additionalProperties`, use `hybrid_additional_properties` or pass
  a boolean.
- Recursion stops once `additional_properties` matches a path with a hash
  schema: nested overrides underneath (e.g. setting both `'data'` and
  `'data.meta'`) won't be applied, because the supplied dictionary value
  schema describes every child uniformly and isn't traversed further.
  `hybrid_additional_properties` keeps observed properties so children are
  still walked normally.
- When migrating an existing schema (one previously generated with concrete
  `properties` / `required`) by adding this metadata, the next regeneration
  prunes the stale `properties` / `required` automatically. If you had
  manually added `additionalProperties` to an object that also has
  `properties`, that hybrid shape is preserved.

### Multiple Examples Mode

You can generate multiple named examples for the same endpoint using `example_mode`:

```rb
describe '#index', openapi: { example_mode: :multiple } do
  it 'with pagination' do
    get '/tables', params: { page: 1, per: 10 }
    expect(response.status).to eq(200)
  end

  it 'with filter' do
    get '/tables', params: { filter: { name: 'test' } }
    expect(response.status).to eq(200)
  end
end
```

This generates OpenAPI with multiple named examples:

```yaml
responses:
  '200':
    content:
      application/json:
        schema: { ... }
        examples:
          with_pagination:
            value: { ... }
          with_filter:
            value: { ... }
```


Available `example_mode` values:

- `:single` (default) - generates single `example` field
- `:multiple` - generates named `examples` with test descriptions as keys
- `:none` - generates only schema, no examples

`example_mode` also accepts a hash form so you can configure the request body and the response independently:

```rb
describe 'POST /sign_in', openapi: { example_mode: { request: :multiple, response: :multiple } } do
  ...
end
```

Missing keys default to `:single`, so `{ example_mode: { request: :multiple } }` keeps the response on `:single`.

The bare symbol form maps as follows:

| `example_mode` value                          | request side | response side |
|-----------------------------------------------|--------------|---------------|
| `:single` (default)                           | `:single`    | `:single`     |
| `:none`                                       | `:none`      | `:none`       |
| `:multiple`                                   | `:single` ⚠️ | `:multiple`   |
| `{ request: :multiple, response: :multiple }` | `:multiple`  | `:multiple`   |

⚠️ The bare `:multiple` shorthand is currently **response-only** to preserve the behavior that existed before
request-side multi-examples were introduced. A future major release will change it to mean
`{ request: :multiple, response: :multiple }`.

The mode is inherited by nested contexts and can be overridden at any level.

**Note:** If multiple examples resolve to the same example key for a single endpoint, the last one wins (overwrites).

#### Request Body Multiple Examples

With `example_mode: { request: :multiple }`, the generator produces named `examples:` for `requestBody`.
This is useful when the same endpoint accepts mutually exclusive request shapes (e.g. OTP vs email/password sign-in),
where merging them into a single `example:` would produce a nonsensical mixed payload.

```rb
describe 'POST /sign_in',
         openapi: { example_mode: { request: :multiple, response: :multiple } } do
  it 'with otp' do
    post '/sign_in',
         params: { auth_type: 'otp', otp: '123456' }.to_json,
         headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response.status).to eq(200)
  end

  it 'with email password' do
    post '/sign_in',
         params: { auth_type: 'email', email: 'a@b.c', password: 'pw' }.to_json,
         headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response.status).to eq(200)
  end
end
```

The generated `requestBody` keeps each shape as its own keyed example:

```yaml
requestBody:
  content:
    application/json:
      schema:
        type: object
        properties:
          auth_type: { type: string }
          otp: { type: string }
          email: { type: string }
          password: { type: string }
        required:
          - auth_type
      examples:
        with_otp:
          summary: with otp
          value: { auth_type: otp, otp: '123456' }
        with_email_password:
          summary: with email password
          value: { auth_type: email, email: a@b.c, password: pw }
```

The keys default to the test's description (normalized to lowercase + underscores).
Override with `openapi: { example_key: 'custom_key', example_name: 'Custom Summary' }`,
just like for response examples.

##### Capturing 4xx requestBody examples

When `request_example_mode` is `:single` (the default), tests with `status >= 400`
are intentionally skipped for `requestBody` so that error payloads don't pollute
the request schema. When `request: :multiple` is set, this short-circuit is lifted:
each failing test contributes its own keyed example, so you can document
validation-failure shapes alongside success shapes:

```rb
describe 'POST /sign_in',
         openapi: { example_mode: { request: :multiple, response: :multiple } } do
  it 'with otp' do
    post '/sign_in', params: { auth_type: 'otp', otp: '123456' }.to_json,
         headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response.status).to eq(200)
  end

  it 'with missing fields' do
    post '/sign_in', params: { auth_type: 'email' }.to_json,
         headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response.status).to eq(400)
  end
end
```

```yaml
requestBody:
  content:
    application/json:
      examples:
        with_otp: { summary: with otp, value: { ... } }
        with_missing_fields: { summary: with missing fields, value: { ... } }
responses:
  '200': { ... }
  '400': { ... }
```

Mixing `:single` (some tests) with `:multiple` (others) on the same endpoint also works for `requestBody` -
the merger up-converts the singular `example:` into the `examples:` map automatically
(see [Merge Behavior with Mixed Modes](#merge-behavior-with-mixed-modes) below).

#### Merge Behavior with Mixed Modes

When multiple tests target the same endpoint with different `example_mode` settings (even from different spec files),
the merger automatically converts to `examples` format:

```rb
# spec/requests/api_spec.rb
describe 'GET /users' do
  it 'returns users' do
    # default :single mode
    get '/users'
    expect(response.status).to eq(200)
  end
end

# spec/requests/admin_spec.rb
describe 'GET /users', openapi: { example_mode: :multiple } do
  it 'with admin privileges' do
    get '/users', headers: { 'X-Admin': 'true' }
    expect(response.status).to eq(200)
  end
end
```

Result - both examples merged into `examples`:

```yaml
responses:
  '200':
    content:
      application/json:
        examples:
          returns_users:
            value: { ... }
          with_admin_privileges:
            value: { ... }
```

To exclude specific tests from example generation, use `example_mode: :none`:

```rb
describe 'GET /users', openapi: { example_mode: :none } do
  it 'edge case test' do
    # This won't add examples to OpenAPI spec
  end
end
```

## Experimental minitest support

Even if you are not using `rspec` this gem might help you with its experimental support for `minitest`.

Example:

```rb

class TablesTest < ActionDispatch::IntegrationTest
  openapi!

  test "GET /index returns a list of tables" do
    get '/tables', params: { page: '1', per: '10' }, headers: { authorization: 'k0kubun' }
    assert_response :success
  end

  test "GET /index does not return tables if unauthorized" do
    get '/tables'
    assert_response :unauthorized
  end

  # ...
end
```

It should work with both classes inheriting from `ActionDispatch::IntegrationTest` and with classes using `Rack::Test`
directly, as long as you call `openapi!` in your test class.

Please note that not all features present in the rspec integration work with minitest (yet). For example, custom per
test case metadata is not supported. A custom `description_builder` will not work either.

Run minitest with OPENAPI=1 to generate `doc/openapi.yaml` for your request specs.

```bash
$ OPENAPI=1 bundle exec rails t
```

### Parallel test execution

Minitest's parallel execution is supported, both thread-based (`parallelize_me!`) and
process-based (Rails' `parallelize`). With forked workers, each worker dumps its
records to a temporary directory on exit and the main process merges them back
before writing the schema. No configuration is needed.

## Links

Existing RSpec plugins which have OpenAPI integration:

* [zipmark/rspec\_api\_documentation](https://github.com/zipmark/rspec_api_documentation)
* [rswag/rswag](https://github.com/rswag/rswag)
* [drewish/rspec-rails-swagger](https://github.com/drewish/rspec-rails-swagger)

## Acknowledgements

* Heavily inspired by [r7kamura/autodoc](https://github.com/r7kamura/autodoc)
* Originally created by [k0kubun](https://github.com/k0kubun) and the ownership was transferred
  to [exoego](https://github.com/exoego) in 2022-11-29.

## Benchmarks

`benchmarks/` measures the work rspec-openapi adds to a test run: building the schema of each recorded request, and
writing the whole document (new or updated, YAML or JSON) at the end of the run.

```bash
$ bundle exec rake bench                  # all benchmarks
$ bundle exec rake "bench[schema_builder]" # benchmarks whose name contains "schema_builder"
```

Run locally, it prints the mean time of each benchmark. The first run downloads and builds
[instrument-hooks](https://github.com/CodSpeedHQ/instrument-hooks), a C library through which the benchmarks report to
[CodSpeed](https://codspeed.io). The `CodSpeed` workflow runs them in CPU simulation on every pull request and on
`master`, and reports performance changes on the pull request. To get the same measurements locally, install the
[CodSpeed CLI](https://codspeed.io/docs/cli) and run `codspeed run -m simulation -- bundle exec rake bench`.

## Releasing

1. Ensure RubyGems trusted publishing is configured for this repo and gem ownership (
   see [Trusted publishing](https://guides.rubygems.org/trusted-publishing/)).
2. In GitHub Actions, run the `prepare release` workflow manually. It bumps `lib/rspec/openapi/version.rb`, pushes
   `release/v<version>` to origin, and opens a PR.
3. Review and merge the release PR into the default branch.
4. In the GitHub UI, create a release with a new tag `v<version>` on the merged commit. Use "Generate release notes"
   for the body. Publishing the release triggers the `Publish to RubyGems` workflow, which publishes the gem.
5. If the workflow fails after the gem is pushed, do not delete and recreate the release or the tag. RubyGems rejects
   a second push of the same version.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
