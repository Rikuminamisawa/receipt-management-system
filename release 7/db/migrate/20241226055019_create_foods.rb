class CreateFoods < ActiveRecord::Migration[6.1]
  def change
    create_table :foods do |k|
      k.string :item
      k.string :price
      k.references :gold, foreign_key: true, index: true
      k.timestamps null: false
    end
  end
end
