class CreateTempUploads < ActiveRecord::Migration[6.1]
  def change
    create_table :temp_uploads do |t|
      t.string :user_id, null: false, index: { unique: true }
      t.string :image_path, null: false
      t.timestamps
    end
  end
end
