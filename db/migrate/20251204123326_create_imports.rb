class CreateImports < ActiveRecord::Migration[8.0]
  def change
    create_table :imports do |t|
      t.string :filename, null: false
      t.integer :total_rows, null: false
      t.integer :processed_rows, null: false
      t.integer :successful_rows, null: false
      t.integer :failed_rows, null: false
      t.string :status, default: 'pending'
      t.text :error_message
      t.json :error_details

      t.timestamps
    end
  end
end
