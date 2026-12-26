# amyx out-of-tree plugin dir settings (amyx/dsp/extra_plugins.cmake), for every plugin in this dir.
# LV2 URI = <AMYX_LV2_URI_BASE><plugin id>; doap:name = "<AMYX_LV2_NAME_PREFIX> <Label>", the label made
# from the id by amyx-lv2gen (words capitalised, cut to 10 characters: "vintage_test" -> "AMYX Vintage Te"),
# so pick ids that read well.
set(AMYX_LV2_URI_BASE "https://github.com/hjanetzek/amyx-vintage/dsp/")
set(AMYX_LV2_HOMEPAGE "https://github.com/hjanetzek/amyx-vintage")
set(AMYX_LV2_MAINTAINER "amyx-vintage")
set(AMYX_LV2_NAME_PREFIX "AMYX")
# the bundles' doap:license: the repository's GPL-3.0-or-later (the engines are GPL-3)
set(AMYX_LV2_LICENSE_URI "https://github.com/hjanetzek/amyx-vintage/blob/main/LICENSE")

# The plugins themselves are listed in plugins.list. Each engine adds a directory plugins/<id>/ with
# the amyx adapter and its own plugins/<id>/<id>.cmake, which pulls in the vendored engine from
# third_party/<engine>/ (see README.md in this dir):
#   plugins/<md id>/<md id>.cmake    -> third_party/PicoFaceMD   (Minimoog Model D)
#   plugins/<sm id>/<sm id>.cmake    -> third_party/PicoFaceSM   (Solina String Ensemble)
#   plugins/<mt id>/<mt id>.cmake    -> third_party/PicoFaceMT   (Mellotron; tapes built in, CC BY 4.0)
#   plugins/<vs id>/<vs id>.cmake    -> third_party/PicoFaceVS   (Prophet VS)
#   later, ROM engines (need amyx API v10 host files): JV-880, M1, D-50, CM-32L
# Per-plugin LV2 overrides (AMYX_LV2_*) and LV2 variants (AMYX_LV2_VARIANTS) can go in <id>.cmake too.
