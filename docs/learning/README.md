# Learning materials

Generated from a live IPsec lab run (16 packets: IKE_SA_INIT, IKE_AUTH, CREATE_CHILD_SA, ESP ping).

| File | Language |
|---|---|
| [ike-esp-messages.zh.md](ike-esp-messages.zh.md) | 中文逐包解读 |
| [ike-esp-messages.en.md](ike-esp-messages.en.md) | English frame-by-frame walkthrough |

Packet files and tshark dumps: `captures/learning/`

Regenerate:

```bash
./scripts/generate-learning-artifacts.sh
```
