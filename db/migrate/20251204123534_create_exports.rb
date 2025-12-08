class CreateExports < ActiveRecord::Migration[8.0]
  def change
    create_table :exports do |t|
      t.string :filename, null: false
      t.string :export_type, null: false
      t.integer :total_records, null: false
      t.string :status, default: 'pending'
      t.text :error_message
      t.json :filters

      t.timestamps
    end
  end
end
