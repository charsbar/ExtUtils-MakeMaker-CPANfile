use strict;
use warnings;
use File::Temp;
use File::Basename ();
use File::Spec;
use Config;
use Test::More;

plan skip_all => 'this is an author test.' unless $ENV{AUTHOR_TESTING};
plan skip_all => 'requires WorePAN' unless eval { require WorePAN; WorePAN->VERSION(0.04); 1 };

# Use the perl running this test (and its prove), not the ones in PATH
my ($prove) = grep { -f $_ }
  map { File::Spec->catfile($_, 'prove') }
  grep { defined $_ && length $_ }
  (File::Basename::dirname($^X), @Config{qw/installscript installsitescript/});
plan skip_all => "prove for $^X is not found" unless $prove;
my $perl = qq{"$^X"};
$prove = qq{"$prove"};

# Versions around the changes that matter to this module
# (see the Changes of ExtUtils-MakeMaker)
my @targets = qw(
    MSCHWERN/ExtUtils-MakeMaker-6.17.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.30.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.31.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.44.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.46.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.48.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.50.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.52.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.54.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.55_02.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.56.tar.gz
    CHORNY/ExtUtils-MakeMaker-6.57_05.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.58.tar.gz
    MSTROUT/ExtUtils-MakeMaker-6.59.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.63_02.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.63_03.tar.gz
    MSCHWERN/ExtUtils-MakeMaker-6.64.tar.gz
    BINGOS/ExtUtils-MakeMaker-6.66.tar.gz
    BINGOS/ExtUtils-MakeMaker-6.68.tar.gz
    BINGOS/ExtUtils-MakeMaker-6.76.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.04.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.06.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.24.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.26.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.28.tar.gz
    BINGOS/ExtUtils-MakeMaker-7.78.tar.gz
);
# 6.17:    the minimum version this module requires (perl 5.8.1)
# 6.30/31: before/after LICENSE (6.30_01)
# 6.44/46: before/after META_ADD/META_MERGE (6.45_01)
# 6.48:    MIN_PERL_VERSION (6.47_01)
# 6.50/52: before/after CONFIGURE_REQUIRES (6.51_03)
# 6.55_02/56: BUILD_REQUIRES (6.55_01), which this module uses since 6.56
# 6.57_05: MYMETA.yml (6.57_02) but no MYMETA.json
# 6.58:    MYMETA.json (6.57_07)
# 6.63_02/63_03: before/after TEST_REQUIRES (6.63_03)
# 6.64:    the first stable release with TEST_REQUIRES
# 6.66/68: before/after the fix of RT#85406 (meta-spec in META_ADD/
#          META_MERGE removes all prereqs) in 6.67_04
# 7.04/06: before/after version ranges (7.05_01)
# 7.24/26: before/after META_ADD/META_MERGE default meta version based
#          on each other (7.25_01)
# 7.26/28: before/after the fix of a metadata regression (RT#121913)
#          in 7.27_01
# 7.78:    the latest

for my $dist (@targets) {
    my $worepan = WorePAN->new(
        root => File::Temp::tempdir(CLEANUP => 1),
        files => [$dist],
        use_backpan => 1,
        no_network => 0,
        no_indices => 1,
        cleanup => 1,
    );
    $worepan->walk(callback => sub {
        my $distdir = shift;
        my $eumm = `$perl -I "$distdir/lib" -MExtUtils::MakeMaker -e 1 2>&1`;
        if ($eumm =~ /syntax error/) {
          note "$dist is skipped because of loading errors";
          return;
        }
        my $res = `$perl $prove -I "$distdir/lib" -lvw t`;
        like $res => qr/^Result: PASS/m, "t/ passes with $dist";
        unlike $res => qr/^\s*not ok/m, "no failures with $dist";
        note $res;
    }, developer_releases => 1,);
}

done_testing;
