Rails.application.routes.draw do
  mount ::MyEngine::Engine => '/my_engine'
  mount ::RackTest::App.new, at: '/rack'
  # A Rack app has no route template, so its path is recorded as requested.
  mount ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"ok":true}']] }, at: '/path_templates/rack'

  get '/my_engine/test' => ->(_env) { [200, { 'Content-Type' => 'text/plain' }, ['ANOTHER TEST']] }

  defaults format: :html do
    get '/pages' => 'pages#get'
  end

  defaults format: 'json' do
    get '/override_probe' => 'tables#override_probe'
    get '/room_summaries' => 'tables#rooms_summary'
    resources :sites, param: :name, only: [:show]
    resources :tables, only: [:index, :show, :create, :update, :destroy]
    resources :images, only: [:index, :show] do
      collection do
        post 'upload'
        post 'upload_nested'
        post 'upload_multiple'
        post 'upload_multiple_nested'
      end
    end
    resources :users, only: [:show, :create] do
      get 'active'
    end

    get '/test_block' => ->(_env) { [200, { 'Content-Type' => 'text/plain' }, ['A TEST']] }

    get '/secret_items' => 'secret_items#index'

    get '/additional_properties' => 'additional_properties#index'
    get '/invalid_responses' => 'invalid_responses#show'
    resources :array_hashes, only: [] do
      get :nullable, on: :collection
      get :non_nullable, on: :collection
      get :nested, on: :collection
      get :empty_array, on: :collection
      get :single_item, on: :collection
      get :non_hash_items, on: :collection
      get :nested_arrays, on: :collection
      get :nested_objects, on: :collection
      get :mixed_types_nested, on: :collection
      get :multiple_one_of_test, on: :collection
      get :nested_arrays_across_items, on: :collection
      get :regression_arrays_of_arrays_divergent, on: :collection
      get :regression_nested_array_empty_then_populated, on: :collection
    end

    scope :admin do
      namespace :masters do
        resources :extensions, only: [:index, :create]
      end
    end

    # Test routes for example_mode feature testing
    get '/example_mode_none' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']] }
    get '/example_mode_single' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"single"}']] }
    get '/example_mode_multiple' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"multiple"}']] }
    get '/example_mode_mixed' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"mixed"}']] }
    get '/example_mode_inherit' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"inherit"}']] }
    get '/example_mode_override_single' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"override_single"}']] }
    get '/example_mode_override_none' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"override_none"}']] }
    get '/example_mode_disabled' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"disabled"}']] }
    get '/example_mode_disabled_single' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"disabled_single"}']] }
    get '/example_mode_disabled_multiple' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"disabled_multiple"}']] }
    get '/example_mode_disabled_none' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"disabled_none"}']] }
    post '/tags' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }
    get '/custom_example_key' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"data":"custom_key"}']] }
    get '/custom_example_name' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"data":"custom_name"}']] }
    get '/example_summary_disabled' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"data":"no_summary"}']] }
    get '/empty_example_name' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"data":"empty_name"}']] }

    # Streaming media type: `itemSchema` on 3.2, a string schema on 3.0/3.1.
    get '/stream' => ->(_env) {
      body = %({"id":1,"name":"a"}\n{"id":2,"name":null}\n{"id":3}\n)
      [200, { 'Content-Type' => 'application/x-ndjson' }, [body]]
    }

    # JSON Text Sequences (RFC 7464): records separated by the RS byte (\x1e).
    # The leading separator yields an empty leading chunk that StreamParser skips.
    get '/stream_json_seq' => ->(_env) {
      body = %(\x1e{"id":1,"name":"a"}\n\x1e{"id":2,"name":null}\n\x1e{"id":3}\n)
      [200, { 'Content-Type' => 'application/json-seq' }, [body]]
    }

    # Server-Sent Events: blank-line separated events whose `data:` lines hold the
    # JSON. Includes a leading blank line, a non-`data:` field line, and a
    # non-JSON event so the empty-buffer, ignored-line and unparseable-chunk paths
    # are all exercised. Ends without a trailing blank line (last event flushed
    # after the loop).
    get '/stream_sse' => ->(_env) {
      body = +''
      body << %(\n)
      body << %(event: message\n)
      body << %(data: {"id":1,"name":"a"}\n\n)
      body << %(data: {"id":2,"name":null}\n\n)
      body << %(data: not-json\n\n)
      body << %(data: {"id":3}\n)
      [200, { 'Content-Type' => 'text/event-stream' }, [body]]
    }

    # SSE that ends WITH a trailing blank line, so the after-loop flush sees an
    # empty buffer (the counterpart of /stream_sse).
    get '/stream_sse_blank_end' => ->(_env) {
      [200, { 'Content-Type' => 'text/event-stream' }, [%(data: {"id":1}\n\n)]]
    }

    # Sequential media type whose body has no parseable items: every line is
    # blank, so StreamParser yields nothing and the builder falls back to a
    # plain string schema instead of itemSchema.
    get '/stream_empty' => ->(_env) {
      [200, { 'Content-Type' => 'application/x-ndjson' }, [%(\n\n)]]
    }

    # Items that are JSON false and null.
    get '/stream_falsy' => ->(_env) {
      [200, { 'Content-Type' => 'application/x-ndjson' }, [%(false\nnull\n)]]
    }

    # Endpoint for the multi-type nullable schema round-trip spec: the 200 is
    # recorded, the hand-written 409 next to it carries the multi-type nullable
    # schema the run must rewrite flat.
    get '/nullable_roundtrip' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"ok":true}']] }

    # Minimal endpoint used by the hand-edited-document round-trip spec.
    get '/roundtrip' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"ok":true}']] }

    # QUERY / additionalOperations demo. Non-standard-verb routing is verified on
    # Rails 7.1+, so these routes are defined only there.
    if Gem::Version.new(Rails::VERSION::STRING) >= Gem::Version.new('7.1')
      match '/aop_search' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"results":[]}']] },
            via: :query
      match '/aop_resource' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"copied":true}']] },
            via: :copy
    end

    # Test routes for requestBody multi-example feature (#312)
    post '/example_mode_multiple_request_body' => lambda { |env|
      status = (env['HTTP_X_TEST_STATUS'] || '200').to_i
      [status, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']]
    }
    post '/example_mode_request_body_mixed' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }
    post '/example_mode_request_only_multi' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }
    post '/example_mode_request_body_none' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }

    # Top-level (non-Hash) JSON request bodies, which Rails' default JSON parser wraps in `{ _json: ... }`.
    post '/root_array_body' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }
    post '/root_scalar_body' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }
    post '/root_json_key' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"created":true}']] }

    # Test route for nested arrays (key_transformer coverage)
    get '/nested_arrays_test' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"items":[{"name":"first","tags":["a","b","c"]},{"name":"second","tags":["x","y","z"]}],"matrix":[[1,2],[3,4]]}']] }

    # Enum test routes
    get '/enum_test/status' => 'enum_test#status'
    get '/enum_test/nested' => 'enum_test#nested'
    get '/enum_test/array_items' => 'enum_test#array_items'
    post '/enum_test' => 'enum_test#create'
    get '/enum_test/deeply_nested' => 'enum_test#deeply_nested'

    # Dynamic-key (additionalProperties) test routes
    get '/dynamic_keys_test/wrapped' => 'dynamic_keys_test#wrapped'
    get '/dynamic_keys_test/root' => 'dynamic_keys_test#root'
    get '/dynamic_keys_test/complex_values' => 'dynamic_keys_test#complex_values'
    post '/dynamic_keys_test' => 'dynamic_keys_test#create'
    get '/dynamic_keys_test/closed' => 'dynamic_keys_test#closed'
    get '/dynamic_keys_test/hybrid' => 'dynamic_keys_test#hybrid'
    post '/dynamic_keys_test/respond_with_dynamic' => 'dynamic_keys_test#respond_with_dynamic'
    get '/dynamic_keys_test/deeply_nested' => 'dynamic_keys_test#deeply_nested'
    get '/dynamic_keys_test/with_enum' => 'dynamic_keys_test#with_enum'

    sibling_meta = ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"products":[{"meta":{"id":1,"a":1}},{"meta":{"id":2,"b":"x"}}]}']] }
    get '/sibling_objects/dictionary' => sibling_meta
    get '/sibling_objects/dictionary_items' => sibling_meta
    get '/sibling_objects/hybrid' => sibling_meta
    get '/sibling_objects/empty_override' => sibling_meta
    get '/sibling_objects/described' => sibling_meta
    get '/sibling_objects/settings' => lambda { |env|
      if Rack::Request.new(env).params['flags'] == '1'
        [200, { 'Content-Type' => 'application/json' }, ['{"options":[{"default":true,"enum":true}]}']]
      else
        [200, { 'Content-Type' => 'application/json' }, ['{"options":[{"default":"on","enum":"a"},{"default":null,"enum":null}]}']]
      end
    }

    # Routes for the oneOf merge spec. Each picks its body by the X-Variant header.
    one_of_merge = lambda { |**bodies|
      lambda { |env|
        body = bodies.fetch(env.fetch('HTTP_X_VARIANT').to_sym)
        [200, { 'Content-Type' => 'application/json' }, [body]]
      }
    }
    value = one_of_merge.call(string: '{"value":"a"}', integer: '{"value":1}', float: '{"value":1.5}')
    get '/oneof_merge/empty_one_of' => value
    get '/oneof_merge/annotated' => value
    get '/oneof_merge/integer_then_number' => value
    get '/oneof_merge/number_then_integer' => value
    get '/oneof_merge/numbers_then_string' => value
    get '/oneof_merge/mixed_numbers' => one_of_merge.call(mixed: '{"values":[1,1.5]}')
    tags = one_of_merge.call(mixed: '{"tags":["a",1]}', integers: '{"tags":[1]}')
    get '/oneof_merge/tags_mixed_then_integers' => tags
    get '/oneof_merge/tags_integers_then_mixed' => tags
    ok = one_of_merge.call(ok: '{"ok":true}')
    get '/oneof_merge/param' => ok
    get '/oneof_merge/param_from_scratch' => ok
    get '/oneof_merge/typed_one_of' => ok
    setting = one_of_merge.call(boolean: '{"value":true}', object: '{"value":{"x":"1"}}')
    get '/oneof_merge/flag_boolean' => setting
    get '/oneof_merge/flag_object' => setting
    get '/oneof_merge/pref_object' => setting
    get '/oneof_merge/pref_boolean' => setting
    get '/oneof_merge/tagged' => one_of_merge.call(object: '{"tag":{"name":"x"}}')
    get '/oneof_merge/untagged' => one_of_merge.call(boolean: 'true')
    get '/oneof_merge/pruned' => one_of_merge.call(array: '[1]', object: '{"a":1}')
    get '/oneof_merge/null_variants' => one_of_merge.call(nulls: '{"value":null,"other":null}', filled: '{"value":"a","other":1}')
    get '/oneof_merge/schema_field' => one_of_merge.call(
      string: '{"id":1,"schema":{"type":"string"},"required":["id"]}',
      integer: '{"id":2,"schema":{"type":"integer"},"required":["name"]}',
    )
    mixed_items = one_of_merge.call(mixed: '{"values":[1,"x"]}')
    get '/oneof_merge/typeless' => mixed_items
    get '/oneof_merge/typeless_enum' => mixed_items
    flag = one_of_merge.call(object_a: '{"flag":{"a":1}}', object_b: '{"flag":{"b":"x"}}', boolean: '{"flag":true}')
    get '/oneof_merge/objects_then_boolean' => flag
    get '/oneof_merge/boolean_then_objects' => flag
    get '/oneof_merge/arrays_then_string' => one_of_merge.call(empty: '{"tags":[]}', integers: '{"tags":[1]}', string: '{"tags":"a"}')
    get '/oneof_merge/overlapping_arrays' => one_of_merge.call(mixed: '{"values":[[1],[2.5],true]}')
    get '/oneof_merge/path_segments' => one_of_merge.call(mixed: '{"nodes":[{"path":["user","details"]},{"path":["billing",true]}]}')
    get '/oneof_merge/enum_mixed_items' => one_of_merge.call(mixed: '{"nodes":[{"p":[null,"a"]},{"p":["b",true]}]}')
    get '/oneof_merge/enum_nil_first' => one_of_merge.call(mixed: '{"nodes":[{"p":[null]},{"p":["a"]}]}')
    get '/oneof_merge/enum_null_later' => one_of_merge.call(string: '{"s":"a"}', null: '{"s":null}')
    get '/oneof_merge/enum_null_only' => one_of_merge.call(null: '{"s":null,"nodes":[{"s":null},{"s":null}]}')
    tags_or_null = one_of_merge.call(tags: '{"tags":["new"]}', null: '{"tags":null}')
    get '/oneof_merge/enum_tags' => tags_or_null
    get '/oneof_merge/enum_sort' => ok
    get '/oneof_merge/enum_empty' => one_of_merge.call(string: '{"s":"a"}')
    get '/oneof_merge/format_null' => one_of_merge.call(
      time: '{"deleted_at":"2026-01-01T00:00:00Z","reminders_at":["2026-01-01T00:00:00Z"]}',
      null: '{"deleted_at":null,"reminders_at":null}',
    )
    get '/oneof_merge/null_items' => one_of_merge.call(mixed: '{"tags":[null,null],"nodes":[{"a":[null,null]},{"a":["x"]}]}')
    get '/oneof_merge/nullable_siblings' => one_of_merge.call(
      mixed: '{"strings":[{"path":["a"]},{"path":["b",null]}],"numbers":[{"path":[1,null]},{"path":[2.5]}]}',
    )

    # Bodies whose fields are named like OpenAPI keywords, for the keyword fields
    # spec. `meta` is an empty object, so its schema gets an empty `required`
    # that the cleanup must drop while leaving the example alone.
    get '/keyword_fields/security' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"security":"guest","parameters":[]}']] }
    get '/keyword_fields/required' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"properties":{"a":1},"required":[],"meta":{}}']] }

    # Routes for the path templates spec. Each holds a shape other than a plain
    # `/:name`. The locale has a default, so Rails reports one even for a URL
    # that leaves it out.
    path_template = ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"ok":true}']] }
    get '/path_templates/files/*filepath' => path_template
    get '/path_templates/avatars/:id.png' => path_template
    get '/path_templates/flights/:from-:to' => path_template
    get '/path_templates/archive(/:year(/:month))' => path_template
    get '(/:locale)/path_templates/home', to: path_template, defaults: { locale: 'en' }
    get '/path_templates/reports/:id', to: path_template, format: true

    # Test routes for description preservation with example_mode :none
    get '/description_preserve_test' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']] }
    get '/description_overwrite_test' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']] }
    get '/description_mixed_test' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']] }

    # An API that wraps every request and response body in an envelope
    get '/rooms' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"rooms":[{"id":1,"name":"Kitchen","area":12.5}]}']] }
    get '/rooms/:id' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"room":{"id":1,"name":"Kitchen","area":12.5}}']] }
    post '/rooms' => ->(_env) { [201, { 'Content-Type' => 'application/json' }, ['{"room":{"id":1,"name":"Kitchen","area":12.5}}']] }

    # Test route for invalid example_mode error handling
    get '/invalid_example_mode' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"status":"ok"}']] }

    # Regression routes for "multiple requests on the same path in one example"
    # (#371). The `openapi: { request_pattern: 'METHOD /path' }` selector picks the
    # documented exchange so a setup/teardown request on the same path can't
    # contaminate the generated operation.
    get '/widgets/:id' => lambda { |env|
      req = Rack::Request.new(env)
      if req.params['missing'] == '1'
        [404, { 'Content-Type' => 'application/json' }, ['{"error":"not found"}']]
      else
        [200, { 'Content-Type' => 'application/json' }, ['{"id":1,"name":"widget"}']]
      end
    }
    delete '/widgets/:id' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"deleted":true}']] }

    # Same regression on a deeply nested path with multiple path params, to
    # verify the selector's `{param}` templates match each segment
    # independently (e.g. '/orgs/{org_id}/members/{user_id}').
    get '/orgs/:org_id/members/:user_id' => lambda { |env|
      req = Rack::Request.new(env)
      if req.params['missing'] == '1'
        [404, { 'Content-Type' => 'application/json' }, ['{"error":"not found"}']]
      else
        [200, { 'Content-Type' => 'application/json' }, ['{"org_id":"acme","user_id":42,"role":"admin"}']]
      end
    }
    delete '/orgs/:org_id/members/:user_id' => ->(_env) { [200, { 'Content-Type' => 'application/json' }, ['{"removed":true}']] }

    # Routes for the readOnly spec. An article's id is an integer, or a string
    # when the X-Variant header says so, which gives a shared component a oneOf.
    read_only_article = lambda { |env|
      id = env['HTTP_X_VARIANT'] == 'string' ? '"a1"' : '1'
      body = %({"id":#{id},"uuid":"0b9d","title":"Hello","author_id":7,) +
             %("created_at":"2020-07-17T00:00:00Z","updated_at":"2020-07-17T00:00:00Z"})
      [env['REQUEST_METHOD'] == 'POST' ? 201 : 200, { 'Content-Type' => 'application/json' }, [body]]
    }
    get '/read_only/articles/:id' => read_only_article
    put '/read_only/articles/:id' => read_only_article
    post '/read_only/articles' => read_only_article
    get '/read_only/tagged/:id' => read_only_article
    put '/read_only/tagged/:id' => read_only_article
    get '/read_only/plain/:id' => read_only_article
    get '/read_only/restored/:id' => read_only_article
    # Two items whose properties differ in type, null and shape, one of them
    # only in the first item, which the builder merges into one item schema.
    get '/read_only/articles' => lambda { |_env|
      body = %([{"id":1,"uuid":"0b9d","updated_at":null,"sections":[{"id":5}],"stats":{"views":1}},) +
             %({"id":"a2","updated_at":"2020-07-18T00:00:00Z","sections":[],"stats":{"likes":2}}])
      [200, { 'Content-Type' => 'application/json' }, [body]]
    }
    read_only_comment = lambda { |env|
      [env['REQUEST_METHOD'] == 'POST' ? 201 : 200, { 'Content-Type' => 'application/json' }, ['{"id":3,"body":"nice"}']]
    }
    get '/read_only/comments/:id' => read_only_comment
    post '/read_only/comments' => read_only_comment

    # Route for the param casting spec. The response header is all digits but
    # not an integer, like some of the params the spec sends.
    get '/param_casting/items/:id' => lambda { |_env|
      [200, { 'Content-Type' => 'application/json', 'X-Build' => '0815' }, ['{"ok":true}']]
    }
  end
end
