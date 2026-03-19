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

ActiveRecord::Schema[8.0].define(version: 2026_03_19_153101) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "image_search_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "submitted_at", null: false
    t.string "client_ip"
    t.string "upload_filename"
    t.string "upload_content_type", null: false
    t.bigint "upload_size_bytes", null: false
    t.string "status", default: "received", null: false
    t.string "error_code"
    t.text "error_message"
    t.integer "processing_duration_ms"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["submitted_at"], name: "index_image_search_requests_on_submitted_at"
  end

  create_table "outbound_click_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "image_search_request_id"
    t.string "marketplace_code", null: false
    t.string "destination_url", null: false
    t.datetime "clicked_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clicked_at"], name: "index_outbound_click_events_on_clicked_at"
    t.index ["image_search_request_id"], name: "index_outbound_click_events_on_image_search_request_id"
  end

  create_table "product_candidates", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "image_search_request_id", null: false
    t.string "marketplace_code", null: false
    t.string "marketplace_display_name"
    t.string "product_title", null: false
    t.string "thumbnail_url"
    t.string "destination_url", null: false
    t.decimal "similarity_score", precision: 8, scale: 6, default: "0.0", null: false
    t.integer "rank_position", null: false
    t.string "source_response_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "price"
    t.string "currency"
    t.index ["image_search_request_id"], name: "index_product_candidates_on_image_search_request_id"
  end

  create_table "search_result_sets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "image_search_request_id", null: false
    t.integer "providers_attempted_count", default: 3, null: false
    t.integer "providers_succeeded_count", default: 0, null: false
    t.integer "total_candidates_count", default: 0, null: false
    t.integer "returned_candidates_count", default: 0, null: false
    t.boolean "no_results", default: false, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["image_search_request_id"], name: "index_search_result_sets_on_image_search_request_id", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "outbound_click_events", "image_search_requests"
  add_foreign_key "product_candidates", "image_search_requests"
  add_foreign_key "search_result_sets", "image_search_requests"
end
