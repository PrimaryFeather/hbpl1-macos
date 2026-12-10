# HBPLv1 printer driver for macOS

A native CUPS driver for the Dell C1660w and its HBPLv1 siblings. It runs on Apple Silicon without Rosetta and needs nothing that doesn't already ship with macOS.

## Why does this exist?

Dell's official Mac driver for the C1660w is Intel-only and hasn't been updated in years. On an Apple Silicon Mac it only runs under Rosetta, and Apple is phasing Rosetta out. Without Rosetta, every job fails instantly with the rather misleading status "Looking for printer", while the printer itself happily prints its own test page. 🙃

You can't just use a generic driver, either. These printers are "host-based": they speak HBPL (Host Based Printing Language), so the computer has to deliver a fully rendered, compressed bitmap of each page. The printer does no rendering on its own. No PostScript, no PCL, no AirPrint.

Luckily, Dave Coffin reverse-engineered HBPL version 1 back in 2014 and wrote `foo2hbpl1`, a Linux driver. This project turns it into a macOS CUPS filter.

## Supported printers

| Printer | Status |
|---|---|
| Dell C1660w | Tested, color and grayscale |
| Dell 1250c, Dell C1760nw, Epson AcuLaser C1700, Fuji Xerox DocuPrint CP105b | Should work (same protocol), untested |

The included PPD is made for the C1660w. For the other models, you can try picking it manually when adding the printer. If it works for you, please let us know!

## How it works

Think of printing on macOS as an assembly line: each station takes the job one step further, and CUPS hands it from station to station.

```
App --PDF--> cgpdftoraster --CMYK raster--> rastertohbpl1 --HBPL--> printer (port 9100)
                (macOS)                    (this project)
```

macOS already does the hard part. `cgpdftoraster` renders each page at 600 dpi into CMYK (or grayscale), and ColorSync does the color conversion along the way. Our station, `rastertohbpl1`, only has to compress those pixels into HBPL. It's a single small C program, linked against nothing but `libcups`.

> ℹ️ **Why pad the page?** macOS rasterizes only the printable area, but the printer derives the paper size from the dimensions of the bitmap. So `rastertohbpl1` puts the white margins back before encoding. Otherwise, an A4 page would arrive as a slightly smaller "custom" size.

## Installation

You'll need the Xcode Command Line Tools for the compiler. If `cc --version` doesn't print anything useful, run `xcode-select --install` first.

Then build and install:

```
sudo ./install.sh
```

This compiles the filter and installs two files:

- `/Library/Printers/HBPL/rastertohbpl1`, the filter
- `/Library/Printers/PPDs/Contents/Resources/Dell C1660w HBPLv1.gz`, the printer description

Now add the printer in System Settings > Printers & Scanners. If an old queue for the printer is still around, remove it first. The printer shows up via Bonjour, and macOS should pick "Dell C1660w HBPLv1 (rastertohbpl1)" as the driver on its own. If it doesn't, choose "Select Software…" and search for "HBPL".

> 🖨️ **Want the nice printer picture?** We can't ship Dell's artwork, but if you still have the old Dell driver (or a backup of it), copy `/Library/Printers/Dell/Icons/Dell C1760nw Color Printer.icns` to `/Library/Printers/HBPL/printer.icns` *before* adding the printer. Without it, macOS just shows a generic printer icon.

> 📌 Got a printer without Bonjour? Use the "IP" tab with the protocol "HP Jetdirect - Socket" and the printer's address.

## Uninstalling

Remove the printer in System Settings, then delete the two installed files:

```
sudo rm -r /Library/Printers/HBPL "/Library/Printers/PPDs/Contents/Resources/Dell C1660w HBPLv1.gz"
```

## Limitations

- **600 dpi only.** That's all HBPLv1 supports anyway.

- **No paper type selection.** Envelope sizes automatically get the envelope setting. Everything else is printed as plain paper, so thick paper and labels might not fuse perfectly.

- **No duplex.** Neither automatic nor manual.

- **Margins are 12 pt (about 4.2 mm)** on all sides, close to Dell's own 11.62 pt.

> ⚠️ When CUPS adds a queue with this driver, it warns that "printer drivers are deprecated and will stop working in a future version of CUPS". That's about PPD-based drivers in general. macOS still supports them, but at some point this driver will need to become a Printer Application. That's a problem for another day.

## Changes compared to foo2hbpl1

The HBPL encoder in `src/rastertohbpl1.c` is Dave Coffin's code, with two fixes for out-of-bounds reads that AddressSanitizer found:

- The paper size table was scanned with a stride of 1 instead of 3. It read past the end of the table and could match the wrong paper code.

- The run-length search could read up to 17057 pixels past the end of the page buffer.

The input side is new: instead of Ghostscript's PBM/PGM/PPM/PAM output, it reads CUPS raster and behaves like a CUPS filter.

## License

GPL-2.0-or-later, like the original `foo2hbpl1` by Dave Coffin. See `LICENSE`.

The original sources and background are on [dechifro.org/hbpl](https://dechifro.org/hbpl/).
