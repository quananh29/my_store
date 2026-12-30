FROM elixir:1.16-otp-27

ENV LANG=C.UTF-8 \
    TZ=Asia/Ho_Chi_Minh \
    MIX_ENV=dev

RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential \
      git \
      curl \
      ca-certificates \
      nodejs \
      npm \
      postgresql-client && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force && mix local.rebar --force

COPY mix.exs mix.lock ./
RUN mix deps.get

COPY . .

EXPOSE 4000

CMD ["mix", "phx.server"]
