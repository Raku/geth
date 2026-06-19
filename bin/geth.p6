use Number::Denominate;
use IRC::Client;
use Geth::Config;
use Geth::Plugin::GitHub;

class Geth::Plugin::Info is IRC::Client::Plugin {
    multi method irc-to-me ($ where /^ \s* ['help' | 'source' ] '?'? \s* $/) {
        "Source at https://github.com/Raku/geth "
        ~ "To add repo, add an 'application/json' webhook on GitHub "
        ~ "pointing it to https://webhooks.liz.nl/?chan=%23raku and choose "
        ~ "'Send me everything' for events to send | use `ver URL to commit` "
        ~ "to fetch version bump changes";
    }
}

class Geth::Plugin::Uptime is IRC::Client::Plugin {
    multi method irc-to-me ($ where /^ \s* 'uptime' '?'? \s* $/) {
        denominate now - INIT now;
    }
}

my $client = IRC::Client.new(
    :debug,
    :nick([conf<nick>, 'Geth_', 'Geth__', 'Geth___']),
    :username<Geth>,
    :host(%*ENV<GETH_IRC_HOST> // conf<host>),
    :channels( |conf<channels> ),
    :plugins(
        Geth::Plugin::GitHub.new(
            :host(conf<hooks-listen-host>),
            :port(conf<hooks-listen-port>),
        ),
        Geth::Plugin::Info.new,
        Geth::Plugin::Uptime.new,
    )
).run;

react {
	whenever signal(SIGINT) {
		$client.stop;
		exit(0);
	}
}
