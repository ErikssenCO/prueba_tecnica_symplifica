class AddDiscardedAtToBenefits < ActiveRecord::Migration[8.1]
  def change
    add_column :benefits, :discarded_at, :datetime
    add_index :benefits, :discarded_at
  end
end
