# Health check

    cui-doctor

checks firmware, network, graphics, sound, Bluetooth, power, sleep and this
project's own settings. It changes nothing. It is also in the palette as
"Health check".

`ok` is fine, `--` is information, and `FAIL` comes with a hint. It asks for your
password to read the kernel log; without it, the firmware and sleep checks are
skipped.

The report leaves out user names, network names, addresses and serial numbers. It
does include the computer model, so you can paste it into a bug report.

After installing on a laptop, run it once, close and open the lid, and run it
again. The Power section then shows whether the computer slept and woke.
