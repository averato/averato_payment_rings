# arsim build and test environment: OTP 27 and Rust 1.90 (PQCF's pinned toolchain), so PQCF's NIF is built too.
#   docker build -t arsim-dev .        then   docker run --rm arsim-dev        (runs the tests and checks)
FROM erlang:27@sha256:b944db88c674b941248f67562c6e7d56972d6ad9663876ff5ddeafebd8f28e35
ENV RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo PATH=/usr/local/cargo/bin:$PATH
RUN curl -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain 1.90.0
WORKDIR /src
COPY specification specification
COPY arsim arsim
WORKDIR /src/arsim
RUN rebar3 compile && test -f _build/default/lib/pq/priv/pq_nif.so
CMD ["sh", "-c", "rebar3 eunit && rebar3 xref && rebar3 dialyzer"]
