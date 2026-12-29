class GallerySetting < ApplicationRecord
  FIELDS = %i[title subtitle paper ink sky font columns banner flock filters heading price details viewer].freeze
  TAGS = %w[название цена краски размер стиль жанр].freeze
  TOKEN = /\{\{([^{}]+)\}\}/

  validates :title, :heading, :viewer, presence: true
  validates :title, :subtitle, length: { maximum: 60 }
  validates :paper, :ink, :sky, format: { with: /\A#[0-9a-f]{6}\z/i }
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

  def self.current
    find_or_initialize_by(id: 1)
  end

  def fill(key, work)
    values = { "название" => work.name, "жанр" => work.genre, "стиль" => work.style,
      "размер" => "#{work.size} см", "краски" => work.paint.downcase,
      "цена" => work.price.nil? ? "Цена по запросу" : ActiveSupport::NumberHelper.number_to_delimited(work.price, delimiter: " ") + " ₽" }
    self[key].to_s.gsub(TOKEN) { values.fetch($1) }
  end
end
