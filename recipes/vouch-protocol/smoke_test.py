"""Sign an action, verify it, and check that a changed copy is refused."""

import copy

import vouch

keys = vouch.generate_identity(post_quantum=True)
intent = {"action": "read", "target": "reports-api", "resource": "reports/q3"}

signed = vouch.sign(keys, intent)
tampered = copy.deepcopy(signed)
tampered["credentialSubject"]["intent"]["resource"] = "reports/q4"
assert not vouch.verify(tampered, keys.public_key_jwk).valid

outcome = vouch.verify(signed, keys.public_key_jwk)
assert outcome.valid, outcome.reason

# The post-quantum proof set goes through pqcrypto.
hybrid = vouch.Signer.from_keypair(keys).sign_hybrid(intent)
outcome = vouch.verify(
    hybrid,
    keys.public_key_jwk,
    mldsa44_public_key=keys.mldsa44_keypair()[0],
    require_post_quantum=True,
)
assert outcome.valid, outcome.reason

print("ok")
