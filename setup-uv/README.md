# Setup uv

This action wraps [astral-sh/setup-uv] with Astral's defaults. It installs
`latest-known` by default and requires a checksum bundled with the pinned action.
It enables lockfile checks, system TLS certificates, and color output for the
rest of the job. Set `preview: true` to enable uv preview features.

See [`action.yml`](./action.yml) for Python environment and cache inputs.

[astral-sh/setup-uv]: https://github.com/astral-sh/setup-uv
