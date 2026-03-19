class CreateImageSearchCoreTables < ActiveRecord::Migration[8.0]
  def change
    create_table :image_search_requests, id: :uuid do |t|
      t.datetime :submitted_at, null: false
      t.string :client_ip
      t.string :upload_filename
      t.string :upload_content_type, null: false
      t.bigint :upload_size_bytes, null: false
      t.string :status, null: false, default: "received"
      t.string :error_code
      t.text :error_message
      t.integer :processing_duration_ms
      t.timestamps
    end

    create_table :image_embeddings, id: :uuid do |t|
      t.references :image_search_request, null: false, type: :uuid, foreign_key: true, index: { unique: true }
      t.string :embedding_model, null: false
      t.integer :vector_dimension, null: false
      t.text :vector_payload_ref, null: false
      t.datetime :generated_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.timestamps
    end

    create_table :product_candidates, id: :uuid do |t|
      t.references :image_search_request, null: false, type: :uuid, foreign_key: true
      t.string :marketplace_code, null: false
      t.string :marketplace_display_name
      t.string :product_title, null: false
      t.string :thumbnail_url
      t.string :destination_url, null: false
      t.decimal :similarity_score, precision: 8, scale: 6, null: false, default: 0
      t.integer :rank_position, null: false
      t.string :source_response_id
      t.timestamps
    end

    create_table :search_result_sets, id: :uuid do |t|
      t.references :image_search_request, null: false, type: :uuid, foreign_key: true, index: { unique: true }
      t.integer :providers_attempted_count, null: false, default: 3
      t.integer :providers_succeeded_count, null: false, default: 0
      t.integer :total_candidates_count, null: false, default: 0
      t.integer :returned_candidates_count, null: false, default: 0
      t.boolean :no_results, null: false, default: false
      t.datetime :completed_at
      t.timestamps
    end

    create_table :outbound_click_events, id: :uuid do |t|
      t.references :image_search_request, null: true, type: :uuid, foreign_key: true
      t.string :marketplace_code, null: false
      t.string :destination_url, null: false
      t.datetime :clicked_at, null: false
      t.timestamps
    end

    add_index :image_search_requests, :submitted_at
    add_index :outbound_click_events, :clicked_at
  end
end
