## [Unreleased]

## [0.2.0] - 2026-12-02

- Add the Threads publisher, configured with `threads_token` and `threads_user_id`. Container status checks are
  configured with `threads_status_interval` (default 5 seconds) and `threads_status_attempts` (default 6).
- Add `Causeway.post`, which posts to each publisher in `publishers` (default `%i[mastodon bluesky]`), with
  `reply_to:` and `skip:`, and returns the results by publisher key.
- Add `Causeway.compose`, which builds post text from `template`, with tags and `extra_tags` as hashtags.
- Add replies: `post` takes `reply_to:` with the id of an earlier post. Supported on Mastodon, Bluesky, and Threads.
- Add `max_length`, `text_length`, and `truncate` to every publisher. A publisher's `post` returns an error,
  without calling the API, for text that is too long; `Causeway.post` truncates first unless `truncate` is false.
  Mastodon's limits are read from the instance (`/api/v2/instance`), falling back to 500 characters with links
  counting 23; `mastodon_max_length` overrides the limit.
- Breaking: publishers implement a private `publish(text, reply_to)` instead of overriding `post`.

## [0.1.0] - 2026-12-02

- Add the LinkedIn publisher, posting to an organization feed via `linkedin_token`,
  `linkedin_organization_id`, and `linkedin_api_version` (defaults to `202608`).
  Set `linkedin_person_id` to post to a personal account instead.

## [0.0.1] - 2026-08-24

- Initial release
