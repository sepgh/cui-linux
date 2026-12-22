# Memory use

Measure with:

    sudo cui-ram

It prints used memory (`MemTotal - MemAvailable` from `/proc/meminfo`) and the
PSS of each program. PSS divides shared memory between the programs that share
it, so the numbers can be added up. RSS counts shared memory several times.

To get comparable numbers: reboot, log in, touch nothing for 60 seconds, open a
text console with `Ctrl+Alt+F2`, log in there and run the command.

## Results

Test VM with 2.5 GB of RAM, home screen open, about 45 seconds after login:

| Install | Used memory | Sum of PSS |
| --- | --- | --- |
| `--minimal` | 397 MiB | 318 MiB |
| `--gui`, terminal session | 400 MiB | 318 MiB |

The difference between the two is noise. The largest items were cage (about
120 MiB), Zellij (54 MiB) and Yazi (32 MiB). The VM has no graphics card, so cage
includes a software renderer. Expect other numbers on a laptop with a real GPU.
