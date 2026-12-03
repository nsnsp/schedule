require 'test_helper'

class PagesControllerTest < ActionDispatch::IntegrationTest
  test 'a visitor gets the home page with a login button' do
    get root_path

    assert_response :success
    assert_select 'form#login[action="/auth/auth0"]'
  end

  test 'a signed-in patroller is sent on to the schedule' do
    sign_in_as User.create!(first_name: 'Pat', last_name: 'Roller',
                            email: 'pat@example.com', roles: [:national])

    get root_path

    assert_redirected_to commitments_path
  end
end
