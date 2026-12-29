class Painting < ApplicationRecord
  STATUS = { "inquire" => "Уточнить наличие", "available" => "В продаже",
             "reserved" => "В резерве", "sold" => "Продано", "private" => "Не продаётся" }.freeze
  validates :availability, inclusion: { in: STATUS.keys }
  normalizes :exhibition, with: ->(name) { name.squish }
  validates :exhibition, length: { maximum: 80 }
  validates :story, length: { maximum: 3000 }
  validates :year, numericality: { only_integer: true, in: 1000..9999 }, allow_nil: true

  def listed?
    demo? || %w[inquire available].include?(availability)
  end

  has_one :painting_image
  scope :recent, -> { order(id: :desc) }
  scope :visible, -> { recent.where(published: true) }

  validates :name, :genre, :size, :paint, :style, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 500 }
  validates :price, numericality: { only_integer: true, in: 0..999_999_999 }, allow_nil: true
  validates :size, format: { with: /\A\d{1,4}([.,]\d+)? × \d{1,4}([.,]\d+)?\z/ }
  validate do
    errors.add(:size, "Размеры должны быть положительными") if size.to_s.split(" × ").any? { |n| n.tr(",", ".").to_f <= 0 }
  end
  before_validation do
    self.size = size.to_s.strip.gsub(/\s*[xхXХ×*]\s*/, " × ")
    self.description = name if description.blank?
  end

  def demo?
    !demo_id.nil?
  end

  def demo_file
    "demo-#{demo_id}.webp" if demo?
  end
end
