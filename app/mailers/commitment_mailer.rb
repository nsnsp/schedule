class CommitmentMailer < ApplicationMailer
  helper CommitmentsHelper
  TODAY = 'today'
  QUOTE_URL =
    'http://api.forismatic.com/api/1.0/?method=getQuote&format=json&lang=en'
  QUOTE_TIMEOUT = 5 # seconds

  def notify_day(recipient, days_away = 0, day_description = TODAY)
    @user = recipient
    @date = Date.today + days_away.days
    @day_description = day_description
    @commitments =
      Commitment.includes(:user).where(date: @date, users: { suspended: false })

    title_day_description = day_description == TODAY ? TODAY.titlecase : day_description

    if @commitments.any?
      subject = "#{pluralize @commitments.count, 'National'} #{title_day_description}"
    else
      subject = "No Nationals #{title_day_description}"
      @quote = random_quote
    end

    email_with_name = %("#{@user.name}" <#{@user.email}>)
    mail(to: email_with_name, subject: subject)
  end

  private

  # The quote is a nicety from a third-party service. If it can't be fetched,
  # or what comes back isn't usable, return nil so that the email still goes
  # out without one.
  def random_quote
    response = HTTParty.get(QUOTE_URL, timeout: QUOTE_TIMEOUT)
    quote = JSON.parse(response.body)
    text = quote['quoteText'].to_s.strip
    return if text.empty?

    { text: text, author: quote['quoteAuthor'].to_s.strip }
  rescue StandardError => e
    Rails.logger.warn(
      "No quote for the schedule email: #{e.class}: #{e.message}")
    nil
  end
end
