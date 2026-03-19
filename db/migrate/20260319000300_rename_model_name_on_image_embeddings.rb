class RenameModelNameOnImageEmbeddings < ActiveRecord::Migration[8.0]
  def change
    rename_column :image_embeddings, :model_name, :embedding_model
  end
end
