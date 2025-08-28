class CreateOrders < ActiveRecord::Migration[7.1]
  def change
    create_table :orders do |t|
      t.string  :order_id, null: false
      t.integer :amount,   null: false
      t.string  :status,   null: false, default: 'pending'
      t.string  :snap_token
      t.string  :snap_redirect_url
      t.string  :customer_name
      t.string  :customer_email
      t.json    :midtrans_raw

      t.timestamps
    end
    add_index :orders, :order_id, unique: true
  end
end
