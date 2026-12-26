#   -------------------------------------------------------------
#   Salt — Provision a small local network
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
#   Project:        Wynter
#   Created:        2017-10-25
#   License:        Trivial work, not eligible to copyright
#   -------------------------------------------------------------

#   -------------------------------------------------------------
#   Forest nodes
#   - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

nodes:
  yakin:
    laptop: True

  bluedrake:
    bluetooth: True
    g560: True
    i226: True
    rollingRelease: False
    is_synergy_server: True
    is_multimedia_server: True
    amd_gpu: True

    desktop:
      text-scaling-factor: 1.25

    network:
      main_interface: eno1

    mediatheque:
      music: /datacube/mediatheque/music

  draugh:
    bluetooth: True
    laptop: True
    rollingRelease: True
