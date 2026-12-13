# Serves the site's touch icon for every apple-touch-icon name that isn't a
# file in public/ (those are served before a request reaches the router).
#
# Apple devices and some crawlers guess at names with a size in them, such as
# /apple-touch-icon-240x240-precomposed.png, and there is no end to the sizes
# they try. Rather than keep a copy of the icon for each one, every size gets
# the 512x512 icon, which devices scale down to whatever they need. (It is
# app/assets/images/sawblade.svg in the favicon red on a white background,
# since iOS shows transparent pixels as black.)
#
# It doesn't inherit from ApplicationController because an icon needs none of
# the session or sign-in handling there.
class TouchIconsController < ActionController::Base
  ICON = Rails.public_path.join('apple-touch-icon-precomposed.png')

  def show
    # The same caching as the icon files in public/ get.
    Rails.application.config.public_file_server.headers.to_h.each do |name, value|
      response.headers[name] = value
    end

    send_file ICON, type: 'image/png', disposition: 'inline'
  end
end
