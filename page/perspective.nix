# The packages of Perspective that the page loads, each unpacked from its npm tarball into
# @perspective-dev/{package}/, where the bundles of its dist/cdn/ find the WebAssembly of their own
# package and of the others by relative URLs.
{
  fetchurl,
  lib,
  runCommand,
}:
let
  version = "5.13.1";
  scope = "https://registry.npmjs.org/@perspective-dev";
  # The sha512 integrity that the npm registry publishes for each tarball, in two parts that fit
  # in a line.
  integrities = {
    client = [
      "sha512-hMe5Ct+mD71j9UM6jOnxKyp1YNSfTzYv/61PVs/BMTII"
      "mJkWtpQzVhjFznH6ekW8tpIdtz4FZivllQzl5vL85A=="
    ];
    server = [
      "sha512-e1tskGLUFZduWEco90lZ63RnrJYC9/xty6eL9mzFwAhk"
      "WuFrOXLDd/ak8Ccd2eMRcaPKgfrPhhCxxSIb6W4bSA=="
    ];
    viewer = [
      "sha512-/81RU2rpGekASZ4pGWwXY1ZOAcnqTZGTprM5zyNFN6OO"
      "qH52Q7UwrNt5fY6f3JyYHveQh7fcraZml9pbTbRbEw=="
    ];
    viewer-charts = [
      "sha512-HWm54VPM3QB2uMwXTV+jk9mw1XwQlIFTO1FuOi82Hr1v"
      "dXU/ugdrHgCHysLM1ryGH0WZSzk0UrgseD4yw/Vagg=="
    ];
    viewer-datagrid = [
      "sha512-UJpoaiEoeywu94bBsv6USwBgYgTz/zFF2ca9tQu6Bv4P"
      "nAyHH0vhF92igaIYw3H5TDCyf+OQf4dOXa3ANRES5A=="
    ];
  };
in
runCommand "perspective-${version}" { } (
  lib.concatStrings (
    lib.mapAttrsToList (
      package: integrity:
      let
        tarball = fetchurl {
          url = "${scope}/${package}/-/${package}-${version}.tgz";
          hash = lib.concatStrings integrity;
        };
      in
      ''
        mkdir -p "$out/@perspective-dev/${package}"
        tar -xzf ${tarball} -C "$out/@perspective-dev/${package}" --strip-components=1
      ''
    ) integrities
  )
)
