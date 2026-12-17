# -*- coding: utf-8 -*-
require 'uri'

class Auth0Controller < ApplicationController
  before_action :reset_session

  def callback
    auth = request.env['omniauth.auth']

    puts "Fiding/creating identity: #{auth[:uid]}"
    identity = Identity.find_or_create_by(auth0_uid: auth[:uid]) do |identity|
      identity.first_name = auth[:info][:first_name]
      identity.last_name = auth[:info][:last_name]
      identity.email = auth[:info][:email]
      identity.image_url = auth[:info][:image]
      identity.email_verified = auth[:extra][:raw_info][:email_verified]
    end

    if identity.provider_is?('auth0') && !identity.email_verified?
      failure_message = 'Account created – please check your email for a ' \
                        'verification link.'
    else
      failure_message = 'Please ask an administrator to approve your account.'
    end

    handle_identity(
      identity,
      success_message: nil,
      failure_message: failure_message)
  end

  # OmniAuth sends failed logins here, having reported why (see
  # config/initializers/auth0.rb).
  def failure
    redirect_to root_url, alert: failure_alert(params[:message])
  end

  def logout
    uri = URI::HTTPS.build(host: ENV['AUTH0_DOMAIN'], path: "/v2/logout")
    uri.query = {
      client_id: ENV['AUTH0_CLIENT_ID'],
      returnTo: params[:from_www] ? ENV['AUTH0_LOGOUT_URL'] : ENV['AUTH0_LOGOUT_WWW_URL']
    }.to_query

    redirect_to uri.to_s, allow_other_host: true
  end

  private

  # invalid_credentials and csrf_detected rarely mean a wrong password: they
  # come from a login code or state that was already used or has expired, as
  # when a browser sends Auth0's redirect back twice. Trying again works.
  def failure_alert(message)
    case message
    when 'invalid_credentials', 'csrf_detected'
      "Your login didn't go through – please try again."
    else
      message.presence&.humanize || 'Login failed.'
    end
  end

  def evaluate_message(object, *args)
    object.is_a?(Proc) ? object.call(*args) : object
  end

  def handle_identity(identity, params)
    self.current_identity = identity

    # if the Identity isn't linked to a User but a User with the same email
    # exists, let's go ahead and link them if the identity's email is trusted
    if current_user.nil? && current_identity.email_trusted?
      user = User.find_by_email(current_identity.email)

      if user
        puts "Linking identity #{current_identity.id} to user #{user.try(:id)}"
        user.identities << current_identity
      else
        puts "No user has the identity's email (#{current_identity.email})"
      end
    end

    # happy path: Identity is linked to a User
    if current_user
      puts "Identity #{current_identity.id} (user #{current_user.id}) signed in"
      flash[:notice] = evaluate_message(params[:success_message], current_user)
      redirect_to after_sign_in_path_for(current_user) and return
    end

    # unhappy path: Identity is not linked to a User
    puts "Identity #{current_identity.id} not linked to a user"
    Rollbar.info("Identity #{current_identity.id} not linked to a user",
                 email: current_identity.email, name: current_identity.name)
    flash[:info] = evaluate_message(params[:failure_message])
    redirect_to root_url and return
  end
end
