require 'net/http'
require 'json'
require 'base64'

class OrdersController < ApplicationController
  # Accept JSON without CSRF token
  protect_from_forgery with: :null_session, if: -> { request.format.json? } rescue nil

  def index
    render json: Order.order(created_at: :desc).limit(50)
  end

  def show
    order = Order.find_by(order_id: params[:id]) || Order.find_by(id: params[:id])
    if order
      render json: order
    else
      render json: { error: 'Order not found' }, status: 404
    end
  end

  def create
    amount = params[:amount].to_i
    name   = params[:name].presence || 'User'
    email  = params[:email].presence || 'user@example.com'

    return render json: { error: 'amount must be > 0' }, status: 422 if amount <= 0

    oid = "ORDER-#{Time.now.to_i}-#{SecureRandom.hex(3)}"

    payload = {
      transaction_details: { order_id: oid, gross_amount: amount },
      customer_details: { first_name: name, email: email },
      credit_card: { secure: true }
    }

    token, redirect_url, err = create_snap_transaction(payload)

    if err
      return render json: { error: err }, status: 500
    end

    order = Order.create!(
      order_id: oid,
      amount: amount,
      status: 'pending',
      snap_token: token,
      snap_redirect_url: redirect_url,
      customer_name: name,
      customer_email: email
    )

    render json: { order_id: order.order_id, snap_token: token, snap_redirect_url: redirect_url, status: order.status }
  end

  # Webhook notify
  def notify
    notif = JSON.parse(request.body.read) rescue {}
    order = Order.find_by(order_id: notif['order_id'])

    unless order
      return render json: { error: 'Order not found' }, status: 404
    end

    order.update(
      status: notif['transaction_status'] || order.status,
      midtrans_raw: notif
    )

    render json: { message: 'OK', order: order }
  end

  private

  def create_snap_transaction(payload)
    server_key = ENV['MIDTRANS_SERVER_KEY']
    return [nil, nil, 'Missing MIDTRANS_SERVER_KEY'] if server_key.to_s.strip.empty?

    host = ENV.fetch('MIDTRANS_API_HOST', 'https://app.sandbox.midtrans.com')
    uri = URI.join(host, '/snap/v1/transactions')

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'

    req = Net::HTTP::Post.new(uri.request_uri, {
      'Content-Type' => 'application/json',
      'Accept' => 'application/json',
      'Authorization' => 'Basic ' + Base64.strict_encode64("#{server_key}:")
    })
    req.body = JSON.generate(payload)

    res = http.request(req)
    if res.code.to_i.between?(200,299)
      json = JSON.parse(res.body)
      [json['token'], json['redirect_url'], nil]
    else
      [nil, nil, "Midtrans error #{res.code}: #{res.body}"]
    end
  rescue => e
    [nil, nil, e.message]
  end
end
