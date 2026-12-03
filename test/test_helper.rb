ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../../config/environment', __FILE__)
require 'rails/test_help'

# Never contact Auth0 from tests; logins go through OmniAuth's mock instead.
OmniAuth.config.test_mode = true

class ActiveSupport::TestCase
  # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
  fixtures :all

  # Add more helper methods to be used by all tests here...
end

class ActionDispatch::IntegrationTest
  teardown do
    OmniAuth.config.mock_auth[:auth0] = nil
    Rails.cache.clear # sessions
  end

  # Signs in the way a patroller does: through the Auth0 callback, with
  # OmniAuth's mock standing in for Auth0. The new identity is linked to the
  # user by its email address.
  def sign_in_as(user)
    OmniAuth.config.mock_auth[:auth0] = OmniAuth::AuthHash.new(
      provider: 'auth0',
      uid: "google-oauth2|#{user.id}",
      info: { first_name: user.first_name, last_name: user.last_name,
              email: user.email },
      extra: { raw_info: { email_verified: true } }
    )

    get '/auth/auth0/callback'
    assert_redirected_to commitments_path, "could not sign in as #{user.name}"
  end
end
