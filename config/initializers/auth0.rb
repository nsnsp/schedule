Rails.application.config.middleware.use OmniAuth::Builder do
  provider(:auth0,
           ENV['AUTH0_CLIENT_ID'],
           ENV['AUTH0_CLIENT_SECRET'],
           ENV['AUTH0_DOMAIN'],
           callback_path: "/auth/auth0/callback",
           authorize_params: {
             scope: 'openid profile email'
           }
         )
end

# OmniAuth sends a failed login to /auth/failure with only an error code, such
# as invalid_credentials, and drops the error behind it. Report that error to
# Rollbar while it's still at hand, then redirect as usual.
OmniAuth.config.on_failure = lambda do |env|
  Rollbar.info(env['omniauth.error'] || 'Authentication error',
               omniauth_error_type: env['omniauth.error.type'])
  OmniAuth::FailureEndpoint.call(env)
end
