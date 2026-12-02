class CreateGolds < ActiveRecord::Migration[6.1]
  def change
    create_table :golds do |k|
      k.date :date
      k.integer :money
      k.string :detail
      k.string :username
      k.boolean :check
      k.string :img_url
      k.references :group, foreign_key: true, index: true
      k.references :user, foreign_key: true, index: true
      k.timestamps null: false
    end
  end
end

