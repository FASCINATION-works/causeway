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
end
```

Any setting can also be a callable, which is called each time the value is read. This is useful for secrets that change, like
expiring tokens:

```ruby
config.linkedin_token = -> { MySecretStore.fetch("linkedin_token") }
```

Then post:

```ruby
result = Causeway::Publishers::Mastodon.new.post("Hello, world!")
# => { id: "123", url: "https://mastodon.social/@you/123" }
# or { error: "..." } on failure
```

The publishers are `Causeway::Publishers::Bluesky`, `Causeway::Publishers::Mastodon`, and `Causeway::Publishers::LinkedIn`.
They never raise on API errors; check the result for an `:error` key.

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

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/FASCINATION-works/causeway/. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/FASCINATION-works/causeway/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Causeway project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/FASCINATION-works/causeway/blob/main/CODE_OF_CONDUCT.md).
