require 'test_helper'

# Apple devices and some crawlers ask for touch icons at the root of the site by
# themselves, whatever icons a page links to, so nothing in the app refers to
# them. Besides the two plain names they guess at names with any size in them.
class TouchIconsTest < ActionDispatch::IntegrationTest
  ICON = File.binread(Rails.public_path.join('apple-touch-icon-precomposed.png'))

  %w[
    /apple-touch-icon.png
    /apple-touch-icon-precomposed.png
    /apple-touch-icon-240x240-precomposed.png
    /apple-touch-icon-180x180-precomposed.png
    /apple-touch-icon-180x180.png
    /apple-touch-icon-120x120-precomposed.png
  ].each do |path|
    test "#{path} is served the 512x512 icon" do
      get path

      assert_response :success
      assert_equal 'image/png', response.media_type
      assert_equal ICON, response.body
      assert_equal [512, 512], png_size(response.body)
    end
  end

  test 'a size that has its own file in public/ is served that file' do
    get '/apple-touch-icon-120x120.png'

    assert_response :success
    assert_equal File.binread(Rails.public_path.join('apple-touch-icon-120x120.png')),
                 response.body
  end

  %w[/apple-touch-icon-big.png /apple-touch-icon-240x240.gif].each do |path|
    test "#{path} is not found" do
      get path

      assert_response :not_found
    end
  end

  private

  # A PNG's width and height are the first two fields of its IHDR chunk.
  def png_size(png)
    png.byteslice(16, 8).unpack('NN')
  end
end
