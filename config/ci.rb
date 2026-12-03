# Run using bin/ci

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Code: Eager load check", "bin/rails zeitwerk:check"
  step "Tests: Rails", "bin/rails test"
  step "Tests: Seeds", "env RAILS_ENV=test bin/rails db:seed:replant"

  # Compile the assets the way a deploy does, then remove them again so that
  # they don't shadow the live assets in development.
  step "Assets: Precompile", "env RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 " \
                             "bin/rails assets:precompile assets:clobber"

  # Optional: Run system tests
  # step "Tests: System", "bin/rails test:system"

  # Optional: set a green GitHub commit status to unblock PR merge.
  # Requires the `gh` CLI and `gh extension install basecamp/gh-signoff`.
  # if success?
  #   step "Signoff: All systems go. Ready for merge and deploy.", "gh signoff"
  # else
  #   failure "Signoff: CI failed. Do not merge or deploy.", "Fix the issues and try again."
  # end
end
