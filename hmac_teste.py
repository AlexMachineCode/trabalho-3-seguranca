import hmac
import hashlib

chave = b"chave-secreta-trab3-cic0201"
msg_ok = b"pagamento: conta=12345 valor=500.00"
msg_alt = b"pagamento: conta=12345 valor=9500.00"

sig = hmac.new(chave, msg_ok, hashlib.sha256).hexdigest()

print("1) Mensagem original:", msg_ok.decode())
print("   HMAC-SHA256     :", sig)
print("   Valida?         :", hmac.compare_digest(hmac.new(chave, msg_ok, hashlib.sha256).hexdigest(), sig))

print("\n2) Mensagem alterada :", msg_alt.decode())
print("   HMAC esperado   :", sig)
print("   Valida?         :", hmac.compare_digest(hmac.new(chave, msg_alt, hashlib.sha256).hexdigest(), sig))
