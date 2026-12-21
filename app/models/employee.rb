class Employee < ApplicationRecord
  has_many :cal_events, dependent: :destroy
  has_many :ticketdiensts, dependent: :nullify
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  scope :active, -> { where(active: true) }
  validates :birth_month, inclusion: { in: 1..12 }, allow_nil: true
  validates :birth_day, inclusion: { in: 1..31 }, allow_nil: true
  validate :birthday_exists

  # Statuses that put someone in "Afwezig" (first match wins, so a holiday
  # keeps its "Vakantie" tag even when there is also a Niet op kantoor event).
  EXCLUSIVE_STATUSES = %w[vakantie afwezig].freeze

  # Turns the events happening right now into one status per person:
  # vakantie or afwezig if there is one, otherwise thuis,
  # otherwise kantoor (no event = at the office).
  def self.statuses_for(events)
    current = events.map(&:status)
    exclusive = EXCLUSIVE_STATUSES.find { |status| current.include?(status) }
    return [ exclusive ] if exclusive

    current.include?("thuis") ? [ "thuis" ] : [ "kantoor" ]
  end

  def current_events_at(time = Time.current)
    cal_events.happening_at(time).to_a
  end

  def statuses_at(time = Time.current)
    self.class.statuses_for(current_events_at(time))
  end

  # True on someone's birthday. A 29 February birthday shows on 28 February
  # in years without 29 February.
  def birthday_on?(date)
    return false if birth_day.nil? || birth_month.nil?
    return date.month == 2 && date.day == 28 if leap_day_birthday? && !date.leap?

    date.month == birth_month && date.day == birth_day
  end

  # Initials for the placeholder avatar. Falls back to the first letters of
  # name and surname (or the first two letters of the name) when none are set.
  def avatar_initials
    return initials.upcase if initials.present?
    return "#{name.first}#{surname.first}".upcase if surname.present?

    name.first(2).upcase
  end

  # Path of the avatar image in app/assets/images/avatars, based on the
  # first name in lowercase without hyphens ("Willem-Jan" -> "avatars/willemjan.png").
  # Returns nil when there is no image, so the view can show initials.
  def avatar_image
    path = "avatars/#{name.downcase.delete('-')}.png"
    path if Rails.application.assets.load_path.find(path)
  end

  private

  def leap_day_birthday?
    birth_month == 2 && birth_day == 29
  end

  # Both or neither, and a day that exists (2000 is a leap year, so 29-02 is allowed).
  def birthday_exists
    return if birth_day.nil? && birth_month.nil?
    return errors.add(:birth_day, "needs both day and month") if birth_day.nil? || birth_month.nil?

    errors.add(:birth_day, "does not exist") unless Date.valid_date?(2000, birth_month, birth_day)
  end
end
