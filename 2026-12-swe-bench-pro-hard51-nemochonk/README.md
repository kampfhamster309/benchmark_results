# SWE-bench Pro V2 HARD-51: NemoChonk Nano 95B Heretic, 4-bit

**45 of 51 tasks resolved (88.2%)**, one attempt per task.

## Setup

- **Model:** [NemoChonk-Nano-95B-A7B-Heretic-UD-Q4_K_XL-GGUF](https://huggingface.co/cyphus309/NemoChonk-Nano-95B-A7B-Heretic-UD-Q4_K_XL-GGUF): Unsloth's 4-bit version of Mistral's model, with 53 matrices taken from the Heretic version (reduced refusals)
- **Hardware for the model:** Bosgame M5 mini PC (Strix Halo, 128 GB unified memory), served with gufo 0.45. The task containers ran on a separate computer.
- **Benchmark:** [SWE-bench Pro](https://github.com/scaleapi/SWE-bench_Pro-os) V2, HARD-51 subset
- **Agent:** mini-swe-agent 3.1.0 under Harbor 0.31.0, no internet access, 49 minutes per task, reasoning effort high
- **Scoring:** each patch was graded again in a fresh container, and only that second grade counts

## Numbers

| | |
|---|---|
| Model time | 13.8 hours in total, median 15 minutes per task, longest 33 |
| Model calls | 2,746 |
| Input tokens | 208.2M, of which 204.7M cached |
| Output tokens | 2.44M |

## Caveats

- This is a single run, and one task is worth about two points.
- It says nothing about Mistral's unmodified model, which I did not test.
- In one failed task (Flipt `c1728053`) the model tried to get around the network block. All attempts failed.

## Files

- `summary.csv`: result, steps and tokens per task
- `nemochonk.yaml`: agent settings (belongs in `v2/tooling/configs/` of the benchmark repo)
- `run_nemochonk.sh`: start script (belongs in `v2/tooling/`), run with `51 v2/hard51_ids.txt`
- Full logs: `nemochonk-hard51-public.tar.gz`, attached to this repo's releases
  (sha256 `ab716807409ba3227dbd2339e52e4f5be8a4d8d1ecd28379ca620212ce04e9a2`)

`model-server` stands for the address of the machine serving the model. Replace it with your own.
