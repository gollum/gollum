# 6.1.1

## Security

Courtesy of 张延坤 (Yankun Zhang, @Zykis1024)

* Escape data in Overview view
* Escape data in RSS view

## Fixes & Improvements

* Update Mermaid to 11.12.1
* Update KaTeX to 0.19.1
* Send an `X-Robots-Tag: noindex` header for all pages in the `/gollum` namespace (@dometto)
* Fix comparing a page against the initial commit (@basil-k-aji-dev)
* Fix don't unescape parameters twice (@basil-k-aji-dev)
* Add support for Ruby 4.0
* RSS feed minor improvements

## Development

* Docker: improve the check for write permissions on the mounted `/wiki` volume (@bartkamphorst)
* Docker: preserve quoting of command-line arguments passed to `gollum` (@dometto)
* Docker: update the base image to Ruby 4.0 (@dometto)
* Fix generation of `gollum.war`, now built with Java 21, and publish its SHA256 digest with releases (@dometto)
* Fix Sass deprecation warnings and update `sassc-embedded` (なつき)
* CI: narrow the token each workflow job gets to the scopes it uses, and record the actions the workflows run in `.github/workflows/actions.lock`
