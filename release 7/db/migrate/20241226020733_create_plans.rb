class CreatePlans < ActiveRecord::Migration[6.1]
  def change
    create_table :plans do |k|
      k.string :month
      k.string :purpose
      k.integer :budget
      k.integer :leftover
      k.references :group, foreign_key: true, index: true
      k.timestamps null: false
    end
  end
end


