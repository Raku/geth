class Geth::Event {
    has $.repo;
    has $.repo-full;
    has $.stars;
    has $.issues;
    has %.query;
    has $.meta;
}

class Geth::Event::Push is Geth::Event {
    has $.compare-url;
    has @.commits;

    class Commit {
        has $.sha;
        has $.branch;
        has $.url;
        has $.title;
        has $.message;
        has $.author;
        has $.committer;
        has @.files;
    }
}

class Geth::Event::PullRequest is Geth::Event {
    has $.number;
    has $.url;
    has $.title;
    has $.sender;
}

class Geth::Event::Issues::Assigned is Geth::Event {
    has $.sender;
    has $.assignee;
    has $.url;
    has $.title;
    method self-self { $!sender eq $!assignee }
}
class Geth::Event::Issues::Unassigned is Geth::Event {
    has $.sender;
    has $.assignee;
    has $.url;
    has $.title;
    method self-self { $!sender eq $!assignee }
}

