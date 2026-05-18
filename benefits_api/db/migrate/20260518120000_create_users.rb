class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email,           null: false
      t.string :name,            null: false
      t.string :password_digest, null: false

      t.timestamps
    end

    # Email único y case-insensitive para evitar duplicados tipo "A@x.com" vs "a@x.com".
    add_index :users, "LOWER(email)", unique: true, name: "index_users_on_lower_email"
  end
end
