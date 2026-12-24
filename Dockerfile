FROM runpod/pytorch:1.3.3-cu1281-torch2130-ubuntu2204

ENV PREBAKED_VLLM_RUNTIME=/opt/vllm-runtime \
    UV_PYTHON_INSTALL_DIR=/opt/vllm-runtime/python \
    UV_CACHE_DIR=/tmp/uv-cache \
    UV_HTTP_RETRIES=5 \
    UV_HTTP_TIMEOUT=30 \
    UV_CONCURRENT_DOWNLOADS=8 \
    UV_NO_PROGRESS=1 \
    UV_LINK_MODE=copy

COPY requirements.txt /tmp/requirements.txt

RUN set -eux; \
    echo '894f664a9abaaee2d6484584dece49f15e34897306dc1b4dd9466d16e59b5053  /tmp/requirements.txt' | sha256sum --check --status; \
    mkdir -p /opt/vllm-runtime/bin /opt/vllm-runtime/python /tmp/vllm-pkg; \
    curl --disable --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
      --connect-timeout 15 --max-time 180 --retry 4 --retry-all-errors \
      --output /tmp/vllm-pkg/uv.tar.gz \
      "https://github.com/astral-sh/uv/releases/download/0.9.18/uv-x86_64-unknown-linux-gnu.tar.gz"; \
    echo 'c2def3db178ade63933fa15ffc96e882c196ce53e06173dcee05b36c5f6f68f5  /tmp/vllm-pkg/uv.tar.gz' | sha256sum --check --status; \
    tar -xOzf /tmp/vllm-pkg/uv.tar.gz "uv-x86_64-unknown-linux-gnu/uv" >/opt/vllm-runtime/bin/uv; \
    chmod 0755 /opt/vllm-runtime/bin/uv; \
    /opt/vllm-runtime/bin/uv --no-config venv /opt/vllm-runtime/venv --python 3.12 \
      || /opt/vllm-runtime/bin/uv --no-config venv /opt/vllm-runtime/venv --python 3.12.12 --python-preference only-managed; \
    curl --disable --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
      --connect-timeout 15 --max-time 300 --retry 3 --retry-all-errors \
      --output /tmp/vllm-pkg/vllm-0.35.0-cp38-abi3-manylinux_2_28_x86_64.whl \
      "https://files.pythonhosted.org/packages/09/35/f754c01813b2828ac02a9d424b1dda5b237ad4eca98081acb331371ead66/vllm-0.35.0-cp38-abi3-manylinux_2_28_x86_64.whl"; \
    echo 'c1d271311e83a8272ef2b596f28f1145599dde26acdcc38046bb306fc762475b  /tmp/vllm-pkg/vllm-0.35.0-cp38-abi3-manylinux_2_28_x86_64.whl' | sha256sum --check --status; \
    /opt/vllm-runtime/bin/uv --no-config pip install \
      --python /opt/vllm-runtime/venv/bin/python \
      --default-index https://pypi.org/simple --no-deps \
      --requirement /tmp/requirements.txt \
      /tmp/vllm-pkg/vllm-0.35.0-cp38-abi3-manylinux_2_28_x86_64.whl; \
    /opt/vllm-runtime/bin/uv --no-config pip install \
      --python /opt/vllm-runtime/venv/bin/python \
      --default-index https://pypi.org/simple --no-deps hf-transfer; \
    /opt/vllm-runtime/venv/bin/python -c "import importlib.metadata as m, hf_transfer; assert m.version('vllm') == '0.35.0'; print('vLLM OK:', m.version('vllm'))"; \
    echo '894f664a9abaaee2d6484584dece49f15e34897306dc1b4dd9466d16e59b5053' >/opt/vllm-runtime/.req-sha256; \
    touch /opt/vllm-runtime/.ready-0.35.0; \
    rm -rf /tmp/uv-cache /tmp/vllm-pkg /tmp/requirements.txt
