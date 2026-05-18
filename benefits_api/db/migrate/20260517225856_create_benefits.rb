class CreateBenefits < ActiveRecord::Migration[8.1]
  def change
    create_table :benefits do |t|
      # FK lógica al servicio employees-api. Sin foreign_key real porque
      # la tabla employees vive en otra base de datos (otro bounded context).
      t.bigint  :employee_id, null: false
      t.string  :name,        null: false
      t.decimal :value,       precision: 12, scale: 2, null: false

      t.timestamps
    end

    add_index :benefits, :employee_id
  end
end
