require 'test_helper'

class CommitmentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(first_name: 'Pat', last_name: 'Roller',
                         email: 'pat@example.com', roles: [:national])
    @other = User.create!(first_name: 'Sam', last_name: 'Sweep',
                          email: 'sam@example.com', roles: [:national])

    # a day comfortably inside the current season
    @day = Season.new.date_range.first + 60
    freeze_time = @day.to_time + Commitment::LOCAL_FREEZE_HOUR.hours
    @before_freeze = freeze_time - 1.minute
    @after_freeze = freeze_time + 1.minute
  end

  test 'the schedule requires signing in' do
    get commitments_path

    assert_redirected_to root_url
  end

  test 'a patroller sees who is signed up for a day' do
    sign_in_as @user

    travel_to @before_freeze do
      Commitments::Patrol.create!(user: @other, date: @day)

      get commitments_path(date: @day)
    end

    assert_response :success
    assert_select '.commitment-list', text: /Sam Sweep/
  end

  test 'a patroller can sign up before the day is frozen' do
    sign_in_as @user

    travel_to @before_freeze do
      assert_difference -> { @user.commitments.count }, 1 do
        post commitments_path, params: { commitment: patrol_for(@user) }
      end
    end

    assert_redirected_to commitments_path(date: @day)
  end

  test 'a patroller cannot sign up once the day is frozen' do
    sign_in_as @user

    travel_to @after_freeze do
      assert_no_difference -> { Commitment.count } do
        post commitments_path, params: { commitment: patrol_for(@user) }
      end
    end

    assert_redirected_to commitments_path(date: @day)
    assert_match(/too late to sign up/, flash[:error])
  end

  test 'a patroller cannot sign someone else up' do
    sign_in_as @user

    travel_to @before_freeze do
      assert_no_difference -> { Commitment.count } do
        post commitments_path, params: { commitment: patrol_for(@other) }
      end
    end

    assert_redirected_to root_url
  end

  test 'a patroller can cancel before the day is frozen' do
    sign_in_as @user

    travel_to @before_freeze do
      commitment = Commitments::Patrol.create!(user: @user, date: @day)

      delete commitment_path(commitment)

      assert_not Commitment.exists?(commitment.id)
    end

    assert_redirected_to commitments_path(date: @day)
  end

  test 'a patroller cannot cancel once the day is frozen' do
    sign_in_as @user
    commitment = travel_to(@before_freeze) do
      Commitments::Patrol.create!(user: @user, date: @day)
    end

    travel_to @after_freeze do
      delete commitment_path(commitment)
    end

    assert Commitment.exists?(commitment.id)
    assert_redirected_to commitments_path(date: @day)
    assert_match(/too late to cancel/, flash[:error])
  end

  test "a patroller cannot cancel someone else's day" do
    sign_in_as @user

    travel_to @before_freeze do
      commitment = Commitments::Patrol.create!(user: @other, date: @day)

      delete commitment_path(commitment)

      assert Commitment.exists?(commitment.id)
    end

    assert_redirected_to root_url
  end

  private

  def patrol_for(user)
    { user_id: user.id, date: @day, type: 'Commitments::Patrol' }
  end
end
