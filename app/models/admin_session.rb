class AdminSession < ApplicationRecord
  def self.authenticate(email, password)
    login = ENV["GALLERY_ADMIN_EMAIL"]
    digest = ENV["GALLERY_ADMIN_DIGEST"]
    return false if login.blank? || digest.blank? || password.blank? || password.bytesize > 72
    matches = BCrypt::Password.new(digest).is_password?(password)
    matches && ActiveSupport::SecurityUtils.secure_compare(login, email.strip.downcase)
  rescue BCrypt::Errors::InvalidHash
    false
  end
end
