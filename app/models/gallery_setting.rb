class GallerySetting < ApplicationRecord
  FIELDS = %i[title subtitle artist_name bio telegram contact_email commissions paper ink sky accent font columns banner flock filters heading price details viewer].freeze
  TAGS = %w[название цена краски размер стиль жанр].freeze
  TOKEN = /\{\{([^{}]+)\}\}/

  normalizes :artist_name, :bio, :contact_email, with: ->(value) { value.strip }
  normalizes :telegram, with: ->(value) { value.strip.delete_prefix("@") }
  validates :artist_name, length: { maximum: 80 }
  validates :bio, length: { maximum: 2000 }
  validates :contact_email, length: { maximum: 254 }, format: { with: /\A[a-z0-9._+-]+@[a-z0-9.-]+\.[a-z]{2,}\z/i }, allow_blank: true
  validates :telegram, format: { with: /\A[a-z][a-z0-9_]{4,31}\z/i }, allow_blank: true

  def accent_text
    channels = accent.delete_prefix("#").scan(/../).map do |hex|
      c = hex.hex / 255.0
      c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4
    end
    luminance = channels.zip([0.2126, 0.7152, 0.0722]).sum { |c, weight| c * weight }
    luminance > 0.179 ? "#000" : "#fff"
  end

  def takes_orders?
    commissions && (contact_email.present? || telegram.present?)
  end

  def profile?
    [artist_name, bio, contact_email, telegram].any?(&:present?)
  end

  validates :title, :heading, :viewer, presence: true
  validates :title, :subtitle, length: { maximum: 60 }
  validates :paper, :ink, :sky, :accent, format: { with: /\A#[0-9a-f]{6}\z/i }
  validates :columns, inclusion: { in: 2..4 }
  validates :banner, numericality: { only_integer: true, in: 120..360 }
  validates :font, inclusion: { in: %w[sans serif mono] }

  validate do
    { heading: 1, price: 1, details: 4, viewer: 7 }.each do |key, lines|
      text = self[key].to_s
      if text.lines.size > lines || text.size > lines * 90 ||
          text.gsub(TOKEN) { TAGS.include?($1) ? "" : "{}" }.match?(/[{}]/)
        errors.add(key, "Проверьте поля шаблона и количество строк (до #{lines}).")
      end
    end
  end

  def validation_hint
    return "Проверьте адрес электронной почты." if errors[:contact_email].any?
    return "Введите имя пользователя Telegram без ссылки, например @artist." if errors[:telegram].any?
    if (errors.attribute_names & %i[heading price details viewer]).any?
      return "В шаблонах используйте поля из списка. Проверьте количество строк и заполните название и подпись при увеличении."
    end

    "Проверьте значения полей и длину текста."
  end

  def self.current
    find_or_initialize_by(id: 1)
  end

  def price_label(work)
    return Painting::STATUS.fetch(work.availability) unless work.listed?
    return "Цена по запросу" if work.price.nil?
    ActiveSupport::NumberHelper.number_to_delimited(work.price, delimiter: " ") + " ₽"
  end

  def captions_for(work)
    values = { "название" => work.name, "жанр" => work.genre, "стиль" => work.style,
      "размер" => "#{work.size} см", "краски" => work.paint.downcase,
      "цена" => price_label(work) }
    %i[heading price details viewer].index_with do |key|
      self[key].to_s.gsub(TOKEN) { values.fetch($1) }
    end
  end
end
