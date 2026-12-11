class Employee < ApplicationRecord
  has_many :cal_events, dependent: :destroy
  has_many :ticketdiensts, dependent: :nullify
  has_one :calendar_sync, dependent: :destroy
  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  scope :active, -> { where(active: true) }

  # Statuses that put someone in exactly one zone (first match wins).
  EXCLUSIVE_STATUSES = %w[afwezig ziek vakantie prive bij_klant].freeze

  # Turns the events happening right now into one status per person:
  # an exclusive status (afwezig, ziek, vakantie, prive, bij_klant) if there is one,
  # otherwise thuis or kantoor. Meetings (overleg) are ignored.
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
end
