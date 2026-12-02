class CreateUsers < ActiveRecord::Migration[6.1]
  def change
    create_table :users do |k|
      k.string :user
      k.string :password_digest
      k.boolean :admin
      k.timestamps null: false
    end
  end
end
