require 'test_helper'

class CommitmentMailerTest < ActionMailer::TestCase
  Response = Struct.new(:body)

  setup do
    @user = User.create!(first_name: 'Pat', last_name: 'Roller',
                         email: 'pat@example.com')
  end

  test 'an empty day includes a quote when one can be fetched' do
    quote = { quoteText: 'Ski fast. ', quoteAuthor: 'A. Patroller ' }.to_json

    mail = with_quote_service(-> { Response.new(quote) }) do
      CommitmentMailer.notify_day(@user).message
    end

    assert_equal 'No Nationals Today', mail.subject
    assert_match 'Ski fast.', mail.body.encoded
    assert_match 'A. Patroller', mail.body.encoded
  end

  test 'an empty day is still sent when the quote service is down' do
    mail = with_quote_service(-> { raise SocketError, 'no route' }) do
      CommitmentMailer.notify_day(@user).message
    end

    assert_equal 'No Nationals Today', mail.subject
    assert_match 'No Nationals are signed up today.', mail.body.encoded
    assert_no_match 'great quote', mail.body.encoded
  end

  test 'an empty day is still sent when the quote service returns junk' do
    ['<html>Service unavailable</html>', '[]', '{"quoteText": " "}'].each do |body|
      mail = with_quote_service(-> { Response.new(body) }) do
        CommitmentMailer.notify_day(@user).message
      end

      assert_match 'No Nationals are signed up today.', mail.body.encoded
      assert_no_match 'great quote', mail.body.encoded
    end
  end

  test 'a day with sign-ups lists them and fetches no quote' do
    day = Season.new.date_range.first + 60
    before_freeze = day.to_time + Commitment::LOCAL_FREEZE_HOUR.hours - 1.minute

    travel_to before_freeze do
      Commitments::Patrol.create!(user: @user, date: day)

      mail = with_quote_service(-> { flunk 'the quote service was called' }) do
        CommitmentMailer.notify_day(@user).message
      end

      assert_equal '1 National Today', mail.subject
      assert_match 'Pat Roller', mail.body.encoded
    end
  end

  private

  # Replaces the HTTP call to the quote service for the duration of the block.
  def with_quote_service(responder)
    original = HTTParty.method(:get)
    HTTParty.define_singleton_method(:get) { |*| responder.call }
    yield
  ensure
    HTTParty.define_singleton_method(:get, original)
  end
end
