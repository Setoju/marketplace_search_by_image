class AddCurrencyToProductCandidates < ActiveRecord::Migration[8.0]
  def change
    add_column :product_candidates, :currency, :string
  end
end
