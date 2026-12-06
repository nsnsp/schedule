require 'test_helper'

# Apple devices ask for these two paths at the root of the site by themselves,
# whatever icons a page links to, so nothing in the app refers to the files.
class TouchIconsTest < ActionDispatch::IntegrationTest
  %w[/apple-touch-icon.png /apple-touch-icon-precomposed.png].each do |path|
    test "#{path} is served" do
      get path

      assert_response :success
      assert_equal 'image/png', response.media_type
    end
  end
end
