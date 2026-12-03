require 'test_helper'

class ScheduleNotificationTest < ActionDispatch::IntegrationTest
  setup do
    @original_token = ENV['TEMPORIZE_TOKEN']
    ENV['TEMPORIZE_TOKEN'] = 'correct-token'

    User.create!(first_name: 'Daily', last_name: 'Reader',
                 email: 'daily@example.com', daily_schedule_notification: true)
    User.create!(first_name: 'Early', last_name: 'Reader',
                 email: 'early@example.com', early_schedule_notification: true)
  end

  teardown do
    ENV['TEMPORIZE_TOKEN'] = @original_token
  end

  test 'the right token sends the daily email to its subscribers' do
    assert_enqueued_emails 1 do
      post '/commitments/notify_today.json',
           params: { temporize_token: 'correct-token' }
    end

    assert_response :success
  end

  test 'the right token sends the early email to its subscribers' do
    assert_enqueued_emails 1 do
      post '/commitments/notify_early.json',
           params: { temporize_token: 'correct-token' }
    end

    assert_response :success
  end

  test 'a wrong or missing token sends nothing' do
    [{ temporize_token: 'wrong-token' }, { temporize_token: '' }, {}].each do |params|
      assert_no_enqueued_emails do
        post '/commitments/notify_today.json', params: params
        post '/commitments/notify_early.json', params: params
      end

      assert_redirected_to root_url
    end
  end

  test 'an unset token is an error, not a match for a request without one' do
    [nil, ''].each do |unset|
      ENV['TEMPORIZE_TOKEN'] = unset

      assert_no_enqueued_emails do
        error = assert_raises(RuntimeError) do
          post '/commitments/notify_today.json',
               params: { temporize_token: unset }.compact
        end

        assert_equal 'TEMPORIZE_TOKEN is not set', error.message
      end
    end
  end
end
