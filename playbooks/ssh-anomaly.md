# Playbook: SSH Anomaly

1. Review recent auth logs.
2. Confirm whether login came from a trusted device.
3. Inspect authorized_keys.
4. Confirm password auth is disabled.
5. Check shell history and active processes.
6. Rotate keys if needed.
7. Restrict SSH to Tailscale if not already enforced.
