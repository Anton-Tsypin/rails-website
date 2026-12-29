class Painting < ApplicationRecord
  has_one :painting_image
  scope :recent, -> { order(id: :desc) }
  scope :visible, -> { recent.where(published: true) }

  validates :name, :genre, :size, :paint, :style, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 500 }
  validates :price, numericality: { only_integer: true, in: 0..999_999_999 }, allow_nil: true
  validates :size, format: { with: /\A\d{1,4}([.,]\d+)? × \d{1,4}([.,]\d+)?\z/ }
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
