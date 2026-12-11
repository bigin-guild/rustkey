---
paths:
  - "**/{auth,authn,authz,session,sessions,payments,payment,billing,checkout}/**"
  - "**/*{secret,credential,crypto}*"
  - "**/*token"
  - "**/*token.json"
  - "**/*token*.{ts,tsx,js,jsx,mjs,cjs,py,go,rb,java,kt,cs,php,rs,swift,dart,ex,exs,scala,sh,yml,yaml,toml,ini,conf,cfg,txt,pem,key}"
  - "**/.env*"
  - "**/.dev.vars*"
---
<!-- Managed by the sdlc plugin v3.29.0; regenerated on upgrade. Change paths via "areas.sensitive" in .sdlc/config.json. -->
# Sensitive areas: auth, payments, secrets, PII (sdlc policy)

- Work here is at least M track and always gets a security review after the build.
- Never hardcode, log, print or commit secrets, tokens or PII; read secrets from the environment or the secret manager.
- Validate and authorize on the server for every request; never trust client-supplied identity, roles or amounts.
- Fail closed: on an error in an auth or payment check, deny.
- Don't change crypto, session or token handling without stating the threat it addresses.
