# Redistribution license check for FlashInfer 0.7.4 cubins

This recipe remains disabled until the licenses covering every downloaded
binary are verified and included in the package. FlashInfer's source license
alone does not establish the license of separately downloaded artifacts.

Checked on 2026-11-20 against the artifact revisions pinned in
[`flashinfer/artifacts.py`](https://github.com/flashinfer-ai/flashinfer/blob/v0.7.4/flashinfer/artifacts.py).
The artifact base URL is
`https://edge.urm.nvidia.com/artifactory/sw-kernelinferencelibrary-public-generic-local/`.

| Artifact | Pinned directory under the base URL | License check |
| --- | --- | --- |
| TRTLLM_GEN_FMHA | `f50085594b9adcf9cbde7b8ea108c8587fa99b4c/fmha/trtllm-gen/` | `LICENSE` contains Apache-2.0 |
| TRTLLM_GEN_BMM | `8ee504560a86b6c72b8c941d3003e8fb1804b1b6/batched_gemm-fdba669-16ba8ed/` | `LICENSE` contains Apache-2.0 |
| TRTLLM_GEN_GEMM | `7b1fc253cd6237950e76310873f4acf4d97a3904/gemm-b738138-25754e6/` | `LICENSE` contains Apache-2.0 |
| DEEPGEMM | `7ec7ac40b9fd48172651b77ff2ebe20d79decc39/deep-gemm/` | `LICENSE` contains Apache-2.0 |
| DSL_FMHA | `6efb974aae4c012d9fb317c2ef360210b3f352e4/fmha/cute-dsl/` | Neither `LICENSE` nor `LICENSE.txt` found (HTTP 404) |

For DSL_FMHA, these filenames also returned HTTP 404 under `x86_64/sm_100a/`.
An absent license file does not establish that redistribution is prohibited,
but leaves the applicable terms unverified. Upstream clarification or another
authoritative license source is needed before enabling this recipe.

Before enabling the package, fetch and checksum the applicable license files
as recipe sources, include them in `about.license_file`, and update
`about.license` to cover the complete payload. The root `LICENSE` currently
listed in the recipe covers the FlashInfer source only.
