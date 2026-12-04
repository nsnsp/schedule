require 'test_helper'

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @patroller = User.create!(first_name: 'Pat', last_name: 'Roller',
                              email: 'pat@example.com', roles: [:national])
    @staff = User.create!(first_name: 'Paid', last_name: 'Staff',
                          email: 'staff@example.com',
                          roles: [:national, :paid_staff])
    @manager = User.create!(first_name: 'User', last_name: 'Manager',
                            email: 'manager@example.com',
                            roles: [:national, :user_manager])
  end

  test 'the roster requires signing in' do
    get users_path

    assert_redirected_to root_url
  end

  test 'a patroller sees the roster and a profile' do
    sign_in_as @patroller

    get users_path
    assert_response :success
    assert_select 'td[itemprop=name]', text: /Paid Staff/

    get user_path(@staff)
    assert_response :success
    assert_select 'h1', text: /Paid Staff/
  end

  test 'a patroller cannot edit a profile, not even their own' do
    sign_in_as @patroller

    get edit_user_path(@patroller)
    assert_redirected_to root_url

    patch user_path(@patroller), params: { user: { phone: '530-555-1234' } }
    assert_redirected_to root_url
    assert_nil @patroller.reload.phone
  end

  test 'a user manager can edit a profile' do
    sign_in_as @manager

    get edit_user_path(@patroller)
    assert_response :success

    patch user_path(@patroller), params: { user: { phone: '530-555-1234' } }
    assert_redirected_to user_path(@patroller)
    assert_equal '5305551234', @patroller.reload.phone
  end

  test 'a user manager can switch both schedule emails on and off' do
    sign_in_as @manager

    patch user_path(@staff), params: { user: {
      daily_schedule_notification: '1', early_schedule_notification: '1'
    } }
    assert @staff.reload.daily_schedule_notification
    assert @staff.early_schedule_notification

    patch user_path(@staff), params: { user: {
      daily_schedule_notification: '0', early_schedule_notification: '0'
    } }
    assert_not @staff.reload.daily_schedule_notification
    assert_not @staff.early_schedule_notification
  end

  test 'a user manager sees the old and new value of a change' do
    @patroller.update!(phone: '5305551234')
    @patroller.update!(phone: '5305559876')

    sign_in_as @manager
    get user_path(@patroller)

    assert_response :success
    assert_equal ['Phone', '5305551234', '5305559876'], last_change_cells
  end

  # Rows from earlier years can hold classes that today's PaperTrail no longer
  # writes: a hash with indifferent access, and times that carry their zone.
  test 'a user manager sees the values of a change recorded years ago' do
    PaperTrail::Version.create!(
      item_type: 'User', item_id: @patroller.id, event: 'update',
      object_changes: <<~YAML
        --- !ruby/hash:ActiveSupport::HashWithIndifferentAccess
        phone:
        - '5305551234'
        - '5305559876'
        updated_at:
        - !ruby/object:ActiveSupport::TimeWithZone
          utc: &1 2018-01-08 19:55:48.000000000 Z
          zone: &2 !ruby/object:ActiveSupport::TimeZone
            name: Etc/UTC
          time: *1
        - !ruby/object:ActiveSupport::TimeWithZone
          utc: &3 2018-04-23 00:38:10.000000000 Z
          zone: *2
          time: *3
      YAML
    )

    sign_in_as @manager
    get user_path(@patroller)

    assert_response :success
    assert_equal ['Phone', '5305551234', '5305559876'], last_change_cells
  end

  test 'a user manager cannot create a second user with the same name' do
    sign_in_as @manager

    assert_no_difference -> { User.count } do
      post users_path, params: { user: {
        first_name: 'Pat', last_name: 'Roller', email: 'twin@example.com'
      } }
    end

    assert_response :success
    assert_match(/already exists/, flash[:error])
  end

  private

  # What, Old Value and New Value of the last row in the "Changes" table.
  def last_change_cells
    css_select('table.versions tbody tr').last.css('td').to_a.last(3).
      map { |cell| cell.text.strip }
  end
end
