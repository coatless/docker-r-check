# r-check-containers

These containers run CRAN's additional checks, among them the BLAS, clang 23,
noLD, LTO, sanitizer, valgrind and donttest checks. Each holds an R-devel
that is built every day, so you can repeat a check on your own machine
without building anything.

An image is R-devel built with `build-R` and `Rconf` from the
[CRAN QA tree][qa-tree], on Debian testing with the system libraries of
AASC's [`rcheckserver`][aasc]. The repository started as a fork of Simon
Urbanek's [docker-r-check][docker-r-check], and his build-and-mount workflow,
described in [README](README), works as before.

## Quick start

You need Docker, about 40 GB of free disk and an x86_64 Linux machine or an
Apple Silicon Mac. These lines check a package under GCC's sanitizers.

```sh
git clone https://github.com/coatless/docker-r-check && cd docker-r-check
bin/pull.sh gccsan
bin/check.sh gccsan path/to/mypkg_1.0.tar.gz
```

The logs are in `results/gccsan/mypkg/`. A package name in place of the file
checks the version on CRAN. The dependencies are compiled from source, so a
first check can take a while. `RCC_LIBRARY_CACHE=1` keeps them for the next
one.

## Images

The images are at `ghcr.io/coatless/docker-r-check`, one tag for each.

| Tag | What it is for |
|---|---|
| `reference` | R's own BLAS and LAPACK with Debian's GCC. The other images change one thing against this one. |
| `gccsan` | GCC's address and undefined behavior sanitizers |
| `clangsan` | The same sanitizers of clang 23 |
| `valgrind` | R with valgrind instrumentation, and checks under valgrind |
| `nold` | R without long double |
| `lto` | R and packages built with link-time optimization |
| `clang23` | clang 23 and flang 23, with libc++ |
| `openblas` | Serial OpenBLAS 0.3.29 |
| `mkl` | Serial Intel MKL |
| `blis` | Serial BLIS from Debian |
| `blisfedora` | The BLIS and LAPACK binaries from Fedora that CRAN's checks use |
| `arm64` | The `reference` image for arm64. CRAN's own arm64 checks are [run separately][arm64-checks]. |

The donttest checks run in `reference` with
`_R_CHECK_DONTTEST_EXAMPLES_=true` set. An `atlas` image can be built but is
not published each day.

Each day's build also has a tag with its date and one with its R-devel
revision, such as `openblas-2026-12-20` and `openblas-r91045`, and these are
kept for 30 days. An image is pushed only after R has passed `make check` and
reports the BLAS the image is named for. On a day when that fails, the last
good image stays.

## Scripts

The scripts in `bin/` wrap `docker build`, `docker pull` and `docker run`.

| Script | What it does |
|---|---|
| `pull.sh <image>...` | Pulls published images. `RCC_IMAGE_DATE` or `RCC_R_REV` picks an older one. |
| `check.sh <image> <package>...` | Checks CRAN packages or local tarballs and writes the logs to `results/`. |
| `compare.sh "<images>" <package>...` | Checks the same tarball in several images and shows how the logs differ. |
| `inspect.sh <image>...` | Shows the revisions, compilers and BLAS in an image. |
| `build.sh <image>...` | Builds an image here in place of pulling it. |
| `preflight.sh` | Says whether this machine can run the images natively or needs emulation. |

The settings are described at the top of [`bin/check.sh`](bin/check.sh) and
[`bin/lib.sh`](bin/lib.sh). For a package you do not trust, `RCC_ISOLATE=1`
installs the dependencies first and then runs the check without the network
in a read-only container.

Without the scripts, one command checks every tarball in `./pkgs`.

```sh
docker run --platform linux/amd64 --name chk -e RCC_RUNNER=dir \
  -v "$PWD/pkgs:/pkg:ro" ghcr.io/coatless/docker-r-check:gccsan -r
docker cp chk:/build/CRAN/mypkg.Rcheck ./ && docker rm chk
```

## Caveats

CRAN runs most of these checks on Fedora with other compilers and another
locale, so a result can differ from CRAN's for reasons that have nothing to
do with the package. I compared the images with CRAN's own logs in October
2026, and the results are on the
[`debian-blas-arms` branch][comparison].

OpenBLAS, BLIS and MKL choose their code from the CPU. Set
`OPENBLAS_CORETYPE` or `BLIS_ARCH_TYPE` when two machines have to agree. MKL
runs its fastest code only on Intel CPUs and has no such setting.

The sanitizer images compile the dependencies with the sanitizers too, so an
error can come from a dependency. In `clang23` and `clangsan` a few packages
do not install, `pdftools` among them, because Debian builds its C++
libraries with libstdc++ and these images use libc++.

The `mkl` image contains Intel's libraries together with their license
notices.

## License

The code this fork adds is licensed under GPL (>= 2), as R is.

## References

- [s-u/docker-r-check][docker-r-check], where this repository started
- [CRAN QA tree][qa-tree], home of `build-R`, `Rconf` and the check scripts
- [AASC Debian archive][aasc], which serves `rcheckserver`
- [The published images][images]
- [The comparison with CRAN's results][comparison]

[docker-r-check]: https://github.com/s-u/docker-r-check
[qa-tree]: https://svn.r-project.org/R-dev-web/trunk/CRAN/QA/Kurt/
[aasc]: https://statmath.wu.ac.at/AASC/debian/
[images]: https://github.com/coatless/docker-r-check/pkgs/container/docker-r-check
[arm64-checks]: https://github.com/r-devel/linux-arm64-checks
[comparison]: https://github.com/coatless/docker-r-check/tree/debian-blas-arms#how-the-arms-compare-with-cran
