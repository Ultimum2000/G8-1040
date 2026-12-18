# WhateverXe source for G8 v1.1

From this folder, reconstruct the driver tree with Git.

```sh
git clone --branch tgl-scanline-kick WhateverXe-tgl-scanline-kick-46d4ba5.bundle wex
git -C wex apply ../v1.1.patch
```

The bundle already contains the 13 original patches. Apply only the v1.1 patch on top. It produces the source tree used for the G8 clock v2 build (e66d895). The earlier patch notes and community test instructions describe historical experiments. Use the G8 README for current boot arguments. See the build instructions in the reconstructed tree and the source hashes packaged with each custom build.

Metal compute work draws on rodgod-rr [#331](https://github.com/b00t0x/WhateverXe/issues/331), gupaixao [#239](https://github.com/b00t0x/WhateverXe/issues/239) and moliyu's implementation. Clock results are discussed in [#292](https://github.com/b00t0x/WhateverXe/issues/292).
