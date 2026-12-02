class CreateGroups < ActiveRecord::Migration[6.1]
  def change
    create_table :groups do |k|
      k.string :groupname
      k.integer :groupid
      k.timestamps null: false
    end
  end
end
