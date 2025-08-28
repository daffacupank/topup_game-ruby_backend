class Order < ApplicationRecord
  validates :order_id, presence: true, uniqueness: true
  validates :amount, presence: true
  validates :status, presence: true
  serialize :midtrans_raw, JSON
end
