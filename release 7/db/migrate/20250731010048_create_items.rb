class CreateItems < ActiveRecord::Migration[6.1]
  def change
    create_table :items do |t|
      t.string :name                 # 品目名（例: 牛乳）
      t.integer :quantity            # 数量（例: 2）
      t.references :group, foreign_key: true  # グループID
      t.references :user, foreign_key: true   # ユーザーID（必要なら）
      t.boolean :purchased, default: false    # 買ったかどうかのフラグ
      t.timestamps
    end
  end
end