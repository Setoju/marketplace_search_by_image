class AddPriceToProductCandidates < ActiveRecord::Migration[8.0]
  def change
    add_column :product_candidates, :price, :string
  end
end
