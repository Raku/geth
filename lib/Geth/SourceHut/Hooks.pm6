unit class Geth::SourceHut::Hooks;

use Geth::Events;

use HTTP::Server::Tiny;
use JSON::Tiny;
use URI::Encode;

has $.debug = False;
has $.port = 8888;
has $.host = '0.0.0.0';
has $!supplier = Supplier.new;
has $.Supply   = $!supplier.Supply;

constant $OK_RES      = (200, ['Content-Type' => 'text/plain'], [ 'OK'      ]);
constant $IGNORED_RES = (200, ['Content-Type' => 'text/plain'], [ 'Ignored' ]);
constant @SUPPORTED_EVENTS = <GIT_POST_RECEIVE>;

submethod TWEAK {
    start {
        HTTP::Server::Tiny.new(:$!host , :$!port).run: sub ($env) {
            say "ENV $env.perl()" if $!debug;
            my $data = [~] $env<p6w.input>.List;
            $data .= decode unless $data ~~ Str;
            say "-" x 100;
            say "Got $data" if $!debug;
            say "-" x 100;
            my $decoded-data = (try from-json $data)
                // %( error => "Failed to decode data: $!" );
            my $webhook = $decoded-data<data><webhook>;
            unless $webhook<event> ∈ @SUPPORTED_EVENTS {
                say "{DateTime.now} Ignoring unsupported event "
                    ~ "`{$webhook<event>//''}`";
                return $IGNORED_RES;
            }

            $!supplier.emit: $_ for make-events(
                $webhook,
                :query($env<QUERY_STRING>),
            );

            $OK_RES;
        };
        CATCH { default { .gist.say } }
    }
}

sub make-events($event, :$query) {
    my %basics =
        repo      => $event<repository><name>,
        repo-full => $event<repository><owner><canonicalName> ~ '/' ~ $event<repository><name>,
        stars     => 0,
        issues    => 0,
        meta      => {},
        query     => (
            $query ?? $query.split(/<[=&]>/).map(*.&uri_decode).Hash !! %()
        ),
    ;

    my $repo-url = 'https://git.sr.ht/' ~ %basics<repo-full>;

    given $event<event> {
        when 'GIT_POST_RECEIVE' {
            $event<updates>.map: -> $update {
                my $branch = $update<ref><name>
                             .subst(/^'refs/heads/'/, '');
                if $branch eq 'main' {
                    Geth::Event::Push.new(
                        |%basics,
                        # TODO: if possible add old id to the url
                        compare-url => $repo-url ~ '/log?from=' ~ $update<new><id>,
                        commits     => $update<log><results>.map: -> $commit {
                            my $diff = $commit<diff>;
                            my %files;
                            $diff.lines.grep: {
                                if $_ ~~ / ^ [ '---' | '+++' ] ' ' [ 'a' | 'b' ] '/' ( .+ ) $ / {
                                    %files{$0}++;
                                }
                            };
                            
                            Geth::Event::Push::Commit.new:
                                sha       => $commit<id>,
                                branch    => $branch,
                                url       => $repo-url ~ '/commit/' ~ $commit<id>,
                                author    => $commit<author><name>,
                                committer => $commit<committer><name>,
                                title     => $commit<message>.lines.head,
                                message   => $commit<message>.lines[1..*].join("\n").trim,
                                files     => %files.keys,
                            ;
                        }
                    )
                }
            }
        }
        default {
            say "-" x 100;
            say "Got `$event` event";
            dd [$query, $event];
            say "-" x 100;
            return;
        }
    }
}
