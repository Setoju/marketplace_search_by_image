class DropImageEmbeddings < ActiveRecord::Migration[8.0]
  def change
    drop_table :image_embeddings
  end
end
