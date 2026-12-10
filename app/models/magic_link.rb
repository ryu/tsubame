class MagicLink < ApplicationRecord
  belongs_to :user

  scope :valid, -> { where(expires_at: Time.current..) }

  def self.generate_for(user)
    user.magic_links.delete_all
    token = SecureRandom.urlsafe_base64(32)
    user.magic_links.create!(token_digest: digest(token), expires_at: 15.minutes.from_now)
    token
  end

  def self.find_by_token(token)
    valid.find_by(token_digest: digest(token))
  end

  def self.consume(token)
    link = find_by_token(token)
    link.user if link && valid.where(id: link.id).delete_all == 1
  end

  class << self
    private

    def digest(token) = Digest::SHA256.hexdigest(token)
  end
end
