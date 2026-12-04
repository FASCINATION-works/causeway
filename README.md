# Causeway

## Installation

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add causeway
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install causeway
```

## Usage

Configure the services you want to post to:

```ruby
Causeway.configure do |config|
  config.bluesky_handle = "you.bsky.social"
  config.bluesky_app_password = ENV["BLUESKY_APP_PASSWORD"]

  config.mastodon_token = ENV["MASTODON_TOKEN"]
  config.mastodon_instance = "https://mastodon.social" # the default

  config.linkedin_token = ENV["LINKEDIN_TOKEN"]
  config.linkedin_person_id = ENV["LINKEDIN_PERSON_ID"] # or linkedin_organization_id

  config.threads_token = ENV["THREADS_TOKEN"]
  config.threads_user_id = ENV["THREADS_USER_ID"]
end
```

Any setting can also be a callable, which is called each time the value is read. This is useful for secrets that change, like
expiring tokens:

```ruby
config.linkedin_token = -> { MySecretStore.fetch("linkedin_token") }
```

Choose which services `Causeway.post` uses, in order (the default is Mastodon and Bluesky):

```ruby
config.publishers = %i[mastodon bluesky linkedin threads]
```

### Posting

```ruby
results = Causeway.post("Hello, world!")
# => { mastodon: { id: "123", url: "https://mastodon.social/@you/123" },
#      bluesky: { error: "..." } }
```

`Causeway.post` posts to each configured publisher and returns each one's result by key: `{ id:, url: }` on
success, or `{ error: }` on failure. Publishers never raise on API errors. Pass a block to handle each result as it
arrives, and `skip:` to leave some publishers out:

```ruby
Causeway.post(text, skip: [:linkedin]) do |publisher, result|
  puts "#{publisher.name}: #{result[:url] || result[:error]}"
end
```

To post to one service, use its publisher directly: `Causeway::Publishers::Mastodon.new.post(text)`. The publishers
are `Bluesky`, `LinkedIn`, `Mastodon`, and `Threads`, keyed `:bluesky`, `:linkedin`, `:mastodon`, and `:threads`.

### Composing posts

`Causeway.compose` builds post text from `config.template`, replacing `{description}`, `{url}`, and `{tags}`. Tags
can be an array or a space-separated string, and become hashtags along with `config.extra_tags`:

```ruby
config.template = "{description}\n\n{url}\n\n{tags}" # the default
config.extra_tags = ["blog"]

Causeway.compose(description: "Understanding Rack", url: "https://example.com/rack", tags: "ruby rack")
# => "Understanding Rack\n\nhttps://example.com/rack\n\n#ruby #rack #blog"

Causeway.compose(url: "https://example.com/rack", template: "New post: {url}")
# => "New post: https://example.com/rack"
```

### Replies

Pass the `id` of an earlier post to reply to it, building a thread:

```ruby
first = Causeway.post("We're meeting on Thursday!")
Causeway.post("Starting in an hour!", reply_to: first.transform_values { |result| result[:id] })
```

Mastodon, Bluesky, and Threads support replies. LinkedIn returns an error.

### Post length

Each publisher has a `max_length`, and `text_length(text)` measures text the way that service counts it:

| Publisher | `max_length`                            | Counting                       |
|-----------|-----------------------------------------|--------------------------------|
| Bluesky   | 300                                     | graphemes                      |
| Mastodon  | the instance's limit*                   | graphemes, links count 23*     |
| LinkedIn  | 3000                                    | graphemes                      |
| Threads   | 500                                     | graphemes                      |

\* Causeway asks the Mastodon instance for its limits (`/api/v2/instance`) the first time it needs them. If the
instance doesn't say, it uses Mastodon's defaults: 500 characters, with each link counting 23. Set
`config.mastodon_max_length` to override the limit.

`Causeway.post` shortens text to fit each publisher with `publisher.truncate(text)`. It keeps the footer (the
trailing lines that are blank or contain links or hashtags) and cuts the text above it, ending it with `…`. If
there's no footer, or the footer alone is too long, it cuts the whole text. Set `config.truncate = false` to turn
this off.

A publisher's own `post` never truncates: it returns an error, without calling the API, if the text is too long.

### Getting credentials

#### Bluesky

1. In Bluesky, go to **Settings → Privacy and security → App passwords**.
2. Click **Add App Password**, give it a name, and copy the password.
3. Set `bluesky_handle` to your handle (e.g. `you.bsky.social`) and `bluesky_app_password` to the app password.

#### Mastodon

1. On your instance, go to **Preferences → Development → New application**.
2. Give it a name and make sure the `write:statuses` scope is selected, then submit.
3. Open the application and copy **Your access token**.
4. Set `mastodon_token` to the token, and `mastodon_instance` to your instance's URL if it isn't `https://mastodon.social`.

#### LinkedIn

LinkedIn can post to a personal profile or to an organization (company page). Set `linkedin_person_id` for a personal
profile or `linkedin_organization_id` for a company page. If both are set, the post goes to the personal profile.

LinkedIn access tokens expire after about 60 days, after which you'll get a "token expired or invalid" error and need
to generate a new one.

**Personal profile**

1. Create an app at <https://www.linkedin.com/developers/apps>. It must be associated with a company page, but the
   page isn't used for personal posts.
2. In the app's **Products** tab, add **Share on LinkedIn** and **Sign In with LinkedIn using OpenID Connect**. Both
   are self-serve.
3. Go to the [OAuth token generator](https://www.linkedin.com/developers/tools/oauth/token-generator), select your
   app, tick the `openid`, `profile`, and `w_member_social` scopes, and request a token. Copy it; LinkedIn won't show
   it again.
4. Get your person ID (the `sub` field):

   ```bash
   curl -s https://api.linkedin.com/v2/userinfo -H "Authorization: Bearer $LINKEDIN_TOKEN" | jq -r .sub
   ```

5. Set `linkedin_token` to the token and `linkedin_person_id` to the ID.

**Organization (company page)**

1. Create an app at <https://www.linkedin.com/developers/apps>, associated with your company page. A page admin must
   verify the association.
2. In the app's **Products** tab, request the **Community Management API**. LinkedIn reviews these requests, which
   can take a while, and requires it to be the only product on the app, so use a separate app from the one for
   personal posts.
3. Once approved, use the [OAuth token generator](https://www.linkedin.com/developers/tools/oauth/token-generator)
   to request a token with the `w_organization_social` scope, signed in as an admin of the company page.
4. Get the organization ID from your company page's admin URL: in
   `https://www.linkedin.com/company/12345678/admin/`, the ID is `12345678`.
5. Set `linkedin_token` to the token and `linkedin_organization_id` to the ID.

`linkedin_api_version` sets the `LinkedIn-Version` header and defaults to `202608`. LinkedIn retires old versions
periodically, so you may need to update it.

#### Threads

1. Create an app at <https://developers.facebook.com/apps> with the **Access the Threads API** use case, and add the
   `threads_basic` and `threads_content_publish` permissions.
2. Until Meta grants the app advanced access, only Threads testers can post. Add your Threads account as a tester in
   the app's roles, then accept the invite in the Threads app.
3. Generate a user access token for your account. It's short-lived (one hour), so exchange it for a long-lived (60
   day) token:

   ```bash
   curl -s "https://graph.threads.com/access_token?grant_type=th_exchange_token&client_secret=$THREADS_APP_SECRET&access_token=$SHORT_LIVED_TOKEN" | jq -r .access_token
   ```

   Long-lived tokens can be refreshed once they're at least a day old, before they expire:

   ```bash
   curl -s "https://graph.threads.com/refresh_access_token?grant_type=th_refresh_token&access_token=$THREADS_TOKEN" | jq -r .access_token
   ```

4. Get your Threads user ID:

   ```bash
   curl -s "https://graph.threads.com/v1.0/me?fields=id,username&access_token=$THREADS_TOKEN" | jq
   ```

5. Set `threads_token` to the long-lived token and `threads_user_id` to the ID.

Threads posts in two steps: it creates a container, then publishes it once Threads has processed it. Causeway checks
the container's status every `threads_status_interval` seconds (default 5), up to `threads_status_attempts` times
(default 6), before giving up.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/FASCINATION-works/causeway/. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/FASCINATION-works/causeway/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Causeway project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/FASCINATION-works/causeway/blob/main/CODE_OF_CONDUCT.md).
