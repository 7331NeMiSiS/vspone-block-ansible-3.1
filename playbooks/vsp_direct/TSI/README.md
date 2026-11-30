# T-Systems Iberia demo: lifecycle of one storage service

Discover > Provision > Operate > Protect > Observe > Automate at Scale.
All playbooks act on one tenant (`tenant`, default `AYTO-DEMO`). The volume is found by name, so there is no LDEV ID to copy by hand.

Credentials: nothing in Git. Attach the AAP credential `TSI VSP One Block arrays` (custom type) to every template; it injects the array addresses and logins. Running outside AAP: pass them with `-e @my_local_secrets.yml`.

| Act | Playbook | Survey / extra vars |
|---|---|---|
| Discover | `10_discover.yml` | - |
| Provision | `20_provision.yml` | `tenant`, `volume_size`, `ticket` |
| Operate | `30_operate.yml` | `tenant`, `expanded_size`, `ticket` |
| Protect | `40_protect_snapshot.yml` | `tenant`, `snapshot_action` = snapshot / restore / list |
| Protect | `45_protect_gad.yml` | `tenant`, `ticket` |
| Observe | `50_observe.yml` | `tenant` |
| Reset | `90_cleanup.yml` | `tenant`, `confirm_cleanup=yes` |

Every playbook is idempotent: rerun it and it reports no change.

## AAP workflow (Automate at Scale)

`TSI - New storage service`: Provision > Approval > Expand > Snapshot > GAD > Observe.
One survey on the workflow (`tenant`, `volume_size`, `expanded_size`, `ticket`).

## Before the session

1. `90_cleanup.yml -e confirm_cleanup=yes` for the tenant you will use.
2. Check `vars/tsi_vars.yml`: ports, host groups, quorum ID, pools.
3. Dry run every act once, then cleanup again.
