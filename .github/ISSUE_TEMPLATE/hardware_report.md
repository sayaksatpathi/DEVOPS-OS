---
name: Hardware report
about: Tell us how DevOS runs on your computer (works or not — both help)
title: "Hardware: <manufacturer> <model>"
labels: hardware
---

**Computer** (manufacturer + model, e.g. "Lenovo ThinkPad T14 Gen 3"):

**How did you install?** (installer ISO / VM / other):

**What works?** (tick what you tried)
- [ ] Boots to the login screen
- [ ] Wi-Fi
- [ ] Wired network
- [ ] Sound (speakers / headphones / microphone)
- [ ] Graphics / external display
- [ ] Sleep and wake (laptops)
- [ ] Battery level shown (laptops)
- [ ] Bluetooth
- [ ] Webcam
- [ ] Printing
- [ ] Disk encryption unlock at boot (if you chose encryption)

**What doesn't work?** Describe what happened:

**Hardware details** — run this in a terminal on the DevOS machine and paste or attach the output
(it collects hardware info only; review it before posting):

```
bash /opt/devos/tests/hardware/collect.sh
```
