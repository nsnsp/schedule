require 'test_helper'

class Auth0ControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(first_name: 'Pat', last_name: 'Roller',
                         email: 'pat@example.com')
  end

  test 'a social login is linked to the user with its email' do
    log_in(uid: 'google-oauth2|123', email_verified: true)

    identity = Identity.find_by!(auth0_uid: 'google-oauth2|123')
    assert_equal @user, identity.user
    assert_equal identity.id, session[:identity_id]
    assert_redirected_to commitments_path
  end

  test 'a login whose email matches no user is not signed in as anyone' do
    log_in(uid: 'google-oauth2|123', email: 'stranger@example.com',
           email_verified: true)

    identity = Identity.find_by!(auth0_uid: 'google-oauth2|123')
    assert_nil identity.user
    assert_redirected_to root_url
  end

  test 'an unverified Auth0 login is not linked to the user with its email' do
    log_in(uid: 'auth0|123', email_verified: false)

    identity = Identity.find_by!(auth0_uid: 'auth0|123')
    assert_not identity.email_verified
    assert_nil identity.user
    assert_redirected_to root_url
  end

  test 'there is no email verification redirect to mark an identity verified' do
    identity = Identity.create!(auth0_uid: 'auth0|123', email: @user.email,
                                email_verified: false)

    get '/auth/auth0/verify_email',
        params: { success: 'true', email: @user.email }

    assert_response :not_found
    assert_not identity.reload.email_verified
    assert_nil identity.user
  end

  test 'there is no password reset redirect' do
    get '/auth/auth0/password_reset',
        params: { success: 'true', message: 'You can now log in' }

    assert_response :not_found
  end

  test 'a GET of the login path goes to the home page instead of a 404' do
    get '/auth/auth0'

    assert_redirected_to '/'
  end

  test 'a POST to the login path still starts a login' do
    post '/auth/auth0'

    assert_redirected_to %r{\Ahttp://www.example.com/auth/auth0/callback}
  end

  private

  def log_in(uid:, email_verified:, email: @user.email)
    OmniAuth.config.mock_auth[:auth0] = OmniAuth::AuthHash.new(
      provider: 'auth0',
      uid: uid,
      info: { first_name: 'Pat', last_name: 'Roller', email: email },
      extra: { raw_info: { email_verified: email_verified } }
    )

    get '/auth/auth0/callback'
  end
end
