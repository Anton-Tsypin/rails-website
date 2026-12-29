class AddExhibitionsAndInterest < ActiveRecord::Migration[8.1]
  def change
    add_column :paintings, :exhibition, :string, default: "", null: false
    add_column :paintings, :views_count, :bigint, default: 0, null: false
    add_column :paintings, :saves_count, :bigint, default: 0, null: false
    add_column :gallery_settings, :commissions, :boolean, default: false, null: false
  end
end
