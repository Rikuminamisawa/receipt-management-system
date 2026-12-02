# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 2025_07_31_141133) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "foods", force: :cascade do |t|
    t.string "item"
    t.string "price"
    t.bigint "gold_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["gold_id"], name: "index_foods_on_gold_id"
  end

  create_table "golds", force: :cascade do |t|
    t.date "date"
    t.integer "money"
    t.string "detail"
    t.string "username"
    t.boolean "check"
    t.string "img_url"
    t.bigint "group_id"
    t.bigint "user_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["group_id"], name: "index_golds_on_group_id"
    t.index ["user_id"], name: "index_golds_on_user_id"
  end

  create_table "groups", force: :cascade do |t|
    t.string "groupname"
    t.integer "groupid"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "items", force: :cascade do |t|
    t.string "name"
    t.integer "quantity"
    t.bigint "group_id"
    t.bigint "user_id"
    t.boolean "purchased", default: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["group_id"], name: "index_items_on_group_id"
    t.index ["user_id"], name: "index_items_on_user_id"
  end

  create_table "plans", force: :cascade do |t|
    t.string "month"
    t.string "purpose"
    t.integer "budget"
    t.integer "leftover"
    t.bigint "group_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["group_id"], name: "index_plans_on_group_id"
  end

  create_table "temp_uploads", force: :cascade do |t|
    t.string "user_id", null: false
    t.string "image_path", null: false
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["user_id"], name: "index_temp_uploads_on_user_id", unique: true
  end

  create_table "user_groups", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "group_id"
    t.index ["group_id"], name: "index_user_groups_on_group_id"
    t.index ["user_id"], name: "index_user_groups_on_user_id"
  end

  create_table "user_states", force: :cascade do |t|
    t.string "user_id", null: false
    t.string "state"
    t.text "data"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["user_id"], name: "index_user_states_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "user"
    t.string "password_digest"
    t.boolean "admin"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.string "lineid"
  end

  create_table "yearly_plans", force: :cascade do |t|
    t.integer "year", null: false
    t.string "purpose", null: false
    t.integer "budget", null: false
    t.integer "leftover"
    t.bigint "group_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.index ["group_id"], name: "index_yearly_plans_on_group_id"
  end

  add_foreign_key "foods", "golds"
  add_foreign_key "golds", "groups"
  add_foreign_key "golds", "users"
  add_foreign_key "items", "groups"
  add_foreign_key "items", "users"
  add_foreign_key "plans", "groups"
  add_foreign_key "user_groups", "groups"
  add_foreign_key "user_groups", "users"
  add_foreign_key "yearly_plans", "groups"
end
