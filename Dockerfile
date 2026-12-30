FROM ruby:4.0-alpine AS builder

RUN apk add --update \
            --no-cache \
            build-base \
            cmake \
            git \
            icu-dev \
            openssl-dev \
            yaml-dev \
    && rm -rf /var/cache/apk/*

COPY Gemfile* /tmp/
COPY gollum.gemspec* /tmp/
WORKDIR /tmp
RUN bundle config set without 'development test' && \
    bundle config set --local force_ruby_platform true && \
    bundle install

RUN gem install --no-document \
    asciidoctor \
    creole \
    wikicloth \
    org-ruby \
    RedCloth \
    bibtex-ruby \
    && echo "gem-extra complete"

WORKDIR /app
COPY . /app
RUN rake install

RUN rm -rf /usr/local/bundle/cache \
           /usr/local/bundle/gems/rugged-*/vendor \
    && find /usr/local/bundle -type f \
         \( -name '*.o' -o -name '*.a' -o -name 'mkmf.log' -o -name 'gem_make.out' \) -delete \
    && find /usr/local/bundle -type f -name '*.so' -exec strip --strip-unneeded {} +

FROM ruby:4.0-alpine

ARG UID=1000
ARG GID=1000

COPY --from=builder /usr/local/bundle/ /usr/local/bundle/

WORKDIR /wiki
RUN apk add --update \
            --no-cache \
            bash \
            git \
            libc6-compat \
            openssh \
            shadow \
    && rm -rf /var/cache/apk/* \

    && groupmod -g $GID www-data \
    && adduser -u $UID -S www-data -G www-data \
    && git config --file /home/www-data/.gitconfig --add safe.directory /wiki \
    && chown www-data:www-data /home/www-data/.gitconfig

COPY docker-run.sh /docker-run.sh
RUN chmod +x /docker-run.sh
USER www-data
VOLUME /wiki

ENTRYPOINT ["/docker-run.sh"]
