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

    assert_redirected_to 'http://www.example.com/auth/auth0/callback'
  end

  test 'a failed login is reported with its cause and asks to try again' do
    OmniAuth.config.mock_auth[:auth0] = :invalid_credentials

    reports = capture_rollbar_info { get '/auth/auth0/callback' }

    assert_equal [['Authentication error',
                   { omniauth_error_type: :invalid_credentials }]], reports
    assert_redirected_to '/auth/failure?message=invalid_credentials&strategy=auth0'
    follow_redirect!
    assert_redirected_to root_url
    assert_equal "Your login didn't go through – please try again.",
                 flash[:alert]
  end

  test 'Rollbar scrubs the login code and state from callback reports' do
    extractor = Object.new.extend(Rollbar::RequestDataExtractor)
    url = 'https://schedule.nsnsp.org/auth/auth0/callback?code=c0de&state=5tate'

    assert_no_match(/c0de|5tate/, extractor.scrub_url(url, []))
    assert_no_match(/c0de|5tate/,
                    extractor.scrub_params({ 'code' => 'c0de',
                                             'state' => '5tate' }, []).to_s)
  end

  test 'other login failures keep their message' do
    get '/auth/failure', params: { message: 'access_denied' }

    assert_redirected_to root_url
    assert_equal 'Access denied', flash[:alert]
  end

  private

  # The arguments of each Rollbar.info call the block makes.
  def capture_rollbar_info
    reports = []
    original = Rollbar.method(:info)
    Rollbar.define_singleton_method(:info) { |*args| reports << args }
    yield
    reports
  ensure
    Rollbar.define_singleton_method(:info, original)
  end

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
