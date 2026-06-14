#!/usr/bin/env perl6

use lib <lib>;

use Number::Denominate;
use IRC::Client;
use Geth::Config;
use Geth::Plugin::GitHub;

class Geth::Plugin::Info {
    multi method irc-to-me ($ where /^ \s* ['help' | 'source' ] '?'? \s* $/) {
        "Source at https://github.com/perl6/geth "
        ~ "To add repo, add an 'application/json' webhook on GitHub "
        ~ "pointing it to https://geth.svc.tyil.net/?chan=%23perl6 and choose "
        ~ "'Send me everything' for events to send | use `ver URL to commit` "
        ~ "to fetch version bump changes";
    }
}

class Geth::Plugin::Uptime {
    multi method irc-to-me ($ where /^ \s* 'uptime' '?'? \s* $/) {
        denominate now - INIT now;
    }
}

.run with IRC::Client.new:
    :debug,
    :nick(conf<nick>),
    :username<zofbot-geth>,
    :host(%*ENV<GETH_IRC_HOST> // conf<host>),
    :channels( %*ENV<GETH_DEBUG> ?? |('#zofbot', '#perl6') !! |conf<channels> ),
    :plugins(
        Geth::Plugin::GitHub.new(
            :github-host(conf<github-hooks-listen-host>),
            :github-port(conf<github-hooks-listen-port>),
            :sourcehut-host(conf<sourcehut-hooks-listen-host>),
            :sourcehut-port(conf<sourcehut-hooks-listen-port>),
        ),
        Geth::Plugin::Info.new,
        Geth::Plugin::Uptime.new,
    );
