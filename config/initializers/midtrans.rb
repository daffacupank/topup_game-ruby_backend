# Midtrans basic configuration via environment variables.
# MIDTRANS_SERVER_KEY: required
# MIDTRANS_CLIENT_KEY: required (used by frontend Snap JS via index.html)
# MIDTRANS_API_HOST: optional; defaults to sandbox
MIDTRANS_API_HOST = ENV.fetch("MIDTRANS_API_HOST", "https://app.sandbox.midtrans.com")
